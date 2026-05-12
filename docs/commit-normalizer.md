# Commit Message Normalizer

A POSIX-shell `commit-msg` git hook that rewrites commit messages on the
way into the repository so the history stays consistent with a
Conventional-Commits-style format.

## Rules

The hook applies the following transformations to the in-flight commit
message before git stores it:

1. **Lowercase type prefix.** Subjects must start with one of:
   `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `build`, `ci`,
   `perf`, `style`, `revert`. The type and any `(scope)` are lowercased.
2. **Auto-detect missing type.** If the subject has no recognized
   prefix, one is inferred from the staged paths
   (`docs`/`test`/`ci`/`build`) and falls back to `chore`. The original
   text is kept as the description.
3. **Capitalize the description.** The first character of the
   description (everything after `type(scope)!:`) is uppercased.
4. **Strip trailing periods** from the subject.
5. **Wrap body lines at 72 columns.** Lines under 72 chars are left
   untouched; longer lines are word-wrapped, preserving leading
   indentation.
6. **Normalize blank lines.** Leading and trailing blanks are dropped;
   runs of consecutive blank lines collapse to a single blank line;
   exactly one blank line separates the subject from the body and the
   body from the trailers.
7. **Preserve trailers.** A trailing paragraph whose lines all look like
   `Token: value` (with optional continuation lines beginning with
   whitespace) is treated as a git trailer block and left untouched.
   Examples: `Signed-off-by`, `Co-Authored-By`, `Nightshift-Task`,
   `Nightshift-Ref`, `Closes`, `Reviewed-by`.
8. **Strip comments and scissor sections.** Lines beginning with `#`
   and everything past the verbose `------------------------ >8 ----`
   scissor line are removed before normalization.

The hook is a no-op for `Merge ...`, `fixup! ...`, `squash! ...`,
`amend! ...`, and `Revert ...` commits.

## Installation

From the repository root:

```sh
scripts/install-commit-msg-hook.sh
```

This creates `.git/hooks/commit-msg` as a relative symlink pointing at
`scripts/normalize-commit-msg.sh`. If a `commit-msg` hook already
exists and isn't already linked to ours, it is backed up to
`.git/hooks/commit-msg.bak`. Pass `--force` to overwrite without
backing up.

## Manual use

The hook script is a plain command and can be run directly against a
file containing a message:

```sh
scripts/normalize-commit-msg.sh /path/to/COMMIT_EDITMSG
```

The file is rewritten in place.

## Bypassing the hook

To commit without running the normalizer (for example, when applying a
patch verbatim or recovering from an error):

```sh
git commit --no-verify -m "..."
```

You can also disable the hook for a single invocation via the
environment variable used by the hook itself:

```sh
NORMALIZE_COMMIT_SKIP=1 git commit -m "..."
```

## Exit codes

| Code | Meaning                                                 |
|------|---------------------------------------------------------|
| 0    | Message normalized successfully (or passed through).    |
| 1    | Hook was invoked without a valid message file argument. |
| 2    | Commit message is empty after comments are stripped.    |
| 3    | Subject has a type prefix but no description.           |

## Running the tests

```sh
tests/test-normalize-commit-msg.sh
```

The harness runs the hook against a table of input/expected pairs and
prints `PASS`/`FAIL` per case. It overrides the staged-path
auto-detection via `NORMALIZE_COMMIT_DEFAULT_TYPE` for deterministic
runs without a real git index.
