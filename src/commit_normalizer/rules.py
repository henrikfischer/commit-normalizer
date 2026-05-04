import sys


def capitalize_subject(subject: str) -> str:
    if not subject:
        return subject
    return subject[0].upper() + subject[1:]


def strip_trailing_period(subject: str) -> str:
    return subject.rstrip(".")


def warn_long_subject(subject: str) -> str:
    if len(subject) > 72:
        print(
            f"warning: subject line is {len(subject)} chars (limit: 72)",
            file=sys.stderr,
        )
    return subject


def ensure_blank_line_before_body(lines: list[str]) -> list[str]:
    if len(lines) < 2:
        return lines
    if lines[1].strip() != "":
        return [lines[0], ""] + lines[1:]
    return lines


def strip_trailing_whitespace(lines: list[str]) -> list[str]:
    return [line.rstrip() for line in lines]
