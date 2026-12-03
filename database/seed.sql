-- =====================================================================
-- Library Management System - sample data for testing
-- Run AFTER schema.sql
-- NOTE: password_hash values below are placeholders. Real hashes must be
-- created in PHP with password_hash($password, PASSWORD_DEFAULT).
-- =====================================================================
USE library_db;

INSERT INTO roles (role_name) VALUES ('student'), ('librarian'), ('admin');

INSERT INTO users (role_id, student_number, full_name, email, password_hash) VALUES
 (3, NULL,     'System Admin',   'admin@library.test',     '$2y$10$PLACEHOLDER_HASH_REPLACE_ME'),
 (2, NULL,     'Lena Librarian', 'librarian@library.test', '$2y$10$PLACEHOLDER_HASH_REPLACE_ME'),
 (1, 'S100001','Sam Student',    'sam@student.test',       '$2y$10$PLACEHOLDER_HASH_REPLACE_ME'),
 (1, 'S100002','Priya Student',  'priya@student.test',     '$2y$10$PLACEHOLDER_HASH_REPLACE_ME');

INSERT INTO categories (category_name) VALUES
 ('Information Systems'), ('Programming'), ('Databases'), ('Fiction');

INSERT INTO authors (author_name) VALUES
 ('Ramez Elmasri'), ('Shamkant Navathe'), ('Martin Fowler'), ('Luke Welling'), ('Laura Thomson');

INSERT INTO books (category_id, isbn, title, publisher, publication_year) VALUES
 (3, '9780133970777', 'Fundamentals of Database Systems', 'Pearson', 2015),
 (1, '9780321127426', 'Patterns of Enterprise Application Architecture', 'Addison-Wesley', 2002),
 (2, '9780672329166', 'PHP and MySQL Web Development', 'Addison-Wesley', 2016);

INSERT INTO book_authors (book_id, author_id) VALUES
 (1,1),(1,2),(2,3),(3,4),(3,5);

INSERT INTO book_copies (book_id, barcode, shelf_location) VALUES
 (1,'LIB-0001','DB-A1'),(1,'LIB-0002','DB-A1'),
 (2,'LIB-0003','IS-B2'),
 (3,'LIB-0004','PR-C3'),(3,'LIB-0005','PR-C3');

-- One open loan (Sam has copy 1) and one returned late loan with a fine
INSERT INTO loans (copy_id, user_id, issued_by, issue_date, due_date, return_date) VALUES
 (1, 3, 2, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY), NULL),
 (4, 4, 2, DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_SUB(CURDATE(), INTERVAL 16 DAY),
           DATE_SUB(CURDATE(), INTERVAL 10 DAY));

INSERT INTO fines (loan_id, amount, issued_at) VALUES
 (2, 1.20, DATE_SUB(CURDATE(), INTERVAL 10 DAY));   -- 6 days late x $0.20

INSERT INTO reservations (book_id, user_id) VALUES (1, 4);

-- ---------------------------------------------------------------------
-- Example queries used to test the design
-- ---------------------------------------------------------------------
-- Available copies of each book:
-- SELECT b.title, COUNT(c.copy_id) AS available_copies
-- FROM books b
-- JOIN book_copies c ON c.book_id = b.book_id AND c.condition_status = 'in_service'
-- LEFT JOIN loans l ON l.copy_id = c.copy_id AND l.return_date IS NULL
-- WHERE l.loan_id IS NULL
-- GROUP BY b.book_id, b.title;
--
-- Overdue loans:
-- SELECT u.full_name, b.title, l.due_date
-- FROM loans l
-- JOIN users u ON u.user_id = l.user_id
-- JOIN book_copies c ON c.copy_id = l.copy_id
-- JOIN books b ON b.book_id = c.book_id
-- WHERE l.return_date IS NULL AND l.due_date < CURDATE();
