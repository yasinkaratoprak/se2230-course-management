-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 07_index.sql : optional bonus, index with a before/after EXPLAIN
--
-- Run after 01_schema.sql and 02_data.sql (and, in numeric order, after
-- 03-06). The script can be run again: it drops the index first if it
-- already exists.
--
-- Table: submission, the table with more than 200 rows (288 in the
-- sample data).
-- Query: "which submissions came in after a given moment", used for the
-- recent-activity view of use case 2 (late-term submissions). The
-- primary key (assignment_id, submission_no) and the unique key
-- (assignment_id, student_id) both start with assignment_id, so neither
-- helps a filter on submitted_at alone: without an index MySQL reads
-- every row of the table.
-- =====================================================================

USE se2230_course_management;

-- Drop the index if an earlier run created it, so that "before" really
-- is without the index. MySQL 8 has no DROP INDEX IF EXISTS.
SET @drop_index = (
    SELECT IF(COUNT(*) > 0,
              'DROP INDEX idx_submission_submitted_at ON submission',
              'DO 0')
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND table_name   = 'submission'
      AND index_name   = 'idx_submission_submitted_at'
);
PREPARE stmt FROM @drop_index;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Fresh statistics, so the optimizer sees the real row count.
ANALYZE TABLE submission;

-- ---------------------------------------------------------------------
-- 1. Before: no index on submitted_at
--    Expected: type = ALL (full table scan), key = NULL,
--    rows = every row of the table.
-- ---------------------------------------------------------------------
EXPLAIN
SELECT *
FROM submission
WHERE submitted_at >= '2026-11-10 00:00:00';

-- ---------------------------------------------------------------------
-- 2. The index
-- ---------------------------------------------------------------------
CREATE INDEX idx_submission_submitted_at ON submission (submitted_at);

ANALYZE TABLE submission;

-- ---------------------------------------------------------------------
-- 3. After: the same query uses the index
--    Expected: type = range, key = idx_submission_submitted_at,
--    rows = only the matching rows.
-- ---------------------------------------------------------------------
EXPLAIN
SELECT *
FROM submission
WHERE submitted_at >= '2026-11-10 00:00:00';

-- The rows the query returns (the same with and without the index).
SELECT assignment_id, submission_no, student_id, submitted_at
FROM submission
WHERE submitted_at >= '2026-11-10 00:00:00'
ORDER BY submitted_at;
