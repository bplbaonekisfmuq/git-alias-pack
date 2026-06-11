#!/usr/bin/env bash
# Install the git alias pack into $HOME.
#
# Idempotent: a second run replaces only files whose content changed, keeps
# timestamped backups, and never adds the include block twice.

set -euo pipefail

SRC_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
TARGET_HOME=${HOME:?HOME must be set}
STAMP=$(date +%Y%m%d%H%M%S)
DRY_RUN=0

usage() {
	cat <<'USAGE'
usage: install.sh [--dry-run] [--help]

  --dry-run   print the planned writes without touching the filesystem
  --help      show this message
USAGE
}

for arg in "$@"; do
	case $arg in
		--dry-run) DRY_RUN=1 ;;
		-h|--help) usage; exit 0 ;;
		*) printf 'install: unknown option %s\n' "$arg" >&2; exit 2 ;;
	esac
done

install_file() {
	local src=$1 dest=$2
	if [ -f "$dest" ] && cmp -s "$src" "$dest"; then
		printf 'install: %s already current\n' "$dest"
		return 0
	fi
	if [ "$DRY_RUN" -eq 1 ]; then
		printf 'install: would write %s\n' "$dest"
		return 0
	fi
	mkdir -p -- "$(dirname -- "$dest")"
	if [ -f "$dest" ]; then
		cp -- "$dest" "$dest.bak.$STAMP"
		printf 'install: backed up %s\n' "$dest"
	fi
	cp -- "$src" "$dest"
	printf 'install: wrote %s\n' "$dest"
}

add_include() {
	local config=$TARGET_HOME/.gitconfig
	if [ -f "$config" ] && grep -q 'gitconfig.aliases' "$config"; then
		printf 'install: include already present in %s\n' "$config"
		return 0
	fi
	if [ "$DRY_RUN" -eq 1 ]; then
		printf 'install: would add include to %s\n' "$config"
		return 0
	fi
	printf '\n[include]\n\tpath = ~/.gitconfig.aliases\n' >> "$config"
	printf 'install: added include to %s\n' "$config"
}

install_file "$SRC_DIR/gitconfig.aliases" "$TARGET_HOME/.gitconfig.aliases"
install_file "$SRC_DIR/bin/git-guard.sh" "$TARGET_HOME/.local/bin/git-guard"
if [ "$DRY_RUN" -eq 0 ]; then
	chmod +x "$TARGET_HOME/.local/bin/git-guard"
fi
add_include

if [ -d .git ]; then
	if [ "$DRY_RUN" -eq 1 ]; then
		printf 'install: would install pre-push hook in %s\n' "$PWD"
	else
		cp -- "$SRC_DIR/bin/git-guard.sh" .git/hooks/pre-push
		chmod +x .git/hooks/pre-push
		printf 'install: installed pre-push hook in %s\n' "$PWD"
	fi
fi
