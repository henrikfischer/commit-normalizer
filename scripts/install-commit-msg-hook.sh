#!/bin/sh
# install-commit-msg-hook.sh
#
# Installs normalize-commit-msg.sh as the repository's commit-msg hook by
# creating .git/hooks/commit-msg as a relative symlink. If a hook already
# exists and isn't already pointing at our script, it is backed up to
# commit-msg.bak before being replaced.
#
# Usage:
#   scripts/install-commit-msg-hook.sh [--force]

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)
if [ -z "$REPO_ROOT" ]; then
    echo "install-commit-msg-hook: not inside a git repository" >&2
    exit 1
fi

HOOK_SRC="$SCRIPT_DIR/normalize-commit-msg.sh"
HOOKS_DIR=$(git -C "$REPO_ROOT" rev-parse --git-path hooks)
HOOK_DST="$HOOKS_DIR/commit-msg"

if [ ! -f "$HOOK_SRC" ]; then
    echo "install-commit-msg-hook: source hook not found at $HOOK_SRC" >&2
    exit 1
fi

mkdir -p "$HOOKS_DIR"
chmod +x "$HOOK_SRC"

force=0
for arg in "$@"; do
    case "$arg" in
        --force|-f) force=1 ;;
        *) echo "install-commit-msg-hook: unknown argument: $arg" >&2; exit 1 ;;
    esac
done

if [ -e "$HOOK_DST" ] || [ -L "$HOOK_DST" ]; then
    if [ -L "$HOOK_DST" ]; then
        existing=$(readlink "$HOOK_DST")
        case "$existing" in
            */normalize-commit-msg.sh|normalize-commit-msg.sh)
                echo "commit-msg hook already linked to normalize-commit-msg.sh"
                exit 0
                ;;
        esac
    fi
    if [ "$force" -ne 1 ]; then
        backup="$HOOK_DST.bak"
        echo "install-commit-msg-hook: existing hook found; backing up to $backup"
        mv "$HOOK_DST" "$backup"
    else
        rm -f "$HOOK_DST"
    fi
fi

# Use a path relative to the hooks directory so the link survives repo moves.
rel_target=$(python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$HOOK_SRC" "$HOOKS_DIR" 2>/dev/null || true)
if [ -z "$rel_target" ]; then
    rel_target="$HOOK_SRC"
fi

ln -s "$rel_target" "$HOOK_DST"
echo "Installed commit-msg hook: $HOOK_DST -> $rel_target"
