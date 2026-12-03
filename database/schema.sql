-- =====================================================================
-- Library Management System - database schema (MariaDB / MySQL, XAMPP)
-- BISY3008 Portfolio Task 2 | Student ID 232249
-- Run in phpMyAdmin (Import) or:  mysql -u root < schema.sql
-- =====================================================================
DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE library_db;

-- 1. Roles (RBAC lookup) ------------------------------------------------
CREATE TABLE roles (
  role_id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  role_name  VARCHAR(20)      NOT NULL,
  PRIMARY KEY (role_id),
  UNIQUE KEY uq_roles_name (role_name)
) ENGINE=InnoDB;

-- 2. Users (students, librarians, administrators) -----------------------
CREATE TABLE users (
  user_id         INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  role_id         TINYINT UNSIGNED NOT NULL,
  student_number  VARCHAR(20)      NULL,
  full_name       VARCHAR(100)     NOT NULL,
  email           VARCHAR(120)     NOT NULL,
  password_hash   VARCHAR(255)     NOT NULL,      -- PHP password_hash() output, never plain text
  status          ENUM('active','suspended','closed') NOT NULL DEFAULT 'active',
  created_at      DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_student_number (student_number),
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles (role_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. Categories ----------------------------------------------------------
CREATE TABLE categories (
  category_id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_name  VARCHAR(60)       NOT NULL,
  PRIMARY KEY (category_id),
  UNIQUE KEY uq_categories_name (category_name)
) ENGINE=InnoDB;

-- 4. Books (one row per title/edition) ----------------------------------
CREATE TABLE books (
  book_id           INT UNSIGNED      NOT NULL AUTO_INCREMENT,
  category_id       SMALLINT UNSIGNED NOT NULL,
  isbn              CHAR(13)          NOT NULL,
  title             VARCHAR(200)      NOT NULL,
  publisher         VARCHAR(100)      NULL,
  publication_year  SMALLINT UNSIGNED NULL,
  PRIMARY KEY (book_id),
  UNIQUE KEY uq_books_isbn (isbn),
  KEY idx_books_title (title),
  KEY idx_books_category (category_id),
  CONSTRAINT fk_books_category FOREIGN KEY (category_id) REFERENCES categories (category_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_books_year CHECK (publication_year IS NULL OR publication_year BETWEEN 1400 AND 2100)
) ENGINE=InnoDB;

-- 5. Authors -------------------------------------------------------------
CREATE TABLE authors (
  author_id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  author_name  VARCHAR(100) NOT NULL,
  PRIMARY KEY (author_id),
  KEY idx_authors_name (author_name)
) ENGINE=InnoDB;

-- 6. Book-author link (many-to-many) ------------------------------------
CREATE TABLE book_authors (
  book_id    INT UNSIGNED NOT NULL,
  author_id  INT UNSIGNED NOT NULL,
  PRIMARY KEY (book_id, author_id),
  CONSTRAINT fk_ba_book   FOREIGN KEY (book_id)   REFERENCES books (book_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ba_author FOREIGN KEY (author_id) REFERENCES authors (author_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 7. Physical copies of a book ------------------------------------------
-- Availability is NOT stored: a copy is available when condition_status is
-- 'in_service' and it has no loan with return_date IS NULL (keeps 3NF).
CREATE TABLE book_copies (
  copy_id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  book_id           INT UNSIGNED NOT NULL,
  barcode           VARCHAR(20)  NOT NULL,
  shelf_location    VARCHAR(30)  NULL,
  condition_status  ENUM('in_service','damaged','lost','withdrawn') NOT NULL DEFAULT 'in_service',
  PRIMARY KEY (copy_id),
  UNIQUE KEY uq_copies_barcode (barcode),
  KEY idx_copies_book (book_id),
  CONSTRAINT fk_copies_book FOREIGN KEY (book_id) REFERENCES books (book_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 8. Loans ---------------------------------------------------------------
-- Loan status (active / overdue / returned) is derived from return_date and
-- due_date, so it is not stored.
CREATE TABLE loans (
  loan_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  copy_id      INT UNSIGNED NOT NULL,
  user_id      INT UNSIGNED NOT NULL,          -- borrower
  issued_by    INT UNSIGNED NOT NULL,          -- librarian who issued the loan
  issue_date   DATE         NOT NULL,
  due_date     DATE         NOT NULL,
  return_date  DATE         NULL,              -- NULL = still on loan
  PRIMARY KEY (loan_id),
  KEY idx_loans_user (user_id),
  KEY idx_loans_copy_return (copy_id, return_date),
  KEY idx_loans_due (due_date),
  CONSTRAINT fk_loans_copy   FOREIGN KEY (copy_id)   REFERENCES book_copies (copy_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_loans_user   FOREIGN KEY (user_id)   REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_loans_issuer FOREIGN KEY (issued_by) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_loans_due    CHECK (due_date >= issue_date),
  CONSTRAINT chk_loans_return CHECK (return_date IS NULL OR return_date >= issue_date)
) ENGINE=InnoDB;

-- 9. Fines (at most one per loan) ---------------------------------------
CREATE TABLE fines (
  fine_id    INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  loan_id    INT UNSIGNED  NOT NULL,
  amount     DECIMAL(6,2)  NOT NULL,
  issued_at  DATE          NOT NULL,
  paid_at    DATE          NULL,               -- NULL = unpaid
  PRIMARY KEY (fine_id),
  UNIQUE KEY uq_fines_loan (loan_id),
  CONSTRAINT fk_fines_loan FOREIGN KEY (loan_id) REFERENCES loans (loan_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_fines_amount CHECK (amount >= 0)
) ENGINE=InnoDB;

-- 10. Reservations -------------------------------------------------------
CREATE TABLE reservations (
  reservation_id  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  book_id         INT UNSIGNED NOT NULL,
  user_id         INT UNSIGNED NOT NULL,
  reserved_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at      DATETIME     NULL,
  status          ENUM('waiting','ready','fulfilled','cancelled','expired') NOT NULL DEFAULT 'waiting',
  PRIMARY KEY (reservation_id),
  KEY idx_res_book_status (book_id, status),
  KEY idx_res_user (user_id),
  CONSTRAINT fk_res_book FOREIGN KEY (book_id) REFERENCES books (book_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_res_user FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 11. Audit log (security and accountability) ---------------------------
CREATE TABLE audit_log (
  log_id       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      INT UNSIGNED    NULL,
  action       VARCHAR(50)     NOT NULL,
  entity_name  VARCHAR(30)     NOT NULL,
  entity_id    INT UNSIGNED    NULL,
  created_at   DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id),
  KEY idx_audit_user (user_id),
  KEY idx_audit_created (created_at),
  CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;
