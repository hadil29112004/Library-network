
CREATE OR REPLACE FUNCTION fn_member_active_loans(p_member_id int)
RETURNS int LANGUAGE sql STABLE AS $$
    SELECT count(*)::int FROM loan WHERE member_id = p_member_id AND returned_on IS NULL;
$$;
CREATE OR REPLACE FUNCTION fn_compute_fine(p_loan_id int)
RETURNS numeric LANGUAGE plpgsql STABLE AS $$
DECLARE v_due date; v_ret date;
BEGIN
    SELECT due_on, returned_on INTO v_due, v_ret FROM loan WHERE loan_id = p_loan_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Loan % not found', p_loan_id;
    END IF;
    RETURN GREATEST(COALESCE(v_ret, current_date) - v_due, 0) * 10;
END $$;

CREATE OR REPLACE FUNCTION fn_title_availability(p_title_id int)
RETURNS TABLE(branch_name text, total_copies bigint, available_copies bigint)
LANGUAGE sql STABLE AS $$
    SELECT b.name, count(*), count(*) FILTER (WHERE c.status = 'available')
    FROM book_copy c JOIN branch b USING (branch_id)
    WHERE c.title_id = p_title_id
    GROUP BY b.name ORDER BY b.name;
$$;
CREATE OR REPLACE FUNCTION trg_loan_validate() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    v_status text; v_max int; v_active int; v_copy_status text; v_unpaid numeric;
BEGIN
    IF NEW.due_on IS NULL THEN
        NEW.due_on := NEW.borrowed_on + 14;          
    END IF;

    IF NEW.returned_on IS NULL THEN                  
        SELECT status, max_loans INTO v_status, v_max
          FROM member WHERE member_id = NEW.member_id;
        IF v_status IS DISTINCT FROM 'active' THEN
            RAISE EXCEPTION 'Member % is not active (%)', NEW.member_id, v_status;
        END IF;

        SELECT count(*) INTO v_active FROM loan
         WHERE member_id = NEW.member_id AND returned_on IS NULL;
        IF v_active >= v_max THEN
            RAISE EXCEPTION 'Member % reached the loan limit (%)', NEW.member_id, v_max;
        END IF;

        SELECT COALESCE(sum(f.amount),0) INTO v_unpaid
          FROM fine f JOIN loan l USING (loan_id)
         WHERE l.member_id = NEW.member_id AND NOT f.paid;
        IF v_unpaid > 1000 THEN
            RAISE EXCEPTION 'Member % owes % DZD in unpaid fines', NEW.member_id, v_unpaid;
        END IF;

        SELECT status INTO v_copy_status FROM book_copy WHERE copy_id = NEW.copy_id;
        IF v_copy_status IS DISTINCT FROM 'available' THEN
            RAISE EXCEPTION 'Copy % is not available (%)', NEW.copy_id, v_copy_status;
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER loan_validate
BEFORE INSERT ON loan FOR EACH ROW EXECUTE FUNCTION trg_loan_validate();

CREATE OR REPLACE FUNCTION trg_loan_after() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.returned_on IS NULL THEN
        UPDATE book_copy SET status = 'on_loan' WHERE copy_id = NEW.copy_id;
        INSERT INTO audit_loan(action, details, loan_id, member_id)
        VALUES ('BORROW', jsonb_build_object('copy_id', NEW.copy_id, 'due_on', NEW.due_on),
                NEW.loan_id, NEW.member_id);
    ELSIF TG_OP = 'UPDATE' AND OLD.returned_on IS NULL AND NEW.returned_on IS NOT NULL THEN
        UPDATE book_copy SET status = 'available' WHERE copy_id = NEW.copy_id;
        INSERT INTO audit_loan(action, details, loan_id, member_id)
        VALUES ('RETURN', jsonb_build_object('copy_id', NEW.copy_id, 'returned_on', NEW.returned_on),
                NEW.loan_id, NEW.member_id);
    END IF;
    RETURN NULL;
END $$;

CREATE TRIGGER loan_after
AFTER INSERT OR UPDATE ON loan FOR EACH ROW EXECUTE FUNCTION trg_loan_after();
CREATE OR REPLACE PROCEDURE sp_borrow_copy(p_member_id int, p_copy_id int, p_days int DEFAULT 14)
LANGUAGE plpgsql AS $$
DECLARE v_loan_id int;
BEGIN
    PERFORM 1 FROM member WHERE member_id = p_member_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Member % not found', p_member_id; END IF;

    PERFORM 1 FROM book_copy WHERE copy_id = p_copy_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Copy % not found', p_copy_id; END IF;

    INSERT INTO loan(member_id, copy_id, borrowed_on, due_on)
    VALUES (p_member_id, p_copy_id, current_date, current_date + p_days)
    RETURNING loan_id INTO v_loan_id;

    RAISE NOTICE 'Loan % created (member %, copy %)', v_loan_id, p_member_id, p_copy_id;
END $$;

CREATE OR REPLACE PROCEDURE sp_return_book(p_loan_id int)
LANGUAGE plpgsql AS $$
DECLARE v_ret date; v_fine numeric;
BEGIN
    SELECT returned_on INTO v_ret FROM loan WHERE loan_id = p_loan_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Loan % not found', p_loan_id; END IF;
    IF v_ret IS NOT NULL THEN RAISE EXCEPTION 'Loan % already returned', p_loan_id; END IF;

    UPDATE loan SET returned_on = current_date WHERE loan_id = p_loan_id;

    v_fine := fn_compute_fine(p_loan_id);
    IF v_fine > 0 THEN
        INSERT INTO fine(loan_id, amount) VALUES (p_loan_id, v_fine);
        RAISE NOTICE 'Late return: fine of % DZD', v_fine;
    END IF;
END $$;