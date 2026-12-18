#!/usr/bin/env bash
# One-step setup for macOS: installs Python 3 and MySQL 8.4 with Homebrew
# if they are missing, starts MySQL, rebuilds the database from sql/01-07,
# prepares .env and .venv and starts the web app. Run it again at any time
# for a clean rebuild. Usage: bash scripts/setup_macos.sh [--no-rebuild]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || die "This script is for macOS. On Linux use scripts/setup_linux.sh, on Windows start.bat."

MYSQL_FORMULA="mysql@8.4"

# ---------------------------------------------------------------- Homebrew
load_brew() {
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then eval "$("$b" shellenv)"; return 0; fi
    done
    command -v brew >/dev/null
}
if ! load_brew; then
    echo "Homebrew (https://brew.sh) is needed to install Python and MySQL."
    read -r -p "Install Homebrew now? It asks for your Mac password. [Y/n] " answer
    case "${answer:-Y}" in [Yy]*) ;; *) die "Cancelled. Install Homebrew from https://brew.sh and run this script again." ;; esac
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew || die "Homebrew was installed but 'brew' was not found. Open a new Terminal and run this script again."
fi

# ---------------------------------------------------------------- Python
python_ok() {
    "$1" -c 'import sys, venv, ensurepip; sys.exit(sys.version_info < (3, 10))' 2>/dev/null
}
PYTHON=""
for p in python3 python3.13 python3.12 python3.11 python3.10; do
    if command -v "$p" >/dev/null && python_ok "$p"; then PYTHON="$(command -v "$p")"; break; fi
done
if [ -z "$PYTHON" ]; then
    say "Installing Python 3.12 with Homebrew"
    brew install python@3.12
    PYTHON="$(brew --prefix python@3.12)/bin/python3.12"
    python_ok "$PYTHON" || die "Python 3.12 was installed but does not work: $PYTHON"
fi

# ---------------------------------------------------------------- MySQL
mysql_version_ok() {
    local version
    version="$("$1" --version 2>/dev/null)" || return 1
    case "$version" in *MariaDB*|*mariadb*) return 1 ;; esac
    [[ "$version" =~ Ver\ ([0-9]+)\. ]] && [ "${BASH_REMATCH[1]}" -ge 8 ]
}
if brew list --formula mariadb >/dev/null 2>&1; then
    die "MariaDB is installed with Homebrew. This project needs MySQL 8, and both use port 3306. Stop it with 'brew services stop mariadb' and uninstall it ('brew uninstall mariadb') or use another Mac, then run this script again."
fi

FORMULA=""
for f in "$MYSQL_FORMULA" mysql@8.0 mysql; do
    if brew list --formula "$f" >/dev/null 2>&1 && mysql_version_ok "$(brew --prefix "$f")/bin/mysqld"; then
        FORMULA="$f"; break
    fi
done
if [ -z "$FORMULA" ]; then
    if command -v mysqld >/dev/null && mysql_version_ok "$(command -v mysqld)"; then
        FORMULA="(installed outside Homebrew)"
    else
        say "Installing MySQL 8.4 with Homebrew"
        brew install "$MYSQL_FORMULA"
        FORMULA="$MYSQL_FORMULA"
    fi
fi
if [ "$FORMULA" != "(installed outside Homebrew)" ]; then
    MYSQL_PREFIX="$(brew --prefix "$FORMULA")"
    export PATH="$MYSQL_PREFIX/bin:$PATH"
fi
command -v mysql >/dev/null || die "The mysql client was not found."
echo "MySQL: $FORMULA"

say "Starting MySQL"
if ! mysqladmin ping --silent >/dev/null 2>&1; then
    [ "$FORMULA" != "(installed outside Homebrew)" ] || die "MySQL is installed but not running. Start it (System Settings -> MySQL) and run this script again."
    brew services start "$FORMULA"
fi
for _ in $(seq 1 30); do
    mysqladmin ping --silent >/dev/null 2>&1 && break
    sleep 1
done
mysqladmin ping --silent >/dev/null 2>&1 || die "MySQL did not start. Check: brew services info $FORMULA"

# ---------------------------------------------------------------- the rest
exec "$PYTHON" "$ROOT/scripts/setup_app.py" --mysql-bin "$(command -v mysql)" "$@"
