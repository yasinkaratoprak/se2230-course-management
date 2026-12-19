# Phase 2 relational schema

This document maps the [ER diagram](er_diagram.png) to the relational schema in [`sql/01_schema.sql`](../sql/01_schema.sql). It explains the mapping decisions, lists the rules the schema cannot enforce on its own, and assesses every table for BCNF. The normalization case study is documented separately.

Database: `se2230_course_management` (utf8mb4), MySQL 8.0.16 or newer.

## 1. Relations

![Relational schema diagram](relational_schema.png)

Notation: **bold** attributes form the primary key, *italic* attributes are foreign keys, `UQ` marks an alternate key (UNIQUE), and `NULL` marks an optional attribute. Every other attribute is NOT NULL.

| Relation | Attributes and keys |
|---|---|
| app_user | (**user_id**, user_type, email, password_hash, first_name, last_name, created_at) · UQ(email) · UQ(user_id, user_type) |
| student | (***user_id***, *user_type*, student_no, enrollment_year) · UQ(student_no) · (user_id, user_type) → app_user |
| teacher | (***user_id***, *user_type*, title, department) · (user_id, user_type) → app_user |
| course | (**course_id**, course_code, course_name, semester) · UQ(course_code, semester) |
| teaches | (***teacher_id***, ***course_id***) · teacher_id → teacher, course_id → course |
| enrollment | (***student_id***, ***course_id***, enrolled_at) · student_id → student, course_id → course |
| assignment | (**assignment_id**, *course_id*, *published_by*, title, description NULL, due_date, max_points, published_at) · UQ(course_id, title) · (published_by, course_id) → teaches |
| submission | (***assignment_id***, **submission_no**, *student_id*, content NULL, file_url NULL, submitted_at, updated_at NULL) · UQ(assignment_id, student_id) |
| grade | (**grade_id**, *assignment_id*, *submission_no*, *teacher_id*, score, feedback NULL, graded_at, updated_at NULL) · UQ(assignment_id, submission_no) · (assignment_id, submission_no) → submission |
| discussion_thread | (**thread_id**, *grade_id*, *student_id*, subject, thread_type, status, opened_at, resolved_at NULL) |
| message | (***thread_id***, **message_no**, *author_id*, body, sent_at) · author_id → app_user |
| poll | (**poll_id**, *course_id*, *created_by*, question, created_at, closes_at) · (created_by, course_id) → teaches |
| poll_option | (***poll_id***, **option_no**, option_text) · UQ(poll_id, option_text) |
| vote | (***student_id***, ***poll_id***, *option_no*, voted_at) · (poll_id, option_no) → poll_option |
| grade_audit | (**audit_id**, grade_id, old_score, new_score, old_feedback NULL, new_feedback NULL, old_teacher_id, new_teacher_id, changed_by, changed_at) · created in `sql/04_objects.sql`, written only by `trg_grade_audit` |

## 2. Mapping decisions

| ER element | Mapping |
|---|---|
| USER | `app_user`, because `USER` is a MySQL keyword. The composite attribute `full_name` is stored as its parts `first_name` and `last_name`. |
| Specialization of USER into STUDENT and TEACHER (disjoint, total) | One table per subtype whose primary key is also a foreign key to `app_user`. The discriminator `user_type` ('S' or 'T') is stored in `app_user`. Each subtype table fixes its own value with a CHECK and references the pair (user_id, user_type), so the same user cannot be both a student and a teacher. |
| COURSE | `course`. One row is one offering of a course in a semester, so (course_code, semester) is an alternate key. |
| TEACHES, ENROLLS (M:N) | Separate tables keyed by both foreign keys. ENROLLS keeps its own attribute `enrolled_at`. |
| ASSIGNMENT with HAS and PUBLISHES (both 1:N, total on the assignment side) | Foreign keys `course_id` and `published_by` in `assignment`, both NOT NULL because participation is total. The extra composite key (published_by, course_id) → teaches enforces that the publisher teaches the course. |
| SUBMISSION (weak, owner ASSIGNMENT) | Primary key (assignment_id, submission_no) = owner key + partial key. The owner FK uses ON DELETE CASCADE. SUBMITS becomes `student_id` (NOT NULL). UQ(assignment_id, student_id) allows one submission per student per assignment. |
| GRADE with RECEIVES (1:1) and GIVES (1:N) | GRADE keeps its own key `grade_id`. RECEIVES becomes the foreign key (assignment_id, submission_no), which is NOT NULL (total for GRADE) and UNIQUE (at most one grade per submission, so the link is 1:1). GIVES becomes `teacher_id`. |
| DISCUSSION_THREAD with ABOUT and OPENS (1:N) | Foreign keys `grade_id` and `student_id`, both NOT NULL. `thread_type` is limited to 'question' or 'regrade_request'. `status` is 'open' or 'resolved', and a CHECK ties it to `resolved_at`. |
| MESSAGE (weak, owner DISCUSSION_THREAD) with WRITES | Primary key (thread_id, message_no), owner FK with ON DELETE CASCADE. WRITES becomes `author_id` → app_user, because both students and teachers write messages. |
| POLL with INCLUDES and CREATES (1:N) | Foreign keys `course_id` and `created_by`. The extra composite key (created_by, course_id) → teaches enforces that the creator teaches the course. |
| POLL_OPTION (weak, owner POLL) | Primary key (poll_id, option_no), owner FK with ON DELETE CASCADE. The derived attribute `vote_count` is not stored. It is computed from `vote` (Phase 3 view). |
| VOTES (M:N between STUDENT and POLL_OPTION, attribute voted_at) | Table `vote`. The primary key is (student_id, poll_id), not (student_id, poll_id, option_no), so a student has at most one vote per poll, which is the rule in the ER note. The composite FK (poll_id, option_no) → poll_option guarantees that the chosen option belongs to that poll. |

Foreign keys without an ON DELETE clause use the default RESTRICT behaviour. For example, a graded submission or a course that still has assignments cannot be deleted. Deleting a poll removes its options and votes, deleting a thread removes its messages, and deleting an assignment removes its ungraded submissions. This matches assumption 12 in [requirements.md](requirements.md).

## 3. CHECK constraints

| Table | Rule |
|---|---|
| app_user | user_type is 'S' or 'T'; email has the form x@y.z; names are not blank |
| student / teacher | user_type is fixed to 'S' / 'T'; student_no has only digits; enrollment_year is 2000–2100; title is one of Prof. Dr., Assoc. Prof. Dr., Asst. Prof. Dr., Dr., Lecturer, Research Assistant |
| course | course_code looks like `SE 2230`; semester looks like `2026-2027 Fall` (Fall, Spring or Summer) |
| assignment | max_points > 0; due_date > published_at; title not blank |
| submission | submission_no ≥ 1; content or file_url is given; file_url starts with http(s)://; updated_at ≥ submitted_at |
| grade | score ≥ 0; updated_at ≥ graded_at |
| discussion_thread | thread_type and status from their lists; open ⇔ resolved_at is NULL; resolved_at ≥ opened_at |
| message | message_no ≥ 1; body not blank |
| poll | closes_at > created_at; question not blank |
| poll_option | option_no ≥ 1; option_text not blank |

## 4. Rules the schema cannot enforce

A CHECK constraint can only read the row being written, and MySQL does not support assertions or deferred constraints. The following business rules (BR) need data from another table, another row or the previous value of a row. Phase 3 enforces them with the triggers and the stored procedure in [`sql/04_objects.sql`](../sql/04_objects.sql) and the privileges in `sql/05_roles.sql`; the rest are left to application transactions (Phase 4). The last column names the object that enforces each rule, and [`sql/tests/04_objects_test.sql`](../sql/tests/04_objects_test.sql) tests every trigger rule with a valid and an invalid write. The BR numbers are separate from the requirement statements R1–R12 in [requirements.md](requirements.md).

| # | Rule | Why a constraint is not enough | Enforced by |
|---|---|---|---|
| BR1 | Every user is a student or a teacher (total specialization) | Needs a row in another table for every `app_user` row | Sample data and its check query in `sql/02_data.sql` (0 violations); the application has no user sign-up |
| BR2 | Only a student enrolled in the assignment's course can submit | Needs `assignment.course_id` and `enrollment` | `trg_submission_before_insert` |
| BR3 | A submission is created or updated only between `published_at` and `due_date` | Needs `assignment` dates | `trg_submission_before_insert`, `trg_submission_before_update` |
| BR4 | A graded submission cannot be edited | Needs `grade` | `trg_submission_before_update` |
| BR5 | `score` ≤ `assignment.max_points` | Needs `assignment` | `trg_grade_before_insert`, `trg_grade_before_update` |
| BR6 | The grading teacher teaches the course | Needs `assignment.course_id` and `teaches` | `trg_grade_before_insert`, `trg_grade_before_update` |
| BR7 | Only the owner of the graded submission opens a thread about it | Needs `grade` → `submission.student_id` | `trg_thread_before_insert`, `trg_thread_before_update` |
| BR8 | A message author is the thread's student or a teacher of the course | Needs several tables | `trg_message_before_insert` |
| BR9 | Only an enrolled student votes, and only while the poll is open | Needs `enrollment` and `poll` dates | `trg_vote_before_insert` |
| BR10 | A poll has at least two options | Counts rows in another table | Application transaction that creates the poll and its options (Phase 4) |
| BR11 | `submission_no` and `message_no` are the next number for their owner | Depends on other rows of the same owner | `sp_submit_assignment` for `submission_no` (locks the assignment row); `sp_post_message` for `message_no` (locks the thread row, Phase 4) |
| BR12 | Every course has at least one teacher (requirement R3) | Needs a row in `teaches` for every `course` row | `sp_create_course` (`sql/04_objects.sql`) inserts the course and the creator's `teaches` row in one transaction; `teacher_role` has no direct INSERT on `course` or `teaches` |
| BR13 | A grade has at most one open thread at a time, and no message is added to a resolved thread (assumption 8) | Depends on other rows of `discussion_thread` and on the thread's status | `trg_thread_before_insert`, `trg_thread_before_update`, `trg_message_before_insert` |
| BR14 | A cast vote cannot be changed or withdrawn (assumption 10) | A CHECK cannot compare a row with its previous value | No UPDATE or DELETE privilege on `vote` for the application roles (`sql/05_roles.sql`) |

## 5. BCNF assessment

A relation is in BCNF when the left side of every non-trivial functional dependency is a superkey. For each table we list the candidate keys and the dependencies that hold beyond them.

| Table | Candidate keys | Other non-trivial FDs | BCNF |
|---|---|---|---|
| app_user | {user_id}, {email} | none | Yes |
| student | {user_id}, {student_no} | ∅ → user_type (constant 'S') | Justified exception, see 5.1 |
| teacher | {user_id} | ∅ → user_type (constant 'T') | Justified exception, see 5.1 |
| course | {course_id}, {course_code, semester} | none (see 5.2) | Yes |
| teaches | {teacher_id, course_id} | none | Yes |
| enrollment | {student_id, course_id} | none | Yes |
| assignment | {assignment_id}, {course_id, title} | none | Yes |
| submission | {assignment_id, submission_no}, {assignment_id, student_id} | none | Yes |
| grade | {grade_id}, {assignment_id, submission_no} | none | Yes |
| discussion_thread | {thread_id} | resolved_at → status | Justified exception, see 5.3 |
| message | {thread_id, message_no} | none | Yes |
| poll | {poll_id} | none | Yes |
| poll_option | {poll_id, option_no}, {poll_id, option_text} | none | Yes |
| vote | {student_id, poll_id} | none | Yes |
| grade_audit | {audit_id} | none (see 5.4) | Yes |

Each table stores the attributes of one entity or one relationship, and every attribute depends on the whole key of that entity or relationship. No table repeats facts about another entity. For example, `assignment` does not store the course name, and `grade` does not store the student who submitted.

### 5.1 Discriminator in the subtype tables

`student.user_type` is always 'S' and `teacher.user_type` is always 'T'. A constant column satisfies the dependency ∅ → user_type, and the empty set is not a superkey. The column exists only so that the composite foreign key (user_id, user_type) → app_user can enforce disjointness declaratively. Removing it would bring the table into BCNF but would lose that guarantee. The redundancy is one fixed character per row, and the CHECK constraint keeps it from ever taking another value, so no update anomaly can arise.

### 5.2 Course code and course name

A `course` row is one offering, so `course_code` repeats across semesters. We assume that a course's name may change between semesters, for example when a course is renamed or a special-topics course has a different subject each term. Under this assumption, `course_code → course_name` does not hold and `course` is in BCNF. If the team decides that a code always has the same name, the table should be split into `course_catalog(course_code, course_name)` and `course(course_id, course_code, semester)`.

### 5.3 Thread status

`status` can be derived from `resolved_at` ('open' when it is NULL, otherwise 'resolved'), so the dependency `resolved_at → status` holds and `resolved_at` is not a superkey. We keep `status` because it is an attribute in the ER diagram and makes queries and the application easier to read. Both values are in the same row, and `ck_thread_resolution` rejects any row where they disagree. As a result, the redundancy cannot produce inconsistent data. Decomposing would only create a two-column lookup table of `resolved_at` values.

### 5.4 Grade audit log

`grade_audit` (Phase 3) has one row per change of a grade. It stores only `grade_id` and the old and new values, not `assignment_id` or `submission_no`, because those depend on `grade_id` and would give the dependency grade_id → assignment_id, submission_no with a non-key left side. The teacher and score columns record the values at the time of the change, so they depend on the audit row, not on `grade_id`. The table has no foreign key to `grade` on purpose: a log must keep its history and must not change how `grade` can be modified.

## 6. Notes for the sample data and normalization scripts

- Start every later script with `USE se2230_course_management;` so it also runs on its own from the terminal.
- Insert in foreign-key order: `app_user` → `student` / `teacher` → `course` → `teaches` / `enrollment` → `assignment` → `submission` → `grade` → `discussion_thread` → `message` → `poll` → `poll_option` → `vote`.
- Insert `app_user` with the right `user_type` before the subtype row. The subtype tables fill `user_type` by default.
- A teacher must have a `teaches` row for a course before publishing an assignment or creating a poll in it.
- Data that respects BR2–BR13 now will keep working when the Phase 3 triggers are added. For example, submit before the due date, keep scores within `max_points`, and vote only in polls of enrolled courses.
- The normalization case study runs in its own database so that its deliberately unnormalized table is not part of this schema. Its column names should match the names above.
