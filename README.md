# git-alias-pack

Curated git aliases plus a pre-push guard that refuses non-fast-forward pushes
to `main`, `master`, and `release`.

## Quick start

```sh
git clone https://github.com/bplbaonekisfmuq/git-alias-pack
cd git-alias-pack
./install.sh --dry-run
./install.sh
```

Sample output from the dry run:

```text
install: would write /home/user/.gitconfig.aliases
install: would write /home/user/.local/bin/git-guard
install: would add include to /home/user/.gitconfig
install: would install pre-push hook in /home/user/src/git-alias-pack
```

After that, `git st`, `git lg`, and `git sync` come from the pack, and every
`git push` from the current repository runs through the guard.

## What gets installed

| Path | Purpose |
| --- | --- |
| `~/.gitconfig.aliases` | alias definitions pulled in by `[include]` |
| `~/.local/bin/git-guard` | standalone pre-push checker |
| `~/.gitconfig` | gains one `[include] path = ~/.gitconfig.aliases` block |
| `.git/hooks/pre-push` | guard copy, only when run inside a repository |

Existing files are copied to `<name>.bak.<timestamp>` before being replaced,
so a second run is a no-op and includes never stack.

## Aliases

Grouped by task, all read-only or reversible:

```text
st        status --short --branch
lg        decorated graph log
branches  local branches sorted by committer date
ff        pull --ff-only
rb        rebase --autostash
sync      fetch --prune --all, then a short status
cleanup   interactive removal of merged branches
```

Anything that rewrites published history is intentionally absent. That work
belongs to the guard.

## Force-push guard

The hook reads the ref pairs git hands to `pre-push` and blocks a push when
the remote commit is not an ancestor of the local commit on a protected
branch. Deleting a protected branch is blocked the same way.

```sh
ALLOW_FORCE_PUSH=1 git push --force-with-lease origin main
```

The override lasts for one command; `PROTECTED_BRANCHES` widens the list.

## Project layout

```text
.gitconfig          entry point with the include block
gitconfig.aliases   the alias pack itself
bin/git-guard.sh    pre-push checker, no dependencies beyond git
install.sh          idempotent installer with --dry-run
tests/smoke.sh      syntax, alias coverage, guard behaviour
```

## Development and tests

```sh
bash -n install.sh bin/git-guard.sh tests/smoke.sh
./tests/smoke.sh
```

The suite prints one `ok` or `fail` line per check and exits non-zero when
anything fails.

## Limitations

The guard trusts the remote-tracking refs it is handed, so fetch first.

## License

MIT, see `LICENSE`.
