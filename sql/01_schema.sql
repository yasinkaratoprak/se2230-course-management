-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 01_schema.sql : database and tables with all declarative constraints
--
-- Requires MySQL 8.0.16 or newer (CHECK constraints are enforced).
-- Rebuilds the database from scratch: run this file first, then the
-- remaining scripts in numeric order.
--
-- Mapping notes and the BCNF assessment are in docs/relational_schema.md.
-- Rules that need data from another table (deadlines, enrollment checks,
-- score <= max_points, ...) cannot be CHECK constraints; they are listed
-- there and will be enforced by triggers in 04_objects.sql (Phase 3).
-- =====================================================================

DROP DATABASE IF EXISTS se2230_course_management;
CREATE DATABASE se2230_course_management
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;
USE se2230_course_management;

-- ---------------------------------------------------------------------
-- USER and its disjoint, total specialization into STUDENT and TEACHER
-- ---------------------------------------------------------------------
-- user_type is the discriminator of the specialization. Each subtype
-- table repeats it with a fixed value and references (user_id, user_type),
-- so one user can never appear in both subtypes (disjointness).

CREATE TABLE app_user (
    user_id        INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    user_type      CHAR(1)       NOT NULL,
    email          VARCHAR(255)  NOT NULL,
    password_hash  VARCHAR(255)  NOT NULL,
    first_name     VARCHAR(50)   NOT NULL,   -- full_name (composite)
    last_name      VARCHAR(50)   NOT NULL,   -- full_name (composite)
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_app_user            PRIMARY KEY (user_id),
    CONSTRAINT uq_app_user_email      UNIQUE (email),
    CONSTRAINT uq_app_user_id_type    UNIQUE (user_id, user_type),
    CONSTRAINT ck_app_user_type       CHECK (user_type IN ('S', 'T')),
    CONSTRAINT ck_app_user_email      CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT ck_app_user_first_name CHECK (CHAR_LENGTH(TRIM(first_name)) > 0),
    CONSTRAINT ck_app_user_last_name  CHECK (CHAR_LENGTH(TRIM(last_name)) > 0)
);

CREATE TABLE student (
    user_id          INT UNSIGNED  NOT NULL,
    user_type        CHAR(1)       NOT NULL DEFAULT 'S',
    student_no       VARCHAR(20)   NOT NULL,
    enrollment_year  SMALLINT      NOT NULL,
    CONSTRAINT pk_student             PRIMARY KEY (user_id),
    CONSTRAINT uq_student_no          UNIQUE (student_no),
    CONSTRAINT fk_student_user        FOREIGN KEY (user_id, user_type)
                                      REFERENCES app_user (user_id, user_type),
    CONSTRAINT ck_student_type        CHECK (user_type = 'S'),
    CONSTRAINT ck_student_no          CHECK (student_no REGEXP '^[0-9]{6,20}$'),
    CONSTRAINT ck_student_year        CHECK (enrollment_year BETWEEN 2000 AND 2100)
);

CREATE TABLE teacher (
    user_id     INT UNSIGNED  NOT NULL,
    user_type   CHAR(1)       NOT NULL DEFAULT 'T',
    title       VARCHAR(30)   NOT NULL,
    department  VARCHAR(100)  NOT NULL,
    CONSTRAINT pk_teacher             PRIMARY KEY (user_id),
    CONSTRAINT fk_teacher_user        FOREIGN KEY (user_id, user_type)
                                      REFERENCES app_user (user_id, user_type),
    CONSTRAINT ck_teacher_type        CHECK (user_type = 'T'),
    CONSTRAINT ck_teacher_title       CHECK (title IN ('Prof. Dr.', 'Assoc. Prof. Dr.',
                                                       'Asst. Prof. Dr.', 'Dr.',
                                                       'Lecturer', 'Research Assistant')),
    CONSTRAINT ck_teacher_department  CHECK (CHAR_LENGTH(TRIM(department)) > 0)
);

-- ---------------------------------------------------------------------
-- COURSE, TEACHES (M:N) and ENROLLS (M:N with enrolled_at)
-- ---------------------------------------------------------------------
-- A course row is one offering of a course in one semester, so the same
-- course_code appears once per semester.

CREATE TABLE course (
    course_id    INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    course_code  VARCHAR(10)   NOT NULL,
    course_name  VARCHAR(100)  NOT NULL,
    semester     VARCHAR(20)   NOT NULL,
    CONSTRAINT pk_course              PRIMARY KEY (course_id),
    CONSTRAINT uq_course_offering     UNIQUE (course_code, semester),
    CONSTRAINT ck_course_code         CHECK (course_code REGEXP '^[A-Z]{2,4} [0-9]{3,4}$'),
    CONSTRAINT ck_course_name         CHECK (CHAR_LENGTH(TRIM(course_name)) > 0),
    CONSTRAINT ck_course_semester     CHECK (semester REGEXP '^[0-9]{4}-[0-9]{4} (Fall|Spring|Summer)$')
);

CREATE TABLE teaches (
    teacher_id  INT UNSIGNED  NOT NULL,
    course_id   INT UNSIGNED  NOT NULL,
    CONSTRAINT pk_teaches             PRIMARY KEY (teacher_id, course_id),
    CONSTRAINT fk_teaches_teacher     FOREIGN KEY (teacher_id) REFERENCES teacher (user_id),
    CONSTRAINT fk_teaches_course      FOREIGN KEY (course_id)  REFERENCES course (course_id)
                                      ON DELETE CASCADE
);

CREATE TABLE enrollment (
    student_id   INT UNSIGNED  NOT NULL,
    course_id    INT UNSIGNED  NOT NULL,
    enrolled_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_enrollment          PRIMARY KEY (student_id, course_id),
    CONSTRAINT fk_enrollment_student  FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT fk_enrollment_course   FOREIGN KEY (course_id)  REFERENCES course (course_id)
                                      ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- ASSIGNMENT (HAS: course 1:N, PUBLISHES: teacher 1:N)
-- ---------------------------------------------------------------------
-- fk_assignment_teaches makes the publisher a teacher of the course.

CREATE TABLE assignment (
    assignment_id  INT UNSIGNED   NOT NULL AUTO_INCREMENT,
    course_id      INT UNSIGNED   NOT NULL,
    published_by   INT UNSIGNED   NOT NULL,
    title          VARCHAR(150)   NOT NULL,
    description    TEXT           NULL,
    due_date       DATETIME       NOT NULL,
    max_points     DECIMAL(6,2)   NOT NULL,
    published_at   DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_assignment            PRIMARY KEY (assignment_id),
    CONSTRAINT uq_assignment_title      UNIQUE (course_id, title),
    CONSTRAINT fk_assignment_course     FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT fk_assignment_publisher  FOREIGN KEY (published_by) REFERENCES teacher (user_id),
    CONSTRAINT fk_assignment_teaches    FOREIGN KEY (published_by, course_id)
                                        REFERENCES teaches (teacher_id, course_id),
    CONSTRAINT ck_assignment_title      CHECK (CHAR_LENGTH(TRIM(title)) > 0),
    CONSTRAINT ck_assignment_points     CHECK (max_points > 0),
    CONSTRAINT ck_assignment_due        CHECK (due_date > published_at)
);

-- ---------------------------------------------------------------------
-- SUBMISSION: weak entity owned by ASSIGNMENT (SUBMISSION_OF),
-- partial key submission_no; SUBMITS: student 1:N
-- ---------------------------------------------------------------------
-- uq_submission_student gives each student at most one submission per
-- assignment; resubmission updates the same row.

CREATE TABLE submission (
    assignment_id  INT UNSIGNED       NOT NULL,
    submission_no  SMALLINT UNSIGNED  NOT NULL,
    student_id     INT UNSIGNED       NOT NULL,
    content        TEXT               NULL,
    file_url       VARCHAR(500)       NULL,
    submitted_at   DATETIME           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME           NULL,
    CONSTRAINT pk_submission             PRIMARY KEY (assignment_id, submission_no),
    CONSTRAINT uq_submission_student     UNIQUE (assignment_id, student_id),
    CONSTRAINT fk_submission_assignment  FOREIGN KEY (assignment_id)
                                         REFERENCES assignment (assignment_id)
                                         ON DELETE CASCADE,
    CONSTRAINT fk_submission_student     FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT ck_submission_no          CHECK (submission_no >= 1),
    CONSTRAINT ck_submission_has_work    CHECK (content IS NOT NULL OR file_url IS NOT NULL),
    CONSTRAINT ck_submission_url         CHECK (file_url IS NULL OR file_url REGEXP '^https?://'),
    CONSTRAINT ck_submission_updated     CHECK (updated_at IS NULL OR updated_at >= submitted_at)
);

-- ---------------------------------------------------------------------
-- GRADE: RECEIVES (submission 1:1, optional for submission, total for
-- grade) and GIVES (teacher 1:N)
-- ---------------------------------------------------------------------
-- uq_grade_submission turns the FK into a 1:1 link: a submission has at
-- most one grade, and every grade belongs to exactly one submission.

CREATE TABLE grade (
    grade_id       INT UNSIGNED       NOT NULL AUTO_INCREMENT,
    assignment_id  INT UNSIGNED       NOT NULL,
    submission_no  SMALLINT UNSIGNED  NOT NULL,
    teacher_id     INT UNSIGNED       NOT NULL,
    score          DECIMAL(6,2)       NOT NULL,
    feedback       TEXT               NULL,
    graded_at      DATETIME           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME           NULL,
    CONSTRAINT pk_grade               PRIMARY KEY (grade_id),
    CONSTRAINT uq_grade_submission    UNIQUE (assignment_id, submission_no),
    CONSTRAINT fk_grade_submission    FOREIGN KEY (assignment_id, submission_no)
                                      REFERENCES submission (assignment_id, submission_no),
    CONSTRAINT fk_grade_teacher       FOREIGN KEY (teacher_id) REFERENCES teacher (user_id),
    CONSTRAINT ck_grade_score         CHECK (score >= 0),
    CONSTRAINT ck_grade_updated       CHECK (updated_at IS NULL OR updated_at >= graded_at)
);

-- ---------------------------------------------------------------------
-- DISCUSSION_THREAD: ABOUT (grade 1:N), OPENS (student 1:N)
-- ---------------------------------------------------------------------

CREATE TABLE discussion_thread (
    thread_id    INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    grade_id     INT UNSIGNED  NOT NULL,
    student_id   INT UNSIGNED  NOT NULL,
    subject      VARCHAR(150)  NOT NULL,
    thread_type  VARCHAR(20)   NOT NULL,
    status       VARCHAR(10)   NOT NULL DEFAULT 'open',
    opened_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at  DATETIME      NULL,
    CONSTRAINT pk_discussion_thread   PRIMARY KEY (thread_id),
    CONSTRAINT fk_thread_grade        FOREIGN KEY (grade_id) REFERENCES grade (grade_id),
    CONSTRAINT fk_thread_student      FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT ck_thread_subject      CHECK (CHAR_LENGTH(TRIM(subject)) > 0),
    CONSTRAINT ck_thread_type         CHECK (thread_type IN ('question', 'regrade_request')),
    CONSTRAINT ck_thread_status       CHECK (status IN ('open', 'resolved')),
    CONSTRAINT ck_thread_resolution   CHECK ((status = 'open'     AND resolved_at IS NULL)
                                          OR (status = 'resolved' AND resolved_at IS NOT NULL
                                                                  AND resolved_at >= opened_at))
);

-- ---------------------------------------------------------------------
-- MESSAGE: weak entity owned by DISCUSSION_THREAD (CONTAINS),
-- partial key message_no; WRITES: user 1:N
-- ---------------------------------------------------------------------

CREATE TABLE message (
    thread_id   INT UNSIGNED       NOT NULL,
    message_no  SMALLINT UNSIGNED  NOT NULL,
    author_id   INT UNSIGNED       NOT NULL,
    body        TEXT               NOT NULL,
    sent_at     DATETIME           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_message             PRIMARY KEY (thread_id, message_no),
    CONSTRAINT fk_message_thread      FOREIGN KEY (thread_id)
                                      REFERENCES discussion_thread (thread_id)
                                      ON DELETE CASCADE,
    CONSTRAINT fk_message_author      FOREIGN KEY (author_id) REFERENCES app_user (user_id),
    CONSTRAINT ck_message_no          CHECK (message_no >= 1),
    CONSTRAINT ck_message_body        CHECK (CHAR_LENGTH(TRIM(body)) > 0)
);

-- ---------------------------------------------------------------------
-- POLL: INCLUDES (course 1:N), CREATES (teacher 1:N)
-- ---------------------------------------------------------------------
-- fk_poll_teaches makes the creator a teacher of the course.

CREATE TABLE poll (
    poll_id     INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    course_id   INT UNSIGNED  NOT NULL,
    created_by  INT UNSIGNED  NOT NULL,
    question    VARCHAR(255)  NOT NULL,
    created_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closes_at   DATETIME      NOT NULL,
    CONSTRAINT pk_poll                PRIMARY KEY (poll_id),
    CONSTRAINT fk_poll_course         FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT fk_poll_creator        FOREIGN KEY (created_by) REFERENCES teacher (user_id),
    CONSTRAINT fk_poll_teaches        FOREIGN KEY (created_by, course_id)
                                      REFERENCES teaches (teacher_id, course_id),
    CONSTRAINT ck_poll_question       CHECK (CHAR_LENGTH(TRIM(question)) > 0),
    CONSTRAINT ck_poll_closes         CHECK (closes_at > created_at)
);

-- ---------------------------------------------------------------------
-- POLL_OPTION: weak entity owned by POLL (HAS_OPTION), partial key
-- option_no. vote_count is a derived attribute: it is computed from the
-- vote table (Phase 3 view) and not stored.
-- ---------------------------------------------------------------------

CREATE TABLE poll_option (
    poll_id      INT UNSIGNED      NOT NULL,
    option_no    TINYINT UNSIGNED  NOT NULL,
    option_text  VARCHAR(255)      NOT NULL,
    CONSTRAINT pk_poll_option         PRIMARY KEY (poll_id, option_no),
    CONSTRAINT uq_poll_option_text    UNIQUE (poll_id, option_text),
    CONSTRAINT fk_poll_option_poll    FOREIGN KEY (poll_id) REFERENCES poll (poll_id)
                                      ON DELETE CASCADE,
    CONSTRAINT ck_poll_option_no      CHECK (option_no >= 1),
    CONSTRAINT ck_poll_option_text    CHECK (CHAR_LENGTH(TRIM(option_text)) > 0)
);

-- ---------------------------------------------------------------------
-- VOTES (STUDENT M:N POLL_OPTION, with voted_at)
-- ---------------------------------------------------------------------
-- The ER note "for each STUDENT and POLL, at most one POLL_OPTION" is
-- enforced by the primary key (student_id, poll_id). The composite FK
-- (poll_id, option_no) guarantees that the chosen option belongs to
-- that poll.

CREATE TABLE vote (
    student_id  INT UNSIGNED      NOT NULL,
    poll_id     INT UNSIGNED      NOT NULL,
    option_no   TINYINT UNSIGNED  NOT NULL,
    voted_at    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_vote                PRIMARY KEY (student_id, poll_id),
    CONSTRAINT fk_vote_student        FOREIGN KEY (student_id) REFERENCES student (user_id),
    CONSTRAINT fk_vote_option         FOREIGN KEY (poll_id, option_no)
                                      REFERENCES poll_option (poll_id, option_no)
                                      ON DELETE CASCADE
);
