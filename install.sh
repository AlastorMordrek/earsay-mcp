#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== EarSay MCP Installer ==="

PYTHON=""
for cmd in python3.12 python3.11 python3.10 python3; do
    if command -v "$cmd" &>/dev/null; then
        major=$("$cmd" -c "import sys; print(sys.version_info.major)" 2>/dev/null) || continue
        minor=$("$cmd" -c "import sys; print(sys.version_info.minor)" 2>/dev/null) || continue
        if [ "$major" -eq 3 ] && [ "$minor" -ge 10 ] && [ "$minor" -le 12 ]; then
            PYTHON="$cmd"
            break
        fi
    fi
done

if [ -z "$PYTHON" ]; then
    echo "Error: Python 3.10, 3.11, or 3.12 required but none found."
    echo ""
    echo "Install a compatible version:"
    echo "  pyenv install 3.12 && pyenv local 3.12"
    echo "  then re-run: ./install.sh"
    exit 1
fi

echo "Using $PYTHON ($($PYTHON --version))"

echo ""

if ! command -v earsay &>/dev/null; then
    echo "Warning: earsay CLI not found on PATH."
    echo ""
    echo "earsay-mcp requires earsay to be installed. Install it first:"
    echo "  pipx install git+https://github.com/AlastorMordrek/earsay.git"
    echo ""
    echo "Or clone and run its install script:"
    echo "  git clone https://github.com/AlastorMordrek/earsay.git"
    echo "  cd earsay && ./install.sh"
    echo ""
fi

if [ ! -d ".venv" ]; then
    echo "Creating virtual environment..."
    $PYTHON -m venv .venv
fi

echo "Installing earsay-mcp and dependencies..."
.venv/bin/pip install -e . --quiet 2>&1 | tail -1

BIN_PATH="$SCRIPT_DIR/.venv/bin/earsay-mcp"

echo ""
echo "Installation complete."
echo ""
echo "Binary location: $BIN_PATH"
echo ""
echo "To use with OpenCode, the command must be reachable."
echo "Choose how earsay-mcp should be made available:"
echo ""
echo "  [N] None — always use the full path above (default)"
echo "      You must reference the full path in your OpenCode config."
echo "      Example config:"
echo "        \"command\": \"$BIN_PATH\""
echo ""
echo "  [P] Add to PATH — adds .venv/bin to your shell profile"
echo "      'earsay-mcp' will be available from any directory after"
echo "      opening a new terminal. Also activates immediately"
echo "      in this session."
echo "      Example config:"
echo "        \"command\": \"earsay-mcp\""
echo ""
echo "  [B] Install binary — creates a symlink in ~/.local/bin"
echo "      'earsay-mcp' will be available immediately if ~/.local/bin"
echo "      is already on your PATH."
echo "      Example config:"
echo "        \"command\": \"earsay-mcp\""
echo ""

read -r -p "Which option? [N/p/b]: " choice

case "${choice:-N}" in
    [Pp])
        SHELL_NAME="$(basename "${SHELL:-/bin/bash}")"
        VENV_BIN="$SCRIPT_DIR/.venv/bin"
        EXPORT_LINE="export PATH=\"$VENV_BIN:\$PATH\""

        case "$SHELL_NAME" in
            zsh)
                PROFILE="${ZDOTDIR:-$HOME}/.zshrc"
                ;;
            bash)
                if [[ "$(uname -s)" == "Darwin" ]]; then
                    PROFILE="$HOME/.bash_profile"
                    [ -f "$PROFILE" ] || PROFILE="$HOME/.bashrc"
                else
                    PROFILE="$HOME/.bashrc"
                    [ -f "$PROFILE" ] || PROFILE="$HOME/.bash_profile"
                fi
                ;;
            *)
                PROFILE="$HOME/.profile"
                ;;
        esac

        if grep -qF "$EXPORT_LINE" "$PROFILE" 2>/dev/null; then
            echo "PATH entry already exists in $PROFILE. Skipping."
        else
            echo "" >> "$PROFILE"
            echo "# Added by earsay-mcp installer" >> "$PROFILE"
            echo "$EXPORT_LINE" >> "$PROFILE"
            echo "Added PATH entry to $PROFILE"
        fi

        export PATH="$VENV_BIN:$PATH"
        echo ""
        echo "Done. 'earsay-mcp' is now available in this session."
        echo "OpenCode config: \"command\": \"earsay-mcp\""
        ;;

    [Bb])
        BIN_DIR="$HOME/.local/bin"
        mkdir -p "$BIN_DIR"
        ln -sf "$BIN_PATH" "$BIN_DIR/earsay-mcp"
        echo ""
        echo "Symlink created: $BIN_DIR/earsay-mcp -> $BIN_PATH"

        if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
            echo ""
            echo "Note: ~/.local/bin is not on your PATH."
            echo "Add it manually to your shell profile:"
            echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
            echo "Then OpenCode config: \"command\": \"earsay-mcp\""
        else
            echo ""
            echo "'earsay-mcp' should be available now."
            echo "OpenCode config: \"command\": \"earsay-mcp\""
        fi
        ;;

    *)
        echo ""
        echo "Skipping PATH setup. Reference the full path in your OpenCode config:"
        echo "  \"command\": \"$BIN_PATH\""
        ;;
esac

echo ""
echo "---"
echo ""
echo "Add this to ~/.config/opencode/opencode.jsonc:"
echo ""
echo '  "mcpServers": {'
echo '    "earsay": {'
# shellcheck disable=SC2016
printf '      "command": "%s"\n' "$([ "${choice:-N}" = "p" ] || [ "${choice:-N}" = "P" ] || [ "${choice:-N}" = "b" ] || [ "${choice:-N}" = "B" ] && echo "earsay-mcp" || echo "$BIN_PATH")"
echo '    }'
echo '  }'
echo ""
echo "To uninstall: rm -rf $SCRIPT_DIR/.venv"
