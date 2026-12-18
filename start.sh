#!/usr/bin/env bash
# Sets up the database and starts the web app on Debian/Ubuntu or macOS.
# Run it from anywhere: ./start.sh   (add --no-rebuild to keep the database)
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
case "$(uname -s)" in
    Linux)  exec bash scripts/setup_linux.sh "$@" ;;
    Darwin) exec bash scripts/setup_macos.sh "$@" ;;
    *)      echo "On Windows, double-click start.bat." >&2; exit 1 ;;
esac
