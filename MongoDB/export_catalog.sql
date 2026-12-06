SELECT json_build_object(
  'title_id', t.title_id, 'isbn', t.isbn, 'name', t.name,
  'publisher', t.publisher, 'year', t.year, 'language', t.language,
  'keywords', t.keywords,
  'authors', (SELECT json_agg(json_build_object('author_id', a.author_id, 'name', a.full_name, 'nationality', a.nationality))
              FROM title_author ta JOIN author a USING (author_id) WHERE ta.title_id = t.title_id),
  'branches', (SELECT json_agg(json_build_object('branch_id', x.branch_id, 'branch', b.name, 'copies', x.n, 'available', x.av))
               FROM (SELECT branch_id, count(*) n, count(*) FILTER (WHERE status='available') av
                     FROM book_copy WHERE title_id = t.title_id GROUP BY branch_id) x
               JOIN branch b USING (branch_id))
)
FROM title t;
