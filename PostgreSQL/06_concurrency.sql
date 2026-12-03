
CALL sp_borrow_copy(10, 1000);
SELECT * FROM v_active_loans WHERE member_id = 10;
SELECT * FROM fn_title_availability((SELECT title_id FROM book_copy WHERE copy_id = 1000));
SELECT fn_member_active_loans(10);
CALL sp_return_book((SELECT max(loan_id) FROM loan WHERE member_id = 10));
SELECT action, details, loan_id FROM audit_log ORDER BY audit_id DESC LIMIT 5;  
