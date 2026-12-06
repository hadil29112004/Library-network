
CALL sp_borrow_copy(10, 1000);
SELECT * FROM v_active_loans WHERE member_id = 10;
SELECT * FROM fn_title_availability((SELECT title_id FROM book_copy WHERE copy_id = 1000));
SELECT fn_member_active_loans(10);
DO $$
BEGIN
  CALL sp_return_book((SELECT max(loan_id) FROM loan WHERE member_id = 10));
END $$;

SELECT audit_id, action, details FROM audit_log ORDER BY audit_id DESC LIMIT 5;   
SELECT audit_id, action, loan_id, member_id FROM audit_loan ORDER BY audit_id DESC LIMIT 5;