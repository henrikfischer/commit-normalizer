# Contributing to commit-normalizer

Thanks for your interest in improving `commit-normalizer`. This guide covers how
to set up a development environment, run the tests and linter, and the
branching, pull-request, and commit-message conventions the project follows.

## Development setup

The project requires **Python 3.13**.

It uses a `src/` layout. Note that there is currently **no packaging metadata**
(`pyproject.toml` / `setup.py`), so `pip install -e .` does not work yet. Until
that is added, put `src/` on your `PYTHONPATH`:

```bash
git clone https://github.com/henrikfischer/commit-normalizer.git
cd commit-normalizer
export PYTHONPATH="$PWD/src"
```

> **Good first contribution:** adding a `pyproject.toml` so the package can be
> installed with `pip install -e .` and discovered without manual `PYTHONPATH`
> tweaks. The test suite already adds `src/` to `sys.path`, so it will keep
> working either way.

## Running the tests

The suite is written with the standard-library `unittest` framework and is run
with `pytest`:

```bash
PYTHONPATH=src python -m pytest tests/
```

You can also use the `unittest` runner directly:

```bash
PYTHONPATH=src python -m unittest discover -s tests
```

The current suite has 29 tests across six test classes
(`TestCapitalizeSubject`, `TestStripTrailingPeriod`, `TestWarnLongSubject`,
`TestEnsureBlankLineBeforeBody`, `TestStripTrailingWhitespace`, and
`TestNormalize`). Please keep it green and add tests for any new behavior.

## Linting

The project is linted with [Ruff](https://docs.astral.sh/ruff/):

```bash
ruff check .
```

Run the linter before opening a pull request and fix any reported issues.

## Branching and pull requests

- Never commit directly to `main`. Create a topic branch off `main`, e.g.
  `docs/...`, `fix/...`, or `feat/...`.
- Keep each branch focused on a single concern.
- Ensure the tests pass and the linter is clean before pushing.
- Push your branch and open a pull request against `main`, summarizing what
  changed and why. Link any related issue.
- Address review feedback with follow-up commits on the same branch.

## Commit-message format

`commit-normalizer` is itself a commit-message normalizer, so it is fitting that
commits in this repository follow the conventions the tool enforces:

- **Subject:** capitalized, no trailing period, **72 characters or fewer**.
- **Body:** separated from the subject by a single blank line; wrap prose at a
  reasonable width and explain the *why*, not just the *what*.

Example:

```text
Add pyproject.toml for editable installs

Without packaging metadata the package can't be installed with
`pip install -e .`. This adds a minimal pyproject so contributors no
longer need to set PYTHONPATH by hand.
```

### Trailers

When a commit is produced for an automated task, include the corresponding
trailers at the end of the message, for example:

```text
Nightshift-Task: docs-backfill
Nightshift-Ref: https://github.com/marcus/nightshift
```

## Documentation

User-facing documentation lives in [`docs/`](docs/) and the top-level
[`README.md`](README.md). If you change public behavior, update
[`docs/api.md`](docs/api.md) and [`docs/usage.md`](docs/usage.md) in the same
pull request.
