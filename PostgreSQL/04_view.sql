
CREATE OR REPLACE VIEW v_active_loans AS
SELECT l.loan_id, m.member_id, m.full_name AS member_name,
       t.name AS title, b.name AS branch,
       l.borrowed_on, l.due_on,
       GREATEST(current_date - l.due_on, 0) AS days_overdue
FROM loan l
JOIN member m     ON m.member_id = l.member_id
JOIN book_copy c  ON c.copy_id   = l.copy_id
JOIN title t      ON t.title_id  = c.title_id
JOIN branch b     ON b.branch_id = c.branch_id
WHERE l.returned_on IS NULL;

CREATE OR REPLACE VIEW v_overdue_loans AS
SELECT * FROM v_active_loans WHERE days_overdue > 0;

CREATE MATERIALIZED VIEW mv_branch_monthly_loans AS
SELECT b.branch_id, b.name AS branch,
       date_trunc('month', l.borrowed_on)::date AS month,
       count(*)                  AS loans,
       count(DISTINCT l.member_id) AS distinct_members
FROM loan l
JOIN book_copy c ON c.copy_id = l.copy_id
JOIN branch b    ON b.branch_id = c.branch_id
GROUP BY b.branch_id, b.name, date_trunc('month', l.borrowed_on)
WITH NO DATA;

CREATE UNIQUE INDEX uq_mv_branch_month ON mv_branch_monthly_loans(branch_id, month);

