#!/usr/bin/env bash
set -e

HOOK_DIR=".git/hooks"
HOOK_FILE="$HOOK_DIR/commit-msg"

if [ ! -d "$HOOK_DIR" ]; then
    echo "Error: not in a git repository root (no .git/hooks found)" >&2
    exit 1
fi

cat > "$HOOK_FILE" << 'EOF'
#!/usr/bin/env bash
python3 -m commit_normalizer "$1"
EOF

chmod +x "$HOOK_FILE"
echo "Installed commit-msg hook to $HOOK_FILE"
echo "Make sure src/ is on your PYTHONPATH or install the package first."
