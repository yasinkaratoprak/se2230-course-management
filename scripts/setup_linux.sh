#!/usr/bin/env bash
# One-step setup for Debian and Ubuntu: installs Python 3 and MySQL 8 if
# they are missing, starts MySQL, rebuilds the database from sql/01-07,
# prepares .env and .venv and starts the web app. Run it again at any time
# for a clean rebuild. Usage: bash scripts/setup_linux.sh [--no-rebuild]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

SUPPORTED="Supported systems: Debian, Ubuntu (and Ubuntu-based such as Linux Mint), macOS (scripts/setup_macos.sh) and Windows (start.bat)."

[ "$(uname -s)" = "Linux" ] || die "This script is for Linux. $SUPPORTED"
[ -r /etc/os-release ] || die "Cannot tell which Linux this is. $SUPPORTED"
# shellcheck disable=SC1091
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
    *" debian "*|*" ubuntu "*) ;;
    *) die "${PRETTY_NAME:-This Linux} is not supported by this script. $SUPPORTED" ;;
esac
command -v apt-get >/dev/null || die "apt-get was not found. $SUPPORTED"

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else
    command -v sudo >/dev/null || die "sudo is needed to install packages and start MySQL."
    SUDO="sudo"
fi

# ---------------------------------------------------------------- Python
python_ok() {
    "$1" -c 'import sys, venv, ensurepip; sys.exit(sys.version_info < (3, 10))' 2>/dev/null
}

# ---------------------------------------------------------------- MySQL
mysqld_bin() {
    command -v mysqld 2>/dev/null || { [ -x /usr/sbin/mysqld ] && echo /usr/sbin/mysqld; } || true
}
mysql_ok() {
    local bin version
    bin="$(mysqld_bin)"
    [ -n "$bin" ] || return 1
    version="$("$bin" --version 2>/dev/null)" || return 1
    case "$version" in *MariaDB*|*mariadb*) return 1 ;; esac
    [[ "$version" =~ Ver\ ([0-9]+)\. ]] && [ "${BASH_REMATCH[1]}" -ge 8 ]
}
mariadb_installed() {
    dpkg-query -W -f='${Status}' mariadb-server 2>/dev/null | grep -q "install ok installed"
}

PACKAGES=()
python_ok python3 || PACKAGES+=(python3 python3-venv python3-pip)
NEED_MYSQL=0
mysql_ok || NEED_MYSQL=1

if [ "$NEED_MYSQL" -eq 1 ] && mariadb_installed; then
    die "MariaDB is installed on this machine. This project needs MySQL 8, and installing it would replace MariaDB and its databases. Remove MariaDB yourself (sudo apt-get remove mariadb-server) or use a machine without it, then run this script again."
fi

APT_UPDATED=0
apt_update() {
    if [ "$APT_UPDATED" -eq 0 ]; then $SUDO apt-get update -qq; APT_UPDATED=1; fi
}

MYSQL_REPO=0
if [ "$NEED_MYSQL" -eq 1 ]; then
    say "Looking for a MySQL 8 package"
    apt_update
    candidate="$(apt-cache policy mysql-server 2>/dev/null | awk '/Candidate:/ {print $2}')"
    if [[ "$candidate" =~ ^[89]\. ]]; then
        PACKAGES+=(mysql-server)
    else
        # Debian itself ships only MariaDB, so MySQL 8 comes from Oracle's own
        # APT repository (repo.mysql.com).
        MYSQL_REPO=1
        PACKAGES+=(mysql-server)
    fi
fi

if [ "${#PACKAGES[@]}" -gt 0 ]; then
    echo
    echo "These packages will be installed with apt-get: ${PACKAGES[*]}"
    [ "$MYSQL_REPO" -eq 1 ] && echo "MySQL 8 is not in ${PRETTY_NAME}'s own packages, so Oracle's MySQL APT repository (repo.mysql.com, MySQL 8.0) will be added first."
    read -r -p "Continue? [Y/n] " answer
    case "${answer:-Y}" in [Yy]*) ;; *) die "Cancelled, nothing was installed." ;; esac

    if [ "$MYSQL_REPO" -eq 1 ]; then
        say "Adding Oracle's MySQL APT repository"
        codename="${VERSION_CODENAME:-}"
        [ -n "$codename" ] || die "Cannot tell the Debian release name (VERSION_CODENAME)."
        $SUDO apt-get install -y -qq ca-certificates curl gnupg >/dev/null
        curl -fsSL https://repo.mysql.com/RPM-GPG-KEY-mysql-2023 \
            | $SUDO gpg --dearmor --yes -o /usr/share/keyrings/mysql-apt.gpg
        echo "deb [signed-by=/usr/share/keyrings/mysql-apt.gpg] http://repo.mysql.com/apt/debian ${codename} mysql-8.0" \
            | $SUDO tee /etc/apt/sources.list.d/mysql.list >/dev/null
        $SUDO apt-get update -qq || die "Oracle's MySQL repository has no packages for Debian '${codename}'. See https://dev.mysql.com/downloads/repo/apt/"
    fi

    say "Installing ${PACKAGES[*]}"
    apt_update
    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "${PACKAGES[@]}"
fi

python_ok python3 || die "python3 is still older than 3.10 or has no venv module. Install Python 3.10+ and run this script again."
mysql_ok || die "MySQL 8 is still not installed."

# ---------------------------------------------------------------- start MySQL
say "Starting MySQL"
if ! mysqladmin ping --silent >/dev/null 2>&1; then
    if [ -d /run/systemd/system ]; then
        $SUDO systemctl enable --now mysql 2>/dev/null || $SUDO systemctl start mysqld
    else
        $SUDO service mysql start
    fi
fi
for _ in $(seq 1 30); do
    mysqladmin ping --silent >/dev/null 2>&1 && break
    sleep 1
done
mysqladmin ping --silent >/dev/null 2>&1 || die "MySQL did not start. Check: sudo journalctl -u mysql"

# ---------------------------------------------------------------- the rest
exec python3 "$ROOT/scripts/setup_app.py" --try-sudo "$@"
