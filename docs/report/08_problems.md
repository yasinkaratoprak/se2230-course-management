## 8. Problems encountered and what we would change

### Problems and how we solved them

- **Dates against `NOW()`.** The triggers check deadlines and poll periods against the current time, so sample data that was valid when written stops being valid as days pass: a submission inserted after its assignment's due date fails BR3. We generated submission times relative to each assignment's dates, moved three due dates to January 2027 so every core course still has an open assignment on the demo day, and gave the deadline queries a fixed reference date (`@ref_date`) so their screenshots stay reproducible. Only Q6 changed after the date update, and its screenshot was taken again.
- **One database user for every student.** The application connects as the limited `student_user`, so a grant on `grade` or `submission` let any student read every other student's grade at SQL level. We removed those grants and added definer procedures (`sp_student_work`, `sp_thread_view`, …) that return only the signed-in student's rows. The role test grew from 32 to 61 checks and the Phase 3 role screenshots had to be taken again.
- **Errors shown twice.** Forms first flashed a rejected value's error at the top and repeated it under the form. Each form now shows the error once, under the field it concerns, and keeps a flash only where the page has no form (for example a message to a resolved thread, BR13).
- **Reproducible setup on three operating systems.** Manual setup (MySQL service, script order, virtual environment, `.env`) took each member several steps and differed between Windows, macOS and Linux. One-step scripts (`start.bat`, `start.sh`, `reset.bat`) now rebuild the database from `01` → `07`, create `.env` from the example and start the app; `start.bat` and `reset.bat` were tested on Windows on a fresh clone in a path with spaces.

### Known limitations and what we would change

- **No CSRF protection.** The forms rely on the session cookie only. With more time we would add a per-session CSRF token to every POST form (for example with Flask-WTF).
- **`student_user` still sees more than the application shows.** Through the shared `student_user`, a student's connection can still read other students' votes and whether they have submitted, because `student_role` keeps SELECT on `vote` and on `v_upcoming_deadlines`, whose `submission_status` column covers every enrolled student. The application never shows these, but a stricter design would give each student their own database account or route these reads through definer procedures as well.
- **Passwords are hashed with unsalted SHA-256** to match the sample data. A real system would use a salted, slow hash such as bcrypt or Argon2.
