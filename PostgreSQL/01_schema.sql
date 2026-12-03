CREATE TYPE address_t AS (
    street      text,
    city        text,
    postal_code text
);
CREATE TABLE branch (
    branch_id     serial PRIMARY KEY,
    name          text      NOT NULL UNIQUE,
    address       address_t NOT NULL,             
    opening_hours text[]    NOT NULL DEFAULT '{}'  
);

CREATE TABLE author (
    author_id   serial PRIMARY KEY,
    full_name   text NOT NULL,
    nationality text,
    UNIQUE (full_name, nationality)
);

CREATE TABLE title (
    title_id  serial PRIMARY KEY,
    isbn      varchar(20) NOT NULL UNIQUE,
    name      text        NOT NULL,
    publisher text,
    year      int         CHECK (year BETWEEN 1400 AND 2100),
    language  char(2)     NOT NULL DEFAULT 'fr' CHECK (language IN ('fr','ar','en')),
    keywords  text[]      NOT NULL DEFAULT '{}'  
);
CREATE TABLE title_author (
    title_id  int NOT NULL REFERENCES title(title_id)   ON DELETE CASCADE,
    author_id int NOT NULL REFERENCES author(author_id) ON DELETE CASCADE,
    PRIMARY KEY (title_id, author_id)
);

CREATE TABLE member (
    member_id      serial PRIMARY KEY,
    full_name      text      NOT NULL,
    email          text      NOT NULL UNIQUE CHECK (email LIKE '%_@_%'),
    address        address_t,                          -- composite type
    phones         text[]    NOT NULL DEFAULT '{}',    -- array column
    joined_on      date      NOT NULL DEFAULT current_date,
    max_loans      int       NOT NULL DEFAULT 5 CHECK (max_loans BETWEEN 1 AND 20),
    status         text      NOT NULL DEFAULT 'active'
                             CHECK (status IN ('active','suspended','expired')),
    home_branch_id int       NOT NULL REFERENCES branch(branch_id)
);
CREATE TABLE book_copy (
    copy_id   serial PRIMARY KEY,
    title_id  int  NOT NULL REFERENCES title(title_id),
    branch_id int  NOT NULL REFERENCES branch(branch_id),
    barcode   text NOT NULL UNIQUE,
    status    text NOT NULL DEFAULT 'available'
              CHECK (status IN ('available','on_loan','lost','repair'))
);
CREATE TABLE loan (
    loan_id     serial PRIMARY KEY,
    member_id   int  NOT NULL REFERENCES member(member_id),
    copy_id     int  NOT NULL REFERENCES book_copy(copy_id),
    borrowed_on date NOT NULL DEFAULT current_date,
    due_on      date NOT NULL,
    returned_on date,
    CHECK (due_on >= borrowed_on),
    CHECK (returned_on IS NULL OR returned_on >= borrowed_on)
);
CREATE UNIQUE INDEX uq_loan_one_active_per_copy ON loan(copy_id) WHERE returned_on IS NULL;

CREATE TABLE reservation (
    reservation_id serial PRIMARY KEY,
    member_id      int  NOT NULL REFERENCES member(member_id),
    title_id       int  NOT NULL REFERENCES title(title_id),
    reserved_at    timestamptz NOT NULL DEFAULT now(),
    status         text NOT NULL DEFAULT 'waiting'
                   CHECK (status IN ('waiting','fulfilled','cancelled'))
);

CREATE TABLE fine (
    fine_id  serial PRIMARY KEY,
    loan_id  int          NOT NULL UNIQUE REFERENCES loan(loan_id),
    amount   numeric(8,2) NOT NULL CHECK (amount >= 0),
    paid     boolean      NOT NULL DEFAULT false,
    issued_on date        NOT NULL DEFAULT current_date
);
CREATE TABLE audit_log (
    audit_id bigserial,
    at       timestamptz NOT NULL DEFAULT now(),
    actor    text        NOT NULL DEFAULT current_user,
    action   text        NOT NULL,
    details  jsonb
);
CREATE TABLE audit_loan (
    loan_id   int,
    member_id int
) INHERITS (audit_log);
CREATE INDEX idx_copy_title     ON book_copy(title_id);
CREATE INDEX idx_copy_branch    ON book_copy(branch_id);
CREATE INDEX idx_member_branch  ON member(home_branch_id);
CREATE INDEX idx_reservation_t  ON reservation(title_id);