-- CS306 Database Management — Spring 2026
-- Title: Advanced Library Management System (ALMS)
-- Done by: Abdalkarim Alaraj (240302361), Yahya Abushar (240302363)
--
-- Views, full-text search, and related-books suggestions.
-- These cover the remaining proposal promises:
--   - books searchable by title, author, ISBN, genre, keyword
--   - related-book suggestions from co-borrowing patterns
--   - clean read-side views for the reports

USE alms_db;


-- Drop guards so this file is re-runnable cleanly.
DROP VIEW      IF EXISTS v_active_loans;
DROP VIEW      IF EXISTS v_overdue_loans;
DROP VIEW      IF EXISTS v_member_standing;
DROP VIEW      IF EXISTS v_branch_inventory;
DROP VIEW      IF EXISTS v_book_popularity;
DROP VIEW      IF EXISTS v_audit_recent;
DROP VIEW      IF EXISTS v_related_books;
DROP PROCEDURE IF EXISTS sp_search_books;
DROP PROCEDURE IF EXISTS sp_suggest_for_member;


-- ============================================================
-- VIEWS
-- ============================================================

-- Active loans — every open loan with the human-readable context
-- (member name, book title, branch, days outstanding).
CREATE OR REPLACE VIEW v_active_loans AS
SELECT iss.issued_id,
       iss.issued_member_id                AS member_id,
       m.member_name,
       mt.type_name                        AS member_type,
       bc.copy_id,
       b.isbn,
       b.book_title,
       br.branch_id,
       iss.issued_date,
       iss.due_date,
       DATEDIFF(CURDATE(), iss.issued_date) AS days_out,
       iss.issued_emp_id
FROM   issued_status iss
LEFT JOIN return_status r  ON iss.issued_id      = r.issued_id
JOIN   member        m  ON iss.issued_member_id = m.member_id
JOIN   member_type   mt ON m.type_id            = mt.type_id
JOIN   book_copy     bc ON iss.copy_id          = bc.copy_id
JOIN   book          b  ON bc.isbn              = b.isbn
JOIN   branch        br ON bc.branch_id         = br.branch_id
WHERE  r.return_id IS NULL;


-- Overdue loans — subset of active loans past their due date.
-- estimated_fine shows what the fine WOULD be if returned today.
CREATE OR REPLACE VIEW v_overdue_loans AS
SELECT al.*,
       DATEDIFF(CURDATE(), al.due_date)                              AS days_overdue,
       DATEDIFF(CURDATE(), al.due_date) * mt.daily_fine_rate          AS estimated_fine
FROM   v_active_loans al
JOIN   member      m  ON al.member_id = m.member_id
JOIN   member_type mt ON m.type_id    = mt.type_id
WHERE  CURDATE() > al.due_date;


-- Member standing — one row per member with their loan history summary.
-- Useful for staff to check a member's record at a glance.
CREATE OR REPLACE VIEW v_member_standing AS
SELECT m.member_id,
       m.member_name,
       mt.type_name                  AS member_type,
       m.status,
       COUNT(iss.issued_id)          AS total_loans,
       SUM(CASE WHEN r.return_id IS NULL THEN 1 ELSE 0 END) AS active_loans,
       COALESCE(SUM(r.fine_amount), 0) AS total_fines_paid
FROM   member m
JOIN   member_type   mt  ON m.type_id          = mt.type_id
LEFT JOIN issued_status iss ON m.member_id     = iss.issued_member_id
LEFT JOIN return_status r   ON iss.issued_id   = r.issued_id
GROUP BY m.member_id, m.member_name, mt.type_name, m.status;


-- Branch inventory — copies per branch by status.
-- Drives the Branch Inventory report from section 5.3 of the project report.
CREATE OR REPLACE VIEW v_branch_inventory AS
SELECT br.branch_id,
       br.branch_address,
       COUNT(bc.copy_id)                                              AS total_copies,
       SUM(CASE WHEN bc.status = 'Available'   THEN 1 ELSE 0 END)     AS available_count,
       SUM(CASE WHEN bc.status = 'Issued'      THEN 1 ELSE 0 END)     AS issued_count,
       SUM(CASE WHEN bc.status = 'Damaged'     THEN 1 ELSE 0 END)     AS damaged_count,
       SUM(CASE WHEN bc.status = 'Lost'        THEN 1 ELSE 0 END)     AS lost_count,
       SUM(CASE WHEN bc.status = 'UnderRepair' THEN 1 ELSE 0 END)     AS repair_count
FROM   branch br
LEFT JOIN book_copy bc ON br.branch_id = bc.branch_id
GROUP BY br.branch_id, br.branch_address;


-- Book popularity — how many times each book has been borrowed.
-- Drives the Most Borrowed Books report from section 5.1 of the project report.
CREATE OR REPLACE VIEW v_book_popularity AS
SELECT b.isbn,
       b.book_title,
       COUNT(iss.issued_id)              AS times_borrowed,
       COUNT(DISTINCT iss.issued_member_id) AS unique_borrowers
FROM   book b
LEFT JOIN book_copy     bc  ON b.isbn     = bc.isbn
LEFT JOIN issued_status iss ON bc.copy_id = iss.copy_id
GROUP BY b.isbn, b.book_title;


-- Recent audit events — last 50 entries with friendly column ordering.
CREATE OR REPLACE VIEW v_audit_recent AS
SELECT log_id,
       changed_at,
       table_name,
       action_type,
       record_id,
       changed_by,
       old_value,
       new_value
FROM   audit_log
ORDER BY log_id DESC
LIMIT 50;


-- ============================================================
-- FULL-TEXT SEARCH
-- ============================================================
-- The proposal promises books searchable by title, author, ISBN,
-- genre, and keyword. Title gets a real FULLTEXT index (fast for
-- partial-word searches); author and category fall back to LIKE
-- since they're separate tables joined on demand.
--
-- Note: MySQL's default innodb_ft_min_token_size is 3, so words
-- shorter than 3 characters won't match the FULLTEXT index. The
-- LIKE fallback still picks them up.

-- Drop the FULLTEXT index if it already exists (safe re-run).
SET @idx_exists := (
    SELECT COUNT(*) FROM information_schema.statistics
    WHERE  table_schema = 'alms_db'
      AND  table_name   = 'book'
      AND  index_name   = 'ft_book_title'
);
SET @sql := IF(@idx_exists > 0,
               'ALTER TABLE book DROP INDEX ft_book_title',
               'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

ALTER TABLE book ADD FULLTEXT INDEX ft_book_title (book_title);


-- sp_search_books — single search across title, author, category, and ISBN.
-- Uses FULLTEXT for title (MATCH ... AGAINST) and LIKE for the rest.
-- Wraps the keyword with % so partial-word matches work.

DELIMITER //

CREATE PROCEDURE sp_search_books (
    IN p_keyword VARCHAR(100)
)
BEGIN
    SELECT DISTINCT
           b.isbn,
           b.book_title,
           GROUP_CONCAT(DISTINCT a.author_name SEPARATOR ', ') AS authors,
           GROUP_CONCAT(DISTINCT c.category_name SEPARATOR ', ') AS categories,
           p.publisher_name
    FROM   book b
    JOIN   publisher        p   ON b.publisher_id    = p.publisher_id
    LEFT JOIN book_author   ba  ON b.isbn             = ba.isbn
    LEFT JOIN author        a   ON ba.author_id       = a.author_id
    LEFT JOIN book_category bcg ON b.isbn             = bcg.isbn
    LEFT JOIN category      c   ON bcg.category_id    = c.category_id
    WHERE  MATCH(b.book_title) AGAINST (p_keyword IN NATURAL LANGUAGE MODE)
       OR  b.book_title    LIKE CONCAT('%', p_keyword, '%')
       OR  b.isbn          LIKE CONCAT('%', p_keyword, '%')
       OR  a.author_name   LIKE CONCAT('%', p_keyword, '%')
       OR  c.category_name LIKE CONCAT('%', p_keyword, '%')
    GROUP BY b.isbn, b.book_title, p.publisher_name
    ORDER BY b.book_title;
END//

DELIMITER ;


-- ============================================================
-- RELATED BOOKS (collaborative filtering)
-- ============================================================
-- "Members who borrowed X also borrowed Y." Pair-counting view:
-- for every book pair (X, Y), how many members borrowed both?

CREATE OR REPLACE VIEW v_related_books AS
SELECT b1.isbn          AS source_isbn,
       b1.book_title    AS source_title,
       b2.isbn          AS related_isbn,
       b2.book_title    AS related_title,
       COUNT(DISTINCT iss1.issued_member_id) AS shared_borrowers
FROM   issued_status iss1
JOIN   book_copy bc1 ON iss1.copy_id = bc1.copy_id
JOIN   book      b1  ON bc1.isbn     = b1.isbn
JOIN   issued_status iss2
       ON iss1.issued_member_id = iss2.issued_member_id
      AND iss1.issued_id <> iss2.issued_id
JOIN   book_copy bc2 ON iss2.copy_id = bc2.copy_id
JOIN   book      b2  ON bc2.isbn     = b2.isbn
WHERE  b1.isbn <> b2.isbn
GROUP BY b1.isbn, b1.book_title, b2.isbn, b2.book_title;


-- sp_suggest_for_member — personalized suggestions.
-- Finds books co-borrowed by other members who share at least one
-- book with the target member. Excludes books the member already
-- borrowed.

DELIMITER //

CREATE PROCEDURE sp_suggest_for_member (
    IN p_member_id VARCHAR(10)
)
BEGIN
    SELECT b.isbn,
           b.book_title,
           COUNT(DISTINCT iss2.issued_member_id) AS recommended_by_count
    FROM   issued_status iss1
    JOIN   book_copy bc1 ON iss1.copy_id = bc1.copy_id
    -- find other members who borrowed the same book(s) as p_member_id
    JOIN   issued_status iss2
           ON iss2.copy_id IN (SELECT copy_id FROM issued_status WHERE issued_member_id = p_member_id)
          AND iss2.issued_member_id <> p_member_id
    -- now look at what THOSE members ALSO borrowed
    JOIN   issued_status iss3 ON iss3.issued_member_id = iss2.issued_member_id
    JOIN   book_copy bc3 ON iss3.copy_id = bc3.copy_id
    JOIN   book      b   ON bc3.isbn     = b.isbn
    WHERE  iss1.issued_member_id = p_member_id
      AND  b.isbn NOT IN (
          SELECT bc.isbn
          FROM   issued_status x
          JOIN   book_copy bc ON x.copy_id = bc.copy_id
          WHERE  x.issued_member_id = p_member_id
      )
    GROUP BY b.isbn, b.book_title
    ORDER BY recommended_by_count DESC
    LIMIT 10;
END//

DELIMITER ;


-- ============================================================
-- DEMO / VERIFICATION
-- ============================================================

-- All open loans right now
SELECT * FROM v_active_loans ORDER BY days_out DESC;

-- Anything overdue?
SELECT * FROM v_overdue_loans ORDER BY days_overdue DESC;

-- Member standing summary
SELECT * FROM v_member_standing ORDER BY total_fines_paid DESC;

-- Branch inventory dashboard
SELECT * FROM v_branch_inventory;

-- Most-borrowed books
SELECT * FROM v_book_popularity ORDER BY times_borrowed DESC LIMIT 10;

-- Recent audit trail (empty until something is changed)
SELECT * FROM v_audit_recent;

-- Full-text search demo
CALL sp_search_books('dune');
CALL sp_search_books('fantasy');
CALL sp_search_books('Tolkien');

-- Personalized recommendations demo
CALL sp_suggest_for_member('C101');

-- Pair-counting view sample
SELECT * FROM v_related_books
WHERE  shared_borrowers >= 1
ORDER BY shared_borrowers DESC
LIMIT 10;