-- CS306 Database Management — Spring 2026
-- Title: Advanced Library Management System (ALMS)
-- Done by: Abdalkarim Alaraj (240302361), Yahya Abushar (240302363)


-- 1. DATABASE SETUP
DROP DATABASE IF EXISTS alms_db;
CREATE DATABASE alms_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE alms_db;


-- 2. EMPLOYEE_POSITION
-- Lookup for staff roles. Replaces the repeated position text from the source.
CREATE TABLE employee_position (
    position_id   INT PRIMARY KEY AUTO_INCREMENT,
    position_name VARCHAR(50) NOT NULL UNIQUE,
    min_salary    DECIMAL(10,2),
    max_salary    DECIMAL(10,2)
);


-- 3. MEMBER_TYPE
-- Holds fine rate, borrow limit, and loan period per member type.
CREATE TABLE member_type (
    type_id          INT PRIMARY KEY AUTO_INCREMENT,
    type_name        VARCHAR(30)  NOT NULL UNIQUE,
    daily_fine_rate  DECIMAL(5,2) NOT NULL,
    max_borrow_limit INT          NOT NULL DEFAULT 5,
    loan_period_days INT          NOT NULL DEFAULT 14,
    CONSTRAINT chk_mt_fine   CHECK (daily_fine_rate  >= 0),
    CONSTRAINT chk_mt_limit  CHECK (max_borrow_limit > 0),
    CONSTRAINT chk_mt_period CHECK (loan_period_days > 0)
);


-- 4. PUBLISHER
-- Pulled out so the publisher name isn't repeated on every book.
CREATE TABLE publisher (
    publisher_id   INT PRIMARY KEY AUTO_INCREMENT,
    publisher_name VARCHAR(150) NOT NULL UNIQUE
);


-- 5. CATEGORY
-- Book genres. M:N with book via book_category.
CREATE TABLE category (
    category_id   INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(60) NOT NULL UNIQUE
);


-- 6. AUTHOR
-- One row per author. M:N with book via book_author.
CREATE TABLE author (
    author_id   INT PRIMARY KEY AUTO_INCREMENT,
    author_name VARCHAR(120) NOT NULL
);


-- 7. BRANCH
-- manager_id FK is added later (section 17) because of the circular
-- reference with employee.
CREATE TABLE branch (
    branch_id       VARCHAR(10) PRIMARY KEY,
    manager_id      VARCHAR(10),                -- FK added in section 17
    branch_address  VARCHAR(255) NOT NULL,
    contact_no      VARCHAR(20),
    operating_hours VARCHAR(100)
);


-- 8. EMPLOYEE
-- Each employee has one position and belongs to one branch.
CREATE TABLE employee (
    emp_id      VARCHAR(10) PRIMARY KEY,
    emp_name    VARCHAR(100) NOT NULL,
    position_id INT          NOT NULL,
    salary      DECIMAL(10,2),
    branch_id   VARCHAR(10)  NOT NULL,
    hire_date   DATE,
    email       VARCHAR(100) UNIQUE,
    CONSTRAINT chk_emp_salary CHECK (salary IS NULL OR salary >= 0),
    CONSTRAINT fk_emp_position
        FOREIGN KEY (position_id) REFERENCES employee_position(position_id),
    CONSTRAINT fk_emp_branch
        FOREIGN KEY (branch_id)   REFERENCES branch(branch_id)
);


-- 9. MEMBER
-- type_id drives fine rate and loan period; only Active members can borrow.
CREATE TABLE member (
    member_id      VARCHAR(10) PRIMARY KEY,
    member_name    VARCHAR(100) NOT NULL,
    member_address VARCHAR(255),
    reg_date       DATE         NOT NULL,
    type_id        INT          NOT NULL,
    status         VARCHAR(20)  NOT NULL DEFAULT 'Active',
    email          VARCHAR(100) UNIQUE,
    phone          VARCHAR(20),
    CONSTRAINT chk_mem_status
        CHECK (status IN ('Active', 'Suspended', 'Expired')),
    CONSTRAINT fk_mem_type
        FOREIGN KEY (type_id) REFERENCES member_type(type_id)
);


-- 10. BOOK
-- Bibliographic data only. Physical copies live in book_copy.
CREATE TABLE book (
    isbn             VARCHAR(20) PRIMARY KEY,
    book_title       VARCHAR(200) NOT NULL,
    publisher_id     INT          NOT NULL,
    publication_year SMALLINT,
    CONSTRAINT chk_book_year CHECK (publication_year IS NULL OR publication_year > 0),
    CONSTRAINT fk_book_publisher
        FOREIGN KEY (publisher_id) REFERENCES publisher(publisher_id)
);


-- 11. BOOK_COPY
-- Physical copies per branch. Same ISBN can exist at many branches with
-- its own status and price.
CREATE TABLE book_copy (
    copy_id       INT PRIMARY KEY AUTO_INCREMENT,
    isbn          VARCHAR(20)  NOT NULL,
    branch_id     VARCHAR(10)  NOT NULL,
    status        VARCHAR(20)  NOT NULL DEFAULT 'Available',
    rental_price  DECIMAL(6,2) NOT NULL,
    acquired_date DATE,
    CONSTRAINT chk_copy_status
        CHECK (status IN ('Available', 'Issued', 'Lost', 'Damaged', 'UnderRepair')),
    CONSTRAINT chk_copy_price CHECK (rental_price >= 0),
    CONSTRAINT fk_copy_book
        FOREIGN KEY (isbn)      REFERENCES book(isbn),
    CONSTRAINT fk_copy_branch
        FOREIGN KEY (branch_id) REFERENCES branch(branch_id)
);


-- 12. BOOK_AUTHOR (bridge)
-- Resolves M:N between book and author.
CREATE TABLE book_author (
    isbn         VARCHAR(20) NOT NULL,
    author_id    INT         NOT NULL,
    author_order INT         NOT NULL DEFAULT 1,   -- order on the cover
    PRIMARY KEY (isbn, author_id),
    CONSTRAINT chk_ba_order CHECK (author_order > 0),
    CONSTRAINT fk_ba_book
        FOREIGN KEY (isbn)      REFERENCES book(isbn)        ON DELETE CASCADE,
    CONSTRAINT fk_ba_author
        FOREIGN KEY (author_id) REFERENCES author(author_id) ON DELETE CASCADE
);


-- 13. BOOK_CATEGORY (bridge)
-- Resolves M:N between book and category.
CREATE TABLE book_category (
    isbn        VARCHAR(20) NOT NULL,
    category_id INT         NOT NULL,
    PRIMARY KEY (isbn, category_id),
    CONSTRAINT fk_bc_book
        FOREIGN KEY (isbn)        REFERENCES book(isbn)            ON DELETE CASCADE,
    CONSTRAINT fk_bc_category
        FOREIGN KEY (category_id) REFERENCES category(category_id) ON DELETE CASCADE
);


-- 14. ISSUED_STATUS
-- Loan events: who borrowed, which copy, who issued it.
CREATE TABLE issued_status (
    issued_id        VARCHAR(10) PRIMARY KEY,
    issued_member_id VARCHAR(10) NOT NULL,
    copy_id          INT         NOT NULL,
    issued_date      DATE        NOT NULL,
    due_date         DATE        NOT NULL,
    issued_emp_id    VARCHAR(10) NOT NULL,
    CONSTRAINT chk_iss_dates CHECK (due_date >= issued_date),
    CONSTRAINT fk_iss_member
        FOREIGN KEY (issued_member_id) REFERENCES member(member_id),
    CONSTRAINT fk_iss_copy
        FOREIGN KEY (copy_id)          REFERENCES book_copy(copy_id),
    CONSTRAINT fk_iss_emp
        FOREIGN KEY (issued_emp_id)    REFERENCES employee(emp_id)
);


-- 15. RETURN_STATUS
-- One return per loan (UNIQUE on issued_id).
CREATE TABLE return_status (
    return_id        VARCHAR(10) PRIMARY KEY,
    issued_id        VARCHAR(10)  NOT NULL UNIQUE,
    return_date      DATE         NOT NULL,
    return_condition VARCHAR(20)  NOT NULL DEFAULT 'Good',
    fine_amount      DECIMAL(7,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT chk_ret_condition
        CHECK (return_condition IN ('Good', 'Damaged', 'Lost')),
    CONSTRAINT chk_ret_fine CHECK (fine_amount >= 0),
    CONSTRAINT fk_ret_issued
        FOREIGN KEY (issued_id) REFERENCES issued_status(issued_id) ON DELETE CASCADE
);


-- 16. RESERVATION
-- Waitlist for unavailable books. FIFO by request_timestamp.
CREATE TABLE reservation (
    reservation_id    INT PRIMARY KEY AUTO_INCREMENT,
    member_id         VARCHAR(10) NOT NULL,
    isbn              VARCHAR(20) NOT NULL,
    request_timestamp DATETIME    NOT NULL DEFAULT NOW(),
    status            VARCHAR(20) NOT NULL DEFAULT 'Waiting',
    fulfilled_copy_id INT,
    CONSTRAINT chk_res_status
        CHECK (status IN ('Waiting', 'Fulfilled', 'Cancelled', 'Expired')),
    CONSTRAINT fk_res_member
        FOREIGN KEY (member_id)         REFERENCES member(member_id),
    CONSTRAINT fk_res_book
        FOREIGN KEY (isbn)              REFERENCES book(isbn),
    CONSTRAINT fk_res_copy
        FOREIGN KEY (fulfilled_copy_id) REFERENCES book_copy(copy_id)
);


-- 17. Deferred FK: branch.manager_id -> employee.emp_id
-- Added after both tables exist (circular reference, can't do it inline).
ALTER TABLE branch
    ADD CONSTRAINT fk_branch_manager
    FOREIGN KEY (manager_id) REFERENCES employee(emp_id);


-- Should list 15 tables.
SHOW TABLES;