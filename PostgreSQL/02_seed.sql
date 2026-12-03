
INSERT INTO branch (name, city) VALUES
  ('Bibliotheque Centrale',   'Constantine'),
  ('Annexe Ali Mendjeli',     'Constantine'),
  ('Bibliotheque Universitaire', 'Constantine'),
  ('Bibliotheque Setif',      'Setif'),
  ('Bibliotheque Alger',      'Alger');

INSERT INTO category (name) VALUES
  ('Roman'), ('Science'), ('Histoire'), ('Jeunesse'),
  ('Informatique'), ('Art'), ('Mathematiques'), ('Poesie');

INSERT INTO title (isbn, name, authors, tags, category_id, published_year)
SELECT 'ISBN-' || lpad(g::text, 8, '0'),
       'Titre #' || g,
       ARRAY['Auteur ' || (1 + floor(random()*300))::int],
       ARRAY[ (ARRAY['fiction','science','histoire','jeunesse','tech','art','maths','poesie'])[1 + floor(random()*8)::int],
              (ARRAY['classique','nouveau','best-seller','rare','illustre','guide'])[1 + floor(random()*6)::int] ],
       1 + floor(random()*8)::int,
       1950 + floor(random()*75)::int
FROM generate_series(1, 2000) g;

INSERT INTO copy (barcode, title_id, branch_id)
SELECT 'BC' || lpad(g::text, 6, '0'),
       1 + floor(random()*2000)::int,
       1 + floor(random()*5)::int
FROM generate_series(1, 5000) g;

INSERT INTO member (full_name, email, address, member_type)
SELECT 'Membre ' || g,
       'membre' || g || '@example.dz',
       ROW('Rue ' || g, (ARRAY['Constantine','Setif','Alger','Oran'])[1 + floor(random()*4)::int], '25000')::address,
       (ARRAY['student','staff','public'])[1 + floor(random()*3)::int]
FROM generate_series(1, 1000) g;

INSERT INTO loan (member_id, copy_id, borrowed_on, due_on, returned_on)
SELECT m, c, d, d + 14, d + (1 + floor(random()*30))::int
FROM (
    SELECT (1 + floor(random()*1000))::int AS m,
           (1 + floor(random()*5000))::int AS c,
           DATE '2024-01-01' + floor(random()*600)::int AS d
    FROM generate_series(1, 200000)
) s;

INSERT INTO loan (member_id, copy_id, borrowed_on, due_on, returned_on)
SELECT 1 + floor(random()*1000)::int,
       g,
       CURRENT_DATE - (floor(random()*30))::int,
       NULL,
       NULL
FROM generate_series(1, 300) g;

UPDATE loan SET due_on = borrowed_on + 14 WHERE due_on IS NULL;

UPDATE copy SET status = 'borrowed' WHERE copy_id <= 300;

ANALYZE;