# commit-normalizer

Normalize Git commit messages into a clean, conventional shape using a small set
of composable rules.

`commit-normalizer` takes a raw commit message and applies a fixed pipeline of
formatting rules to it: it capitalizes the subject line, removes trailing
periods, trims trailing whitespace, guarantees a blank line between the subject
and the body, and warns when the subject grows past 72 characters. The result is
a tidy, predictable message regardless of how it was originally typed.

```text
fix the bug.            ->  Fix the bug
this is the body.           <blank line>
                            this is the body.
```

## Features

- **Capitalize the subject** – the first character of the subject line is
  uppercased.
- **Strip the trailing period** – a subject ending in `.` (or several) has them
  removed.
- **Warn on long subjects** – subjects longer than 72 characters trigger a
  warning on `stderr` (the text itself is left unchanged).
- **Insert a blank line before the body** – if a body follows the subject with no
  separating blank line, one is added.
- **Trim trailing whitespace** – trailing spaces and tabs are removed from every
  line, and trailing blank lines are dropped.

## Requirements

- Python 3.13 (the package is distributed as `cpython-313` bytecode).

## Installation

> **Note:** the repository currently ships the package under a `src/` layout but
> does **not** include packaging metadata (there is no `pyproject.toml` or
> `setup.py`). As a result `pip install -e .` does not work yet. Until packaging
> metadata is added, run the tool directly from the source tree as shown below.
> See [CONTRIBUTING.md](CONTRIBUTING.md) for the recommended next step.

Clone the repository and put `src/` on your `PYTHONPATH`:

```bash
git clone https://github.com/henrikfischer/commit-normalizer.git
cd commit-normalizer
export PYTHONPATH="$PWD/src"
```

## Quick start

```python
from commit_normalizer.normalizer import normalize

raw = "fix the bug.\nthis is the body."
print(normalize(raw))
# Fix the bug
#
# this is the body.
```

`normalize()` is the main entry point. The individual rules live in
`commit_normalizer.rules` and can be used on their own:

```python
from commit_normalizer.rules import capitalize_subject, strip_trailing_period

capitalize_subject("fix typo")      # "Fix typo"
strip_trailing_period("fix typo.")  # "fix typo"
```

See [docs/usage.md](docs/usage.md) for a task-oriented guide and
[docs/api.md](docs/api.md) for the full API reference.

## Running the tests

The test suite uses Python's `unittest` and is run with `pytest`:

```bash
PYTHONPATH=src python -m pytest tests/
```

It can also be run with the standard-library test runner:

```bash
PYTHONPATH=src python -m unittest discover -s tests
```

## Linting

The project is linted with [Ruff](https://docs.astral.sh/ruff/):

```bash
ruff check .
```

## Project layout

```
commit-normalizer/
├── README.md                       # this file
├── CONTRIBUTING.md                 # contributor guide
├── docs/
│   ├── usage.md                    # task-oriented usage guide
│   └── api.md                      # API reference
├── src/
│   └── commit_normalizer/
│       ├── __init__.py             # package marker (currently empty)
│       ├── normalizer.py           # normalize() — the pipeline entry point
│       └── rules.py                # individual normalization rules
└── tests/
    └── test_normalizer.py          # unittest-based test suite
```

## Contributing

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) for
development setup, how to run the tests and linter, branching/PR conventions, and
the commit-message format this project expects.
