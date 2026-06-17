# Usage guide

This guide shows how to use `commit-normalizer` to clean up Git commit messages.
For a complete description of every function and its signature, see
[api.md](api.md).

> **Heads up — not runnable as shipped.** The package currently exists only as
> compiled `cpython-313` bytecode under `__pycache__/`; there are no `.py` source
> files, so it **cannot be imported or run today** (see the
> [README](../README.md#project-status--not-runnable-as-shipped)). The code in
> this guide reflects the behavior recovered from that bytecode and describes the
> **intended** workflow once the `.py` sources are restored. Run against the
> repository as it stands, every `import` line below raises
> `ModuleNotFoundError`.

## Setup (applies once sources are restored)

`commit-normalizer` uses a `src/` layout without packaging metadata yet (see the
note in the [README](../README.md#installation-applies-once-sources-are-restored)),
so — once the `.py` sources exist — add `src/` to your `PYTHONPATH` before
importing it:

```bash
export PYTHONPATH="$PWD/src"
```

Everything below assumes Python 3.13. The worked examples show the exact values
the recovered bytecode produces; they simply cannot be executed until the sources
are present.

## Normalize a full message

`normalize()` is the high-level entry point. Give it a raw commit message and it
returns the normalized version.

```python
from commit_normalizer.normalizer import normalize

normalize("fix the bug.")
# 'Fix the bug\n'
```

A message with a body is reflowed so the subject and body are separated by a
single blank line:

```python
normalize("fix the bug.\nthis is the body.")
# 'Fix the bug\n\nthis is the body.\n'
```

### What `normalize()` does, step by step

The pipeline runs in this fixed order:

1. Split the message into lines.
2. Trim trailing whitespace from every line and drop any trailing blank lines.
3. If nothing is left, return the **original** message unchanged.
4. Capitalize the first character of the subject line.
5. Strip trailing period(s) from the subject.
6. Warn (on `stderr`) if the subject exceeds 72 characters.
7. Ensure a blank line separates the subject from the body.
8. Join the lines with `\n` and append a trailing newline.

### Examples

| Input | Output |
| --- | --- |
| `"fix the bug."` | `"Fix the bug\n"` |
| `"add feature   \n\nbody here  "` | `"Add feature\n\nbody here\n"` |
| `"Subject only"` | `"Subject only\n"` |
| `""` | `""` (returned unchanged) |
| `"   "` | `"   "` (no content after trimming — returned unchanged) |

> **Note:** when a message has no content after trimming (empty or
> whitespace-only), `normalize()` returns the original input verbatim rather than
> an empty normalized string.

## Use individual rules

Every rule in `commit_normalizer.rules` is a plain, side-effect-light function and
can be used independently of `normalize()`.

### Capitalize the subject

```python
from commit_normalizer.rules import capitalize_subject

capitalize_subject("fix typo")    # 'Fix typo'
capitalize_subject("Fix typo")    # 'Fix typo'  (already capitalized)
capitalize_subject("123 thing")   # '123 thing' (leading digit is unaffected)
capitalize_subject("")            # ''
```

### Strip a trailing period

```python
from commit_normalizer.rules import strip_trailing_period

strip_trailing_period("fix typo.")    # 'fix typo'
strip_trailing_period("fix typo...")  # 'fix typo'  (all trailing periods removed)
strip_trailing_period("fix typo")     # 'fix typo'
```

### Warn on a long subject

`warn_long_subject` returns the subject **unchanged**; its only effect is printing
a warning to `stderr` when the subject is longer than 72 characters.

```python
from commit_normalizer.rules import warn_long_subject

warn_long_subject("a short subject")      # returns it unchanged, no warning
warn_long_subject("x" * 73)               # returns it unchanged, prints:
# warning: subject line is 73 chars (limit: 72)
```

### Ensure a blank line before the body

Operates on a list of lines. If the line directly after the subject is non-empty,
a blank line is inserted between them.

```python
from commit_normalizer.rules import ensure_blank_line_before_body

ensure_blank_line_before_body(["subject", "body line"])
# ['subject', '', 'body line']

ensure_blank_line_before_body(["subject", "", "body line"])
# ['subject', '', 'body line']  (already separated)

ensure_blank_line_before_body(["subject"])
# ['subject']  (fewer than 2 lines — returned as-is)
```

### Strip trailing whitespace

Operates on a list of lines and trims trailing whitespace from each one.

```python
from commit_normalizer.rules import strip_trailing_whitespace

strip_trailing_whitespace(["a  ", "b\t", "c"])
# ['a', 'b', 'c']
```

## Wiring it into Git

> This is a sketch of the **intended** integration, not a working setup. Because
> the package is bytecode-only today, the `import` line below raises
> `ModuleNotFoundError`; the hook becomes usable only after the `.py` sources are
> restored.

A common use is a `commit-msg` hook that rewrites the message file in place. A
minimal example:

```python
#!/usr/bin/env python3
import sys
from commit_normalizer.normalizer import normalize

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    message = f.read()

with open(path, "w", encoding="utf-8") as f:
    f.write(normalize(message))
```

Save this as `.git/hooks/commit-msg`, make it executable, and ensure `src/` is on
`PYTHONPATH` for the hook's environment.

> This hook example is provided as documentation only. The repository ships
> neither a hook script nor a command-line entry point, and — because the package
> is bytecode-only today — the `import` line above will fail with
> `ModuleNotFoundError` until the `.py` sources are restored.
