-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 03_queries.sql : 15 numbered queries
--
-- Run after 01_schema.sql and 02_data.sql. Every query only reads data.
-- Each query has a one-line description of the question it answers and
-- returns a non-empty result on the sample data.
--
-- Required coverage:
--   multi-table join ........ Q1-Q3      outer join ............ Q4-Q5
--   GROUP BY with HAVING .... Q8-Q9      nested / correlated ... Q10-Q11
--   NOT EXISTS .............. Q12        set operation (UNION) . Q13
--   WITH (CTE) .............. Q14        free choice ........... Q6, Q7, Q15
-- Relational-algebra translations of Q1, Q9 and Q12 are in
-- docs/relational_algebra.md.
--
-- The sample data describes early December 2026. Queries about upcoming
-- deadlines compare with @ref_date instead of NOW(), so the results do
-- not change with the day the script is run.
-- =====================================================================

USE se2230_course_management;

SET @ref_date = '2026-12-03 12:00:00';

-- ---------------------------------------------------------------------
-- Q1 (multi-table join)
-- Which score did each student get on each graded assignment of
-- SE 2230 in 2026-2027 Fall?
-- ---------------------------------------------------------------------
SELECT u.first_name,
       u.last_name,
       a.title      AS assignment,
       g.score,
       a.max_points
FROM course c
JOIN assignment a ON a.course_id = c.course_id
JOIN submission s ON s.assignment_id = a.assignment_id
JOIN grade g      ON g.assignment_id = s.assignment_id
                 AND g.submission_no = s.submission_no
JOIN app_user u   ON u.user_id = s.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
ORDER BY a.title, u.last_name, u.first_name;

-- ---------------------------------------------------------------------
-- Q2 (multi-table join)
-- Which teachers teach which courses in 2026-2027 Fall?
-- ---------------------------------------------------------------------
SELECT c.course_code,
       c.course_name,
       t.title,
       u.first_name,
       u.last_name,
       t.department
FROM course c
JOIN teaches th ON th.course_id = c.course_id
JOIN teacher t  ON t.user_id = th.teacher_id
JOIN app_user u ON u.user_id = t.user_id
WHERE c.semester = '2026-2027 Fall'
ORDER BY c.course_code, u.last_name;

-- ---------------------------------------------------------------------
-- Q3 (multi-table join)
-- What has been written in the grade discussions that are still open,
-- and by whom?
-- ---------------------------------------------------------------------
SELECT t.thread_id,
       t.subject,
       m.message_no,
       CONCAT(u.first_name, ' ', u.last_name)               AS author,
       IF(u.user_type = 'S', 'student', 'teacher')          AS author_role,
       m.sent_at
FROM discussion_thread t
JOIN message m  ON m.thread_id = t.thread_id
JOIN app_user u ON u.user_id = m.author_id
WHERE t.status = 'open'
ORDER BY t.thread_id, m.message_no;

-- ---------------------------------------------------------------------
-- Q4 (outer join)
-- For every student enrolled in SE 2230 in 2026-2027 Fall, when did they
-- submit "SQL Queries Homework" and what score did they get, including
-- students who did not submit and submissions not graded yet?
-- ---------------------------------------------------------------------
SELECT st.student_no,
       u.first_name,
       u.last_name,
       s.submitted_at,
       g.score
FROM course c
JOIN assignment a ON a.course_id = c.course_id
                 AND a.title = 'SQL Queries Homework'
JOIN enrollment e ON e.course_id = c.course_id
JOIN student st   ON st.user_id = e.student_id
JOIN app_user u   ON u.user_id = e.student_id
LEFT JOIN submission s ON s.assignment_id = a.assignment_id
                      AND s.student_id = e.student_id
LEFT JOIN grade g      ON g.assignment_id = s.assignment_id
                      AND g.submission_no = s.submission_no
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
ORDER BY st.student_no;

-- ---------------------------------------------------------------------
-- Q5 (outer join)
-- How many polls has each teacher created, including teachers who have
-- created none?
-- ---------------------------------------------------------------------
SELECT t.title,
       u.first_name,
       u.last_name,
       COUNT(p.poll_id) AS polls_created
FROM teacher t
JOIN app_user u  ON u.user_id = t.user_id
LEFT JOIN poll p ON p.created_by = t.user_id
GROUP BY t.user_id, t.title, u.first_name, u.last_name
ORDER BY polls_created DESC, u.last_name;

-- ---------------------------------------------------------------------
-- Q6 (free choice: use case 6, student view)
-- Which assignments with an upcoming deadline has student 20230001 not
-- submitted yet, and how many days are left?
-- ---------------------------------------------------------------------
SELECT c.course_code,
       a.title                           AS assignment,
       a.due_date,
       DATEDIFF(a.due_date, @ref_date)   AS days_left
FROM student st
JOIN enrollment e ON e.student_id = st.user_id
JOIN course c     ON c.course_id = e.course_id
JOIN assignment a ON a.course_id = e.course_id
LEFT JOIN submission s ON s.assignment_id = a.assignment_id
                      AND s.student_id = st.user_id
WHERE st.student_no = '20230001'
  AND a.due_date > @ref_date
  AND s.assignment_id IS NULL
ORDER BY a.due_date;

-- ---------------------------------------------------------------------
-- Q7 (free choice: window function)
-- Who are the ten students with the highest total score in SE 2230 in
-- 2026-2027 Fall, and what is their rank?
-- ---------------------------------------------------------------------
SELECT RANK() OVER (ORDER BY SUM(g.score) DESC) AS class_rank,
       u.first_name,
       u.last_name,
       SUM(g.score)                             AS total_score,
       COUNT(*)                                 AS graded_assignments
FROM course c
JOIN assignment a ON a.course_id = c.course_id
JOIN grade g      ON g.assignment_id = a.assignment_id
JOIN submission s ON s.assignment_id = g.assignment_id
                 AND s.submission_no = g.submission_no
JOIN app_user u   ON u.user_id = s.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
GROUP BY s.student_id, u.first_name, u.last_name
ORDER BY class_rank, u.last_name
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q8 (GROUP BY with HAVING)
-- Which assignments with at least 3 grades have an average score below
-- 77 % of their maximum points?
-- ---------------------------------------------------------------------
SELECT c.course_code,
       c.semester,
       a.title                   AS assignment,
       a.max_points,
       COUNT(*)                  AS graded,
       ROUND(AVG(g.score), 2)    AS average_score
FROM assignment a
JOIN course c ON c.course_id = a.course_id
JOIN grade g  ON g.assignment_id = a.assignment_id
GROUP BY a.assignment_id, c.course_code, c.semester, a.title, a.max_points
HAVING COUNT(*) >= 3
   AND AVG(g.score) < 0.77 * a.max_points
ORDER BY AVG(g.score) / a.max_points;

-- ---------------------------------------------------------------------
-- Q9 (GROUP BY with HAVING)
-- Which course offerings have at least 10 enrolled students, and how
-- many students does each have?
-- ---------------------------------------------------------------------
SELECT c.course_code,
       c.course_name,
       c.semester,
       COUNT(*) AS enrolled_students
FROM course c
JOIN enrollment e ON e.course_id = c.course_id
GROUP BY c.course_id, c.course_code, c.course_name, c.semester
HAVING COUNT(*) >= 10
ORDER BY enrolled_students DESC, c.semester DESC, c.course_code;

-- ---------------------------------------------------------------------
-- Q10 (correlated subquery)
-- Which students scored above the average of the same assignment in
-- SE 2230 in 2026-2027 Fall?
-- ---------------------------------------------------------------------
SELECT a.title AS assignment,
       u.first_name,
       u.last_name,
       g.score
FROM grade g
JOIN assignment a ON a.assignment_id = g.assignment_id
JOIN course c     ON c.course_id = a.course_id
JOIN submission s ON s.assignment_id = g.assignment_id
                 AND s.submission_no = g.submission_no
JOIN app_user u   ON u.user_id = s.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
  AND g.score > (SELECT AVG(g2.score)
                 FROM grade g2
                 WHERE g2.assignment_id = g.assignment_id)
ORDER BY a.title, g.score DESC, u.last_name;

-- ---------------------------------------------------------------------
-- Q11 (nested subquery)
-- Which students have opened at least one regrade request?
-- ---------------------------------------------------------------------
SELECT st.student_no,
       u.first_name,
       u.last_name
FROM student st
JOIN app_user u ON u.user_id = st.user_id
WHERE st.user_id IN (SELECT t.student_id
                     FROM discussion_thread t
                     WHERE t.thread_type = 'regrade_request')
ORDER BY st.student_no;

-- ---------------------------------------------------------------------
-- Q12 (NOT EXISTS)
-- Which students enrolled in SE 2230 in 2026-2027 Fall have not
-- submitted any assignment of that course?
-- ---------------------------------------------------------------------
SELECT st.student_no,
       u.first_name,
       u.last_name
FROM course c
JOIN enrollment e ON e.course_id = c.course_id
JOIN student st   ON st.user_id = e.student_id
JOIN app_user u   ON u.user_id = e.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
  AND NOT EXISTS (SELECT 1
                  FROM submission s
                  JOIN assignment a ON a.assignment_id = s.assignment_id
                  WHERE a.course_id = c.course_id
                    AND s.student_id = e.student_id)
ORDER BY st.student_no;

-- ---------------------------------------------------------------------
-- Q13 (set operation: UNION)
-- Which users have taken part in grade discussions, either as a student
-- who opened a thread or as a teacher who replied?
-- ---------------------------------------------------------------------
SELECT u.user_id,
       u.first_name,
       u.last_name,
       p.role
FROM (SELECT t.student_id AS user_id, 'student' AS role
      FROM discussion_thread t
      UNION
      SELECT m.author_id, 'teacher'
      FROM message m
      JOIN teacher te ON te.user_id = m.author_id) AS p
JOIN app_user u ON u.user_id = p.user_id
ORDER BY p.role DESC, u.user_id;

-- ---------------------------------------------------------------------
-- Q14 (WITH / CTE)
-- Which students in SE 2230 in 2026-2027 Fall are above the class
-- average, measured as the percentage of points earned on graded work?
-- ---------------------------------------------------------------------
WITH student_totals AS (
    SELECT a.course_id,
           s.student_id,
           100 * SUM(g.score) / SUM(a.max_points) AS percentage
    FROM grade g
    JOIN submission s ON s.assignment_id = g.assignment_id
                     AND s.submission_no = g.submission_no
    JOIN assignment a ON a.assignment_id = g.assignment_id
    GROUP BY a.course_id, s.student_id
),
course_averages AS (
    SELECT course_id, AVG(percentage) AS average_percentage
    FROM student_totals
    GROUP BY course_id
)
SELECT u.first_name,
       u.last_name,
       ROUND(st.percentage, 1)          AS percentage,
       ROUND(ca.average_percentage, 1)  AS class_average
FROM student_totals st
JOIN course_averages ca ON ca.course_id = st.course_id
JOIN course c           ON c.course_id = st.course_id
JOIN app_user u         ON u.user_id = st.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
  AND st.percentage > ca.average_percentage
ORDER BY st.percentage DESC, u.last_name;

-- ---------------------------------------------------------------------
-- Q15 (free choice: use case 3, teacher view)
-- How many submissions are still waiting for a grade for each teacher
-- who published the assignment?
-- ---------------------------------------------------------------------
SELECT t.title,
       u.first_name,
       u.last_name,
       COUNT(*) AS ungraded_submissions
FROM submission s
JOIN assignment a ON a.assignment_id = s.assignment_id
JOIN teacher t    ON t.user_id = a.published_by
JOIN app_user u   ON u.user_id = t.user_id
LEFT JOIN grade g ON g.assignment_id = s.assignment_id
                 AND g.submission_no = s.submission_no
WHERE g.grade_id IS NULL
GROUP BY t.user_id, t.title, u.first_name, u.last_name
ORDER BY ungraded_submissions DESC, u.last_name;
