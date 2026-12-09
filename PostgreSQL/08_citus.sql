\timing on
CREATE EXTENSION IF NOT EXISTS citus;

DROP TABLE IF EXISTS loan_single, loan_dist;
CREATE TABLE loan_single (loan_id int, member_id int, copy_id int,
                          borrowed_on date, due_on date, returned_on date);
CREATE TABLE loan_dist (LIKE loan_single);
SELECT create_distributed_table('loan_dist', 'member_id');

INSERT INTO loan_single
SELECT g, (random()*4999+1)::int, (random()*59999+1)::int, d, d+14, d+(random()*28)::int
FROM (SELECT g, DATE '2023-01-01' + (random()*1000)::int AS d
      FROM generate_series(1,300000) g) s;
INSERT INTO loan_dist SELECT * FROM loan_single;
ANALYZE loan_single; ANALYZE loan_dist;

\echo ===== Agregation sur toute la table : SINGLE
EXPLAIN (ANALYZE) SELECT member_id, count(*) n FROM loan_single GROUP BY member_id ORDER BY n DESC LIMIT 10;
\echo ===== Agregation sur toute la table : DISTRIBUE
EXPLAIN (ANALYZE) SELECT member_id, count(*) n FROM loan_dist GROUP BY member_id ORDER BY n DESC LIMIT 10;

\echo ===== Un seul membre : SINGLE
EXPLAIN (ANALYZE) SELECT count(*) FROM loan_single WHERE member_id = 42;
\echo ===== Un seul membre : DISTRIBUE
EXPLAIN (ANALYZE) SELECT count(*) FROM loan_dist WHERE member_id = 42;

SELECT count(*) AS nb_shards FROM citus_shards WHERE table_name = 'loan_dist'::regclass;