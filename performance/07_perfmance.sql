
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
SELECT b.name, count(*) FROM loan l
JOIN book_copy c ON c.copy_id = l.copy_id
JOIN branch b    ON b.branch_id = c.branch_id
WHERE l.returned_on IS NULL AND l.due_on < current_date
GROUP BY b.name;

-- ---------- Optimisation ------------------------------------------------
CREATE INDEX idx_loan_member_borrowed ON loan(member_id, borrowed_on);
CREATE INDEX idx_title_keywords_gin   ON title USING gin (keywords);
CREATE INDEX idx_loan_overdue         ON loan(due_on) WHERE returned_on IS NULL;
ANALYZE;

\echo ===== Q1 AFTER
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, borrowed_on, due_on FROM loan
WHERE member_id = 42 AND borrowed_on >= DATE '2024-01-01' ORDER BY borrowed_on;
\echo ===== Q2 AFTER
EXPLAIN (ANALYZE, BUFFERS)
SELECT title_id, name FROM title WHERE keywords @> ARRAY['history','law'];
\echo ===== Q3 AFTER
EXPLAIN (ANALYZE, BUFFERS)
SELECT b.name, count(*) FROM loan l
JOIN book_copy c ON c.copy_id = l.copy_id
JOIN branch b    ON b.branch_id = c.branch_id
WHERE l.returned_on IS NULL AND l.due_on < current_date
GROUP BY b.name;


DROP TABLE IF EXISTS loan_bench;
CREATE TABLE loan_bench (loan_id int, member_id int, borrowed_on date, due_on date, returned_on date);

\echo ===== INSERT 200k lignes, SANS index
INSERT INTO loan_bench SELECT g, (random()*4999+1)::int, DATE '2024-01-01'+(random()*600)::int, DATE '2024-02-01', NULL
FROM generate_series(1,200000) g;
TRUNCATE loan_bench;

CREATE INDEX b1 ON loan_bench(member_id, borrowed_on);
CREATE INDEX b2 ON loan_bench(due_on) WHERE returned_on IS NULL;
\echo ===== INSERT 200k lignes, AVEC 2 index
INSERT INTO loan_bench SELECT g, (random()*4999+1)::int, DATE '2024-01-01'+(random()*600)::int, DATE '2024-02-01', NULL
FROM generate_series(1,200000) g;

SELECT pg_size_pretty(pg_relation_size('loan_bench')) AS table_size,
       pg_size_pretty(pg_indexes_size('loan_bench'))  AS indexes_size;
DROP TABLE loan_bench;