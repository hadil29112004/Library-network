
CREATE VIEW v_active_loans WITH (security_invoker = true) AS
SELECT l.loan_id,
       m.member_id,
       m.full_name,
       t.name          AS title,
       c.copy_id,
       l.borrowed_on,
       l.due_on,
       GREATEST(CURRENT_DATE - l.due_on, 0)               AS days_late,
       compute_late_fee(l.due_on, CURRENT_DATE)           AS fee_if_returned_today
FROM loan l
JOIN member m ON m.member_id = l.member_id
JOIN copy   c ON c.copy_id   = l.copy_id
JOIN title  t ON t.title_id  = c.title_id
WHERE l.returned_on IS NULL;

CREATE MATERIALIZED VIEW mv_popular_titles AS
SELECT t.title_id,
       t.name,
       count(*) AS nb_loans
FROM loan l
JOIN copy  c ON c.copy_id  = l.copy_id
JOIN title t ON t.title_id = c.title_id
GROUP BY t.title_id, t.name
ORDER BY nb_loans DESC;

CREATE UNIQUE INDEX ON mv_popular_titles (title_id);   
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_read')  THEN CREATE ROLE app_read  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_write') THEN CREATE ROLE app_write NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_admin') THEN CREATE ROLE app_admin NOLOGIN; END IF;
END $$;

REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;

GRANT SELECT ON branch, category, title, copy, member, loan,
                v_active_loans, mv_popular_titles TO app_read;


GRANT app_read TO app_write;
GRANT INSERT, UPDATE ON loan TO app_write;
GRANT UPDATE (status) ON copy TO app_write;          
GRANT USAGE ON SEQUENCE loan_loan_id_seq TO app_write;
GRANT EXECUTE ON PROCEDURE borrow_book(INT, INT), return_book(INT) TO app_write;
GRANT EXECUTE ON FUNCTION is_copy_available(INT), compute_late_fee(DATE, DATE) TO app_read;

GRANT ALL ON ALL TABLES    IN SCHEMA public TO app_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO app_admin;
GRANT app_write TO app_admin;

REVOKE SELECT ON member FROM app_read;
GRANT SELECT (member_id, full_name, address, member_type, joined_on) ON member TO app_read;

ALTER TABLE loan ENABLE ROW LEVEL SECURITY;

CREATE POLICY loan_own_rows ON loan
    FOR ALL TO app_read, app_write
    USING      (member_id = NULLIF(current_setting('app.member_id', true), '')::int)
    WITH CHECK (member_id = NULLIF(current_setting('app.member_id', true), '')::int);

CREATE POLICY loan_admin_all ON loan
    FOR ALL TO app_admin
    USING (true) WITH CHECK (true);
