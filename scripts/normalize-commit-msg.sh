#!/bin/sh
# normalize-commit-msg.sh
#
# Git commit-msg hook that normalizes commit messages to a
# Conventional-Commits-style format:
#   - Lowercase type prefix (feat|fix|chore|docs|refactor|test|build|ci|
#     perf|style|revert).
#   - Auto-detect a missing type from staged paths (fallback: chore).
#   - Capitalize the first letter of the description.
#   - Strip trailing periods from the subject line.
#   - Hard-wrap body lines at 72 columns.
#   - Collapse runs of blank lines to a single blank line and trim
#     leading/trailing blanks; ensure one blank line between sections.
#   - Preserve git trailers (Signed-off-by, Co-Authored-By, etc.).
#
# Usage:
#   normalize-commit-msg.sh <path-to-commit-msg-file>
#
# Environment variables:
#   NORMALIZE_COMMIT_DEFAULT_TYPE
#       Overrides type auto-detection. Useful for tests.
#   NORMALIZE_COMMIT_SKIP
#       If set to "1", the hook exits 0 without rewriting.

set -u

MSG_FILE="${1:-}"
if [ -z "$MSG_FILE" ] || [ ! -f "$MSG_FILE" ]; then
    echo "normalize-commit-msg: missing or invalid commit message file" >&2
    exit 1
fi

if [ "${NORMALIZE_COMMIT_SKIP:-0}" = "1" ]; then
    exit 0
fi

# Pass through merges, fixup!/squash!/amend!, and explicit Reverts.
first_line=$(awk 'NF && $0 !~ /^#/ { print; exit }' "$MSG_FILE")
case "$first_line" in
    "Merge "*|"fixup! "*|"squash! "*|"amend! "*|"Revert "*)
        exit 0
        ;;
esac

ALLOWED_TYPES='feat|fix|chore|docs|refactor|test|build|ci|perf|style|revert'

detect_type_from_staged() {
    paths=$(git diff --cached --name-only 2>/dev/null || true)
    if [ -z "$paths" ]; then
        echo chore
        return
    fi
    only_docs=1
    only_tests=1
    only_ci=1
    only_build=1
    has_files=0
    while IFS= read -r p; do
        [ -z "$p" ] && continue
        has_files=1
        case "$p" in
            docs/*|*.md|*.rst|*.txt|*.adoc) ;;
            *) only_docs=0 ;;
        esac
        case "$p" in
            test/*|tests/*|*_test.*|*.test.*|*[Ss]pec.*) ;;
            *) only_tests=0 ;;
        esac
        case "$p" in
            .github/workflows/*|.gitlab-ci.yml|.circleci/*|.travis.yml|azure-pipelines.yml|.drone.yml) ;;
            *) only_ci=0 ;;
        esac
        case "$p" in
            Makefile|*.mk|package.json|package-lock.json|yarn.lock|pnpm-lock.yaml|Cargo.toml|Cargo.lock|go.mod|go.sum|requirements*.txt|pyproject.toml|Dockerfile|docker-compose*.yml) ;;
            *) only_build=0 ;;
        esac
    done <<EOF
$paths
EOF
    if [ "$has_files" = 0 ]; then echo chore; return; fi
    if [ "$only_docs" = 1 ]; then echo docs; return; fi
    if [ "$only_tests" = 1 ]; then echo test; return; fi
    if [ "$only_ci" = 1 ]; then echo ci; return; fi
    if [ "$only_build" = 1 ]; then echo build; return; fi
    echo chore
}

if [ -n "${NORMALIZE_COMMIT_DEFAULT_TYPE:-}" ]; then
    DETECTED_TYPE="$NORMALIZE_COMMIT_DEFAULT_TYPE"
else
    DETECTED_TYPE=$(detect_type_from_staged)
fi

TMP=$(mktemp 2>/dev/null || mktemp -t normalize-commit-msg)
trap 'rm -f "$TMP"' EXIT INT HUP TERM

awk -v allowed="$ALLOWED_TYPES" -v detected="$DETECTED_TYPE" '
function rstrip(s) { sub(/[ \t\r]+$/, "", s); return s }
function ltrim(s)  { sub(/^[ \t]+/, "", s); return s }
function upfirst(s,   c) {
    if (length(s) == 0) return s
    c = toupper(substr(s, 1, 1))
    return c substr(s, 2)
}
function is_trailer(line) {
    return line ~ /^[A-Za-z][A-Za-z0-9-]*:[ \t]/
}
function wrap_line(text,   words, n, i, w, line, out, prefix) {
    if (length(text) <= 72) return text
    prefix = ""
    if (match(text, /^[ \t]+/)) {
        prefix = substr(text, 1, RLENGTH)
        text   = substr(text, RLENGTH + 1)
    }
    n = split(text, words, /[ \t]+/)
    out = ""; line = ""
    for (i = 1; i <= n; i++) {
        w = words[i]
        if (w == "") continue
        if (line == "") {
            line = prefix w
        } else if (length(line) + 1 + length(w) <= 72) {
            line = line " " w
        } else {
            out  = (out == "" ? line : out "\n" line)
            line = prefix w
        }
    }
    if (line != "") out = (out == "" ? line : out "\n" line)
    return out
}

BEGIN {
    n_types = split(allowed, _types, "|")
    for (i = 1; i <= n_types; i++) allowed_set[_types[i]] = 1
}

# Drop the verbose-commit scissor section and all "#"-prefixed comment lines,
# then keep a right-trimmed copy of every remaining line.
{
    if ($0 ~ /^# *-+ *>8 *-+/) { in_scissor = 1; next }
    if (in_scissor) next
    if ($0 ~ /^#/) next
    raw[++R] = rstrip($0)
}

END {
    # Trim leading and trailing blank lines.
    s = 1; while (s <= R && raw[s] == "") s++
    e = R; while (e >= s && raw[e] == "") e--
    if (s > e) {
        print "normalize-commit-msg: error: commit message is empty" > "/dev/stderr"
        exit 2
    }

    # Collapse runs of blank lines.
    N = 0
    prev_blank = 0
    for (i = s; i <= e; i++) {
        if (raw[i] == "") {
            if (prev_blank) continue
            prev_blank = 1
        } else {
            prev_blank = 0
        }
        lines[++N] = raw[i]
    }

    # Identify the trailer block: the final paragraph, provided every
    # non-continuation line in it looks like "Token: value".
    last_blank = 0
    for (i = N; i >= 1; i--) {
        if (lines[i] == "") { last_blank = i; break }
    }
    trailer_start = 0
    if (last_blank > 0 && last_blank < N) {
        all_trailers = 1
        saw_trailer  = 0
        for (i = last_blank + 1; i <= N; i++) {
            if (lines[i] ~ /^[ \t]/ && saw_trailer) continue
            if (is_trailer(lines[i])) { saw_trailer = 1; continue }
            all_trailers = 0
            break
        }
        if (all_trailers && saw_trailer) trailer_start = last_blank + 1
    }

    # --- Subject normalization ---
    subject = lines[1]
    sub(/\.+$/, "", subject)

    type = ""; scope = ""; bang = ""; desc = subject

    if (match(subject, /^[A-Za-z]+(\([^)]+\))?!?:/)) {
        head = substr(subject, 1, RLENGTH)
        desc = substr(subject, RLENGTH + 1)
        h = head
        sub(/:$/, "", h)
        if (h ~ /!$/) { bang = "!"; sub(/!$/, "", h) }
        if (match(h, /\([^)]+\)$/)) {
            scope = substr(h, RSTART + 1, RLENGTH - 2)
            type  = substr(h, 1, RSTART - 1)
        } else {
            type = h
        }
        type  = tolower(type)
        scope = tolower(scope)
        if (!(type in allowed_set)) {
            type  = detected
            scope = ""
            bang  = ""
            desc  = subject
        }
    } else {
        type = detected
    }

    desc = ltrim(desc)
    desc = rstrip(desc)
    sub(/\.+$/, "", desc)
    if (length(desc) == 0) {
        print "normalize-commit-msg: error: subject description is empty" > "/dev/stderr"
        exit 3
    }
    desc = upfirst(desc)

    new_subject = type (scope == "" ? "" : "(" scope ")") bang ": " desc

    # --- Body assembly (wrap long lines, keep paragraph structure) ---
    body_start = 2
    body_end   = (trailer_start > 0 ? trailer_start - 2 : N)
    while (body_start <= body_end && lines[body_start] == "") body_start++

    body_out = ""
    for (i = body_start; i <= body_end; i++) {
        wrapped  = wrap_line(lines[i])
        body_out = (body_out == "" ? wrapped : body_out "\n" wrapped)
    }

    # --- Trailers (unmodified) ---
    trailer_out = ""
    if (trailer_start > 0) {
        for (i = trailer_start; i <= N; i++) {
            trailer_out = (trailer_out == "" ? lines[i] : trailer_out "\n" lines[i])
        }
    }

    # --- Output ---
    printf "%s\n", new_subject
    if (body_out != "")    printf "\n%s\n", body_out
    if (trailer_out != "") printf "\n%s\n", trailer_out
}
' "$MSG_FILE" > "$TMP"
status=$?

if [ "$status" -ne 0 ]; then
    exit "$status"
fi

cat "$TMP" > "$MSG_FILE"
exit 0
