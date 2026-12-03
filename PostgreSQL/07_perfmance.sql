
\timing on
DROP INDEX IF EXISTS idx_loan_member_borrowed;
DROP INDEX IF EXISTS idx_title_keywords_gin;
DROP INDEX IF EXISTS idx_loan_overdue;
ANALYZE;


\echo ===== Q1 BEFORE
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, borrowed_on, due_on FROM loan
WHERE member_id = 42 AND borrowed_on >= DATE '2024-01-01' ORDER BY borrowed_on;


\echo ===== Q2 BEFORE
EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, name FROM title WHERE keywords @> ARRAY['history','law'];

\echo ===== Q3 BEFORE
EXPLAIN (ANALYZE, BUFFERS)
SELECT b.name