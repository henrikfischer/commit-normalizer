#!/bin/sh
# test-normalize-commit-msg.sh
#
# Table-driven test harness for scripts/normalize-commit-msg.sh.
# Each test feeds a sample commit message to the hook (with the
# default-type override pinned for determinism) and compares the
# rewritten file or the exit code against an expected value.

set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SCRIPT="$SCRIPT_DIR/../scripts/normalize-commit-msg.sh"

if [ ! -x "$SCRIPT" ]; then
    echo "test-normalize-commit-msg: hook not found or not executable: $SCRIPT" >&2
    exit 1
fi

PASS=0
FAIL=0

normalize() {
    # $1 = default type, $2 = input
    f=$(mktemp 2>/dev/null || mktemp -t ncm-test)
    printf '%s' "$2" > "$f"
    NORMALIZE_COMMIT_DEFAULT_TYPE="$1" "$SCRIPT" "$f" >/dev/null 2>&1
    rc=$?
    if [ "$rc" -ne 0 ]; then
        echo "__RC=$rc__"
    else
        cat "$f"
    fi
    rm -f "$f"
}

normalize_rc() {
    # $1 = default type, $2 = input  -> prints exit code only
    f=$(mktemp 2>/dev/null || mktemp -t ncm-test)
    printf '%s' "$2" > "$f"
    NORMALIZE_COMMIT_DEFAULT_TYPE="$1" "$SCRIPT" "$f" >/dev/null 2>&1
    rc=$?
    rm -f "$f"
    echo "$rc"
}

assert_eq() {
    name="$1"
    expected="$2"
    actual="$3"
    if [ "$expected" = "$actual" ]; then
        PASS=$((PASS + 1))
        printf '  PASS  %s\n' "$name"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL  %s\n' "$name"
        printf '    --- expected ---\n'
        printf '%s\n' "$expected" | sed 's/^/    | /'
        printf '    --- actual ---\n'
        printf '%s\n' "$actual" | sed 's/^/    | /'
        printf '    --- end ---\n'
    fi
}

# ---------------------------------------------------------------- subjects --

input='FIX: bug'
expected='fix: Bug'
assert_eq 'lowercase type prefix' "$expected" "$(normalize chore "$input")"

input='feat: add feature'
expected='feat: Add feature'
assert_eq 'capitalize description' "$expected" "$(normalize chore "$input")"

input='feat: add feature.'
expected='feat: Add feature'
assert_eq 'strip trailing period' "$expected" "$(normalize chore "$input")"

input='feat: add feature...'
expected='feat: Add feature'
assert_eq 'strip multiple trailing periods' "$expected" "$(normalize chore "$input")"

input='Feat(API): add Endpoint.'
expected='feat(api): Add Endpoint'
assert_eq 'lowercase scope' "$expected" "$(normalize chore "$input")"

input='feat!: drop old api'
expected='feat!: Drop old api'
assert_eq 'preserve breaking-change marker' "$expected" "$(normalize chore "$input")"

input='feat(api)!: drop endpoint'
expected='feat(api)!: Drop endpoint'
assert_eq 'preserve scope and breaking marker' "$expected" "$(normalize chore "$input")"

input='update the readme'
expected='chore: Update the readme'
assert_eq 'auto-prefix with default type' "$expected" "$(normalize chore "$input")"

input='update docs'
expected='docs: Update docs'
assert_eq 'auto-prefix with docs detection' "$expected" "$(normalize docs "$input")"

input='wip: hack hack hack'
expected='chore: Wip: hack hack hack'
assert_eq 'unknown type becomes part of description' "$expected" "$(normalize chore "$input")"

input='   feat: add thing'
expected='chore: Feat: add thing'
assert_eq 'leading spaces invalidate type prefix' "$expected" "$(normalize chore "$input")"

# ---------------------------------------------------------------- body wrap --

long='This is a really long sentence that ought to be wrapped at the standard seventy two column limit by the hook.'
input=$(printf 'feat: long body\n\n%s\n' "$long")
expected=$(printf 'feat: Long body\n\nThis is a really long sentence that ought to be wrapped at the standard\nseventy two column limit by the hook.')
assert_eq 'hard-wrap long body line at 72 chars' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: short body\n\nShort line.\nAnother short line.\n')
expected=$(printf 'feat: Short body\n\nShort line.\nAnother short line.')
assert_eq 'preserve short lines verbatim' "$expected" "$(normalize chore "$input")"

# ------------------------------------------------------------- blank lines --

input=$(printf 'feat: body sep\n\n\n\nBody after many blanks.\n')
expected=$(printf 'feat: Body sep\n\nBody after many blanks.')
assert_eq 'collapse multiple blank lines between subject and body' "$expected" "$(normalize chore "$input")"

input=$(printf '\n\nfeat: trim\n\nBody.\n\n\n')
expected=$(printf 'feat: Trim\n\nBody.')
assert_eq 'trim leading and trailing blank lines' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: subject\n   \n   \nBody.\n')
expected=$(printf 'feat: Subject\n\nBody.')
assert_eq 'whitespace-only lines collapse like blank lines' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: trailing ws   \n\nBody with trailing spaces.   \n')
expected=$(printf 'feat: Trailing ws\n\nBody with trailing spaces.')
assert_eq 'strip trailing whitespace from every line' "$expected" "$(normalize chore "$input")"

# ----------------------------------------------------------------- trailers --

input=$(printf 'feat: trailers\n\nBody.\n\nSigned-off-by: Alice <a@example.com>\nCo-Authored-By: Bob <b@example.com>\n')
expected=$(printf 'feat: Trailers\n\nBody.\n\nSigned-off-by: Alice <a@example.com>\nCo-Authored-By: Bob <b@example.com>')
assert_eq 'preserve standard trailers' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: nightshift\n\nBody.\n\nNightshift-Task: commit-normalize\nNightshift-Ref: https://github.com/marcus/nightshift\n')
expected=$(printf 'feat: Nightshift\n\nBody.\n\nNightshift-Task: commit-normalize\nNightshift-Ref: https://github.com/marcus/nightshift')
assert_eq 'preserve nightshift trailers' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: cont\n\nBody.\n\nLong-Trailer: line one\n continuation of trailer\nOther-Trailer: x\n')
expected=$(printf 'feat: Cont\n\nBody.\n\nLong-Trailer: line one\n continuation of trailer\nOther-Trailer: x')
assert_eq 'preserve trailer continuation lines' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: only trailers\n\nSigned-off-by: Alice <a@example.com>\n')
expected=$(printf 'feat: Only trailers\n\nSigned-off-by: Alice <a@example.com>')
assert_eq 'message with no body but with trailers' "$expected" "$(normalize chore "$input")"

# Trailer-shaped lines inside the body (with no blank separator) stay in body.
input=$(printf 'feat: not trailers\n\nSee: it is part of the body.\nAnd a second body line.\n')
expected=$(printf 'feat: Not trailers\n\nSee: it is part of the body.\nAnd a second body line.')
assert_eq 'trailer-shaped lines inside body are preserved as body' "$expected" "$(normalize chore "$input")"

# ---------------------------------------------------------- pass-through ----

input='Merge branch '\''main'\'' into feature'
expected='Merge branch '\''main'\'' into feature'
assert_eq 'merge commit is passed through unchanged' "$expected" "$(normalize chore "$input")"

input='fixup! feat: the original subject'
expected='fixup! feat: the original subject'
assert_eq 'fixup! commit is passed through unchanged' "$expected" "$(normalize chore "$input")"

input='squash! feat: the original subject'
expected='squash! feat: the original subject'
assert_eq 'squash! commit is passed through unchanged' "$expected" "$(normalize chore "$input")"

# --------------------------------------------------- comments and scissors --

input=$(printf '# Comment line\nfeat: real subject\n# another comment\n\nBody.\n')
expected=$(printf 'feat: Real subject\n\nBody.')
assert_eq 'comment lines are stripped' "$expected" "$(normalize chore "$input")"

input=$(printf 'feat: subj\n\nBody before scissor.\n# ------------------------ >8 ------------------------\nDiff goes here\nmore diff\n')
expected=$(printf 'feat: Subj\n\nBody before scissor.')
assert_eq 'scissor section is dropped' "$expected" "$(normalize chore "$input")"

# ---------------------------------------------------------------- errors ----

assert_eq 'empty message errors with rc=2' '2' "$(normalize_rc chore '')"
assert_eq 'whitespace-only message errors with rc=2' '2' "$(normalize_rc chore "$(printf '\n  \n\n')")"
assert_eq 'comments-only message errors with rc=2' '2' "$(normalize_rc chore "$(printf '# hi\n# there\n')")"
assert_eq 'empty description after prefix errors with rc=3' '3' "$(normalize_rc chore 'feat:   ')"

# ------------------------------------------------------------------ summary --

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
exit 0
