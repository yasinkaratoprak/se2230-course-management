-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- tests/04_objects_test.sql : tests for the objects in 04_objects.sql
--
-- Run after 01 → 02 → 04 (05 may also be loaded). From the repository root:
--   mysql -u root -p --table < sql/tests/04_objects_test.sql
--
-- The script shows a sample result of every view, the function and the
-- procedure (used for the report screenshots), then runs each business
-- rule with a valid and an invalid write. Each test is recorded in a
-- temporary table and the final result set lists PASS or FAIL per test.
--
-- The tests use their own fixtures (assignment 9001 and poll 9001, open
-- from yesterday until next week), so they give the same result on any
-- date. Everything the tests create is deleted at the end, and the last
-- check compares the row counts with those before the run.
-- =====================================================================

USE se2230_course_management;
SET NAMES utf8mb4;

-- MySQL Workbench turns on safe-update mode, which rejects the clean-up
-- deletes at the end. Turn it off for this session and restore it at the end.
SET @tst_old_safe_updates = @@SESSION.sql_safe_updates;
SET SESSION sql_safe_updates = 0;

-- ---------------------------------------------------------------------
-- 0. Test helpers
-- ---------------------------------------------------------------------

DROP TEMPORARY TABLE IF EXISTS tst_result;
CREATE TEMPORARY TABLE tst_result (
    test_no   INT           NOT NULL PRIMARY KEY,
    test      VARCHAR(120)  NOT NULL,
    expected  VARCHAR(60)   NOT NULL,
    got       VARCHAR(255)  NOT NULL,
    outcome   CHAR(4)       NOT NULL
);

DROP TEMPORARY TABLE IF EXISTS tst_counts_before;
CREATE TEMPORARY TABLE tst_counts_before AS
SELECT 'submission' AS table_name, COUNT(*) AS row_count FROM submission
UNION ALL SELECT 'grade',             COUNT(*) FROM grade
UNION ALL SELECT 'grade_audit',       COUNT(*) FROM grade_audit
UNION ALL SELECT 'discussion_thread', COUNT(*) FROM discussion_thread
UNION ALL SELECT 'message',           COUNT(*) FROM message
UNION ALL SELECT 'assignment',        COUNT(*) FROM assignment
UNION ALL SELECT 'poll',              COUNT(*) FROM poll
UNION ALL SELECT 'poll_option',       COUNT(*) FROM poll_option
UNION ALL SELECT 'vote',              COUNT(*) FROM vote
UNION ALL SELECT 'course',            COUNT(*) FROM course
UNION ALL SELECT 'teaches',           COUNT(*) FROM teaches;

DROP PROCEDURE IF EXISTS tst_run;
DROP PROCEDURE IF EXISTS tst_check;

DELIMITER //
-- Runs one statement. p_expect = 'OK' when it must succeed, otherwise the
-- start of the expected error message (for example 'BR5').
CREATE PROCEDURE tst_run(IN p_no INT, IN p_test VARCHAR(120),
                         IN p_expect VARCHAR(60), IN p_sql TEXT)
BEGIN
    DECLARE v_error TEXT DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;

    SET @tst_sql = p_sql;
    PREPARE tst_stmt FROM @tst_sql;
    IF v_error IS NULL THEN
        EXECUTE tst_stmt;
        DEALLOCATE PREPARE tst_stmt;
    END IF;

    INSERT INTO tst_result
    VALUES (p_no, p_test, p_expect, LEFT(COALESCE(v_error, 'OK'), 255),
            IF(p_expect = 'OK',
               IF(v_error IS NULL, 'PASS', 'FAIL'),
               IF(v_error LIKE CONCAT(p_expect, '%'), 'PASS', 'FAIL')));
END //

-- Records a condition that must be true.
CREATE PROCEDURE tst_check(IN p_no INT, IN p_test VARCHAR(120), IN p_ok BOOLEAN)
BEGIN
    INSERT INTO tst_result
    VALUES (p_no, p_test, 'true', IF(p_ok, 'true', 'false'), IF(p_ok, 'PASS', 'FAIL'));
END //
DELIMITER ;

-- ---------------------------------------------------------------------
-- 1. Views (sample results for the report, before any test data exists)
-- ---------------------------------------------------------------------

-- v_public_user: no email or password_hash column.
SELECT * FROM v_public_user WHERE user_id IN (1, 2, 18, 21, 22) ORDER BY user_id;

CALL tst_check(1, 'v_public_user has no email or password_hash column',
    (SELECT COUNT(*) FROM information_schema.columns
     WHERE table_schema = DATABASE() AND table_name = 'v_public_user'
       AND column_name IN ('email', 'password_hash')) = 0);
CALL tst_check(2, 'v_public_user lists every user once',
    (SELECT COUNT(*) FROM v_public_user) = (SELECT COUNT(*) FROM app_user));

-- v_class_grades: status and averages of the core-course assignments.
SELECT * FROM v_class_grades WHERE course_id BETWEEN 1 AND 4 ORDER BY assignment_id;

CALL tst_check(3, 'v_class_grades: assignment 1 has 32 enrolled, 30 submitted, 30 graded, 2 missing',
    (SELECT enrolled_students = 32 AND submitted = 30 AND graded = 30 AND not_submitted = 2
     FROM v_class_grades WHERE assignment_id = 1));
CALL tst_check(4, 'v_class_grades: assignment 2 has 15 submissions waiting for a grade',
    (SELECT graded = 15 AND waiting_for_grade = 15
     FROM v_class_grades WHERE assignment_id = 2));

-- v_upcoming_deadlines: open assignments of student 51 and their status.
SELECT * FROM v_upcoming_deadlines WHERE student_id = 51 ORDER BY due_date;

CALL tst_check(5, 'v_upcoming_deadlines lists no assignment whose deadline has passed',
    (SELECT COUNT(*) FROM v_upcoming_deadlines WHERE due_date < NOW()) = 0);
CALL tst_check(6, 'v_upcoming_deadlines lists only courses the student is enrolled in',
    (SELECT COUNT(*) FROM v_upcoming_deadlines d
     WHERE NOT EXISTS (SELECT 1 FROM enrollment e
                       WHERE e.student_id = d.student_id AND e.course_id = d.course_id)) = 0);

-- v_poll_results: vote_count per option.
SELECT * FROM v_poll_results WHERE poll_id IN (1, 4) ORDER BY poll_id, option_no;

CALL tst_check(7, 'v_poll_results: vote counts add up to the rows of vote',
    (SELECT SUM(vote_count) FROM v_poll_results) = (SELECT COUNT(*) FROM vote));

-- ---------------------------------------------------------------------
-- 2. Function
-- ---------------------------------------------------------------------

SELECT course_id, course_code, semester,
       fn_course_average(course_id) AS average_percent
FROM course
WHERE course_id IN (1, 2, 3, 4, 16)
ORDER BY course_id;

CALL tst_check(9, 'fn_course_average(1) equals the average computed by hand',
    fn_course_average(1) =
    (SELECT ROUND(AVG(g.score / a.max_points * 100), 2)
     FROM grade g JOIN assignment a ON a.assignment_id = g.assignment_id
     WHERE a.course_id = 1));
CALL tst_check(10, 'fn_course_average returns NULL for a course without grades (16)',
    fn_course_average(16) IS NULL);

-- ---------------------------------------------------------------------
-- 3. Fixtures: an open assignment and an open poll in course 1 (SE 2230,
--    taught by teachers 1 and 18; every student is enrolled).
-- ---------------------------------------------------------------------

INSERT INTO assignment (assignment_id, course_id, published_by, title, description,
                        due_date, max_points, published_at)
VALUES (9001, 1, 1, 'Phase 3 Test Assignment', 'Created by 04_objects_test.sql.',
        NOW() + INTERVAL 7 DAY, 100.00, NOW() - INTERVAL 1 DAY);

INSERT INTO poll (poll_id, course_id, created_by, question, created_at, closes_at)
VALUES (9001, 1, 1, 'Phase 3 test poll', NOW() - INTERVAL 1 HOUR, NOW() + INTERVAL 7 DAY);

INSERT INTO poll_option (poll_id, option_no, option_text)
VALUES (9001, 1, 'Option A'), (9001, 2, 'Option B');

CALL tst_check(8, 'v_poll_results: options without votes are listed with 0',
    (SELECT vote_count = 0 FROM v_poll_results WHERE poll_id = 9001 AND option_no = 2));

-- ---------------------------------------------------------------------
-- 4. Stored procedure sp_submit_assignment
-- ---------------------------------------------------------------------

CALL tst_run(11, 'Procedure: student 51 submits the open assignment',
    'OK', 'CALL sp_submit_assignment(51, 9001, ''First version'')');
CALL tst_check(12, 'Procedure: first submission gets submission_no 1',
    (SELECT submission_no FROM submission WHERE assignment_id = 9001 AND student_id = 51) = 1);

CALL tst_run(13, 'Procedure: student 52 submits the same assignment',
    'OK', 'CALL sp_submit_assignment(52, 9001, ''Student 52 work'')');
CALL tst_check(14, 'Procedure (BR11): next submission gets submission_no 2',
    (SELECT submission_no FROM submission WHERE assignment_id = 9001 AND student_id = 52) = 2);

CALL tst_run(15, 'Procedure: student 51 resubmits (update, not a new row)',
    'OK', 'CALL sp_submit_assignment(51, 9001, ''Second version'')');
CALL tst_check(16, 'Procedure: resubmission updated the content and set updated_at',
    (SELECT content = 'Second version' AND updated_at IS NOT NULL
     FROM submission WHERE assignment_id = 9001 AND student_id = 51)
    AND (SELECT COUNT(*) FROM submission WHERE assignment_id = 9001) = 2);

CALL tst_run(17, 'Procedure: empty content is rejected',
    'Submission content must not be empty', 'CALL sp_submit_assignment(51, 9001, ''   '')');
CALL tst_run(18, 'Procedure: unknown assignment is rejected',
    'Assignment does not exist', 'CALL sp_submit_assignment(51, 99999, ''x'')');

-- ---------------------------------------------------------------------
-- 4b. Login procedure sp_login (Phase 4)
-- ---------------------------------------------------------------------
-- Sample results for the report: the right password returns one row
-- without email or password_hash; a wrong password and the injection
-- string ' OR '1'='1 return no row. tests/05_roles_test.sh checks the
-- same calls while logged in as student_user and teacher_user.

CALL sp_login('ahmet.yilmaz@stu.example.edu', SHA2('sample-user-21', 256));
CALL sp_login('ahmet.yilmaz@stu.example.edu', SHA2('wrong-password', 256));
CALL sp_login(''' OR ''1''=''1', SHA2(''' OR ''1''=''1', 256));

CALL tst_check(56, 'sp_login runs with the privileges of its definer (SQL SECURITY DEFINER)',
    (SELECT security_type = 'DEFINER' FROM information_schema.routines
     WHERE routine_schema = DATABASE() AND routine_name = 'sp_login'));

-- ---------------------------------------------------------------------
-- 4c. A student's own work sp_student_work (Phase 4)
-- ---------------------------------------------------------------------
-- Sample result for the report: student 21's assignments in course 1 with
-- the student's own submission, score and feedback. student_role has no
-- SELECT on submission or grade; tests/05_roles_test.sh checks that.

CALL sp_student_work(21, 1);

CALL tst_check(57, 'sp_student_work runs with the privileges of its definer (SQL SECURITY DEFINER)',
    (SELECT security_type = 'DEFINER' FROM information_schema.routines
     WHERE routine_schema = DATABASE() AND routine_name = 'sp_student_work'));
CALL tst_run(58, 'sp_student_work returns every enrolled course when p_course_id is NULL',
    'OK', 'CALL sp_student_work(21, NULL)');

-- ---------------------------------------------------------------------
-- 4d. Course creation sp_create_course (Phase 4, BR12)
-- ---------------------------------------------------------------------

CALL tst_check(75, 'sp_create_course runs with the privileges of its definer (SQL SECURITY DEFINER)',
    (SELECT security_type FROM information_schema.routines
     WHERE routine_schema = DATABASE() AND routine_name = 'sp_create_course') = 'DEFINER');
CALL tst_run(76, 'sp_create_course: teacher 1 creates ZZ 9001 in 2026-2027 Spring',
    'OK', 'CALL sp_create_course(1, ''zz 9001'', ''Test Course'', ''2026-2027 Spring'')');
CALL tst_check(77, 'sp_create_course (BR12): the course and its teaches row were stored together',
    (SELECT COUNT(*) FROM course c JOIN teaches t ON t.course_id = c.course_id
     WHERE c.course_code = 'ZZ 9001' AND c.semester = '2026-2027 Spring' AND t.teacher_id = 1) = 1);
CALL tst_run(78, 'sp_create_course: the same code in the same semester is rejected',
    'Duplicate entry', 'CALL sp_create_course(18, ''ZZ 9001'', ''Again'', ''2026-2027 Spring'')');
CALL tst_run(79, 'sp_create_course: a malformed semester is rejected (ck_course_semester)',
    'Check constraint', 'CALL sp_create_course(1, ''ZZ 9002'', ''Test'', ''Spring 2027'')');
CALL tst_run(80, 'sp_create_course (BR12): a student cannot create a course',
    'BR12', 'CALL sp_create_course(51, ''ZZ 9003'', ''Test'', ''2026-2027 Spring'')');
CALL tst_check(81, 'sp_create_course: failed calls left no course and no teaches row',
    (SELECT COUNT(*) FROM course WHERE course_code IN ('ZZ 9002', 'ZZ 9003')) = 0
    AND (SELECT COUNT(*) FROM teaches t JOIN course c ON c.course_id = t.course_id
         WHERE c.course_code = 'ZZ 9001') = 1);

-- ---------------------------------------------------------------------
-- 5. Submission triggers (BR2, BR3, BR4)
-- ---------------------------------------------------------------------

CALL tst_run(19, 'BR2: student 21 is not enrolled in course 16 (assignment 24)',
    'BR2', 'CALL sp_submit_assignment(21, 24, ''x'')');
CALL tst_run(20, 'BR3: assignment 1 is past its deadline',
    'BR3', 'CALL sp_submit_assignment(51, 1, ''Late work'')');
CALL tst_run(21, 'BR3: submitted_at after the due date is rejected',
    'BR3', 'INSERT INTO submission (assignment_id, submission_no, student_id, content, submitted_at)
            VALUES (9001, 3, 23, ''x'', NOW() + INTERVAL 30 DAY)');
CALL tst_run(22, 'A submission cannot be moved to another student',
    'The assignment, number and owner',
    'UPDATE submission SET student_id = 23 WHERE assignment_id = 9001 AND submission_no = 1');

-- ---------------------------------------------------------------------
-- 6. Grade triggers (BR5, BR6) and the audit log
-- ---------------------------------------------------------------------

CALL tst_run(23, 'BR5: score 150 is above max_points 100',
    'BR5', 'INSERT INTO grade (assignment_id, submission_no, teacher_id, score)
            VALUES (9001, 1, 1, 150)');
CALL tst_run(24, 'BR6: teacher 2 does not teach course 1',
    'BR6', 'INSERT INTO grade (assignment_id, submission_no, teacher_id, score)
            VALUES (9001, 1, 2, 80)');
CALL tst_run(25, 'Grade: teacher 1 gives 80 points',
    'OK', 'INSERT INTO grade (assignment_id, submission_no, teacher_id, score, feedback)
           VALUES (9001, 1, 1, 80, ''Good work.'')');
CALL tst_run(26, 'BR5 on update: score 120 is above max_points 100',
    'BR5', 'UPDATE grade SET score = 120 WHERE assignment_id = 9001 AND submission_no = 1');
CALL tst_check(27, 'Audit: a rejected update writes no audit row',
    (SELECT COUNT(*) FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id
     WHERE g.assignment_id = 9001) = 0);

CALL tst_run(28, 'Grade update: 80 → 90 with new feedback',
    'OK', 'UPDATE grade SET score = 90, feedback = ''Regraded after the discussion.''
           WHERE assignment_id = 9001 AND submission_no = 1');
CALL tst_check(29, 'Audit: one row with old 80, new 90 and the current account',
    (SELECT COUNT(*) FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id
     WHERE g.assignment_id = 9001 AND au.old_score = 80 AND au.new_score = 90
       AND au.changed_by = USER()) = 1);
CALL tst_check(30, 'Grade update set updated_at automatically',
    (SELECT updated_at IS NOT NULL FROM grade WHERE assignment_id = 9001 AND submission_no = 1));

CALL tst_run(31, 'Grade update without a real change',
    'OK', 'UPDATE grade SET score = 90 WHERE assignment_id = 9001 AND submission_no = 1');
CALL tst_check(32, 'Audit: an update that changes nothing writes no row',
    (SELECT COUNT(*) FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id
     WHERE g.assignment_id = 9001) = 1);

CALL tst_run(33, 'BR6 on update: teacher 4 does not teach course 1',
    'BR6', 'UPDATE grade SET teacher_id = 4 WHERE assignment_id = 9001 AND submission_no = 1');
CALL tst_run(34, 'Grade update: co-teacher 18 takes over the grade',
    'OK', 'UPDATE grade SET teacher_id = 18 WHERE assignment_id = 9001 AND submission_no = 1');
CALL tst_check(35, 'Audit: teacher change is logged (2 rows in total)',
    (SELECT COUNT(*) FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id
     WHERE g.assignment_id = 9001) = 2);

-- Audit log of the test grade (report screenshot).
SELECT au.*
FROM grade_audit au
JOIN grade g ON g.grade_id = au.grade_id
WHERE g.assignment_id = 9001
ORDER BY au.audit_id;

-- BR4 now that submission 1 of assignment 9001 is graded.
CALL tst_run(36, 'BR4: graded submission cannot be resubmitted (procedure rolls back)',
    'BR4', 'CALL sp_submit_assignment(51, 9001, ''Third version'')');
CALL tst_check(37, 'BR4: the content is still the second version',
    (SELECT content FROM submission WHERE assignment_id = 9001 AND student_id = 51) = 'Second version');
CALL tst_run(38, 'BR4: graded sample submission cannot be edited directly',
    'BR4', 'UPDATE submission SET content = ''Edited'' WHERE assignment_id = 1 AND submission_no = 1');

-- ---------------------------------------------------------------------
-- 7. Discussion triggers (BR7, BR8, BR13)
-- ---------------------------------------------------------------------

SET @tst_grade = (SELECT grade_id FROM grade WHERE assignment_id = 9001 AND submission_no = 1);

CALL tst_run(39, 'BR7: student 52 cannot open a thread on student 51''s grade',
    'BR7', CONCAT('INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type)
                   VALUES (', @tst_grade, ', 52, ''Question'', ''question'')'));
CALL tst_run(40, 'Thread: the owner (51) opens a regrade request',
    'OK', CONCAT('INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type)
                  VALUES (', @tst_grade, ', 51, ''Regrade request'', ''regrade_request'')'));
SET @tst_thread = (SELECT MAX(thread_id) FROM discussion_thread WHERE grade_id = @tst_grade);

CALL tst_run(41, 'BR13: a second open thread on the same grade is rejected',
    'BR13', CONCAT('INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type)
                    VALUES (', @tst_grade, ', 51, ''Another question'', ''question'')'));
CALL tst_run(42, 'Message: the thread''s student writes',
    'OK', CONCAT('INSERT INTO message (thread_id, message_no, author_id, body)
                  VALUES (', @tst_thread, ', 1, 51, ''Please check part 2 again.'')'));
CALL tst_run(43, 'BR8: teacher 4 does not teach the course of the thread',
    'BR8', CONCAT('INSERT INTO message (thread_id, message_no, author_id, body)
                   VALUES (', @tst_thread, ', 2, 4, ''Hello'')'));
CALL tst_run(44, 'Message: co-teacher 18 answers',
    'OK', CONCAT('INSERT INTO message (thread_id, message_no, author_id, body)
                  VALUES (', @tst_thread, ', 2, 18, ''Part 2 is now accepted.'')'));
CALL tst_run(45, 'Thread: teacher resolves it',
    'OK', CONCAT('UPDATE discussion_thread SET status = ''resolved'', resolved_at = NOW()
                  WHERE thread_id = ', @tst_thread));
CALL tst_run(46, 'BR13: no message in a resolved thread',
    'BR13', CONCAT('INSERT INTO message (thread_id, message_no, author_id, body)
                    VALUES (', @tst_thread, ', 3, 51, ''One more thing'')'));
CALL tst_run(47, 'Thread: a new thread may be opened once the old one is resolved',
    'OK', CONCAT('INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type)
                  VALUES (', @tst_grade, ', 51, ''Follow-up question'', ''question'')'));
CALL tst_run(48, 'BR13: the resolved thread cannot be reopened while another is open',
    'BR13', CONCAT('UPDATE discussion_thread SET status = ''open'', resolved_at = NULL
                    WHERE thread_id = ', @tst_thread));
CALL tst_run(49, 'BR7: the student of a thread cannot be changed',
    'BR7', CONCAT('UPDATE discussion_thread SET student_id = 52 WHERE thread_id = ', @tst_thread));

-- ---------------------------------------------------------------------
-- 7b. Discussion procedures (Phase 4): sp_open_thread, sp_post_message,
--     sp_thread_view, sp_student_threads
-- ---------------------------------------------------------------------

-- Sample results: student 21's threads and one thread with its messages.
CALL sp_student_threads(21);
CALL sp_thread_view(1, 21);

CALL tst_check(59, 'The four discussion procedures run with the privileges of their definer',
    (SELECT COUNT(*) FROM information_schema.routines
     WHERE routine_schema = DATABASE()
       AND routine_name IN ('sp_open_thread', 'sp_post_message', 'sp_thread_view', 'sp_student_threads')
       AND security_type = 'DEFINER') = 4);
CALL tst_run(60, 'sp_open_thread (BR7): student 52 cannot open a thread on student 51''s grade',
    'BR7', CONCAT('CALL sp_open_thread(52, ', @tst_grade, ', ''Question'', ''question'', ''Why?'')'));
CALL tst_run(61, 'sp_open_thread (BR13): the follow-up thread from test 47 is still open',
    'BR13', CONCAT('CALL sp_open_thread(51, ', @tst_grade, ', ''Question'', ''question'', ''Why?'')'));
CALL tst_check(62, 'sp_open_thread: a failed call leaves no thread behind (rollback)',
    (SELECT COUNT(*) FROM discussion_thread WHERE grade_id = @tst_grade) = 2);

UPDATE discussion_thread SET status = 'resolved', resolved_at = NOW()
WHERE grade_id = @tst_grade AND status = 'open';

CALL tst_run(63, 'sp_open_thread: an empty first message is rejected',
    'The first message must not be empty',
    CONCAT('CALL sp_open_thread(51, ', @tst_grade, ', ''Question'', ''question'', ''   '')'));
CALL tst_run(64, 'sp_open_thread: the owner opens a thread with its first message',
    'OK', CONCAT('CALL sp_open_thread(51, ', @tst_grade,
                 ', ''Part 3 feedback'', ''question'', ''Which part of 3 was missing?'')'));
SET @tst_thread2 = (SELECT MAX(thread_id) FROM discussion_thread WHERE grade_id = @tst_grade);
CALL tst_check(65, 'sp_open_thread: the thread is open and has message 1 by the student',
    (SELECT status = 'open' FROM discussion_thread WHERE thread_id = @tst_thread2)
    AND (SELECT COUNT(*) FROM message
         WHERE thread_id = @tst_thread2 AND message_no = 1 AND author_id = 51) = 1);
CALL tst_run(66, 'sp_post_message: co-teacher 18 answers',
    'OK', CONCAT('CALL sp_post_message(', @tst_thread2, ', 18, ''The diagram for part 3.'')'));
CALL tst_run(67, 'sp_post_message: the student writes again',
    'OK', CONCAT('CALL sp_post_message(', @tst_thread2, ', 51, ''Thank you.'')'));
CALL tst_check(68, 'sp_post_message (BR11): messages are numbered 1, 2, 3 in the thread',
    (SELECT GROUP_CONCAT(message_no ORDER BY message_no) FROM message
     WHERE thread_id = @tst_thread2) = '1,2,3');
CALL tst_run(69, 'sp_post_message (BR8): teacher 4 does not teach the course',
    'BR8', CONCAT('CALL sp_post_message(', @tst_thread2, ', 4, ''Hello'')'));
CALL tst_run(70, 'sp_post_message (BR8): another student cannot write',
    'BR8', CONCAT('CALL sp_post_message(', @tst_thread2, ', 52, ''Hello'')'));
CALL tst_run(71, 'sp_post_message: an empty message is rejected',
    'The message must not be empty', CONCAT('CALL sp_post_message(', @tst_thread2, ', 51, '''')'));
CALL tst_run(72, 'sp_post_message: a thread that does not exist is rejected',
    'Discussion thread does not exist', 'CALL sp_post_message(999999, 51, ''Hello'')');

UPDATE discussion_thread SET status = 'resolved', resolved_at = NOW()
WHERE thread_id = @tst_thread2;

CALL tst_run(73, 'sp_post_message (BR13): no message in a resolved thread',
    'BR13', CONCAT('CALL sp_post_message(', @tst_thread2, ', 51, ''One more thing'')'));
CALL tst_check(74, 'sp_post_message: the failed calls added no message',
    (SELECT COUNT(*) FROM message WHERE thread_id = @tst_thread2) = 3);

-- ---------------------------------------------------------------------
-- 8. Vote trigger (BR9)
-- ---------------------------------------------------------------------

CALL tst_run(50, 'Vote: student 51 votes in the open poll',
    'OK', 'INSERT INTO vote (student_id, poll_id, option_no) VALUES (51, 9001, 1)');
CALL tst_run(51, 'One vote per student per poll (primary key)',
    'Duplicate entry', 'INSERT INTO vote (student_id, poll_id, option_no) VALUES (51, 9001, 2)');
CALL tst_run(52, 'BR9: student 21 is not enrolled in course 16 (poll 16)',
    'BR9', 'INSERT INTO vote (student_id, poll_id, option_no) VALUES (21, 16, 1)');
CALL tst_run(53, 'BR9: poll 1 is closed',
    'BR9', 'INSERT INTO vote (student_id, poll_id, option_no) VALUES (24, 1, 1)');
CALL tst_check(54, 'v_poll_results shows the new vote',
    (SELECT vote_count = 1 FROM v_poll_results WHERE poll_id = 9001 AND option_no = 1));

-- ---------------------------------------------------------------------
-- 9. Clean-up: remove the fixtures and everything the tests created
-- ---------------------------------------------------------------------

DELETE m FROM message m
JOIN discussion_thread t ON t.thread_id = m.thread_id
JOIN grade g ON g.grade_id = t.grade_id
WHERE g.assignment_id = 9001;

DELETE t FROM discussion_thread t
JOIN grade g ON g.grade_id = t.grade_id
WHERE g.assignment_id = 9001;

DELETE au FROM grade_audit au
JOIN grade g ON g.grade_id = au.grade_id
WHERE g.assignment_id = 9001;

DELETE FROM grade WHERE assignment_id = 9001;
DELETE FROM assignment WHERE assignment_id = 9001;   -- cascades to its submissions
DELETE FROM poll WHERE poll_id = 9001;               -- cascades to options and votes
DELETE FROM course WHERE course_code LIKE 'ZZ 9%';   -- cascades to teaches

CALL tst_check(55, 'Clean-up: every table has the same row count as before the tests',
    (SELECT COUNT(*) FROM tst_counts_before b
     WHERE b.row_count <> CASE b.table_name
         WHEN 'submission'        THEN (SELECT COUNT(*) FROM submission)
         WHEN 'grade'             THEN (SELECT COUNT(*) FROM grade)
         WHEN 'grade_audit'       THEN (SELECT COUNT(*) FROM grade_audit)
         WHEN 'discussion_thread' THEN (SELECT COUNT(*) FROM discussion_thread)
         WHEN 'message'           THEN (SELECT COUNT(*) FROM message)
         WHEN 'assignment'        THEN (SELECT COUNT(*) FROM assignment)
         WHEN 'poll'              THEN (SELECT COUNT(*) FROM poll)
         WHEN 'poll_option'       THEN (SELECT COUNT(*) FROM poll_option)
         WHEN 'vote'              THEN (SELECT COUNT(*) FROM vote)
         WHEN 'course'            THEN (SELECT COUNT(*) FROM course)
         WHEN 'teaches'           THEN (SELECT COUNT(*) FROM teaches)
     END) = 0);

-- ---------------------------------------------------------------------
-- 10. Results
-- ---------------------------------------------------------------------

SELECT test_no, outcome, test, expected, got
FROM tst_result
ORDER BY test_no;

SELECT COUNT(*)                   AS tests,
       SUM(outcome = 'PASS')      AS passed,
       SUM(outcome = 'FAIL')      AS failed
FROM tst_result;

DROP PROCEDURE IF EXISTS tst_run;
DROP PROCEDURE IF EXISTS tst_check;
DROP TEMPORARY TABLE IF EXISTS tst_result;
DROP TEMPORARY TABLE IF EXISTS tst_counts_before;
SET SESSION sql_safe_updates = @tst_old_safe_updates;
