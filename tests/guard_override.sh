#!/usr/bin/env bash
# Verifies the ALLOW_FORCE_PUSH escape hatch used during release surgery.

set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
GUARD=$ROOT/bin/git-guard.sh
LINE='refs/heads/topic 1111111111111111111111111111111111111111 refs/heads/main 2222222222222222222222222222222222222222'

printf '%s\n' "$LINE" | ALLOW_FORCE_PUSH=1 "$GUARD" 2>/dev/null
status=$?

if [ "$status" -eq 0 ]; then
	echo 'ok   override allows non-fast-forward push'
	exit 0
fi

printf 'fail override still blocked (status %s)\n' "$status" >&2
exit 1
