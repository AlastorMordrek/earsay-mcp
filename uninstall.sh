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

for profile in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
    if [ -f "$profile" ]; then
        if grep -q "# Added by earsay-mcp installer" "$profile" 2>/dev/null; then
            echo "Removing installer entries from $profile..."
            if [[ "$(uname -s)" == "Darwin" ]]; then
                sed -i '' '/# Added by earsay-mcp installer/d' "$profile"
                sed -i '' '/^$/N;/^\n$/d' "$profile"
            else
                sed -i '/# Added by earsay-mcp installer/d' "$profile"
                sed -i '/^$/N;/^\n$/d' "$profile"
            fi
            REMOVED=1
        fi
    fi
done

if [ "$REMOVED" -eq 0 ]; then
    echo "Nothing to uninstall. EarSay MCP is not installed here."
else
    echo ""
    echo "EarSay MCP has been removed. Don't forget to remove the 'earsay'"
    echo "entry from your OpenCode config file:"
    if [[ "$(uname -s)" == "Darwin" ]]; then
        echo "  ~/Library/Application Support/OpenCode/opencode.jsonc"
    else
        echo "  ~/.config/opencode/opencode.jsonc"
    fi
    echo ""
    echo "If you also want to remove earsay, run:"
    echo "  cd ~/missions/my-opencode/earsay && ./uninstall.sh"
    echo ""
    echo "If you used pipx, uninstall with:"
    echo "  pipx uninstall earsay-mcp"
fi
