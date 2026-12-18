-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 05_roles.sql : least-privilege roles, users and grants
--
-- Run after 01_schema.sql, 02_data.sql and 04_objects.sql as root (or
-- an account with CREATE USER, CREATE ROLE and GRANT OPTION).
--
-- Design summary (least privilege):
--   * Neither role has any privilege on app_user, protecting email and
--     password_hash. Both read users through v_public_user (definer view).
--   * Both roles may execute sp_login (definer procedure), which checks
--     an e-mail address and password hash for the web login without
--     returning either column (Phase 4).
--   * student_role:
--       - reads course/assignment/poll data
--       - no SELECT on submission or grade: one database user serves every
--         student, so a direct SELECT would show every student's work and
--         grades. The student's own submissions, grades and feedback come
--         from sp_student_work (definer procedure, filtered by student id)
--       - submits/updates assignments only through sp_submit_assignment
--       - no privilege on discussion_thread or message (other students'
--         regrade requests); opens, reads and answers its own threads only
--         through sp_open_thread, sp_thread_view, sp_post_message and
--         sp_student_threads (definer procedures)
--       - casts votes via INSERT on vote only (BR14: no UPDATE/DELETE)
--       - reads v_public_user, v_upcoming_deadlines, v_poll_results
--       - cannot write to grade, read grade_audit, or read v_class_grades
--   * teacher_role:
--       - manages courses, teaches links, enrollments and assignments
--       - creates/updates grades (no DELETE) and reads grade_audit
--       - reads and resolves discussion threads (UPDATE) and posts
--         messages through sp_post_message (next message_no, BR11)
--       - creates polls and poll options (no vote INSERT/UPDATE/DELETE;
--         enforces BR14)
--       - reads v_public_user, v_class_grades, v_poll_results and executes
--         fn_course_average
--       - cannot execute student submission routine sp_submit_assignment
--
-- Passwords below are local test placeholders; replace them before any
-- non-local deployment (keep real credentials in .env, never in Git).
-- =====================================================================

USE se2230_course_management;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. Roles and test users (idempotent)
-- ---------------------------------------------------------------------

DROP USER IF EXISTS 'student_user'@'localhost';
DROP USER IF EXISTS 'teacher_user'@'localhost';

DROP ROLE IF EXISTS 'student_role';
DROP ROLE IF EXISTS 'teacher_role';

CREATE ROLE 'student_role';
CREATE ROLE 'teacher_role';

-- ---------------------------------------------------------------------
-- 2. Grants for student_role
-- ---------------------------------------------------------------------
-- No privileges on app_user (sensitive columns) or grade_audit.
-- No SELECT on submission or grade (other students' work and grades);
-- sp_student_work returns the signed-in student's own rows. No privilege
-- on discussion_thread or message; the discussion procedures do the work.
-- No INSERT/UPDATE/DELETE on grade, course, assignment, poll, etc.
-- No UPDATE/DELETE on vote (BR14).

GRANT SELECT ON se2230_course_management.student            TO 'student_role';
GRANT SELECT ON se2230_course_management.teacher            TO 'student_role';
GRANT SELECT ON se2230_course_management.course             TO 'student_role';
GRANT SELECT ON se2230_course_management.teaches            TO 'student_role';
GRANT SELECT ON se2230_course_management.enrollment         TO 'student_role';
GRANT SELECT ON se2230_course_management.assignment         TO 'student_role';
GRANT SELECT ON se2230_course_management.poll               TO 'student_role';
GRANT SELECT ON se2230_course_management.poll_option        TO 'student_role';

GRANT SELECT, INSERT ON se2230_course_management.vote              TO 'student_role';

-- Definer views and stored procedure
GRANT SELECT ON se2230_course_management.v_public_user        TO 'student_role';
GRANT SELECT ON se2230_course_management.v_upcoming_deadlines TO 'student_role';
GRANT SELECT ON se2230_course_management.v_poll_results       TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_submit_assignment TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_login             TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_student_work      TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_open_thread       TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_post_message      TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_thread_view       TO 'student_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_student_threads   TO 'student_role';

-- ---------------------------------------------------------------------
-- 3. Grants for teacher_role
-- ---------------------------------------------------------------------
-- No privileges on app_user (sensitive columns).
-- No DELETE on grade or grade_audit; no UPDATE/DELETE on vote (BR14).
-- No INSERT on course or teaches: a teacher creates a course only through
-- sp_create_course, which also makes them its teacher (BR12), so nobody
-- can add themselves to someone else's course.

GRANT SELECT                 ON se2230_course_management.student      TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.teacher      TO 'teacher_role';
GRANT SELECT, UPDATE         ON se2230_course_management.course       TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.teaches      TO 'teacher_role';
GRANT SELECT, INSERT, DELETE ON se2230_course_management.enrollment   TO 'teacher_role';
GRANT SELECT, INSERT, UPDATE ON se2230_course_management.assignment   TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.submission   TO 'teacher_role';
GRANT SELECT, INSERT, UPDATE ON se2230_course_management.grade        TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.grade_audit  TO 'teacher_role';
GRANT SELECT, UPDATE         ON se2230_course_management.discussion_thread TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.message      TO 'teacher_role';
GRANT SELECT, INSERT, UPDATE ON se2230_course_management.poll         TO 'teacher_role';
GRANT SELECT, INSERT         ON se2230_course_management.poll_option  TO 'teacher_role';
GRANT SELECT                 ON se2230_course_management.vote         TO 'teacher_role';

-- Definer views and function
GRANT SELECT  ON se2230_course_management.v_public_user  TO 'teacher_role';
GRANT SELECT  ON se2230_course_management.v_class_grades TO 'teacher_role';
GRANT SELECT  ON se2230_course_management.v_poll_results TO 'teacher_role';
GRANT EXECUTE ON FUNCTION se2230_course_management.fn_course_average TO 'teacher_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_login TO 'teacher_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_post_message TO 'teacher_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_thread_view  TO 'teacher_role';
GRANT EXECUTE ON PROCEDURE se2230_course_management.sp_create_course TO 'teacher_role';

-- ---------------------------------------------------------------------
-- 4. Create users, assign roles and set default roles
-- ---------------------------------------------------------------------

-- The two passwords below are placeholders for a local test server, the
-- same ones as in .env.example. Each person can set their own after this
-- script (ALTER USER ... IDENTIFIED BY '<new password>') and must then put
-- the same values in .env as STUDENT_DB_PASSWORD and TEACHER_DB_PASSWORD.
CREATE USER 'student_user'@'localhost' IDENTIFIED BY 'change_me_student';
CREATE USER 'teacher_user'@'localhost' IDENTIFIED BY 'change_me_teacher';

GRANT 'student_role' TO 'student_user'@'localhost';
GRANT 'teacher_role' TO 'teacher_user'@'localhost';

SET DEFAULT ROLE 'student_role' TO 'student_user'@'localhost';
SET DEFAULT ROLE 'teacher_role' TO 'teacher_user'@'localhost';

-- ---------------------------------------------------------------------
-- 5. Inspect effective role grants
-- ---------------------------------------------------------------------

SHOW GRANTS FOR 'student_user'@'localhost' USING 'student_role';
SHOW GRANTS FOR 'teacher_user'@'localhost' USING 'teacher_role';
