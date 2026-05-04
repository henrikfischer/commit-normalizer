import sys
from .normalizer import normalize


def main():
    if len(sys.argv) >= 2:
        filepath = sys.argv[1]
        with open(filepath, "r") as f:
            message = f.read()
        normalized = normalize(message)
        with open(filepath, "w") as f:
            f.write(normalized)
    else:
        message = sys.stdin.read()
        sys.stdout.write(normalize(message))


if __name__ == "__main__":
    main()
