
SELECT setseed(0.42);
ALTER TABLE loan DISABLE TRIGGER USER;     


INSERT INTO branch(name, address, opening_hours) VALUES
 ('Central Library',  ROW('Rue Larbi Ben M''hidi 1','Constantine','25000'), ARRAY['Sun-Thu 08:00-18:00','Sat 09:00-13:00']),
 ('Ali Mendjeli',     ROW('Unite de voisinage 7','Constantine','25016'),    ARRAY['Sun-Thu 09:00-17:00']),
 ('El Khroub',        ROW('Centre ville','El Khroub','25100'),              ARRAY['Sun-Thu 09:00-16:00']);
INSERT INTO branch(name, address, opening_hours)
SELECT 'Branch '||i, ROW('Rue '||i,'Constantine','25000')::address_t, ARRAY['Sun-Thu 09:00-16:00']
FROM generate_series(4,20) i;

INSERT INTO author(full_name, nationality) VALUES
 ('Kateb Yacine','DZ'), ('Albert Camus','FR'), ('Assia Djebar','DZ');
INSERT INTO title(isbn,name,publisher,year,language,keywords) VALUES
 ('978-9961-0-0001-1','Nedjma','Seuil',1956,'fr',ARRAY['fiction','history']),
 ('978-9961-0-0002-2','L''Etranger','Gallimard',1942,'fr',ARRAY['fiction','philosophy']),
 ('978-9961-0-0003-3','L''Amour, la fantasia','Lattes',1985,'fr',ARRAY['fiction','history']);
INSERT INTO title_author VALUES (1,1),(2,2),(3,3);

INSERT INTO author(full_name, nationality)
SELECT 'Author '||i, (ARRAY['DZ','FR','EG','US','UK','MA'])[1+floor(random()*6)::int]
FROM generate_series(1,2000) i;

INSERT INTO title(isbn,name,publisher,year,language,keywords)
SELECT '978-'||lpad(i::text,10,'0'), 'Title '||i, 'Publisher '||(1+i%50),
       1950+floor(random()*76)::int,
       (ARRAY['fr','ar','en'])[1+floor(random()*3)::int],
       ARRAY[(ARRAY['history','science','fiction','poetry','math','law','art','medicine'])[1+floor(random()*8)::int],
             (ARRAY['history','science','fiction','poetry','math','law','art','medicine'])[1+floor(random()*8)::int]]
FROM generate_series(1,20000) i;

INSERT INTO title_author(title_id, author_id)
SELECT title_id, 1 + (title_id % (SELECT count(*) FROM author)) FROM title
ON CONFLICT DO NOTHING;
INSERT INTO title_author(title_id, author_id)
SELECT title_id, 1 + ((title_id*7) % (SELECT count(*) FROM author)) FROM title WHERE title_id % 2 = 0
ON CONFLICT DO NOTHING;

INSERT INTO member(full_name,email,address,phones,joined_on,home_branch_id)
SELECT 'Member '||i, 'member'||i||'@univ.dz',
       ROW('Rue '||i,'Constantine','25000')::address_t,
       ARRAY['0550'||lpad(i::text,6,'0')],
       DATE '2020-01-01' + floor(random()*2000)::int,
       1 + floor(random()*20)::int
FROM generate_series(1,5000) i;

INSERT INTO book_copy(title_id, branch_id, barcode)
SELECT 1 + floor(random()*(SELECT count(*) FROM title))::int,
       1 + floor(random()*20)::int,
       'BC'||lpad(i::text,8,'0')
FROM generate_series(1,60000) i;
INSERT INTO loan(member_id, copy_id, borrowed_on, due_on, returned_on)
SELECT m, c, b, b+14, b + (random()*28)::int
FROM (SELECT (1+floor(random()*5000))::int AS m,
             (1+floor(random()*60000))::int AS c,
             (DATE '2023-01-01' + floor(random()*1000)::int) AS b
      FROM generate_series(1,300000)) s;

INSERT INTO loan(member_id, copy_id, borrowed_on, due_on)
SELECT 1 + (copy_id*37) % 5000, copy_id,
       current_date - (copy_id % 40), current_date - (copy_id % 40) + 14
FROM book_copy WHERE copy_id <= 150;
UPDATE book_copy SET status = 'on_loan' WHERE copy_id <= 150;

INSERT INTO fine(loan_id, amount, paid, issued_on)
SELECT loan_id, (returned_on - due_on)*10, random() < 0.7, returned_on
FROM loan WHERE returned_on > due_on AND loan_id % 7 = 0;

INSERT INTO reservation(member_id, title_id)
SELECT 1+floor(random()*5000)::int, 1+floor(random()*20000)::int FROM generate_series(1,2000);

ALTER TABLE loan ENABLE TRIGGER USER;
REFRESH MATERIALIZED VIEW mv_branch_monthly_loans;
ANALYZE;