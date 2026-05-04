from .rules import (
    capitalize_subject,
    strip_trailing_period,
    warn_long_subject,
    ensure_blank_line_before_body,
    strip_trailing_whitespace,
)


def normalize(message: str) -> str:
    lines = message.splitlines()

    # Strip trailing whitespace from all lines first
    lines = strip_trailing_whitespace(lines)

    # Remove trailing blank lines
    while lines and lines[-1] == "":
        lines.pop()

    if not lines:
        return message

    subject = lines[0]
    subject = capitalize_subject(subject)
    subject = strip_trailing_period(subject)
    subject = warn_long_subject(subject)
    lines[0] = subject

    lines = ensure_blank_line_before_body(lines)

    return "\n".join(lines) + "\n"
