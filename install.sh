#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

OS="$(uname -s)"
HOSTNAME="$(hostname -s 2>/dev/null || echo "your-computer")"

echo "=== EarSay MCP Installer ==="
echo ""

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

echo "Detected $OS. Using $PYTHON ($($PYTHON --version))"

echo ""

if ! command -v earsay &>/dev/null; then
    echo "--------------------------------------------------"
    echo "  Warning: earsay is not on your PATH."
    echo ""
    echo "  earsay-mcp is a bridge — it connects your AI coding agent"
    echo "  (like OpenCode) to earsay, the actual transcription engine."
    echo "  Without earsay, this MCP server has nothing to talk to."
    echo ""
    echo "  Install earsay first:"
    echo "    pipx install git+https://github.com/AlastorMordrek/earsay.git"
    echo ""
    echo "  Or clone and run its installer:"
    echo "    git clone https://github.com/AlastorMordrek/earsay.git"
    echo "    cd earsay && ./install.sh"
    echo "--------------------------------------------------"
    echo ""
fi

if [ ! -d ".venv" ]; then
    echo "Creating virtual environment (a sandboxed Python workspace)..."
    $PYTHON -m venv .venv
fi

echo "Installing earsay-mcp and its dependencies..."
echo "  (MCP Python SDK, httpx)"
.venv/bin/pip install -e . --quiet 2>&1 | tail -1

BIN_PATH="$SCRIPT_DIR/.venv/bin/earsay-mcp"

echo ""
echo "--------------------------------------------------"
echo "  EarSay MCP is installed."
echo "  Binary: $BIN_PATH"
echo "--------------------------------------------------"
echo ""

echo "What is an MCP server?"
echo ""
echo "  MCP (Model Context Protocol) is a standard way for AI coding"
echo "  tools to talk to external programs. This server lets your AI"
echo "  agent use earsay to transcribe your voice in real time."
echo ""
echo "  When you add earsay-mcp to OpenCode, the agent will see voice"
echo "  tools like 'voice_start' and 'voice_get_new' that it can call"
echo "  to listen to your microphone and read what you said."
echo ""
echo "For this to work, your AI tool needs to find the 'earsay-mcp'"
echo "command. Choose how to make it reachable:"
echo ""

echo "  ┌─────────────────────────────────────────────────────────────"
echo "  │ [N] None — always use the full path (default, safest)"
echo "  │"
echo "  │     Nothing is changed on your system. In your OpenCode"
echo "  │     config, you reference the exact file location."
echo "  │"
echo "  │     Your OpenCode config would use:"
echo "  │       \"command\": \"$BIN_PATH\""
echo "  ├─────────────────────────────────────────────────────────────"
echo "  │ [P] Add to PATH — make earsay-mcp available everywhere"
echo "  │"
echo "  │     The install location is added to your shell's PATH."
echo "  │     After this, OpenCode can find it by name alone."
echo "  │"
echo "  │     This session: works immediately."
echo "  │     Future sessions: works automatically."
echo "  │"
echo "  │     Your OpenCode config would use:"
echo "  │       \"command\": \"earsay-mcp\""
echo "  ├─────────────────────────────────────────────────────────────"
echo "  │ [B] Install binary — shortcut in ~/.local/bin"
echo "  │"
echo "  │     Creates a link in ~/.local/bin, a standard folder for"
echo "  │     user-installed programs. If this folder is already on"
echo "  │     your PATH, OpenCode will find it by name."
echo "  │"
echo "  │     Your OpenCode config would use:"
echo "  │       \"command\": \"earsay-mcp\""
echo "  └─────────────────────────────────────────────────────────────"
echo ""

read -r -p "Which option? [N/p/b]: " choice

CMD_IN_CONFIG="$BIN_PATH"
case "${choice:-N}" in
    [Pp])
        VENV_BIN="$SCRIPT_DIR/.venv/bin"
        EXPORT_LINE="export PATH=\"$VENV_BIN:\$PATH\""

        case "$(basename "${SHELL:-/bin/bash}")" in
            zsh)
                PROFILE="${ZDOTDIR:-$HOME}/.zshrc"
                ;;
            bash)
                if [ "$OS" = "Darwin" ]; then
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
            echo "Already in $PROFILE — skipping."
        else
            echo "" >> "$PROFILE"
            echo "# Added by earsay-mcp installer ($(date))" >> "$PROFILE"
            echo "$EXPORT_LINE" >> "$PROFILE"
            echo "Added to $PROFILE"
        fi

        export PATH="$VENV_BIN:$PATH"
        echo ""
        echo "Done. 'earsay-mcp' is now available on $HOSTNAME."
        CMD_IN_CONFIG="earsay-mcp"
        ;;

    [Bb])
        BIN_DIR="$HOME/.local/bin"
        mkdir -p "$BIN_DIR"
        ln -sf "$BIN_PATH" "$BIN_DIR/earsay-mcp"

        if [ "$OS" = "Darwin" ]; then
            echo "Created: /Users/$USER/.local/bin/earsay-mcp -> $BIN_PATH"
        else
            echo "Created: $BIN_DIR/earsay-mcp -> $BIN_PATH"
        fi

        if [[ ":$PATH:" == *":$BIN_DIR:"* ]]; then
            echo ""
            echo "'earsay-mcp' is on your PATH on $HOSTNAME."
            CMD_IN_CONFIG="earsay-mcp"
        else
            echo ""
            echo "~/.local/bin is not on your PATH yet."
            echo "To fix this, add this line to your shell profile:"
            echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
            echo ""
            echo "For now, use the full path in your config:"
            CMD_IN_CONFIG="$BIN_PATH"
        fi
        ;;

    *)
        echo "Using default: full path only (no system changes)."
        CMD_IN_CONFIG="$BIN_PATH"
        ;;
esac

echo ""
echo "=================================================="
echo "  OpenCode Configuration"
echo "=================================================="
echo ""
echo "Add this to your OpenCode config file:"
echo ""

if [ "$OS" = "Darwin" ]; then
    echo "  ~/Library/Application Support/OpenCode/opencode.jsonc"
else
    echo "  ~/.config/opencode/opencode.jsonc"
fi

echo ""
echo "Inside the file, add or update the mcpServers section:"
echo ""
echo '  "mcpServers": {'
echo '    "earsay": {'
echo "      \"command\": \"$CMD_IN_CONFIG\""
echo '    }'
echo '  }'
echo ""
echo "--------------------------------------------------"
echo "If your file already has other MCP servers, just add the"
echo "'earsay' entry inside the existing mcpServers block."
echo "--------------------------------------------------"
echo ""
echo "After restarting OpenCode, the agent will see 8 voice tools:"
echo "  voice_start     — begin transcribing"
echo "  voice_stop      — stop and release microphone"
echo "  voice_pause     — temporarily release the mic"
echo "  voice_resume    — start listening again"
echo "  voice_get_text  — read all transcribed text"
echo "  voice_get_new   — read only text since last checkpoint"
echo "  voice_set_checkpoint — mark text as already processed"
echo "  voice_status    — check if server is running"
echo ""
echo "=================================================="
echo "To uninstall:"
echo "  rm -rf $SCRIPT_DIR/.venv"
echo "=================================================="
