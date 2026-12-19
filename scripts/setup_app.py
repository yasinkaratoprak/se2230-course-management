"""Shared setup steps for the start scripts (standard library only).

The operating-system scripts (setup_linux.sh, setup_macos.sh,
setup_windows.ps1) install Python and MySQL 8 and start the server. They
then run this file, which does the part that is the same everywhere:

  1. signs in to MySQL as an administrator (root), asking for the
     password only when it is needed and never writing it anywhere
     except a temporary option file that is deleted at the end,
  2. rebuilds the database from scratch by running sql/01 to sql/07,
  3. creates .env from .env.example if it is missing and keeps the two
     role-user passwords in MySQL equal to the ones in .env,
  4. creates .venv and installs app/requirements.txt,
  5. starts the Flask app, waits for it to answer and prints the URL and
     the sample accounts.

With --rebuild-only it stops after step 3 (used by reset.bat).

Run it from any folder: python scripts/setup_app.py --help
"""

import argparse
import getpass
import os
import re
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
import urllib.request
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL_FILES = [
    "01_schema.sql",
    "02_data.sql",
    "03_queries.sql",
    "04_objects.sql",
    "05_roles.sql",
    "06_normalization_case_study.sql",
    "07_index.sql",
]
LOG_FILE = ROOT / "setup.log"
WINDOWS = os.name == "nt"
PLACEHOLDERS = {"student_user": "change_me_student", "teacher_user": "change_me_teacher"}
ACCOUNTS = [
    ("Teacher", "ayse.demir@uni.example.edu", "sample-user-01"),
    ("Student", "ahmet.yilmaz@stu.example.edu", "sample-user-21"),
]


def step(text):
    print("\n==> " + text, flush=True)


def fail(text):
    print("\nERROR: " + text, file=sys.stderr, flush=True)
    sys.exit(1)


def log(text):
    with LOG_FILE.open("a", encoding="utf-8") as fh:
        fh.write(text)


class Admin:
    """Runs the mysql client as an administrator."""

    def __init__(self, base, cleanup=None):
        self.base = base
        self.cleanup = cleanup

    def run(self, sql=None, path=None, extra=(), check=True, label=None, data=None):
        cmd = self.base + ["--default-character-set=utf8mb4"] + list(extra)
        if data is not None:
            proc = subprocess.run(cmd, input=data, capture_output=True)
        elif path is not None:
            with open(path, "rb") as fh:
                proc = subprocess.run(cmd, stdin=fh, capture_output=True)
        else:
            proc = subprocess.run(cmd + ["-e", sql], stdin=subprocess.DEVNULL,
                                  capture_output=True)
        out = proc.stdout.decode("utf-8", "replace")
        err = proc.stderr.decode("utf-8", "replace")
        # label keeps statements that hold passwords out of setup.log
        log("$ {}\n{}{}\n".format(label or path or sql, out, err))
        if check and proc.returncode != 0:
            fail("MySQL stopped while running {}:\n{}\nFull output: {}".format(
                label or path or "a statement", err.strip(), LOG_FILE))
        return proc.returncode, out, err

    def close(self):
        if self.cleanup:
            self.cleanup()


def connect_admin(args):
    """Returns an Admin that can run statements, trying the quiet ways first."""
    mysql = args.mysql_bin
    candidates = []
    if args.try_sudo:
        candidates.append(["sudo", mysql] if os.geteuid() != 0 else [mysql])
    # A fresh Homebrew or Windows server has a root account with no password.
    candidates.append([mysql, "-u", "root", "-h", "localhost"])

    for base in candidates:
        try:
            proc = subprocess.run(base + ["-N", "-B", "-e", "SELECT 1"],
                                  stdin=subprocess.DEVNULL, capture_output=True)
        except FileNotFoundError:
            continue
        if proc.returncode == 0:
            return Admin(base)

    if args.no_password_prompt:
        fail("Could not sign in to MySQL as root.")

    password = os.environ.get("MYSQL_ROOT_PASSWORD")
    for attempt in range(3):
        if password is None:
            password = getpass.getpass("MySQL root password (it is not saved): ")
        admin, error = admin_with_password(mysql, "root", password)
        if admin is not None:
            return admin
        print(error, file=sys.stderr)
        password = None
    fail("Could not sign in to MySQL as root after three tries.")


def admin_with_password(mysql, user, password, host="localhost", port=None):
    """Signs in as `user` through a temporary option file (0600, deleted on
    close), so the password never appears on a command line.

    Returns (Admin, None) on success and (None, the client's error) if the
    sign-in fails. Also used by the admin reset page in app/admin.py.
    """
    fd, opt_path = tempfile.mkstemp(prefix="se2230-", suffix=".cnf")
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        def quote(value):
            return value.replace("\\", "\\\\").replace('"', '\\"')
        fh.write('[client]\nuser="{}"\npassword="{}"\n'.format(quote(user), quote(password)))
    if not WINDOWS:
        os.chmod(opt_path, 0o600)
    base = [mysql, "--defaults-extra-file=" + opt_path, "-h", host]
    if port:
        base += ["-P", str(port)]
    try:
        proc = subprocess.run(base + ["-N", "-B", "-e", "SELECT 1"],
                              stdin=subprocess.DEVNULL, capture_output=True)
    except FileNotFoundError:
        os.remove(opt_path)
        return None, "The MySQL client '{}' was not found.".format(mysql)
    if proc.returncode == 0:
        return Admin(base, cleanup=lambda p=opt_path: os.remove(p)), None
    os.remove(opt_path)
    return None, proc.stderr.decode("utf-8", "replace").strip()


def check_server(admin):
    _, out, _ = admin.run("SELECT VERSION()", extra=["-N", "-B"])
    version = out.strip()
    if "mariadb" in version.lower():
        fail("The server is MariaDB {}. This project needs MySQL 8 (roles, "
             "SET DEFAULT ROLE and definer-rights procedures behave differently "
             "on MariaDB).".format(version))
    match = re.match(r"(\d+)\.(\d+)\.(\d+)", version)
    if not match or (int(match.group(1)), int(match.group(2)), int(match.group(3))) < (8, 0, 16):
        fail("MySQL {} is too old. This project needs MySQL 8.0.16 or newer.".format(version))
    print("MySQL " + version)


def read_env(path):
    values = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip()
    return values


def set_env_value(path, key, value):
    lines = path.read_text(encoding="utf-8").splitlines()
    for i, line in enumerate(lines):
        if line.split("=", 1)[0].strip() == key and not line.lstrip().startswith("#"):
            lines[i] = "{}={}".format(key, value)
            break
    else:
        lines.append("{}={}".format(key, value))
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def prepare_env(args):
    env_path = ROOT / ".env"
    if not env_path.exists():
        shutil.copyfile(ROOT / ".env.example", env_path)
        print("Created .env from .env.example")
    values = read_env(env_path)
    if values.get("FLASK_SECRET_KEY", "change_me") in ("", "change_me"):
        set_env_value(env_path, "FLASK_SECRET_KEY", secrets.token_hex(32))
        print("Set a random FLASK_SECRET_KEY in .env")
    if args.db_port and values.get("DB_PORT") != str(args.db_port):
        set_env_value(env_path, "DB_PORT", str(args.db_port))
        print("Set DB_PORT={} in .env".format(args.db_port))
    values = read_env(env_path)
    for key, user in (("STUDENT_DB_USER", "student_user"), ("TEACHER_DB_USER", "teacher_user")):
        if values.get(key, user) != user:
            fail("{} in .env is '{}', but sql/05_roles.sql creates '{}'. "
                 "Set it back to {}.".format(key, values.get(key), user, user))
    return values


def sql_string(value):
    return "'" + value.replace("\\", "\\\\").replace("'", "''") + "'"


def rebuild_database(admin, env_values, skip_show_grants=False):
    """Runs sql/01 to sql/07 and sets the role users' .env passwords.

    skip_show_grants leaves out the two SHOW GRANTS lines at the end of
    05_roles.sql. They only print the roles' grants, and showing another
    account's grants needs SELECT on mysql.user (every password hash), which
    the reset user of the admin page does not get.
    """
    for name in SQL_FILES:
        step("Running sql/" + name)
        path = ROOT / "sql" / name
        if skip_show_grants and name == "05_roles.sql":
            lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
            kept = [l for l in lines if not re.match(r"\s*SHOW\s+GRANTS\b", l, re.I)]
            admin.run(data="".join(kept).encode("utf-8"), extra=["--table"],
                      label=str(path) + " (without SHOW GRANTS)")
        else:
            admin.run(path=path, extra=["--table"])

    statements = []
    for role_user, key in (("student_user", "STUDENT_DB_PASSWORD"),
                           ("teacher_user", "TEACHER_DB_PASSWORD")):
        password = env_values.get(key, PLACEHOLDERS[role_user])
        if password != PLACEHOLDERS[role_user]:
            statements.append("ALTER USER '{}'@'localhost' IDENTIFIED BY {}".format(
                role_user, sql_string(password)))
    if statements:
        step("Matching the role users to the passwords in .env")
        admin.run(";\n".join(statements) + ";", label="ALTER USER (passwords from .env)")


def venv_python():
    if WINDOWS:
        return ROOT / ".venv" / "Scripts" / "python.exe"
    return ROOT / ".venv" / "bin" / "python"


def prepare_venv():
    python = venv_python()
    if not python.exists():
        step("Creating the virtual environment .venv")
        proc = subprocess.run([sys.executable, "-m", "venv", str(ROOT / ".venv")])
        if proc.returncode != 0 or not python.exists():
            fail("Could not create .venv with {}.".format(sys.executable))
    step("Installing app/requirements.txt into .venv")
    proc = subprocess.run([str(python), "-m", "pip", "install", "--disable-pip-version-check",
                           "-q", "-r", str(ROOT / "app" / "requirements.txt")])
    if proc.returncode != 0:
        fail("pip could not install app/requirements.txt (see the messages above).")
    return python


def free_port(start):
    for port in range(start, start + 50):
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
            try:
                sock.bind(("127.0.0.1", port))
            except OSError:
                continue
            return port
    fail("No free port between {} and {}.".format(start, start + 49))


def start_app(python, args):
    port = args.port or free_port(5050 if sys.platform == "darwin" else 5000)
    url = "http://127.0.0.1:{}".format(port)
    step("Starting the app on " + url)
    proc = subprocess.Popen([str(python), "-m", "flask", "--app", "app", "run",
                             "--host", "127.0.0.1", "--port", str(port)],
                            cwd=str(ROOT / "app"))
    deadline = time.time() + 30
    while True:
        if proc.poll() is not None:
            fail("The app stopped while starting (see the messages above).")
        try:
            with urllib.request.urlopen(url + "/login", timeout=2) as resp:
                if resp.status == 200:
                    break
        except Exception:
            pass
        if time.time() > deadline:
            proc.terminate()
            fail("The app did not answer on {} within 30 seconds.".format(url))
        time.sleep(0.5)

    width = max(len(a[1]) for a in ACCOUNTS)
    print("\n" + "-" * 64)
    print("The app is running: " + url)
    print("Sample accounts from sql/02_data.sql:")
    for role, email, password in ACCOUNTS:
        print("  {:<8} {:<{w}}  {}".format(role, email, password, w=width))
    print("Press Ctrl+C in this window to stop it.")
    print("-" * 64, flush=True)
    if not args.no_browser:
        webbrowser.open(url)
    if args.exit_after_start:
        proc.terminate()
        proc.wait()
        return
    try:
        proc.wait()
    except KeyboardInterrupt:
        if WINDOWS:
            proc.terminate()
        else:
            proc.send_signal(signal.SIGINT)
        proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--mysql-bin", default="mysql", help="path of the mysql client")
    parser.add_argument("--try-sudo", action="store_true",
                        help="try 'sudo mysql' first (root with socket sign-in on Linux)")
    parser.add_argument("--db-port", type=int, help="write this DB_PORT to .env")
    parser.add_argument("--no-password-prompt", action="store_true",
                        help="fail instead of asking for the root password")
    parser.add_argument("--no-rebuild", action="store_true",
                        help="keep the current database and only start the app")
    parser.add_argument("--rebuild-only", action="store_true",
                        help="rebuild the database and stop (no .venv, no app)")
    parser.add_argument("--port", type=int, help="port for the app (default: first free from 5000)")
    parser.add_argument("--no-browser", action="store_true", help="do not open a browser")
    parser.add_argument("--exit-after-start", action="store_true",
                        help="stop the app again once it answers (for testing)")
    args = parser.parse_args()
    if args.rebuild_only and args.no_rebuild:
        fail("--rebuild-only and --no-rebuild cannot be used together.")

    if sys.version_info < (3, 10):
        fail("Python 3.10 or newer is needed, this is {}.".format(sys.version.split()[0]))
    LOG_FILE.write_text("", encoding="utf-8")

    env_values = prepare_env(args)
    if not args.no_rebuild:
        step("Signing in to MySQL as root")
        admin = connect_admin(args)
        try:
            check_server(admin)
            rebuild_database(admin, env_values)
        finally:
            admin.close()
    if args.rebuild_only:
        print("\n" + "-" * 64)
        print("The database was rebuilt from sql/01 to sql/07 with the sample data.")
        print("-" * 64, flush=True)
        return
    python = prepare_venv()
    start_app(python, args)


if __name__ == "__main__":
    main()
