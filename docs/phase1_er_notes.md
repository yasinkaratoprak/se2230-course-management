# Phase 1 – ER Design Notes

Project 9.3: subset of a course-management system (assignment submission, grading, discussion on a grade, polls).

| Diagram | Editable source | Image |
|---------|-----------------|-------|
| ER diagram (Chen notation) | [`er_diagram.drawio`](er_diagram.drawio) | [`er_diagram.png`](er_diagram.png) |
| UML use-case diagram | [`use_case_diagram.drawio`](use_case_diagram.drawio) | [`use_case_diagram.png`](use_case_diagram.png) |

Open the `.drawio` files with [draw.io](https://app.diagrams.net) (File → Open) or the draw.io desktop app to edit them, then export the PNG again.

## Requirement statements (draft)

1. The system stores users. Every user is exactly one of: student or teacher.
2. A teacher creates courses. A course is taught by one or more teachers.
3. A teacher enrolls students in a course, and the system records the enrollment date.
4. A teacher publishes assignments for a course. Each assignment has a due date and a maximum number of points.
5. A student enrolled in a course submits work for an assignment before its due date.
6. A student can update a submission until it has been graded.
7. A teacher grades a submission with a score and written feedback, and can update the grade later.
8. A student can open a discussion thread on a grade to ask a question or to request a regrade.
9. The student and the course's teachers post messages in the thread, and a teacher resolves it.
10. A teacher creates multiple-choice polls for a course. Each poll has at least two options.
11. A student votes once per poll, and every user can see the vote count of each option.
12. Students see their own grades and upcoming deadlines. Teachers see submission statuses and grade averages for their courses.

## Phase 1 minimums: where they are in the ER diagram

| Requirement | In the diagram |
|-------------|----------------|
| At least 8 entity sets | 11: USER, STUDENT, TEACHER, COURSE, ASSIGNMENT, SUBMISSION, GRADE, DISCUSSION_THREAD, MESSAGE, POLL, POLL_OPTION |
| At least 1 weak entity set | 3: SUBMISSION (owner ASSIGNMENT), MESSAGE (owner DISCUSSION_THREAD), POLL_OPTION (owner POLL) |
| At least 2 many-to-many relationships | 3: ENROLLS (STUDENT–COURSE), TEACHES (TEACHER–COURSE), VOTES (STUDENT–POLL_OPTION) |
| At least 1 specialization | USER → STUDENT / TEACHER, disjoint and total |
| At least 1 relationship with its own attribute | ENROLLS.enrolled_at, VOTES.voted_at |
| Cardinality and participation on every relationship | 1 / N / M labels and single/double lines on every line (see the table below) |

## Relationships

"Total" means every entity in that set must take part (double line in the diagram).

| Relationship | Entity sets | Cardinality | Participation |
|--------------|-------------|-------------|---------------|
| ENROLLS (attr. `enrolled_at`) | STUDENT – COURSE | M : N | partial – partial |
| TEACHES | TEACHER – COURSE | M : N | partial – total |
| HAS | COURSE – ASSIGNMENT | 1 : N | partial – total |
| SUBMISSION_OF (identifying) | ASSIGNMENT – SUBMISSION | 1 : N | partial – total |
| SUBMITS | STUDENT – SUBMISSION | 1 : N | partial – total |
| RECEIVES | SUBMISSION – GRADE | 1 : 1 | partial – total |
| GIVES | TEACHER – GRADE | 1 : N | partial – total |
| ABOUT | GRADE – DISCUSSION_THREAD | 1 : N | partial – total |
| OPENS | STUDENT – DISCUSSION_THREAD | 1 : N | partial – total |
| CONTAINS (identifying) | DISCUSSION_THREAD – MESSAGE | 1 : N | total – total |
| WRITES | USER – MESSAGE | 1 : N | partial – total |
| INCLUDES | COURSE – POLL | 1 : N | partial – total |
| CREATES | TEACHER – POLL | 1 : N | partial – total |
| HAS_OPTION (identifying) | POLL – POLL_OPTION | 1 : N | total – total |
| VOTES (attr. `voted_at`) | STUDENT – POLL_OPTION | M : N | partial – partial |
| ISA (specialization) | USER ⊃ STUDENT, TEACHER | – | disjoint, total |

## Assumptions (rules the diagram cannot show)

1. A student has at most one submission per assignment. Updating a submission changes that row, it does not create a new one. `submission_no` numbers submissions within one assignment.
2. A student can submit only for assignments of courses they are enrolled in, and only before `due_date`.
3. A submission can be updated only while it has no grade.
4. A grade's `score` is between 0 and the assignment's `max_points`.
5. Only a teacher who teaches the course can publish its assignments, grade its submissions, create its polls and resolve its discussion threads. The diagram does not link ASSIGNMENT to a teacher. The publisher is assumed to be one of the course's teachers.
6. Only the student who owns the graded submission can open a discussion thread on that grade.
7. `thread_type` is either `question` or `regrade`. `status` is either `open` or `resolved`. `resolved_at` is empty until the thread is resolved.
8. A thread starts with at least one message (the student's question). Only the thread's student and the course's teachers can post messages in it.
9. Each poll has at least two options.
10. A student casts exactly one vote per poll, that is, one option per poll. VOTES links a student to an option, so this rule spans all options of the same poll and must be enforced in the schema.
11. A student can vote only in polls of courses they are enrolled in, and only before `closes_at`.
12. `vote_count` is derived (the number of VOTES for the option) and is not stored.
13. `email` is unique for each user. `student_no` is unique for each student. `course_code` and `semester` together identify a course offering.
14. Upcoming deadlines, submission status (missing / submitted / graded) and grade averages are computed by queries and views. They are not stored.
