# Phase 1 ER assumptions

These rules supplement the [ER diagram](er_diagram.png) and guide the relational schema and application.

## Publishing and submitting assignments

- Each assignment belongs to one course and records the teacher who published it. The teacher must teach that course when publishing. An assignment enters the system when it is published.
- A student must be enrolled in the course to submit an assignment. Each student has at most one submission per assignment. Resubmission updates that same record.
- Students can create or update a submission from the time the assignment is published until its deadline. At the deadline, submissions close. Once a submission has a grade, it can no longer be edited.

## Grading and grade discussions

- A teacher may create or update a grade only for a course they teach. A submission has at most one current grade. The score must be between zero and the assignment's maximum points, inclusive.
- A student may open a discussion only about a grade on their own submission. The student and teachers who teach the course can reply. A teacher who teaches the course may close the discussion.

## Polls

- A poll is open from creation until its closing time. Only students enrolled in its course may vote while it is open.
- Each student may cast at most one vote per poll. The selected option must belong to that poll. The relational schema must enforce both rules.
