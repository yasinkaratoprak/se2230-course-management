-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 04_objects.sql : views, stored procedure, function and triggers
--
-- Run after 01_schema.sql and 02_data.sql. 03_queries.sql only reads, so
-- the order 01 → 02 → 03 → 04 → 05 also works. 05_roles.sql grants
-- privileges on the objects created here.
--
-- Contents
--   1. grade_audit          table written by the audit trigger
--   2. Views                v_public_user        (hides email and password_hash)
--                           v_class_grades       (class-wide status per assignment)
--                           v_upcoming_deadlines (open assignments per student)
--                           v_poll_results       (derived attribute vote_count)
--   3. Function             fn_course_average(p_course_id)
--   4. Stored procedures    sp_submit_assignment(p_student_id, p_assignment_id, p_content)
--                           sp_login(p_email, p_password_hash)  (Phase 4 web login)
--                           sp_student_work(p_student_id, p_course_id)  (Phase 4, own grades)
--                           sp_open_thread, sp_post_message, sp_thread_view,
--                           sp_student_threads  (Phase 4, grade discussions)
--                           sp_create_course(p_teacher_id, ...)  (Phase 4, BR12)
--   5. Triggers             business rules BR2-BR9 and BR13 from
--                           docs/relational_schema.md section 4, and the
--                           grade audit log
--
-- Course requirement → object
--   * view that hides sensitive columns ....... v_public_user
--   * stored procedure with parameters ........ sp_submit_assignment
--   * function ................................ fn_course_average
--   * trigger that writes an audit log ........ trg_grade_audit
--   * trigger for a rule a constraint cannot
--     express ................................. trg_grade_before_insert /
--                                               trg_grade_before_update (BR5:
--                                               score <= assignment.max_points)
--
-- The triggers check rows when they are written. The sample data in
-- 02_data.sql already satisfies the same rules (its section 9b checks).
-- Time-dependent rules (deadlines, poll periods) compare against NOW(),
-- the moment of the write, and against the timestamp stored in the row.
--
-- Errors raised here use SQLSTATE '45000' and start with the rule number
-- (for example "BR5: ..."), so the application can show them directly.
--
-- The script can be run again on the same database: every object is
-- dropped and recreated, and grade_audit keeps its rows.
-- Tests and expected results: sql/tests/04_objects_test.sql
-- =====================================================================

USE se2230_course_management;
SET NAMES utf8mb4;

-- =====================================================================
-- 1. Audit table
-- =====================================================================
-- One row per change of a grade. There is deliberately no foreign key to
-- grade: an audit log must keep its history and must not change how the
-- grade table behaves. Only grade_id is stored (not assignment_id or
-- submission_no), so the table has no dependency besides its key and is
-- in BCNF.

CREATE TABLE IF NOT EXISTS grade_audit (
    audit_id        INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    grade_id        INT UNSIGNED  NOT NULL,
    old_score       DECIMAL(6,2)  NOT NULL,
    new_score       DECIMAL(6,2)  NOT NULL,
    old_feedback    TEXT          NULL,
    new_feedback    TEXT          NULL,
    old_teacher_id  INT UNSIGNED  NOT NULL,
    new_teacher_id  INT UNSIGNED  NOT NULL,
    changed_by      VARCHAR(288)  NOT NULL,   -- MySQL account (USER()) that made the change
    changed_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_grade_audit         PRIMARY KEY (audit_id),
    INDEX ix_grade_audit_grade (grade_id, changed_at)
);

-- =====================================================================
-- 2. Views
-- =====================================================================
-- Views run with the privileges of their definer (SQL SECURITY DEFINER,
-- the MySQL default). A role that may read a view therefore needs no
-- privilege on the base tables, which is how 05_roles.sql keeps email
-- and password_hash away from the application roles.

-- 2a. Directory of users without their sensitive columns.
--     Hidden: email, password_hash (and the account creation time).
CREATE OR REPLACE VIEW v_public_user AS
SELECT u.user_id,
       u.user_type,
       IF(u.user_type = 'S', 'student', 'teacher') AS role_name,
       u.first_name,
       u.last_name,
       s.student_no,
       s.enrollment_year,
       t.title,
       t.department
FROM app_user u
LEFT JOIN student s ON s.user_id = u.user_id
LEFT JOIN teacher t ON t.user_id = u.user_id;

-- 2b. Use case 6 (teacher side): class-wide submission status and grade
--     averages for every assignment.
CREATE OR REPLACE VIEW v_class_grades AS
SELECT a.assignment_id,
       c.course_id,
       c.course_code,
       c.semester,
       a.title                                          AS assignment_title,
       a.due_date,
       a.max_points,
       (SELECT COUNT(*) FROM enrollment e
        WHERE e.course_id = a.course_id)                AS enrolled_students,
       COUNT(s.submission_no)                           AS submitted,
       COUNT(g.grade_id)                                AS graded,
       COUNT(s.submission_no) - COUNT(g.grade_id)       AS waiting_for_grade,
       (SELECT COUNT(*) FROM enrollment e
        WHERE e.course_id = a.course_id)
         - COUNT(s.submission_no)                       AS not_submitted,
       ROUND(AVG(g.score), 2)                           AS avg_score,
       ROUND(AVG(g.score / a.max_points * 100), 1)      AS avg_percent,
       MIN(g.score)                                     AS min_score,
       MAX(g.score)                                     AS max_score
FROM assignment a
JOIN course c          ON c.course_id = a.course_id
LEFT JOIN submission s ON s.assignment_id = a.assignment_id
LEFT JOIN grade g      ON g.assignment_id = s.assignment_id
                      AND g.submission_no = s.submission_no
GROUP BY a.assignment_id, c.course_id, c.course_code, c.semester,
         a.title, a.due_date, a.max_points, a.course_id;

-- 2c. Use case 6 (student side): every published assignment whose
--     deadline has not passed, for every enrolled student, with that
--     student's own submission status. The application filters it with
--     WHERE student_id = <logged-in student>.
CREATE OR REPLACE VIEW v_upcoming_deadlines AS
SELECT e.student_id,
       c.course_id,
       c.course_code,
       c.course_name,
       a.assignment_id,
       a.title                                          AS assignment_title,
       a.due_date,
       a.max_points,
       TIMESTAMPDIFF(HOUR, NOW(), a.due_date)           AS hours_left,
       IF(s.submission_no IS NULL, 'not submitted', 'submitted') AS submission_status,
       COALESCE(s.updated_at, s.submitted_at)           AS last_submitted_at
FROM enrollment e
JOIN assignment a      ON a.course_id = e.course_id
JOIN course c          ON c.course_id = a.course_id
LEFT JOIN submission s ON s.assignment_id = a.assignment_id
                      AND s.student_id = e.student_id
WHERE a.published_at <= NOW()
  AND a.due_date     >= NOW();

-- 2d. Use case 5: aggregated poll results. vote_count is the derived
--     attribute of POLL_OPTION in the ER diagram; it is computed here and
--     never stored. Options without votes are listed with 0.
CREATE OR REPLACE VIEW v_poll_results AS
SELECT p.poll_id,
       c.course_code,
       c.semester,
       p.question,
       p.closes_at,
       IF(NOW() < p.closes_at, 'open', 'closed')        AS poll_status,
       o.option_no,
       o.option_text,
       COUNT(v.student_id)                              AS vote_count,
       ROUND(100 * COUNT(v.student_id)
             / NULLIF(SUM(COUNT(v.student_id)) OVER (PARTITION BY p.poll_id), 0), 1)
                                                        AS vote_percent
FROM poll p
JOIN course c          ON c.course_id = p.course_id
JOIN poll_option o     ON o.poll_id = p.poll_id
LEFT JOIN vote v       ON v.poll_id = o.poll_id
                      AND v.option_no = o.option_no
GROUP BY p.poll_id, c.course_code, c.semester, p.question, p.closes_at,
         o.option_no, o.option_text;

-- =====================================================================
-- 3. Function
-- =====================================================================
-- Average grade of a course as a percentage of max_points, over every
-- graded submission of the course. Assignments have different maximums
-- (10, 50, 100 points), so the percentage is averaged, not the raw score.
-- Returns NULL when the course has no grade yet.

DROP FUNCTION IF EXISTS fn_course_average;

DELIMITER //
CREATE FUNCTION fn_course_average(p_course_id INT UNSIGNED)
RETURNS DECIMAL(5,2)
READS SQL DATA
NOT DETERMINISTIC
COMMENT 'Average grade of a course as a percentage of max_points (NULL if no grades)'
BEGIN
    DECLARE v_average DECIMAL(5,2);

    SELECT ROUND(AVG(g.score / a.max_points * 100), 2)
      INTO v_average
    FROM grade g
    JOIN assignment a ON a.assignment_id = g.assignment_id
    WHERE a.course_id = p_course_id;

    RETURN v_average;
END //
DELIMITER ;

-- =====================================================================
-- 4. Stored procedures
-- =====================================================================
-- 4a. Use case 2: a student submits or resubmits text for an assignment.
--   * No submission yet → INSERT with submission_no = MAX + 1 within the
--     assignment (BR11). The assignment row is locked (FOR UPDATE), so
--     two students submitting at the same moment cannot get the same
--     number.
--   * Submission exists → UPDATE its content (resubmission keeps the same
--     row, as the assumptions require).
-- The triggers on submission check enrollment (BR2), the submission
-- window (BR3) and that a graded submission is not edited (BR4). Any
-- error rolls the whole call back and is passed to the caller.
-- The procedure manages its own transaction: call it outside an open
-- transaction. It returns the stored row as a one-row result set.

DROP PROCEDURE IF EXISTS sp_submit_assignment;

DELIMITER //
CREATE PROCEDURE sp_submit_assignment(
    IN p_student_id     INT UNSIGNED,
    IN p_assignment_id  INT UNSIGNED,
    IN p_content        TEXT
)
COMMENT 'Create or update a student''s text submission for an assignment'
BEGIN
    DECLARE v_found          INT UNSIGNED DEFAULT NULL;
    DECLARE v_submission_no  SMALLINT UNSIGNED DEFAULT NULL;
    DECLARE v_action         VARCHAR(10);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_content IS NULL OR CHAR_LENGTH(TRIM(p_content)) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Submission content must not be empty';
    END IF;

    START TRANSACTION;

    -- Lock the assignment so that submission numbers are given out one
    -- at a time.
    SELECT assignment_id
      INTO v_found
    FROM assignment
    WHERE assignment_id = p_assignment_id
    FOR UPDATE;

    IF v_found IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assignment does not exist';
    END IF;

    SELECT submission_no
      INTO v_submission_no
    FROM submission
    WHERE assignment_id = p_assignment_id
      AND student_id = p_student_id;

    IF v_submission_no IS NULL THEN
        SELECT COALESCE(MAX(submission_no), 0) + 1
          INTO v_submission_no
        FROM submission
        WHERE assignment_id = p_assignment_id;

        INSERT INTO submission (assignment_id, submission_no, student_id, content, submitted_at)
        VALUES (p_assignment_id, v_submission_no, p_student_id, p_content, NOW());
        SET v_action = 'created';
    ELSE
        UPDATE submission
           SET content = p_content,
               updated_at = NOW()
         WHERE assignment_id = p_assignment_id
           AND submission_no = v_submission_no;
        SET v_action = 'updated';
    END IF;

    COMMIT;

    SELECT v_action AS action, s.assignment_id, s.submission_no, s.student_id,
           s.content, s.submitted_at, s.updated_at
    FROM submission s
    WHERE s.assignment_id = p_assignment_id
      AND s.submission_no = v_submission_no;
END //
DELIMITER ;

-- 4b. Login for the Phase 4 web application.
--     Neither application role may read app_user (05_roles.sql keeps
--     email and password_hash away from them), so the application cannot
--     check a password with a SELECT of its own. This procedure runs with
--     the privileges of its definer (SQL SECURITY DEFINER) and compares
--     the e-mail address and the SHA-256 hash of the password inside the
--     database. It never returns email or password_hash:
--       * match    → one row (user_id, user_type, first_name, last_name)
--       * no match → an empty result set
--     Both values are compared as data in a WHERE clause, so input such as
--     ' OR '1'='1 cannot change the query. The application also sends them
--     as parameters (app/auth.py).

DROP PROCEDURE IF EXISTS sp_login;

DELIMITER //
CREATE PROCEDURE sp_login(
    IN p_email          VARCHAR(255),
    IN p_password_hash  CHAR(64)
)
SQL SECURITY DEFINER
READS SQL DATA
COMMENT 'Check an e-mail address and SHA-256 password hash; return the user or no row'
BEGIN
    SELECT u.user_id, u.user_type, u.first_name, u.last_name
    FROM app_user u
    WHERE u.email = TRIM(p_email)
      AND u.password_hash = LOWER(p_password_hash)
    LIMIT 1;
END //
DELIMITER ;

-- 4c. Use case 6 (student side): a student's own work, one row per
--     published assignment of every course the student is enrolled in,
--     with the student's submission, grade and feedback (NULL when there
--     is none yet) and the grade's discussion threads.
--     student_role has no SELECT on submission or grade (05_roles.sql),
--     because one database user serves every student and a direct SELECT
--     would show every student's grades. This definer procedure reads the
--     two tables and returns only the rows of p_student_id; the web app
--     passes the signed-in student's id from the session.
--     p_course_id = NULL returns every enrolled course.

DROP PROCEDURE IF EXISTS sp_student_work;

DELIMITER //
CREATE PROCEDURE sp_student_work(
    IN p_student_id  INT UNSIGNED,
    IN p_course_id   INT UNSIGNED
)
SQL SECURITY DEFINER
READS SQL DATA
COMMENT 'A student''s own submissions, grades and feedback per assignment'
BEGIN
    SELECT c.course_id, c.course_code, c.course_name, c.semester,
           a.assignment_id, a.title AS assignment_title, a.description,
           a.due_date, a.max_points,
           a.due_date >= NOW()                              AS is_open,
           s.submission_no, s.content, s.file_url, s.submitted_at,
           COALESCE(s.updated_at, s.submitted_at)           AS last_submitted_at,
           g.grade_id, g.score,
           ROUND(g.score / a.max_points * 100, 1)           AS score_percent,
           g.feedback,
           COALESCE(g.updated_at, g.graded_at)              AS graded_at,
           (SELECT t.thread_id FROM discussion_thread t
            WHERE t.grade_id = g.grade_id AND t.status = 'open'
            LIMIT 1)                                        AS open_thread_id,
           (SELECT COUNT(*) FROM discussion_thread t
            WHERE t.grade_id = g.grade_id)                  AS thread_count
    FROM enrollment e
    JOIN course c          ON c.course_id = e.course_id
    JOIN assignment a      ON a.course_id = c.course_id
                          AND a.published_at <= NOW()
    LEFT JOIN submission s ON s.assignment_id = a.assignment_id
                          AND s.student_id = e.student_id
    LEFT JOIN grade g      ON g.assignment_id = s.assignment_id
                          AND g.submission_no = s.submission_no
    WHERE e.student_id = p_student_id
      AND (p_course_id IS NULL OR c.course_id = p_course_id)
    ORDER BY c.semester DESC, c.course_code, a.due_date, a.assignment_id;
END //
DELIMITER ;

-- 4d-4g. Use case 4: grade discussions (Phase 4).
--     student_role has no privilege on discussion_thread or message
--     (05_roles.sql): one database user serves every student, so a direct
--     SELECT would show every student's regrade requests. Students open,
--     read and answer threads only through the four definer procedures
--     below; teachers read threads directly and post through
--     sp_post_message. The triggers still check BR7, BR8 and BR13.

-- 4d. A student opens a thread about one of their grades and writes its
--     first message in one transaction: either both rows are stored or
--     neither (a thread is never left without a message).
DROP PROCEDURE IF EXISTS sp_open_thread;

DELIMITER //
CREATE PROCEDURE sp_open_thread(
    IN p_student_id   INT UNSIGNED,
    IN p_grade_id     INT UNSIGNED,
    IN p_subject      VARCHAR(150),
    IN p_thread_type  VARCHAR(20),
    IN p_body         TEXT
)
SQL SECURITY DEFINER
COMMENT 'Open a discussion thread on a grade with its first message (one transaction)'
BEGIN
    DECLARE v_thread_id INT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_body IS NULL OR CHAR_LENGTH(TRIM(p_body)) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The first message must not be empty';
    END IF;

    START TRANSACTION;

    -- trg_thread_before_insert checks BR7 (own grade) and BR13 (one open
    -- thread per grade); the CHECK constraints check subject and type.
    INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type)
    VALUES (p_grade_id, p_student_id, TRIM(p_subject), p_thread_type);
    SET v_thread_id = LAST_INSERT_ID();

    -- trg_message_before_insert checks BR8 (author) and BR13 (open thread).
    INSERT INTO message (thread_id, message_no, author_id, body)
    VALUES (v_thread_id, 1, p_student_id, p_body);

    COMMIT;

    SELECT v_thread_id AS thread_id;
END //
DELIMITER ;

-- 4e. Post a message in a thread (student of the thread or a teacher of
--     its course). BR11: message_no is the next number within the thread;
--     the thread row is locked (FOR UPDATE), so two messages sent at the
--     same moment cannot get the same number.
DROP PROCEDURE IF EXISTS sp_post_message;

DELIMITER //
CREATE PROCEDURE sp_post_message(
    IN p_thread_id  INT UNSIGNED,
    IN p_author_id  INT UNSIGNED,
    IN p_body       TEXT
)
SQL SECURITY DEFINER
COMMENT 'Add a message to a discussion thread with the next message_no'
BEGIN
    DECLARE v_found       INT UNSIGNED DEFAULT NULL;
    DECLARE v_message_no  SMALLINT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_body IS NULL OR CHAR_LENGTH(TRIM(p_body)) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The message must not be empty';
    END IF;

    START TRANSACTION;

    SELECT thread_id
      INTO v_found
    FROM discussion_thread
    WHERE thread_id = p_thread_id
    FOR UPDATE;

    IF v_found IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Discussion thread does not exist';
    END IF;

    SELECT COALESCE(MAX(message_no), 0) + 1
      INTO v_message_no
    FROM message
    WHERE thread_id = p_thread_id;

    INSERT INTO message (thread_id, message_no, author_id, body)
    VALUES (p_thread_id, v_message_no, p_author_id, p_body);

    COMMIT;

    SELECT p_thread_id AS thread_id, v_message_no AS message_no;
END //
DELIMITER ;

-- 4f. One thread with its messages, for its student or a teacher of its
--     course. Two result sets: the thread (with the grade it is about)
--     and its messages. Anyone else gets two empty result sets.
DROP PROCEDURE IF EXISTS sp_thread_view;

DELIMITER //
CREATE PROCEDURE sp_thread_view(
    IN p_thread_id  INT UNSIGNED,
    IN p_user_id    INT UNSIGNED
)
SQL SECURITY DEFINER
READS SQL DATA
COMMENT 'A discussion thread and its messages, only for its student or a teacher of its course'
BEGIN
    DECLARE v_student    INT UNSIGNED DEFAULT NULL;
    DECLARE v_course_id  INT UNSIGNED DEFAULT NULL;
    DECLARE v_allowed    BOOLEAN DEFAULT FALSE;

    SELECT t.student_id, a.course_id
      INTO v_student, v_course_id
    FROM discussion_thread t
    JOIN grade g      ON g.grade_id = t.grade_id
    JOIN assignment a ON a.assignment_id = g.assignment_id
    WHERE t.thread_id = p_thread_id;

    SET v_allowed = v_student IS NOT NULL
                AND (v_student = p_user_id
                     OR EXISTS (SELECT 1 FROM teaches tc
                                WHERE tc.teacher_id = p_user_id
                                  AND tc.course_id = v_course_id));

    SELECT t.thread_id, t.subject, t.thread_type, t.status, t.opened_at, t.resolved_at,
           t.student_id, u.first_name AS student_first_name,
           u.last_name AS student_last_name, st.student_no,
           g.grade_id, g.score, g.feedback, a.max_points,
           a.assignment_id, a.title AS assignment_title,
           c.course_id, c.course_code, c.course_name,
           t.student_id <> p_user_id AS viewer_is_teacher
    FROM discussion_thread t
    JOIN grade g      ON g.grade_id = t.grade_id
    JOIN assignment a ON a.assignment_id = g.assignment_id
    JOIN course c     ON c.course_id = a.course_id
    JOIN app_user u   ON u.user_id = t.student_id
    JOIN student st   ON st.user_id = t.student_id
    WHERE t.thread_id = p_thread_id
      AND v_allowed;

    SELECT m.message_no, m.author_id, u.user_type AS author_type,
           u.first_name, u.last_name, te.title AS author_title,
           m.body, m.sent_at
    FROM message m
    JOIN app_user u     ON u.user_id = m.author_id
    LEFT JOIN teacher te ON te.user_id = m.author_id
    WHERE m.thread_id = p_thread_id
      AND v_allowed
    ORDER BY m.message_no;
END //
DELIMITER ;

-- 4g. A student's own threads, newest activity first.
DROP PROCEDURE IF EXISTS sp_student_threads;

DELIMITER //
CREATE PROCEDURE sp_student_threads(
    IN p_student_id  INT UNSIGNED
)
SQL SECURITY DEFINER
READS SQL DATA
COMMENT 'The discussion threads a student opened, with their course and assignment'
BEGIN
    SELECT t.thread_id, t.subject, t.thread_type, t.status, t.opened_at, t.resolved_at,
           a.assignment_id, a.title AS assignment_title,
           c.course_id, c.course_code, c.course_name,
           COUNT(m.message_no)                     AS message_count,
           MAX(m.sent_at)                          AS last_message_at
    FROM discussion_thread t
    JOIN grade g       ON g.grade_id = t.grade_id
    JOIN assignment a  ON a.assignment_id = g.assignment_id
    JOIN course c      ON c.course_id = a.course_id
    LEFT JOIN message m ON m.thread_id = t.thread_id
    WHERE t.student_id = p_student_id
    GROUP BY t.thread_id, t.subject, t.thread_type, t.status, t.opened_at, t.resolved_at,
             a.assignment_id, a.title, c.course_id, c.course_code, c.course_name
    ORDER BY t.status = 'resolved', last_message_at DESC, t.thread_id DESC;
END //
DELIMITER ;

-- 4h. A teacher creates a course offering. BR12 (every course has a
--     teacher): the course row and the creator's teaches row are stored in
--     one transaction, so a course without a teacher is never committed.
--     teacher_role has no INSERT on course or teaches (05_roles.sql), so
--     this is the only way to add a course or a teacher to one.
DROP PROCEDURE IF EXISTS sp_create_course;

DELIMITER //
CREATE PROCEDURE sp_create_course(
    IN p_teacher_id   INT UNSIGNED,
    IN p_course_code  VARCHAR(10),
    IN p_course_name  VARCHAR(100),
    IN p_semester     VARCHAR(20)
)
SQL SECURITY DEFINER
COMMENT 'Create a course and make the creator its teacher (BR12, one transaction)'
BEGIN
    DECLARE v_course_id INT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM teacher WHERE user_id = p_teacher_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'BR12: only a teacher can create a course';
    END IF;

    START TRANSACTION;

    -- uq_course_offering rejects a second offering of the same code in
    -- the same semester; the CHECK constraints check code and semester.
    INSERT INTO course (course_code, course_name, semester)
    VALUES (UPPER(TRIM(p_course_code)), TRIM(p_course_name), TRIM(p_semester));
    SET v_course_id = LAST_INSERT_ID();

    INSERT INTO teaches (teacher_id, course_id)
    VALUES (p_teacher_id, v_course_id);

    COMMIT;

    SELECT v_course_id AS course_id;
END //
DELIMITER ;

-- =====================================================================
-- 5. Triggers
-- =====================================================================
-- A CHECK constraint can only see the row being written. Each rule
-- below needs another table, another row or the previous value of the
-- row (docs/relational_schema.md section 4), so it is a trigger.
-- Rules left to other layers: BR1, BR10, BR12 (application transactions
-- in Phase 4), BR11 for messages (sp_post_message, section 4e), BR14
-- (05_roles.sql gives no UPDATE or DELETE privilege on vote).

DROP TRIGGER IF EXISTS trg_submission_before_insert;
DROP TRIGGER IF EXISTS trg_submission_before_update;
DROP TRIGGER IF EXISTS trg_grade_before_insert;
DROP TRIGGER IF EXISTS trg_grade_before_update;
DROP TRIGGER IF EXISTS trg_grade_audit;
DROP TRIGGER IF EXISTS trg_thread_before_insert;
DROP TRIGGER IF EXISTS trg_thread_before_update;
DROP TRIGGER IF EXISTS trg_message_before_insert;
DROP TRIGGER IF EXISTS trg_vote_before_insert;

DELIMITER //

-- ---------------------------------------------------------------------
-- 5a. Submissions
-- ---------------------------------------------------------------------

-- BR2: only a student enrolled in the assignment's course can submit.
-- BR3: a submission is created only between published_at and due_date.
CREATE TRIGGER trg_submission_before_insert
BEFORE INSERT ON submission
FOR EACH ROW
BEGIN
    DECLARE v_course_id  INT UNSIGNED DEFAULT NULL;
    DECLARE v_published  DATETIME;
    DECLARE v_due        DATETIME;
    DECLARE v_msg        VARCHAR(128);

    SELECT course_id, published_at, due_date
      INTO v_course_id, v_published, v_due
    FROM assignment
    WHERE assignment_id = NEW.assignment_id;

    -- An unknown assignment is reported by the foreign key.
    IF v_course_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM enrollment e
                       WHERE e.student_id = NEW.student_id
                         AND e.course_id = v_course_id) THEN
            SET v_msg = CONCAT('BR2: student ', NEW.student_id,
                               ' is not enrolled in the course of assignment ', NEW.assignment_id);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        IF NOW() < v_published OR NOW() > v_due
           OR NEW.submitted_at < v_published OR NEW.submitted_at > v_due THEN
            SET v_msg = CONCAT('BR3: assignment ', NEW.assignment_id,
                               ' is not open for submissions (due ', v_due, ')');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;
END //

-- BR4: a graded submission cannot be edited.
-- BR3: a submission is updated only before the due date.
-- The owner and the key of a submission never change; updated_at is set
-- to the time of the edit when the statement does not set it.
CREATE TRIGGER trg_submission_before_update
BEFORE UPDATE ON submission
FOR EACH ROW
BEGIN
    DECLARE v_published  DATETIME;
    DECLARE v_due        DATETIME;
    DECLARE v_msg        VARCHAR(128);

    IF NEW.assignment_id <> OLD.assignment_id
       OR NEW.submission_no <> OLD.submission_no
       OR NEW.student_id <> OLD.student_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The assignment, number and owner of a submission cannot be changed';
    END IF;

    IF EXISTS (SELECT 1 FROM grade g
               WHERE g.assignment_id = OLD.assignment_id
                 AND g.submission_no = OLD.submission_no) THEN
        SET v_msg = CONCAT('BR4: submission ', OLD.submission_no, ' of assignment ',
                           OLD.assignment_id, ' is already graded and cannot be edited');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    IF NEW.updated_at <=> OLD.updated_at THEN
        SET NEW.updated_at = NOW();
    END IF;

    SELECT published_at, due_date
      INTO v_published, v_due
    FROM assignment
    WHERE assignment_id = NEW.assignment_id;

    IF NOW() < v_published OR NOW() > v_due OR NEW.updated_at > v_due THEN
        SET v_msg = CONCAT('BR3: assignment ', NEW.assignment_id,
                           ' is closed (due ', v_due, '); the submission cannot be changed');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
END //

-- ---------------------------------------------------------------------
-- 5b. Grades
-- ---------------------------------------------------------------------

-- BR5: score <= max_points of the assignment (required business-rule
--      trigger: the maximum is in another table, so CHECK cannot do it).
-- BR6: the grading teacher teaches the course of the assignment.
CREATE TRIGGER trg_grade_before_insert
BEFORE INSERT ON grade
FOR EACH ROW
BEGIN
    DECLARE v_course_id   INT UNSIGNED DEFAULT NULL;
    DECLARE v_max_points  DECIMAL(6,2);
    DECLARE v_msg         VARCHAR(128);

    SELECT course_id, max_points
      INTO v_course_id, v_max_points
    FROM assignment
    WHERE assignment_id = NEW.assignment_id;

    IF v_course_id IS NOT NULL THEN
        IF NEW.score > v_max_points THEN
            SET v_msg = CONCAT('BR5: score ', NEW.score, ' exceeds max_points ',
                               v_max_points, ' of assignment ', NEW.assignment_id);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        IF NOT EXISTS (SELECT 1 FROM teaches t
                       WHERE t.teacher_id = NEW.teacher_id
                         AND t.course_id = v_course_id) THEN
            SET v_msg = CONCAT('BR6: teacher ', NEW.teacher_id,
                               ' does not teach the course of assignment ', NEW.assignment_id);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;
END //

-- The same rules when a grade is changed (use case 3: teachers update
-- grades). A grade stays attached to its submission; updated_at is set
-- to the time of the change when the statement does not set it.
CREATE TRIGGER trg_grade_before_update
BEFORE UPDATE ON grade
FOR EACH ROW
BEGIN
    DECLARE v_course_id   INT UNSIGNED;
    DECLARE v_max_points  DECIMAL(6,2);
    DECLARE v_msg         VARCHAR(128);

    IF NEW.assignment_id <> OLD.assignment_id
       OR NEW.submission_no <> OLD.submission_no THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A grade cannot be moved to another submission';
    END IF;

    SELECT course_id, max_points
      INTO v_course_id, v_max_points
    FROM assignment
    WHERE assignment_id = NEW.assignment_id;

    IF NEW.score > v_max_points THEN
        SET v_msg = CONCAT('BR5: score ', NEW.score, ' exceeds max_points ',
                           v_max_points, ' of assignment ', NEW.assignment_id);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM teaches t
                   WHERE t.teacher_id = NEW.teacher_id
                     AND t.course_id = v_course_id) THEN
        SET v_msg = CONCAT('BR6: teacher ', NEW.teacher_id,
                           ' does not teach the course of assignment ', NEW.assignment_id);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    IF (NEW.score <> OLD.score
        OR NOT (NEW.feedback <=> OLD.feedback)
        OR NEW.teacher_id <> OLD.teacher_id)
       AND NEW.updated_at <=> OLD.updated_at THEN
        SET NEW.updated_at = NOW();
    END IF;
END //

-- Audit log (required audit trigger): every real change of a grade's
-- score, feedback or grading teacher is written to grade_audit with the
-- old and new values, the MySQL account that made it and the time.
-- USER() is the account of the connected client, not the trigger's
-- definer, so the log shows who actually changed the grade.
CREATE TRIGGER trg_grade_audit
AFTER UPDATE ON grade
FOR EACH ROW
BEGIN
    IF NEW.score <> OLD.score
       OR NOT (NEW.feedback <=> OLD.feedback)
       OR NEW.teacher_id <> OLD.teacher_id THEN
        INSERT INTO grade_audit (grade_id, old_score, new_score,
                                 old_feedback, new_feedback,
                                 old_teacher_id, new_teacher_id, changed_by)
        VALUES (OLD.grade_id, OLD.score, NEW.score,
                OLD.feedback, NEW.feedback,
                OLD.teacher_id, NEW.teacher_id, USER());
    END IF;
END //

-- ---------------------------------------------------------------------
-- 5c. Grade discussions
-- ---------------------------------------------------------------------

-- BR7:  only the owner of the graded submission opens a thread about it.
-- BR13: a grade has at most one open thread at a time.
CREATE TRIGGER trg_thread_before_insert
BEFORE INSERT ON discussion_thread
FOR EACH ROW
BEGIN
    DECLARE v_owner  INT UNSIGNED DEFAULT NULL;
    DECLARE v_msg    VARCHAR(128);

    SELECT s.student_id
      INTO v_owner
    FROM grade g
    JOIN submission s ON s.assignment_id = g.assignment_id
                     AND s.submission_no = g.submission_no
    WHERE g.grade_id = NEW.grade_id;

    IF v_owner IS NOT NULL AND v_owner <> NEW.student_id THEN
        SET v_msg = CONCAT('BR7: student ', NEW.student_id,
                           ' does not own the submission of grade ', NEW.grade_id);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    IF NEW.status = 'open'
       AND EXISTS (SELECT 1 FROM discussion_thread t
                   WHERE t.grade_id = NEW.grade_id
                     AND t.status = 'open') THEN
        SET v_msg = CONCAT('BR13: grade ', NEW.grade_id, ' already has an open discussion thread');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
END //

-- BR7 and BR13 on update: a thread keeps its grade and student, and a
-- resolved thread is reopened only if the grade has no other open one.
CREATE TRIGGER trg_thread_before_update
BEFORE UPDATE ON discussion_thread
FOR EACH ROW
BEGIN
    DECLARE v_msg  VARCHAR(128);

    IF NEW.grade_id <> OLD.grade_id OR NEW.student_id <> OLD.student_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'BR7: the grade and the student of a thread cannot be changed';
    END IF;

    IF NEW.status = 'open' AND OLD.status = 'resolved'
       AND EXISTS (SELECT 1 FROM discussion_thread t
                   WHERE t.grade_id = NEW.grade_id
                     AND t.status = 'open'
                     AND t.thread_id <> NEW.thread_id) THEN
        SET v_msg = CONCAT('BR13: grade ', NEW.grade_id, ' already has an open discussion thread');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
END //

-- BR13: no message is added to a resolved thread.
-- BR8:  a message author is the thread's student or a teacher of the
--       course the graded assignment belongs to.
CREATE TRIGGER trg_message_before_insert
BEFORE INSERT ON message
FOR EACH ROW
BEGIN
    DECLARE v_student    INT UNSIGNED DEFAULT NULL;
    DECLARE v_status     VARCHAR(10);
    DECLARE v_course_id  INT UNSIGNED;
    DECLARE v_msg        VARCHAR(128);

    SELECT t.student_id, t.status, a.course_id
      INTO v_student, v_status, v_course_id
    FROM discussion_thread t
    JOIN grade g      ON g.grade_id = t.grade_id
    JOIN assignment a ON a.assignment_id = g.assignment_id
    WHERE t.thread_id = NEW.thread_id;

    IF v_student IS NOT NULL THEN
        IF v_status = 'resolved' THEN
            SET v_msg = CONCAT('BR13: thread ', NEW.thread_id, ' is resolved; no new messages can be added');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        IF NEW.author_id <> v_student
           AND NOT EXISTS (SELECT 1 FROM teaches tc
                           WHERE tc.teacher_id = NEW.author_id
                             AND tc.course_id = v_course_id) THEN
            SET v_msg = CONCAT('BR8: user ', NEW.author_id,
                               ' is neither the student of thread ', NEW.thread_id,
                               ' nor a teacher of its course');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;
END //

-- ---------------------------------------------------------------------
-- 5d. Polls
-- ---------------------------------------------------------------------

-- BR9: only a student enrolled in the poll's course votes, and only
--      while the poll is open (created_at .. closes_at).
-- One vote per student per poll is the primary key of vote; a vote is
-- never changed or withdrawn because the roles have no UPDATE or DELETE
-- privilege on vote (BR14).
CREATE TRIGGER trg_vote_before_insert
BEFORE INSERT ON vote
FOR EACH ROW
BEGIN
    DECLARE v_course_id  INT UNSIGNED DEFAULT NULL;
    DECLARE v_created    DATETIME;
    DECLARE v_closes     DATETIME;
    DECLARE v_msg        VARCHAR(128);

    SELECT course_id, created_at, closes_at
      INTO v_course_id, v_created, v_closes
    FROM poll
    WHERE poll_id = NEW.poll_id;

    IF v_course_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM enrollment e
                       WHERE e.student_id = NEW.student_id
                         AND e.course_id = v_course_id) THEN
            SET v_msg = CONCAT('BR9: student ', NEW.student_id,
                               ' is not enrolled in the course of poll ', NEW.poll_id);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        IF NOW() < v_created OR NOW() > v_closes
           OR NEW.voted_at < v_created OR NEW.voted_at > v_closes THEN
            SET v_msg = CONCAT('BR9: poll ', NEW.poll_id, ' is not open for voting (closes ', v_closes, ')');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;
END //

DELIMITER ;

-- =====================================================================
-- 6. Overview of the created objects
-- =====================================================================

SELECT table_name AS view_name
FROM information_schema.views
WHERE table_schema = 'se2230_course_management'
ORDER BY table_name;

SELECT routine_type, routine_name
FROM information_schema.routines
WHERE routine_schema = 'se2230_course_management'
ORDER BY routine_type, routine_name;

SELECT trigger_name, action_timing, event_manipulation, event_object_table
FROM information_schema.triggers
WHERE trigger_schema = 'se2230_course_management'
ORDER BY event_object_table, action_timing, event_manipulation;
