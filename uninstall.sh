#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== EarSay MCP Uninstaller ==="
echo ""

REMOVED=0

if [ -d ".venv" ]; then
    echo "Removing virtual environment..."
    rm -rf .venv
    REMOVED=1
fi

if [ -L ~/.local/bin/earsay-mcp ]; then
    echo "Removing symlink (~/.local/bin/earsay-mcp)..."
    rm -f ~/.local/bin/earsay-mcp
    REMOVED=1
fi

VENV_BIN="$SCRIPT_DIR/.venv/bin"
EXPORT_LINE="export PATH=\"$VENV_BIN:\$PATH\""

for profile in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
    if [ -f "$profile" ] && grep -qF "$EXPORT_LINE" "$profile" 2>/dev/null; then
        echo "Removing PATH entry from $profile..."
        if [[ "$(uname -s)" == "Darwin" ]]; then
            sed -i '' "/# Added by earsay-mcp installer/d" "$profile"
            sed -i '' "\|$EXPORT_LINE|d" "$profile"
        else
            sed -i "/# Added by earsay-mcp installer/d" "$profile"
            sed -i "\|$EXPORT_LINE|d" "$profile"
        fi
        REMOVED=1
    fi
done

if [ "$REMOVED" -eq 0 ]; then
    echo "Nothing to uninstall. EarSay MCP is not installed here."
else
    echo ""
    echo "EarSay MCP has been removed."
    echo ""
    echo "If you also want to remove earsay itself, run:"
    echo "  ./uninstall.sh   (from the earsay repo directory)"
    echo ""
    echo "Also remove the 'earsay' entry from your OpenCode config file:"
    if [[ "$(uname -s)" == "Darwin" ]]; then
        echo "  ~/Library/Application Support/OpenCode/opencode.jsonc"
    else
        echo "  ~/.config/opencode/opencode.jsonc"
    fi
fi
