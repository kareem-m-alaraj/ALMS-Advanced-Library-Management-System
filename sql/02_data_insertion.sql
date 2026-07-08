-- ALMS - Sample Data Load
-- Seeds the database with enough data to demonstrate every query and report.
-- Run order: 1) DB creation  2) data insertion  3) triggers/procedures  4) ops/views.
-- Reason: the eligibility/audit triggers should only apply to future inserts,
-- not retroactively reject seed rows that intentionally include Suspended/Expired
-- members for demo purposes.
USE alms_db;


-- EMPLOYEE_POSITION
INSERT INTO employee_position (position_name, min_salary, max_salary) VALUES
('Manager',   50000, 90000),
('Librarian', 40000, 70000),
('Clerk',     30000, 55000),
('Assistant', 25000, 45000);


-- MEMBER_TYPE
-- Each type sets its own fine rate, borrow limit, and loan period.
INSERT INTO member_type (type_name, daily_fine_rate, max_borrow_limit, loan_period_days) VALUES
('Student', 0.50,  5, 14),
('Faculty', 0.25, 10, 30),
('Guest',   1.00,  3,  7);


-- PUBLISHER
INSERT INTO publisher (publisher_name) VALUES
('Little, Brown and Company'),
('Penguin Books'),
('Penguin Classics'),
('Scribner'),
('HarperOne'),
('Harper Perennial'),
('Vintage Books'),
('Doubleday'),
('Knopf'),
('Bantam'),
('HarperCollins'),
('Houghton Mifflin Harcourt'),
('Scholastic'),
('Ballantine Books'),
('W. W. Norton & Company'),
('Oxford University Press');


-- CATEGORY
INSERT INTO category (category_name) VALUES
('Classic'),
('Literary Fiction'),
('Fantasy'),
('Science Fiction'),
('Dystopian'),
('Mystery'),
('Horror'),
('Children'),
('History'),
('Fiction'),
('Adventure'),
('Coming-of-age'),
('Political Fiction');


-- AUTHOR
INSERT INTO author (author_name) VALUES
('J.D. Salinger'),
('George Orwell'),
('Gabriel Garcia Marquez'),
('F. Scott Fitzgerald'),
('Charlotte Bronte'),
('Paulo Coelho'),
('Harper Lee'),
('J.R.R. Tolkien'),
('Stephen King'),
('Khaled Hosseini'),
('Aldous Huxley'),
('Ray Bradbury'),
('Frank Herbert'),
('George R.R. Martin'),
('J.K. Rowling'),
('Jane Austen'),
('Charles Dickens'),
('Herman Melville'),
('Yuval Noah Harari'),
('Jared Diamond'),
('Russell Baker');


-- BRANCH
-- manager_id is NULL for now; employees don't exist yet.
INSERT INTO branch (branch_id, manager_id, branch_address, contact_no, operating_hours) VALUES
('B001', NULL, '123 Main St',  '+919099988676', 'Mon-Sat 9:00-18:00'),
('B002', NULL, '456 Elm St',   '+919099988677', 'Mon-Sat 9:00-18:00'),
('B003', NULL, '789 Oak St',   '+919099988678', 'Mon-Sat 9:00-18:00'),
('B004', NULL, '567 Pine St',  '+919099988679', 'Mon-Sat 9:00-18:00'),
('B005', NULL, '890 Maple St', '+919099988680', 'Mon-Sat 9:00-18:00');


-- EMPLOYEE
INSERT INTO employee (emp_id, emp_name, position_id, salary, branch_id, hire_date, email) VALUES
('E101', 'John Doe',         3, 60000, 'B001', '2023-01-15', 'john.doe@library.local'),
('E102', 'Jane Smith',       3, 45000, 'B002', '2023-01-15', 'jane.smith@library.local'),
('E103', 'Mike Johnson',     2, 55000, 'B001', '2023-02-01', 'mike.johnson@library.local'),
('E104', 'Emily Davis',      4, 40000, 'B001', '2023-02-15', 'emily.davis@library.local'),
('E105', 'Sarah Brown',      4, 42000, 'B001', '2023-03-01', 'sarah.brown@library.local'),
('E106', 'Michelle Ramirez', 4, 43000, 'B002', '2023-04-10', 'michelle.ramirez@library.local'),
('E107', 'Michael Thompson', 3, 62000, 'B005', '2023-05-05', 'michael.thompson@library.local'),
('E108', 'Jessica Taylor',   3, 46000, 'B004', '2023-06-20', 'jessica.taylor@library.local'),
('E109', 'Daniel Anderson',  1, 80000, 'B001', '2022-06-01', 'daniel.anderson@library.local'),
('E110', 'Laura Martinez',   1, 78000, 'B004', '2022-08-15', 'laura.martinez@library.local');


-- Wire up branch managers (employees now exist, FK can be satisfied).
-- E109 manages B001/B002/B003; E110 manages B004/B005.
UPDATE branch SET manager_id = 'E109' WHERE branch_id IN ('B001', 'B002', 'B003');
UPDATE branch SET manager_id = 'E110' WHERE branch_id IN ('B004', 'B005');


-- MEMBER
-- Mix of types so per-type fine and loan-period logic is visible in queries.
INSERT INTO member (member_id, member_name, member_address, reg_date, type_id, status, email, phone) VALUES
('C101', 'Alice Johnson',  '123 Main St',   '2021-05-15', 3, 'Active',    'alice.johnson@example.com',  NULL),
('C102', 'Bob Smith',      '456 Elm St',    '2021-06-20', 1, 'Active',    'bob.smith@example.com',      NULL),
('C103', 'Carol Davis',    '789 Oak St',    '2021-07-10', 1, 'Suspended', 'carol.davis@example.com',    NULL),
('C104', 'Dave Wilson',    '567 Pine St',   '2021-08-05', 3, 'Expired',   'dave.wilson@example.com',    NULL),
('C105', 'Eve Brown',      '890 Maple St',  '2021-09-25', 1, 'Active',    'eve.brown@example.com',      NULL),
('C106', 'Frank Thomas',   '234 Cedar St',  '2021-10-15', 2, 'Active',    'frank.thomas@example.com',   NULL),
('C107', 'Grace Taylor',   '345 Walnut St', '2021-11-20', 2, 'Active',    'grace.taylor@example.com',   NULL),
('C108', 'Henry Anderson', '456 Birch St',  '2021-12-10', 1, 'Active',    'henry.anderson@example.com', NULL),
('C109', 'Ivy Martinez',   '567 Oak St',    '2022-01-05', 1, 'Active',    'ivy.martinez@example.com',   NULL),
('C110', 'Jack Wilson',    '678 Pine St',   '2022-02-25', 3, 'Active',    'jack.wilson@example.com',    NULL);


-- BOOK
INSERT INTO book (isbn, book_title, publisher_id, publication_year) VALUES
('978-0-553-29698-2', 'The Catcher in the Rye',                       1, 1951),
('978-0-330-25864-8', 'Animal Farm',                                  2, 1945),
('978-0-14-118776-1', 'One Hundred Years of Solitude',                2, 1967),
('978-0-525-47535-5', 'The Great Gatsby',                             4, 1925),
('978-0-141-44171-6', 'Jane Eyre',                                    3, 1925),
('978-0-307-37840-1', 'The Alchemist',                                5, 1988),
('978-0-452-28240-7', 'Brave New World',                              6, 1932),
('978-0-451-52993-5', 'Fahrenheit 451',                              14, 1953),
('978-0-345-39180-3', 'Dune',                                        14, 1965),
('978-0-09-957807-9', 'A Game of Thrones',                           10, 1996),
('978-0-679-76489-8', 'Harry Potter and the Sorcerers Stone',        13, 1997),
('978-0-14-143951-8', 'Pride and Prejudice',                          3, 1813),
('978-0-14-027526-3', 'A Tale of Two Cities',                         2, 1859),
('978-0-451-52994-2', 'Moby Dick',                                    2, 1851),
('978-0-307-58837-1', 'Sapiens: A Brief History of Humankind',        6, 2011),
('978-0-393-91257-8', 'Guns, Germs, and Steel',                      15, 1997),
('978-0-7432-7356-4', 'The Hobbit',                                  12, 1937),
('978-0-385-33312-0', 'The Shining',                                  8, 1977);


-- BOOK_COPY
-- One copy of each book at B001 and a second copy at B002.
-- Most start Available; a handful are 'Issued' to match open loans below.
INSERT INTO book_copy (isbn, branch_id, status, rental_price, acquired_date) VALUES
-- The Catcher in the Rye
('978-0-553-29698-2', 'B001', 'Available', 7.00, '2023-01-01'),
('978-0-553-29698-2', 'B002', 'Available', 7.00, '2023-06-01'),
-- Animal Farm
('978-0-330-25864-8', 'B001', 'Available', 5.50, '2023-01-01'),
('978-0-330-25864-8', 'B002', 'Available', 5.50, '2023-06-01'),
-- One Hundred Years of Solitude
('978-0-14-118776-1', 'B001', 'Available', 6.50, '2023-01-01'),
('978-0-14-118776-1', 'B002', 'Available', 6.50, '2023-06-01'),
-- The Great Gatsby
('978-0-525-47535-5', 'B001', 'Available', 8.00, '2023-01-01'),
('978-0-525-47535-5', 'B002', 'Available', 8.00, '2023-06-01'),
-- Jane Eyre
('978-0-141-44171-6', 'B001', 'Available', 4.00, '2023-01-01'),
('978-0-141-44171-6', 'B002', 'Available', 4.00, '2023-06-01'),
-- The Alchemist
('978-0-307-37840-1', 'B001', 'Available', 2.50, '2023-01-01'),
('978-0-307-37840-1', 'B002', 'Available', 2.50, '2023-06-01'),
-- Brave New World
('978-0-452-28240-7', 'B001', 'Available', 6.50, '2023-02-15'),
('978-0-452-28240-7', 'B002', 'Available', 6.50, '2023-07-15'),
-- Fahrenheit 451
('978-0-451-52993-5', 'B001', 'Issued',    5.50, '2023-02-15'),   -- copy_id 15: open loan IS117
('978-0-451-52993-5', 'B002', 'Available', 5.50, '2023-07-15'),
-- Dune
('978-0-345-39180-3', 'B001', 'Issued',    8.50, '2023-02-15'),   -- copy_id 17: open loan IS118
('978-0-345-39180-3', 'B002', 'Available', 8.50, '2023-07-15'),
-- A Game of Thrones
('978-0-09-957807-9', 'B001', 'Available', 7.50, '2023-03-01'),
('978-0-09-957807-9', 'B002', 'Damaged',   7.50, '2023-08-01'),
-- Harry Potter
('978-0-679-76489-8', 'B001', 'Issued',    7.00, '2023-03-01'),   -- copy_id 21: open loan IS119
('978-0-679-76489-8', 'B002', 'Available', 7.00, '2023-08-01'),
-- Pride and Prejudice
('978-0-14-143951-8', 'B001', 'Available', 5.00, '2023-03-15'),
('978-0-14-143951-8', 'B002', 'Available', 5.00, '2023-08-15'),
-- A Tale of Two Cities
('978-0-14-027526-3', 'B001', 'Available', 4.50, '2023-04-01'),
('978-0-14-027526-3', 'B002', 'Available', 4.50, '2023-09-01'),
-- Moby Dick
('978-0-451-52994-2', 'B001', 'Available', 6.50, '2023-04-15'),
('978-0-451-52994-2', 'B002', 'Available', 6.50, '2023-09-15'),
-- Sapiens
('978-0-307-58837-1', 'B001', 'Issued',    8.00, '2023-05-01'),   -- copy_id 29: open loan IS120
('978-0-307-58837-1', 'B002', 'Lost',      8.00, '2023-10-01'),
-- Guns, Germs, and Steel
('978-0-393-91257-8', 'B001', 'Available', 7.00, '2023-05-15'),
('978-0-393-91257-8', 'B002', 'Available', 7.00, '2023-10-15'),
-- The Hobbit
('978-0-7432-7356-4', 'B001', 'Issued',    7.00, '2023-06-01'),   -- copy_id 33: open loan IS121
('978-0-7432-7356-4', 'B002', 'Available', 7.00, '2023-11-01'),
-- The Shining
('978-0-385-33312-0', 'B001', 'Available', 6.00, '2023-06-15'),
('978-0-385-33312-0', 'B002', 'UnderRepair', 6.00, '2023-11-15');


-- BOOK_AUTHOR
-- Most books have one author. Animal Farm and The Hobbit illustrate M:N
-- (an introduction author and the main author both credited).
INSERT INTO book_author (isbn, author_id, author_order) VALUES
('978-0-553-29698-2',  1, 1),   -- Catcher in the Rye    : J.D. Salinger
('978-0-330-25864-8',  2, 1),   -- Animal Farm           : George Orwell
('978-0-330-25864-8', 21, 2),   -- Animal Farm           : Russell Baker (intro)
('978-0-14-118776-1',  3, 1),   -- 100 Years of Solitude : Gabriel Garcia Marquez
('978-0-525-47535-5',  4, 1),   -- Great Gatsby          : F. Scott Fitzgerald
('978-0-141-44171-6',  5, 1),   -- Jane Eyre             : Charlotte Bronte
('978-0-307-37840-1',  6, 1),   -- The Alchemist         : Paulo Coelho
('978-0-452-28240-7', 11, 1),   -- Brave New World       : Aldous Huxley
('978-0-451-52993-5', 12, 1),   -- Fahrenheit 451        : Ray Bradbury
('978-0-345-39180-3', 13, 1),   -- Dune                  : Frank Herbert
('978-0-09-957807-9', 14, 1),   -- A Game of Thrones     : George R.R. Martin
('978-0-679-76489-8', 15, 1),   -- Harry Potter          : J.K. Rowling
('978-0-14-143951-8', 16, 1),   -- Pride and Prejudice   : Jane Austen
('978-0-14-027526-3', 17, 1),   -- A Tale of Two Cities  : Charles Dickens
('978-0-451-52994-2', 18, 1),   -- Moby Dick             : Herman Melville
('978-0-307-58837-1', 19, 1),   -- Sapiens               : Yuval Noah Harari
('978-0-393-91257-8', 20, 1),   -- Guns, Germs, and Steel: Jared Diamond
('978-0-7432-7356-4',  8, 1),   -- The Hobbit            : J.R.R. Tolkien
('978-0-385-33312-0',  9, 1);   -- The Shining           : Stephen King


-- BOOK_CATEGORY
-- Some books belong to multiple categories — demonstrates M:N.
INSERT INTO book_category (isbn, category_id) VALUES
('978-0-553-29698-2',  1),   -- Catcher in the Rye    : Classic
('978-0-553-29698-2', 12),   -- Catcher in the Rye    : Coming-of-age
('978-0-330-25864-8',  1),   -- Animal Farm           : Classic
('978-0-330-25864-8', 13),   -- Animal Farm           : Political Fiction
('978-0-14-118776-1',  2),   -- 100 Years of Solitude : Literary Fiction
('978-0-525-47535-5',  1),   -- Great Gatsby          : Classic
('978-0-141-44171-6',  1),   -- Jane Eyre             : Classic
('978-0-307-37840-1', 10),   -- The Alchemist         : Fiction
('978-0-452-28240-7',  5),   -- Brave New World       : Dystopian
('978-0-452-28240-7',  4),   -- Brave New World       : Science Fiction
('978-0-451-52993-5',  5),   -- Fahrenheit 451        : Dystopian
('978-0-345-39180-3',  4),   -- Dune                  : Science Fiction
('978-0-09-957807-9',  3),   -- A Game of Thrones     : Fantasy
('978-0-679-76489-8',  3),   -- Harry Potter          : Fantasy
('978-0-679-76489-8',  8),   -- Harry Potter          : Children
('978-0-14-143951-8',  1),   -- Pride and Prejudice   : Classic
('978-0-14-027526-3',  1),   -- A Tale of Two Cities  : Classic
('978-0-451-52994-2',  1),   -- Moby Dick             : Classic
('978-0-307-58837-1',  9),   -- Sapiens               : History
('978-0-393-91257-8',  9),   -- Guns, Germs, and Steel: History
('978-0-7432-7356-4',  3),   -- The Hobbit            : Fantasy
('978-0-7432-7356-4', 11),   -- The Hobbit            : Adventure
('978-0-385-33312-0',  7);   -- The Shining           : Horror


-- ISSUED_STATUS
-- due_date depends on member type:
--   Student = 14 days, Faculty = 30 days, Guest = 7 days.
-- IS117 to IS121 are open loans (no return yet).
INSERT INTO issued_status
    (issued_id, issued_member_id, copy_id, issued_date, due_date, issued_emp_id) VALUES
('IS106', 'C101',  3, '2024-03-10', '2024-03-17', 'E104'),   -- C101 Guest:   +7
('IS107', 'C102',  5, '2024-03-11', '2024-03-25', 'E104'),   -- C102 Student: +14
('IS108', 'C103',  7, '2024-03-12', '2024-03-26', 'E104'),   -- C103 Student: +14
('IS109', 'C104',  9, '2024-03-13', '2024-03-20', 'E105'),   -- C104 Guest:   +7
('IS110', 'C105', 11, '2024-03-14', '2024-03-28', 'E105'),   -- C105 Student: +14
('IS111', 'C106',  1, '2024-03-15', '2024-04-14', 'E103'),   -- C106 Faculty: +30
('IS112', 'C107', 13, '2024-03-16', '2024-04-15', 'E106'),   -- C107 Faculty: +30
('IS113', 'C108', 23, '2024-03-18', '2024-04-01', 'E106'),   -- C108 Student: +14
('IS114', 'C109', 25, '2024-03-20', '2024-04-03', 'E107'),   -- C109 Student: +14
('IS115', 'C110', 27, '2024-03-22', '2024-03-29', 'E108'),   -- C110 Guest:   +7
('IS116', 'C102', 31, '2024-04-01', '2024-04-15', 'E101'),   -- C102 Student: +14
-- Open loans below (no return):
('IS117', 'C108', 15, '2024-04-05', '2024-04-19', 'E105'),   -- C108 Student, Fahrenheit 451
('IS118', 'C109', 17, '2024-04-08', '2024-04-22', 'E105'),   -- C109 Student, Dune
('IS119', 'C107', 21, '2024-04-10', '2024-05-10', 'E103'),   -- C107 Faculty, Harry Potter
('IS120', 'C106', 29, '2024-04-12', '2024-05-12', 'E103'),   -- C106 Faculty, Sapiens
('IS121', 'C108', 33, '2024-04-15', '2024-04-29', 'E106');   -- C108 Student, The Hobbit


-- RETURN_STATUS
-- 11 returns; loans IS117..IS121 deliberately have no return (still active).
-- fine_amount is 0 here and backfilled below from member_type rates.
INSERT INTO return_status
    (return_id, issued_id, return_date, return_condition, fine_amount) VALUES
('RS104', 'IS106', '2024-05-01', 'Good',    0.00),
('RS105', 'IS107', '2024-05-03', 'Good',    0.00),
('RS106', 'IS108', '2024-05-05', 'Good',    0.00),
('RS107', 'IS109', '2024-05-07', 'Damaged', 0.00),
('RS108', 'IS110', '2024-05-09', 'Good',    0.00),
('RS109', 'IS111', '2024-04-10', 'Good',    0.00),
('RS110', 'IS112', '2024-04-12', 'Good',    0.00),
('RS111', 'IS113', '2024-04-05', 'Good',    0.00),
('RS112', 'IS114', '2024-04-08', 'Good',    0.00),
('RS113', 'IS115', '2024-04-02', 'Good',    0.00),
('RS114', 'IS116', '2024-04-20', 'Good',    0.00);


-- Backfill fine_amount.
-- Formula: max(0, return_date - due_date) * daily_fine_rate.
-- GREATEST(0, ...) prevents negative fines on early returns.
UPDATE return_status r
JOIN issued_status iss ON iss.issued_id = r.issued_id
JOIN member        m   ON m.member_id   = iss.issued_member_id
JOIN member_type   mt  ON mt.type_id    = m.type_id
SET r.fine_amount = GREATEST(0, DATEDIFF(r.return_date, iss.due_date)) * mt.daily_fine_rate;


-- RESERVATION
-- Waitlist for books that someone else currently has out. FIFO by timestamp.
INSERT INTO reservation (member_id, isbn, request_timestamp, status) VALUES
('C103', '978-0-553-29698-2', '2024-04-01 10:30:00', 'Waiting'),
('C104', '978-0-553-29698-2', '2024-04-02 14:15:00', 'Waiting'),
('C105', '978-0-330-25864-8', '2024-04-03 09:00:00', 'Waiting'),
('C107', '978-0-451-52993-5', '2024-04-06 11:20:00', 'Waiting'),
('C110', '978-0-345-39180-3', '2024-04-09 16:45:00', 'Waiting'),
('C102', '978-0-7432-7356-4', '2024-04-16 13:00:00', 'Waiting'),
('C109', '978-0-307-58837-1', '2024-04-13 09:30:00', 'Waiting'),
('C101', '978-0-679-76489-8', '2024-04-11 10:00:00', 'Cancelled'),
('C108', '978-0-525-47535-5', '2024-03-25 15:30:00', 'Fulfilled');


-- VERIFICATION — row counts per table
SELECT 'employee_position' AS entity, COUNT(*) AS num_rows FROM employee_position
UNION ALL SELECT 'member_type',   COUNT(*) FROM member_type
UNION ALL SELECT 'publisher',     COUNT(*) FROM publisher
UNION ALL SELECT 'category',      COUNT(*) FROM category
UNION ALL SELECT 'author',        COUNT(*) FROM author
UNION ALL SELECT 'branch',        COUNT(*) FROM branch
UNION ALL SELECT 'employee',      COUNT(*) FROM employee
UNION ALL SELECT 'member',        COUNT(*) FROM member
UNION ALL SELECT 'book',          COUNT(*) FROM book
UNION ALL SELECT 'book_copy',     COUNT(*) FROM book_copy
UNION ALL SELECT 'book_author',   COUNT(*) FROM book_author
UNION ALL SELECT 'book_category', COUNT(*) FROM book_category
UNION ALL SELECT 'issued_status', COUNT(*) FROM issued_status
UNION ALL SELECT 'return_status', COUNT(*) FROM return_status
UNION ALL SELECT 'reservation',   COUNT(*) FROM reservation;