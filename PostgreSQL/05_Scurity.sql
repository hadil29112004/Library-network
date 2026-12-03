
CREATE ROLE app_read      NOLOGIN;   
CREATE ROLE app_write     NOLOGIN;   
CREATE ROLE library_admin NOLOGIN;   

GRANT app_read TO app_write;        

CREATE ROLE reader_user LOGIN PASSWORD 'reader' IN ROLE app_read;
CREATE ROLE writer_user LOGIN PASSWORD 'writer' IN ROLE app_write;
CREATE ROLE admin_user  LOGIN PASSWORD 'admin'  IN ROLE library_admin;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

GRANT SELECT ON branch, author, title, title_author, book_copy, loan, reservation,
                v_active_loans, v_overdue_loans, mv_branch_monthly_loans TO app_read;
GRANT SELECT (member_id, full_name, joined_on, status, home_branch_id) ON member TO app_read;

GRANT SELECT ON member, fine TO app_write;
GRANT INSERT, UPDATE ON loan, reservation, fine, book_copy TO app_write;
GRANT UPDATE ON member TO app_write;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO app_write;
REVOKE EXECUTE ON PROCEDURE sp_borrow_copy(int,int,int), sp_return_book(int) FROM PUBLIC;
GRANT  EXECUTE ON PROCEDURE sp_borrow_copy(int,int,int), sp_return_book(int) TO app_write;

GRANT ALL ON ALL TABLES    IN SCHEMA public TO library_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO library_admin;

ALTER TABLE member ENABLE ROW LEVEL SECURITY;

CREATE POLICY member_read_own_branch ON member FOR SELECT TO app_read
    USING (home_branch_id = NULLIF(current_setting('app.branch_id', true), '')::int);
CREATE POLICY member_write_all ON member FOR ALL TO app_write
    USING (true) WITH CHECK (true);
CREATE POLICY member_admin_all ON member FOR ALL TO library_admin
    USING (true) WITH CHECK (true);
