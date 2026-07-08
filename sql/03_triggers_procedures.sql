-- CS306 Database Management — Spring 2026
-- Title: Advanced Library Management System (ALMS)
-- Done by: Abdalkarim Alaraj (240302361), Yahya Abushar (240302363)
--
-- Triggers, stored procedures, and audit log.
-- Implements business rules the proposal promised:
--   - audit logging on critical tables
--   - automatic fine calculation
--   - borrow eligibility checks (status, limit, copy availability)
--   - auto-update of copy status on issue and return
--   - FIFO waitlist fulfillment

USE alms_db;


-- ============================================================
-- AUDIT_LOG TABLE
-- ============================================================
-- One row per change to a tracked table. action_type, record_id,
-- and a brief snapshot before/after the change.
-- changed_by reads @app_user if the caller set it, else CURRENT_USER().

CREATE TABLE audit_log (
    log_id      INT PRIMARY KEY AUTO_INCREMENT,
    table_name  VARCHAR(50)  NOT NULL,
    action_type VARCHAR(10)  NOT NULL,
    record_id   VARCHAR(50)  NOT NULL,
    changed_by  VARCHAR(100) NOT NULL,
    changed_at  DATETIME     NOT NULL DEFAULT NOW(),
    old_value   TEXT,
    new_value   TEXT,
    CONSTRAINT chk_audit_action
        CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE'))
);


-- ============================================================
-- AUDIT TRIGGERS — member
-- ============================================================

DELIMITER //

CREATE TRIGGER trg_member_audit_ins
AFTER INSERT ON member
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, new_value)
    VALUES ('member', 'INSERT', NEW.member_id,
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('name=', NEW.member_name, '; status=', NEW.status, '; type_id=', NEW.type_id));
END//

CREATE TRIGGER trg_member_audit_upd
AFTER UPDATE ON member
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value, new_value)
    VALUES ('member', 'UPDATE', NEW.member_id,
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('status=', OLD.status, '; type_id=', OLD.type_id),
            CONCAT('status=', NEW.status, '; type_id=', NEW.type_id));
END//

CREATE TRIGGER trg_member_audit_del
AFTER DELETE ON member
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value)
    VALUES ('member', 'DELETE', OLD.member_id,
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('name=', OLD.member_name, '; status=', OLD.status));
END//


-- ============================================================
-- AUDIT TRIGGERS — book_copy
-- ============================================================

CREATE TRIGGER trg_copy_audit_ins
AFTER INSERT ON book_copy
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, new_value)
    VALUES ('book_copy', 'INSERT', CAST(NEW.copy_id AS CHAR),
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('isbn=', NEW.isbn, '; branch=', NEW.branch_id, '; status=', NEW.status));
END//

CREATE TRIGGER trg_copy_audit_upd
AFTER UPDATE ON book_copy
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value, new_value)
    VALUES ('book_copy', 'UPDATE', CAST(NEW.copy_id AS CHAR),
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('status=', OLD.status, '; price=', OLD.rental_price),
            CONCAT('status=', NEW.status, '; price=', NEW.rental_price));
END//

CREATE TRIGGER trg_copy_audit_del
AFTER DELETE ON book_copy
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value)
    VALUES ('book_copy', 'DELETE', CAST(OLD.copy_id AS CHAR),
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('isbn=', OLD.isbn, '; branch=', OLD.branch_id, '; status=', OLD.status));
END//


-- ============================================================
-- AUDIT TRIGGERS — issued_status
-- ============================================================

CREATE TRIGGER trg_issued_audit_ins
AFTER INSERT ON issued_status
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, new_value)
    VALUES ('issued_status', 'INSERT', NEW.issued_id,
            COALESCE(@app_user, NEW.issued_emp_id),
            CONCAT('member=', NEW.issued_member_id, '; copy=', NEW.copy_id,
                   '; due=', NEW.due_date));
END//

CREATE TRIGGER trg_issued_audit_upd
AFTER UPDATE ON issued_status
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value, new_value)
    VALUES ('issued_status', 'UPDATE', NEW.issued_id,
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('due=', OLD.due_date),
            CONCAT('due=', NEW.due_date));
END//

CREATE TRIGGER trg_issued_audit_del
AFTER DELETE ON issued_status
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action_type, record_id, changed_by, old_value)
    VALUES ('issued_status', 'DELETE', OLD.issued_id,
            COALESCE(@app_user, CURRENT_USER()),
            CONCAT('member=', OLD.issued_member_id, '; copy=', OLD.copy_id));
END//


-- ============================================================
-- BORROW ELIGIBILITY TRIGGER
-- ============================================================
-- Blocks an issue if:
--   1. member is not Active
--   2. member already has max_borrow_limit active loans
--   3. requested copy is not Available
-- Runs BEFORE INSERT so the row is rejected before audit logs anything.

CREATE TRIGGER trg_issued_check_eligibility
BEFORE INSERT ON issued_status
FOR EACH ROW
BEGIN
    DECLARE v_status   VARCHAR(20);
    DECLARE v_limit    INT;
    DECLARE v_active   INT;
    DECLARE v_copy_st  VARCHAR(20);

    -- (1) member status
    SELECT status INTO v_status FROM member WHERE member_id = NEW.issued_member_id;
    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Member is not Active and cannot borrow.';
    END IF;

    -- (2) borrow limit (active = no return yet)
    SELECT mt.max_borrow_limit INTO v_limit
    FROM   member m
    JOIN   member_type mt ON m.type_id = mt.type_id
    WHERE  m.member_id = NEW.issued_member_id;

    SELECT COUNT(*) INTO v_active
    FROM   issued_status iss
    LEFT JOIN return_status r ON iss.issued_id = r.issued_id
    WHERE  iss.issued_member_id = NEW.issued_member_id
      AND  r.return_id IS NULL;

    IF v_active >= v_limit THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Member has reached the active borrow limit.';
    END IF;

    -- (3) copy must be Available
    SELECT status INTO v_copy_st FROM book_copy WHERE copy_id = NEW.copy_id;
    IF v_copy_st <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Requested book copy is not Available.';
    END IF;
END//


-- ============================================================
-- COPY STATUS AUTO-UPDATE — on issue
-- ============================================================
-- When a loan is recorded, mark the copy 'Issued'.

CREATE TRIGGER trg_issued_flip_copy
AFTER INSERT ON issued_status
FOR EACH ROW
BEGIN
    UPDATE book_copy
    SET    status = 'Issued'
    WHERE  copy_id = NEW.copy_id;
END//


-- ============================================================
-- FINE AUTO-CALC TRIGGER
-- ============================================================
-- Computes fine_amount before the return row is inserted.
-- Formula: max(0, return_date - due_date) * daily_fine_rate of member's type.
-- Replaces the backfill UPDATE that used to live in the data insertion file.

CREATE TRIGGER trg_return_calc_fine
BEFORE INSERT ON return_status
FOR EACH ROW
BEGIN
    DECLARE v_due_date DATE;
    DECLARE v_rate     DECIMAL(5,2);

    SELECT iss.due_date, mt.daily_fine_rate
    INTO   v_due_date, v_rate
    FROM   issued_status iss
    JOIN   member        m  ON m.member_id = iss.issued_member_id
    JOIN   member_type   mt ON mt.type_id  = m.type_id
    WHERE  iss.issued_id = NEW.issued_id;

    SET NEW.fine_amount = GREATEST(0, DATEDIFF(NEW.return_date, v_due_date)) * v_rate;
END//


-- ============================================================
-- COPY STATUS AUTO-UPDATE — on return
-- ============================================================
-- Flip copy back based on return_condition:
--   Good    -> Available
--   Damaged -> Damaged
--   Lost    -> Lost

CREATE TRIGGER trg_return_flip_copy
AFTER INSERT ON return_status
FOR EACH ROW
BEGIN
    DECLARE v_copy_id INT;
    DECLARE v_new_status VARCHAR(20);

    SELECT copy_id INTO v_copy_id
    FROM   issued_status
    WHERE  issued_id = NEW.issued_id;

    SET v_new_status = CASE NEW.return_condition
        WHEN 'Good'    THEN 'Available'
        WHEN 'Damaged' THEN 'Damaged'
        WHEN 'Lost'    THEN 'Lost'
    END;

    UPDATE book_copy
    SET    status = v_new_status
    WHERE  copy_id = v_copy_id;
END//


-- ============================================================
-- WAITLIST FULFILLMENT TRIGGER
-- ============================================================
-- When a book is returned in 'Good' condition, the oldest Waiting
-- reservation for the same ISBN is marked Fulfilled.
-- FIFO ordering: smallest request_timestamp wins.

CREATE TRIGGER trg_return_fulfill_reservation
AFTER INSERT ON return_status
FOR EACH ROW
BEGIN
    DECLARE v_isbn        VARCHAR(20);
    DECLARE v_copy_id     INT;
    DECLARE v_res_id      INT;
    DECLARE v_return_cond VARCHAR(20);

    SET v_return_cond = NEW.return_condition;

    -- Only fulfill from Good returns (Damaged/Lost copies aren't reusable).
    IF v_return_cond = 'Good' THEN
        SELECT iss.copy_id, bc.isbn
        INTO   v_copy_id, v_isbn
        FROM   issued_status iss
        JOIN   book_copy bc ON iss.copy_id = bc.copy_id
        WHERE  iss.issued_id = NEW.issued_id;

        SELECT reservation_id INTO v_res_id
        FROM   reservation
        WHERE  isbn   = v_isbn
          AND  status = 'Waiting'
        ORDER BY request_timestamp
        LIMIT 1;

        IF v_res_id IS NOT NULL THEN
            UPDATE reservation
            SET    status            = 'Fulfilled',
                   fulfilled_copy_id = v_copy_id
            WHERE  reservation_id    = v_res_id;
        END IF;
    END IF;
END//


-- ============================================================
-- STORED PROCEDURES
-- ============================================================
-- Bundle the issue and return workflows so callers don't have to
-- remember which triggers fire in which order.


-- sp_issue_book — wraps an issue in a single call.
-- Computes due_date from member_type.loan_period_days.
-- All eligibility checks fire automatically via trg_issued_check_eligibility.

CREATE PROCEDURE sp_issue_book (
    IN  p_issued_id   VARCHAR(10),
    IN  p_member_id   VARCHAR(10),
    IN  p_copy_id     INT,
    IN  p_emp_id      VARCHAR(10)
)
BEGIN
    DECLARE v_period INT;

    SELECT mt.loan_period_days INTO v_period
    FROM   member m
    JOIN   member_type mt ON m.type_id = mt.type_id
    WHERE  m.member_id = p_member_id;

    SET @app_user = p_emp_id;

    INSERT INTO issued_status
        (issued_id, issued_member_id, copy_id, issued_date, due_date, issued_emp_id)
    VALUES
        (p_issued_id, p_member_id, p_copy_id, CURDATE(),
         DATE_ADD(CURDATE(), INTERVAL v_period DAY), p_emp_id);

    SET @app_user = NULL;
END//


-- sp_return_book — wraps a return.
-- Fine is computed by trg_return_calc_fine; copy status flipped by
-- trg_return_flip_copy; waitlist handled by trg_return_fulfill_reservation.

CREATE PROCEDURE sp_return_book (
    IN  p_return_id     VARCHAR(10),
    IN  p_issued_id     VARCHAR(10),
    IN  p_condition     VARCHAR(20),
    IN  p_acting_user   VARCHAR(50)
)
BEGIN
    SET @app_user = p_acting_user;

    INSERT INTO return_status
        (return_id, issued_id, return_date, return_condition)
    VALUES
        (p_return_id, p_issued_id, CURDATE(), p_condition);

    SET @app_user = NULL;
END//

DELIMITER ;


-- ============================================================
-- VERIFICATION
-- ============================================================

-- Triggers
SHOW TRIGGERS;

-- Procedures
SHOW PROCEDURE STATUS WHERE Db = 'alms_db';

-- audit_log should exist and be empty (until something is inserted/updated)
SELECT COUNT(*) AS audit_rows FROM audit_log;