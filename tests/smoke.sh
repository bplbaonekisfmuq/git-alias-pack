#!/usr/bin/env bash
# Smoke tests for the alias pack: script syntax, alias coverage, and the
# guard's block/allow contract. No dependencies beyond git and bash.

set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
GUARD=$ROOT/bin/git-guard.sh
failures=0

pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'fail %s\n' "$1"; failures=$((failures + 1)); }

check_syntax() {
	local file label
	for file in "$ROOT/install.sh" "$GUARD" "$ROOT/tests/smoke.sh"; do
		label=${file#"$ROOT"/}
		if bash -n "$file"; then
			pass "syntax $label"
		else
			fail "syntax $label"
		fi
	done
}

check_include() {
	if grep -q 'path = ~/.gitconfig.aliases' "$ROOT/.gitconfig"; then
		pass 'include path present'
	else
		fail 'include path present'
	fi
}

check_aliases() {
	local name
	for name in st lg branches ff rb sync cleanup unstage; do
		if grep -qE "^[[:space:]]+${name} = " "$ROOT/gitconfig.aliases"; then
			pass "alias $name"
		else
			fail "alias $name"
		fi
	done
}

check_guard_blocks() {
	local out status
	out=$(printf '%s\n' 'refs/heads/topic 1111111111111111111111111111111111111111 refs/heads/main 2222222222222222222222222222222222222222' | "$GUARD" 2>&1)
	status=$?
	if [ "$status" -eq 1 ] && printf '%s' "$out" | grep -q 'blocked'; then
		pass 'guard blocks rewrite of main'
	else
		fail "guard blocks rewrite of main (status $status)"
	fi
}

check_guard_allows_new_branch() {
	local status
	printf '%s\n' 'refs/heads/topic 1111111111111111111111111111111111111111 refs/heads/topic 0000000000000000000000000000000000000000' | "$GUARD" 2>/dev/null
	status=$?
	if [ "$status" -eq 0 ]; then
		pass 'guard allows a new branch'
	else
		fail "guard allows a new branch (status $status)"
	fi
}

check_guard_ignores_unprotected() {
	local status
	printf '%s\n' 'refs/heads/topic 1111111111111111111111111111111111111111 refs/heads/topic 2222222222222222222222222222222222222222' | "$GUARD" 2>/dev/null
	status=$?
	if [ "$status" -eq 0 ]; then
		pass 'guard ignores unprotected branches'
	else
		fail "guard ignores unprotected branches (status $status)"
	fi
}

check_syntax
check_include
check_aliases
check_guard_blocks
check_guard_allows_new_branch
check_guard_ignores_unprotected

if [ "$failures" -ne 0 ]; then
	printf '\n%d check(s) failed\n' "$failures" >&2
	exit 1
fi

printf '\nall checks passed\n'
