#!/bin/bash
# Extra ansible-playbook arguments are passed through (e.g. -e key=value, --check).
set -euo pipefail
cd "$(dirname "$0")"
exec ansible-playbook -v -i hosts.cfg install_devtools.yml "$@"
