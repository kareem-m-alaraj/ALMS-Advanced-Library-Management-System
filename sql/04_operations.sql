-- CS306 Database Management — Spring 2026
-- Title: Advanced Library Management System (ALMS)
-- Done by: Abdalkarim Alaraj (240302361), Yahya Abushar (240302363)
--
-- Advanced SQL: CRUD, joins, subqueries, aggregations, HAVING.
-- SELECT queries run against the seeded data; the CRUD demo block at the
-- end mutates state, so run it last (and only once).

USE alms_db;


-- ============================================================
-- SELECT — basic
-- ============================================================

-- All members
SELECT member_id, member_name, status
FROM   member
ORDER BY member_id;

-- Available copies at B001
SELECT copy_id, isbn, rental_price
FROM   book_copy
WHERE  branch_id = 'B001'
  AND  status    = 'Available';


-- ============================================================
-- Boolean and special operators
-- ============================================================

-- Active Faculty members
SELECT m.member_id, m.member_name, mt.type_name
FROM   member m
INNER JOIN member_type mt ON m.type_id = mt.type_id
WHERE  m.status    = 'Active'
  AND  mt.type_name = 'Faculty';

-- Books that are Classic OR Fantasy
SELECT b.isbn, b.book_title, c.category_name
FROM   book b
INNER JOIN book_category bc ON b.isbn         = bc.isbn
INNER JOIN category      c  ON bc.category_id = c.category_id
WHERE  c.category_name = 'Classic'
   OR  c.category_name = 'Fantasy';

-- Members who are NOT suspended
SELECT member_id, member_name, status
FROM   member
WHERE  NOT status = 'Suspended';

-- Loans handled by employees E104 or E105
SELECT issued_id, issued_member_id, issued_emp_id, issued_date
FROM   issued_status
WHERE  issued_emp_id IN ('E104', 'E105')
ORDER BY issued_date;

-- Members who never made a reservation
SELECT member_id, member_name
FROM   member
WHERE  member_id NOT IN (
    SELECT DISTINCT member_id FROM reservation
);

-- Loans made in March 2024
SELECT issued_id, issued_member_id, copy_id, issued_date
FROM   issued_status
WHERE  issued_date BETWEEN '2024-03-01' AND '2024-03-31'
ORDER BY issued_date;

-- Books with 'great' anywhere in the title
SELECT isbn, book_title
FROM   book
WHERE  book_title LIKE '%great%';

-- Members whose name starts with 'A'
SELECT member_id, member_name
FROM   member
WHERE  member_name LIKE 'A%';

-- Loans not yet returned (no matching return_status row)
SELECT iss.issued_id, iss.issued_member_id, iss.issued_date, iss.due_date
FROM   issued_status iss
LEFT JOIN return_status r ON iss.issued_id = r.issued_id
WHERE  r.return_id IS NULL
ORDER BY iss.due_date;

-- Active Faculty or Student members
SELECT m.member_id, m.member_name, mt.type_name
FROM   member m
INNER JOIN member_type mt ON m.type_id = mt.type_id
WHERE  m.status = 'Active'
  AND  (mt.type_name = 'Faculty' OR mt.type_name = 'Student');


-- ============================================================
-- JOINS
-- ============================================================

-- Two-table INNER JOIN — books with their publisher
SELECT b.isbn,
       b.book_title,
       p.publisher_name
FROM   book b
INNER JOIN publisher p ON b.publisher_id = p.publisher_id
ORDER BY b.book_title;

-- Three-table INNER JOIN — every loan with member and book title
SELECT iss.issued_id,
       m.member_name,
       b.book_title,
       iss.issued_date,
       iss.due_date
FROM   issued_status iss
INNER JOIN member    m  ON iss.issued_member_id = m.member_id
INNER JOIN book_copy bc ON iss.copy_id          = bc.copy_id
INNER JOIN book      b  ON bc.isbn              = b.isbn
ORDER BY iss.issued_date DESC;

-- Four-table INNER JOIN — full loan picture: borrower, book, branch, and issuer
SELECT iss.issued_id,
       m.member_name     AS borrower,
       b.book_title      AS book,
       br.branch_address AS branch,
       e.emp_name        AS issued_by
FROM   issued_status iss
INNER JOIN member    m  ON iss.issued_member_id = m.member_id
INNER JOIN book_copy bc ON iss.copy_id          = bc.copy_id
INNER JOIN book      b  ON bc.isbn              = b.isbn
INNER JOIN branch    br ON bc.branch_id         = br.branch_id
INNER JOIN employee  e  ON iss.issued_emp_id    = e.emp_id
ORDER BY iss.issued_date DESC;


-- ============================================================
-- OUTER JOINS
-- ============================================================

-- All books, even ones never loaned
SELECT b.isbn,
       b.book_title,
       iss.issued_id,
       iss.issued_date
FROM   book b
LEFT JOIN book_copy     bc  ON b.isbn     = bc.isbn
LEFT JOIN issued_status iss ON bc.copy_id = iss.copy_id
ORDER BY b.book_title;

-- Books that have NEVER been loaned (across any copy).
-- GROUP BY collapses books with multiple copies; all-NULL means never loaned.
SELECT b.isbn, b.book_title
FROM   book b
LEFT JOIN book_copy     bc  ON b.isbn     = bc.isbn
LEFT JOIN issued_status iss ON bc.copy_id = iss.copy_id
WHERE  iss.issued_id IS NULL
GROUP BY b.isbn, b.book_title
ORDER BY b.book_title;

-- All members + count of their loans (zero-count members still appear)
SELECT m.member_id,
       m.member_name,
       COUNT(iss.issued_id) AS total_loans
FROM   member m
LEFT JOIN issued_status iss ON m.member_id = iss.issued_member_id
GROUP BY m.member_id, m.member_name
ORDER BY total_loans DESC;

-- All employees + every loan they handled (employees with zero loans still appear)
SELECT e.emp_id,
       e.emp_name,
       iss.issued_id,
       iss.issued_date
FROM   issued_status iss
RIGHT JOIN employee e ON iss.issued_emp_id = e.emp_id
ORDER BY e.emp_id;


-- ============================================================
-- AGGREGATION
-- ============================================================

-- Total books in the catalog
SELECT COUNT(*) AS total_books FROM book;

-- Copies per branch
SELECT br.branch_id,
       br.branch_address,
       COUNT(bc.copy_id) AS total_copies
FROM   branch br
LEFT JOIN book_copy bc ON br.branch_id = bc.branch_id
GROUP BY br.branch_id, br.branch_address
ORDER BY total_copies DESC;

-- Books per category
SELECT c.category_name,
       COUNT(bc.isbn) AS books_in_category
FROM   category c
LEFT JOIN book_category bc ON c.category_id = bc.category_id
GROUP BY c.category_id, c.category_name
ORDER BY books_in_category DESC;

-- Total fines collected
SELECT SUM(fine_amount) AS total_fines_collected
FROM   return_status;

-- Fines summary per member type
SELECT mt.type_name,
       COUNT(r.return_id)           AS total_returns,
       SUM(r.fine_amount)           AS total_fines,
       ROUND(AVG(r.fine_amount), 2) AS avg_fine_per_return
FROM   member_type mt
INNER JOIN member        m   ON mt.type_id    = m.type_id
INNER JOIN issued_status iss ON m.member_id   = iss.issued_member_id
INNER JOIN return_status r   ON iss.issued_id = r.issued_id
GROUP BY mt.type_id, mt.type_name
ORDER BY total_fines DESC;

-- Oldest and newest loan in the system
SELECT MIN(issued_date) AS oldest_loan,
       MAX(issued_date) AS newest_loan,
       COUNT(*)         AS total_loans
FROM   issued_status;

-- Rental price stats per category
SELECT c.category_name,
       COUNT(bc.copy_id)              AS copies,
       ROUND(AVG(bc.rental_price), 2) AS avg_price,
       MIN(bc.rental_price)           AS min_price,
       MAX(bc.rental_price)           AS max_price
FROM   category c
INNER JOIN book_category bk ON c.category_id = bk.category_id
INNER JOIN book_copy     bc ON bk.isbn       = bc.isbn
GROUP BY c.category_id, c.category_name
ORDER BY avg_price DESC;


-- ============================================================
-- SUBQUERIES
-- ============================================================

-- Members who currently have at least one open loan
SELECT member_id, member_name, status
FROM   member
WHERE  member_id IN (
    SELECT DISTINCT iss.issued_member_id
    FROM   issued_status iss
    LEFT JOIN return_status r ON iss.issued_id = r.issued_id
    WHERE  r.return_id IS NULL
);

-- Books with no available copy at branch B001 right now
SELECT isbn, book_title
FROM   book
WHERE  isbn NOT IN (
    SELECT DISTINCT isbn
    FROM   book_copy
    WHERE  status = 'Available' AND branch_id = 'B001'
);

-- Copies priced above the overall average price
SELECT bc.copy_id,
       b.book_title,
       bc.rental_price,
       (SELECT ROUND(AVG(rental_price), 2) FROM book_copy) AS avg_price
FROM   book_copy bc
INNER JOIN book b ON bc.isbn = b.isbn
WHERE  bc.rental_price > (SELECT AVG(rental_price) FROM book_copy)
ORDER BY bc.rental_price DESC;

-- Per-member loan count and active reservation count (correlated subqueries)
SELECT m.member_id,
       m.member_name,
       (SELECT COUNT(*) FROM issued_status iss
         WHERE iss.issued_member_id = m.member_id) AS total_loans,
       (SELECT COUNT(*) FROM reservation r
         WHERE r.member_id = m.member_id
           AND r.status    = 'Waiting')            AS active_reservations
FROM   member m
ORDER BY total_loans DESC;


-- ============================================================
-- HAVING
-- ============================================================

-- Categories with more than 1 book
SELECT c.category_name,
       COUNT(bc.isbn) AS books_count
FROM   category c
INNER JOIN book_category bc ON c.category_id = bc.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(bc.isbn) > 1
ORDER BY books_count DESC;


-- Most-borrowed books ranking
SELECT b.book_title,
       a.author_name,
       COUNT(iss.issued_id) AS times_borrowed
FROM   book b
INNER JOIN book_author   ba  ON b.isbn       = ba.isbn
INNER JOIN author        a   ON ba.author_id = a.author_id
INNER JOIN book_copy     bc  ON b.isbn       = bc.isbn
INNER JOIN issued_status iss ON bc.copy_id   = iss.copy_id
GROUP BY b.isbn, b.book_title, a.author_name
ORDER BY times_borrowed DESC;


-- ============================================================
-- CRUD demo (run last — mutates the seed data)
-- ============================================================

-- INSERT — new member, with type_id resolved via subquery
INSERT INTO member
    (member_id, member_name, member_address, reg_date, type_id, status, email, phone)
VALUES
    ('C201', 'Sara Ahmed', '15 University Rd', '2024-09-01',
     (SELECT type_id FROM member_type WHERE type_name = 'Faculty'),
     'Active', 'sara.ahmed@example.com', '+387 61 555 010');

-- INSERT — new book and one copy at B001
INSERT INTO book (isbn, book_title, publisher_id, publication_year)
VALUES ('978-0-141-18255-0',
        'The Master and Margarita',
        (SELECT publisher_id FROM publisher WHERE publisher_name = 'Penguin Books'),
        1967);

INSERT INTO book_copy (isbn, branch_id, status, rental_price, acquired_date)
VALUES ('978-0-141-18255-0', 'B001', 'Available', 9.50, CURDATE());

-- UPDATE — suspend a member
UPDATE member
SET    status = 'Suspended'
WHERE  member_id = 'C101';

-- UPDATE — raise the Student daily fine rate
UPDATE member_type
SET    daily_fine_rate = 0.75
WHERE  type_name = 'Student';

-- UPDATE — mark a copy as Damaged
UPDATE book_copy
SET    status = 'Damaged'
WHERE  copy_id = 5;

-- DELETE — cancel a reservation
DELETE FROM reservation
WHERE  reservation_id = 3;

-- DELETE example that will FAIL — member has loans, RESTRICT blocks the delete.
-- DELETE FROM member WHERE member_id = 'C105';