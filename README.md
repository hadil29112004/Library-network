# Library network - Polyglot Persistence Capstone

PostgreSQL (object-relational core, tuning) + MongoDB (catalogue documents).

## Layout
```
docker-compose.yml
PostgreSQL/  01_schema.sql, 03_Logic.sql, 04_view.sql, 05_Scurity.sql, 02_seed.sql, 06_concurrency.sql
MongoDB/     export_catalog.sql, 01_enrich_index.js, queries.js
performance/ 07_perfmance.sql
docs/        diagram.png, report.docx, slides.pptx
```

## Run (PowerShell, from the project root)
Order matters: the seed runs AFTER logic, views and security.

```
docker compose down -v
docker compose up -d

Get-Content PostgreSQL/01_schema.sql -Raw | docker compose exec -T postgres psql -U postgres -v ON_ERROR_STOP=1
Get-Content PostgreSQL/03_Logic.sql -Raw | docker compose exec -T postgres psql -U postgres -v ON_ERROR_STOP=1
Get-Content PostgreSQL/04_view.sql -Raw | docker compose exec -T postgres psql -U postgres -v ON_ERROR_STOP=1
Get-Content PostgreSQL/05_Scurity.sql -Raw | docker compose exec -T postgres psql -U postgres -v ON_ERROR_STOP=1
Get-Content PostgreSQL/02_seed.sql -Raw | docker compose exec -T postgres psql -U postgres -v ON_ERROR_STOP=1
```

### MongoDB
```
docker compose cp MongoDB/export_catalog.sql postgres:/tmp/export_catalog.sql
docker compose exec -T postgres psql -U postgres -At -f /tmp/export_catalog.sql -o /tmp/catalog.ndjson
docker compose cp postgres:/tmp/catalog.ndjson MongoDB/catalog.ndjson
docker compose cp MongoDB/catalog.ndjson mongo:/tmp/catalog.ndjson
docker compose exec -T mongo mongoimport --db library --collection catalog --drop --file /tmp/catalog.ndjson
Get-Content MongoDB/01_enrich_index.js -Raw | docker compose exec -T mongo mongosh library
Get-Content MongoDB/queries.js -Raw | docker compose exec -T mongo mongosh library
```

### Performance and demos
```
Get-Content performance/07_perfmance.sql -Raw | docker compose exec -T postgres psql -U postgres | Tee-Object results_performance.txt
Get-Content PostgreSQL/06_concurrency.sql -Raw | docker compose exec -T postgres psql -U postgres
```
### Citus (optionnel)
```
docker compose --profile citus up -d citus
Get-Content PostgreSQL/08_citus.sql -Raw | docker compose exec -T citus psql -U postgres
```
