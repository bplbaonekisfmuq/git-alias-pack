#!/usr/bin/env bash
# Pre-push guard: blocks non-fast-forward pushes and branch deletions on
# protected branches. Reads the ref pairs git writes to the hook's stdin.
#
# Override for one command:
#   ALLOW_FORCE_PUSH=1 git push --force-with-lease origin main

set -uo pipefail

PROTECTED_BRANCHES=${PROTECTED_BRANCHES:-main master release}
ZERO=0000000000000000000000000000000000000000

is_zero() {
	[ -z "$1" ] || [ "$1" = "$ZERO" ]
}

is_protected() {
	local branch=$1 candidate
	for candidate in $PROTECTED_BRANCHES; do
		if [ "$branch" = "$candidate" ]; then
			return 0
		fi
	done
	return 1
}

is_fast_forward() {
	git merge-base --is-ancestor "$1" "$2" 2>/dev/null
}

status=0
while read -r _ local_sha remote_ref remote_sha; do
	[ -z "${remote_ref:-}" ] && continue
	branch=${remote_ref#refs/heads/}
	is_protected "$branch" || continue
	is_zero "$remote_sha" && continue
	[ "$local_sha" = "$remote_sha" ] && continue

	if is_zero "$local_sha"; then
		printf "guard: refusing to delete protected branch '%s'\n" "$branch" >&2
		status=1
		continue
	fi

	if is_fast_forward "$remote_sha" "$local_sha"; then
		continue
	fi

	if [ "${ALLOW_FORCE_PUSH:-0}" = "1" ]; then
		printf "guard: allowing rewrite of '%s' (ALLOW_FORCE_PUSH=1)\n" "$branch" >&2
		continue
	fi

	printf "guard: non-fast-forward push to '%s' blocked\n" "$branch" >&2
	printf 'guard: rerun with ALLOW_FORCE_PUSH=1 if this is intentional\n' >&2
	status=1
done

exit "$status"
