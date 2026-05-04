# commit-normalizer

A standalone Python tool that normalizes git commit messages, usable as a `commit-msg` hook.

## Rules

1. **Capitalize subject** — first word of the subject line is capitalized
2. **Strip trailing period** — trailing `.` characters are removed from the subject line
3. **Warn on long subject** — prints a warning to stderr if subject exceeds 72 characters (message is preserved as-is)
4. **Blank line before body** — ensures a blank line separates subject from body when body is present
5. **Strip trailing whitespace** — trailing spaces/tabs are removed from all lines

## Usage

### As a git hook (recommended)

Run the install script from your repository root:

```bash
bash /path/to/commit-normalizer/install.sh
```

This installs a `commit-msg` hook that automatically normalizes commit messages on each commit.

The hook requires `commit_normalizer` to be importable. Either install the package or add `src/` to `PYTHONPATH`:

```bash
export PYTHONPATH=/path/to/commit-normalizer/src:$PYTHONPATH
```

### Manually via stdin

```bash
echo "fix the bug." | python3 -m commit_normalizer
# Output: Fix the bug
```

### Manually via file

```bash
python3 -m commit_normalizer path/to/COMMIT_EDITMSG
```

## Running tests

```bash
python3 -m unittest discover tests -v
```

## Project structure

```
src/
  commit_normalizer/
    __init__.py
    normalizer.py   # main normalize() function
    rules.py        # individual rule functions
    __main__.py     # CLI entry point
tests/
  test_normalizer.py
install.sh          # git hook installer
```
