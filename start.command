#!/usr/bin/env bash
# macOS: double-click this file in Finder to set up the database and start
# the web app. It opens Terminal and runs scripts/setup_macos.sh.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
bash scripts/setup_macos.sh "$@"
status=$?
if [ "$status" -ne 0 ]; then read -r -p "Setup stopped. Press Enter to close." _; fi
exit "$status"
