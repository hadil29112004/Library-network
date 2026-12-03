
CREATE OR REPLACE FUNCTION is_copy_available(p_copy INT)
RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1 FROM copy c
        WHERE c.copy_id = p_copy
          AND c.status = 'available'
          AND NOT EXISTS (SELECT 1 FROM loan l
                          WHERE l.copy_id = c.copy_id AND l.returned_on IS NULL)
    );
$$;

CREATE OR REPLACE FUNCTION compute_late_fee(p_due DATE, p_returned DATE DEFAULT CURRENT_DATE)
RETURNS NUMERIC
LANGUAGE sql IMMUTABLE AS $$
    SELECT GREATEST(p_returned - p_due, 0) * 10.0;
$$;

CREATE OR REPLACE FUNCTION trg_loan_set_due()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.due_on IS NULL THEN
        NEW.due_on := NEW.borrowed_on + 14;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER loan_before_insert
    BEFORE INSERT ON loan
    FOR EACH ROW EXECUTE FUNCTION trg_loan_set_due();

CREATE OR REPLACE FUNCTION trg_loan_sync()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE copy SET status = 'borrowed' WHERE copy_id = NEW.copy_id;
        INSERT INTO loan_audit (action, loan_id, details)
        VALUES ('BORROW', NEW.loan_id,
                jsonb_build_object('member_id', NEW.member_id, 'copy_id', NEW.copy_id));

    ELSIF TG_OP = 'UPDATE'
          AND OLD.returned_on IS NULL AND NEW.returned_on IS NOT NULL THEN
        UPDATE copy SET status = 'available' WHERE copy_id = NEW.copy_id;
        INSERT INTO loan_audit (action, loan_id, details)
        VALUES ('RETURN', NEW.loan_id,
                jsonb_build_object('member_id', NEW.member_id,
                                   'fee', compute_late_fee(NEW.due_on, NEW.returned_on)));
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER loan_after_change
    AFTER INSERT OR UPDATE ON loan
    FOR EACH ROW EXECUTE FUNCTION trg_loan_sync();

CREATE OR REPLACE PROCEDURE borrow_book(p_member INT, p_copy INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_status TEXT;
    v_active INT;
BEGIN
    SELECT status INTO v_status FROM copy WHERE copy_id = p_copy FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Exemplaire % introuvable', p_copy;
    END IF;
    IF v_status <> 'available' THEN
        RAISE EXCEPTION 'Exemplaire % non disponible (statut = %)', p_copy, v_status;
    END IF;

    
    SELECT count(*) INTO v_active
    FROM loan WHERE member_id = p_member AND returned_on IS NULL;
    IF v_active >= 5 THEN
        RAISE EXCEPTION 'Membre % a deja % prets actifs (max 5)', p_member, v_active;
    END IF;

    -- 3) le trigger met a jour copy.status et ecrit l'audit
    INSERT INTO loan (member_id, copy_id) VALUES (p_member, p_copy);
END $$;


CREATE OR REPLACE PROCEDURE return_book(p_copy INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_loan loan%ROWTYPE;
BEGIN
    SELECT * INTO v_loan FROM loan
    WHERE copy_id = p_copy AND returned_on IS NULL
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Aucun pret actif pour l''exemplaire %', p_copy;
    END IF;

    UPDATE loan SET returned_on = CURRENT_DATE WHERE loan_id = v_loan.loan_id;

    RAISE NOTICE 'Retour enregistre. Amende : % DA',
                 compute_late_fee(v_loan.due_on, CURRENT_DATE);
END $$;