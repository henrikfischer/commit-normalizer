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

## Project status — not runnable as shipped

> **Important.** This repository currently ships the package as **compiled
> bytecode only**. Every module under `src/commit_normalizer/` and the test
> module under `tests/` exist solely as `.pyc` files inside `__pycache__/`
> directories — there are **no `.py` source files**:
>
> ```
> src/commit_normalizer/__pycache__/__init__.cpython-313.pyc
> src/commit_normalizer/__pycache__/normalizer.cpython-313.pyc
> src/commit_normalizer/__pycache__/rules.cpython-313.pyc
> tests/__pycache__/test_normalizer.cpython-313.pyc
> ```
>
> A `.pyc` file inside `__pycache__/` is only a *cache* of an already-existing
> sibling `.py` module; Python will not import it on its own. With the `.py`
> sources missing, **the package cannot be imported, run, or tested as it stands
> today**:
>
> - `from commit_normalizer.normalizer import normalize` raises
>   `ModuleNotFoundError: No module named 'commit_normalizer.normalizer'`.
> - `PYTHONPATH=src python -m pytest tests/` and `python -m unittest discover -s
>   tests` both collect **zero** tests.
>
> The installation, quick-start, hook, and test instructions below describe the
> **intended** workflow that applies **once the `.py` sources (or proper
> packaging) are restored**. They are documented now so the workflow is ready,
> but they will not work against the repository in its current bytecode-only
> state. Restoring the sources is the project's top priority — see
> [CONTRIBUTING.md](CONTRIBUTING.md).
>
> The behavior documented throughout these docs was recovered by loading and
> executing the compiled bytecode under Python 3.13; see [docs/api.md](docs/api.md)
> for exactly how that was done and how far it can be trusted.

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

- Python 3.13 — the recovered bytecode targets `cpython-313`.

## Installation (applies once sources are restored)

> The steps in this section **do not work today**; see
> [Project status](#project-status--not-runnable-as-shipped). They describe the
> intended setup once the `.py` sources are present in `src/commit_normalizer/`.

The repository uses a `src/` layout but ships **no packaging metadata** (there is
no `pyproject.toml` or `setup.py`), so `pip install -e .` is not supported.
Adding that metadata is a tracked next step (see [CONTRIBUTING.md](CONTRIBUTING.md)).
Until then, the package is intended to be used by cloning the repository and
putting `src/` on your `PYTHONPATH`:

```bash
git clone https://github.com/henrikfischer/commit-normalizer.git
cd commit-normalizer
export PYTHONPATH="$PWD/src"   # importable only once src/commit_normalizer/*.py exist
```

## Quick start (applies once sources are restored)

> The snippet below reflects the **verified behavior** of the compiled bytecode,
> but it will run only after the `.py` sources are restored. Against the
> repository as shipped, the `import` line raises `ModuleNotFoundError`.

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

## Running the tests (applies once sources are restored)

> **As shipped, `pytest` and `unittest` collect zero tests** because the test
> `.py` source is absent — only `tests/__pycache__/test_normalizer.cpython-313.pyc`
> remains, and a `.pyc` inside `__pycache__/` cannot be collected on its own. The
> commands below are the intended workflow once the test source is restored.

The test suite uses Python's `unittest` and is run with `pytest`:

```bash
PYTHONPATH=src python -m pytest tests/
```

It can also be run with the standard-library test runner:

```bash
PYTHONPATH=src python -m unittest discover -s tests
```

The compiled test bytecode contains **29 tests across six classes**; see
[CONTRIBUTING.md](CONTRIBUTING.md#running-the-tests) for the breakdown.

## Linting

The project is intended to be linted with [Ruff](https://docs.astral.sh/ruff/):

```bash
ruff check .
```

Ruff operates on `.py` files, so it has nothing to check until the sources are
restored.

## Project layout

As the repository stands today, the package and test trees contain **only
compiled bytecode** — there are no `.py` files:

```
commit-normalizer/
├── README.md                       # this file
├── CONTRIBUTING.md                 # contributor guide
├── docs/
│   ├── usage.md                    # task-oriented usage guide
│   └── api.md                      # API reference
├── src/
│   └── commit_normalizer/
│       └── __pycache__/
│           ├── __init__.cpython-313.pyc
│           ├── normalizer.cpython-313.pyc
│           └── rules.cpython-313.pyc
└── tests/
    └── __pycache__/
        └── test_normalizer.cpython-313.pyc
```

Once the `.py` sources are restored, the intended layout is:

```
src/
└── commit_normalizer/
    ├── __init__.py                 # package marker (empty)
    ├── normalizer.py               # normalize() — the pipeline entry point
    └── rules.py                    # individual normalization rules
tests/
└── test_normalizer.py             # unittest-based test suite
```

## Contributing

Contributions are welcome — and the most valuable one right now is restoring the
missing `.py` sources so the package is runnable again. Please read
[CONTRIBUTING.md](CONTRIBUTING.md) for development setup, how to run the tests and
linter, branching/PR conventions, and the commit-message format this project
expects.
