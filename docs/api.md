# API reference

This document describes the public API of the `commit_normalizer` package.

> **How this reference was produced.** The package's `.py` source files are not
> present in the repository; only compiled `cpython-313` bytecode remains under
> `__pycache__/`. The signatures, type annotations, and documented behavior below
> were recovered by `marshal`-loading and exercising that bytecode under Python
> 3.13 — there is no way to import the package normally while the `.py` sources
> are absent (a `.pyc` inside `__pycache__/` is only a cache and cannot be
> imported on its own). Behavior described here was confirmed by running the
> functions that way; items that could only be partially recovered are explicitly
> flagged with **⚠ uncertain**. None of the functions carries a docstring in the
> compiled bytecode.
>
> Because of this, the `import` statements shown below describe the package's
> **API shape** — they document what the imports *will* be once the sources are
> restored. Against the repository as it ships, they raise `ModuleNotFoundError`
> (see the [README](../README.md#project-status--not-runnable-as-shipped)).

## Package: `commit_normalizer`

The package exposes two modules:

- [`commit_normalizer.normalizer`](#module-commit_normalizernormalizer) — the
  `normalize()` pipeline entry point.
- [`commit_normalizer.rules`](#module-commit_normalizerrules) — the individual
  normalization rules.

`commit_normalizer/__init__.py` is **empty**, so there is no top-level
`commit_normalizer.normalize` re-export. Import from the submodules directly:

```python
from commit_normalizer.normalizer import normalize
from commit_normalizer.rules import capitalize_subject  # etc.
```

---

## Module: `commit_normalizer.normalizer`

### `normalize(message: str) -> str`

Apply the full normalization pipeline to a commit message and return the
normalized result.

**Pipeline (verified order):**

1. `lines = message.splitlines()`
2. `lines = strip_trailing_whitespace(lines)`
3. Drop trailing blank lines (pop from the end while the last line is `""`).
4. If no lines remain, return the **original `message`** unchanged.
5. `subject = capitalize_subject(lines[0])`
6. `subject = strip_trailing_period(subject)`
7. `subject = warn_long_subject(subject)` (warning only; value unchanged)
8. Write the processed subject back to `lines[0]`.
9. `lines = ensure_blank_line_before_body(lines)`
10. Return `"\n".join(lines) + "\n"`.

**Returns:** the normalized message, always terminated with a single trailing
`"\n"` — except for the empty/whitespace-only case in step 4, where the original
input is returned verbatim.

**Examples:**

```python
normalize("fix the bug.")                       # 'Fix the bug\n'
normalize("fix the bug.\nthis is the body.")    # 'Fix the bug\n\nthis is the body.\n'
normalize("")                                   # ''
```

This module imports the five rule functions from `commit_normalizer.rules`.

---

## Module: `commit_normalizer.rules`

The rules split into two groups by the type they operate on: **subject rules**
take and return a `str`; **line rules** take and return a `list[str]`.

### `capitalize_subject(subject: str) -> str`

Uppercase the first character of the subject. The remainder of the string is left
untouched, and an empty string is returned unchanged.

```python
capitalize_subject("fix bug")    # 'Fix bug'
capitalize_subject("Fix bug")    # 'Fix bug'
capitalize_subject("123 thing")  # '123 thing'
capitalize_subject("")           # ''
```

> ⚠ **uncertain (implementation detail):** the observed behavior is consistent
> with `subject[:1].upper() + subject[1:]`, but the exact source expression cannot
> be confirmed from bytecode. The behavior above is what was verified.

### `strip_trailing_period(subject: str) -> str`

Remove trailing period characters from the subject. All consecutive trailing
periods are removed.

```python
strip_trailing_period("fix bug.")    # 'fix bug'
strip_trailing_period("fix bug...")  # 'fix bug'
strip_trailing_period("fix bug")     # 'fix bug'
strip_trailing_period(".")           # ''
```

> Behavior is consistent with `subject.rstrip(".")`.

### `warn_long_subject(subject: str) -> str`

If the subject is longer than **72** characters, print a warning to `stderr`;
otherwise do nothing. **The subject is always returned unchanged** — this rule
never modifies the text.

The warning text is exactly:

```text
warning: subject line is <N> chars (limit: 72)
```

where `<N>` is the subject length. The threshold is strict: a 72-character
subject does **not** warn; a 73-character subject does.

```python
warn_long_subject("short")    # 'short'  (no output)
warn_long_subject("x" * 73)   # 'xxx...' (returned unchanged) + stderr warning
```

### `ensure_blank_line_before_body(lines: list[str]) -> list[str]`

Guarantee a blank line between the subject (`lines[0]`) and the body.

- If `len(lines) < 2`, the list is returned unchanged.
- If the second line (`lines[1]`) is non-empty after stripping, a blank line is
  inserted: returns `[lines[0], ""] + lines[1:]`.
- Otherwise the list is returned unchanged.

```python
ensure_blank_line_before_body(["subject", "body"])      # ['subject', '', 'body']
ensure_blank_line_before_body(["subject", "", "body"])  # ['subject', '', 'body']
ensure_blank_line_before_body(["subject"])              # ['subject']
```

### `strip_trailing_whitespace(lines: list[str]) -> list[str]`

Return a new list with trailing whitespace removed from each line.

```python
strip_trailing_whitespace(["a  ", "b\t", "c"])  # ['a', 'b', 'c']
```

> Behavior is consistent with `[line.rstrip() for line in lines]`.

---

## Stability notes

- All signatures and annotations above match the compiled bytecode exactly.
- Function **bodies** were validated by execution; only the precise source
  expressions behind the ⚠-flagged items are inferred rather than confirmed.
- The empty `__init__.py` means the package's import surface is the two submodules
  above. Re-exporting `normalize` (and the rules) from `__init__` would be a
  reasonable future convenience but is not currently done.
