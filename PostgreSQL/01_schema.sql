
CREATE TYPE address AS (
    street      TEXT,
    city        TEXT,
    postal_code TEXT
);


CREATE TABLE branch (
    branch_id SERIAL PRIMARY KEY,
    name      TEXT NOT NULL UNIQUE,
    city      TEXT NOT NULL
);

CREATE TABLE category (
    category_id SERIAL PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE
);

CREATE TABLE title (
    title_id       SERIAL PRIMARY KEY,
    isbn           VARCHAR(20) UNIQUE,
    name           TEXT NOT NULL,
    authors        TEXT[] NOT NULL,                 
    tags           TEXT[] NOT NULL DEFAULT '{}',    
    category_id    INT NOT NULL REFERENCES category(category_id),
    published_year INT CHECK (published_year BETWEEN 1400 AND 2100),
    CHECK (cardinality(authors) > 0)
);

CREATE TABLE copy (
    copy_id   SERIAL PRIMARY KEY,
    barcode   TEXT NOT NULL UNIQUE,
    title_id  INT NOT NULL REFERENCES title(title_id),
    branch_id INT NOT NULL REFERENCES branch(branch_id),
    status    TEXT NOT NULL DEFAULT 'available'
              CHECK (status IN ('available', 'borrowed', 'lost'))
);

CREATE TABLE member (
    member_id   SERIAL PRIMARY KEY,
    full_name   TEXT NOT NULL,
    email       TEXT NOT NULL UNIQUE,
    address     address,                            
    member_type TEXT NOT NULL DEFAULT 'public'
                CHECK (member_type IN ('student', 'staff', 'public')),
    joined_on   DATE NOT NULL DEFAULT CURRENT_DATE
);
CREATE TABLE loan (
    loan_id     BIGSERIAL PRIMARY KEY,
    member_id   INT  NOT NULL REFERENCES member(member_id),
    copy_id     INT  NOT NULL REFERENCES copy(copy_id),
    borrowed_on DATE NOT NULL DEFAULT CURRENT_DATE,
    due_on      DATE,
    returned_on DATE,
    CHECK (due_on IS NULL OR due_on >= borrowed_on),
    CHECK (returned_on IS NULL OR returned_on >= borrowed_on)
);

CREATE UNIQUE INDEX one_active_loan_per_copy
    ON loan (copy_id) WHERE returned_on IS NULL;

CREATE TABLE audit_log (
    audit_id    BIGSERIAL PRIMARY KEY,
    happened_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    db_user     TEXT NOT NULL DEFAULT current_user,
    action      TEXT NOT NULL,
    details     JSONB
);

CREATE TABLE loan_audit (
    loan_id BIGINT
) INHERITS (audit_log);

CREATE TABLE copy_audit (
    copy_id INT
) INHERITS (audit_log);