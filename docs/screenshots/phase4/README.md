# Phase 4 screenshots

## SQL injection demo (login)

Captured on a clean MySQL 8.0.46 server after `01` → `05`, on 13 December 2026, with the Flask app from `app/` connected as `student_user`.

| Image | What it shows |
|-------|---------------|
| [01_login_injection_rejected.png](01_login_injection_rejected.png) | The login page after `' OR '1'='1` was entered as both the e-mail address and the password: the sign-in fails with "Invalid e-mail address or password." |
| [02_sp_login_injection_mysql.png](02_sp_login_injection_mysql.png) | `sp_login` called as `student_user`: the right password returns the user, a wrong password and the injection string return an empty set, and `app_user` itself is denied. The MySQL general log then shows the statement the app sent for the web attempt above: the input arrived as one escaped string literal, so it was compared as data and never ran as SQL. |

Why it fails: `app/auth.py` runs `cur.execute("CALL sp_login(%s, %s)", (email, hash_password(password)))`. PyMySQL sends each value as a quoted, escaped literal, and the password is hashed before it reaches the database, so neither field can change the statement.

The login page image was taken in a browser: the injection string was typed into both fields of the running app and the form was submitted. The password field is empty in the image because browsers do not refill a password field after a failed sign-in; the e-mail field keeps the submitted text.
