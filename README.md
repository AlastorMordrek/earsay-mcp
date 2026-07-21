# EarSay MCP

MCP server that connects your AI coding agent to [EarSay](https://github.com/AlastorMordrek/earsay) for real-time voice input.

## What is this?

This is an **MCP server** — a bridge between EarSay (the voice transcription engine) and your AI coding agent (OpenCode, Claude, etc.).

When installed, your AI agent gains 8 new tools for voice input: it can start and stop transcription, read what you said, check for new text since last time, and manage the microphone — all through standard MCP tool calls.

No need to fork your editor or install a plugin. This works with any MCP-compatible agent.

## How it works

```
Your voice
    │
    ▼
EarSay (faster-whisper)  ← listens to your mic, transcribes speech
    │
    ▼
HTTP API (localhost:3009) ← exposes transcribed text
    │
    ▼
earsay-mcp (this server) ← translates MCP tool calls into HTTP requests
    │
    ▼
OpenCode / Claude / etc. ← AI agent sees voice_* tools and can use them
```

The MCP server auto-starts EarSay on the first `voice_start` call if it isn't already running. All subsequent tool calls talk to the same EarSay instance.

## Installation

### Prerequisites

EarSay must be installed and reachable on your PATH:

```bash
pipx install git+https://github.com/AlastorMordrek/earsay.git
```

### Option 1: pipx (recommended, one command)

```bash
pipx install git+https://github.com/AlastorMordrek/earsay-mcp.git
```

### Option 2: clone and run the install script

```bash
git clone https://github.com/AlastorMordrek/earsay-mcp.git
cd earsay-mcp
./install.sh
```

The install script will:
1. Check that EarSay is installed (warns you if not)
2. Find a compatible Python version (3.10, 3.11, or 3.12)
3. Create a virtual environment and install dependencies
4. Ask whether to install `earsay-mcp` globally (default: yes)
5. Show you the exact OpenCode configuration to use

Answering yes creates a symlink in `~/.local/bin` and ensures that
folder is on your PATH. Your OpenCode config can then use
`"command": "earsay-mcp"`.

To uninstall: `./uninstall.sh`

### Requirements

- Python 3.10, 3.11, or 3.12
- EarSay installed and working
- Working microphone

## Usage

### With OpenCode

After installing, add this to your OpenCode config file.

**macOS:** `~/Library/Application Support/OpenCode/opencode.jsonc`
**Linux:** `~/.config/opencode/opencode.jsonc`

```jsonc
{
  "mcpServers": {
    "earsay": {
      "command": "earsay-mcp"
    }
  }
}
```

If you already have other MCP servers configured, add the `"earsay"` entry to your existing `mcpServers` block — don't create a duplicate.

If you chose the "None" PATH option during install, use the full path instead:
```jsonc
"command": "/path/to/earsay-mcp/.venv/bin/earsay-mcp"
```

Restart OpenCode. The agent will now see these tools:

| Tool | What it does |
|------|-------------|
| `voice_start` | Start transcription (or confirm it's already running) |
| `voice_stop` | Stop transcription and release the microphone |
| `voice_pause` | Temporarily release the microphone |
| `voice_resume` | Start listening again after a pause |
| `voice_get_text` | Get every word transcribed since the server started |
| `voice_get_new` | Get only the text since your last checkpoint (what's new) |
| `voice_set_checkpoint` | Mark the current position as "already read." Future `voice_get_new` calls skip text before this point |
| `voice_status` | Check if the server is running, paused, or stopped |

### Typical agent workflow

```
1. Agent calls voice_start   → "Server is listening"
2. You speak into the mic    → "Refactor the auth module to use async"
3. Agent calls voice_get_new → { text: "Refactor the auth module to use async" }
4. Agent calls voice_set_checkpoint(at: 38) → marks text as read
5. Agent processes your request
6. Agent calls voice_get_new → { text: "" }  (nothing new yet)
7. You speak again → "Also add error handling"
8. Agent calls voice_get_new → { text: "Also add error handling" }
```

### With Claude Desktop

```json
{
  "mcpServers": {
    "earsay": {
      "command": "earsay-mcp"
    }
  }
}
```

## Troubleshooting

**First `voice_start` call is slow (15-30 seconds)?**

The speech recognition engine has large compiled libraries. The first time the agent calls `voice_start`, it incurs a one-time cold-start delay as faster-whisper and onnxruntime load. Subsequent calls are instant.

To pre-load everything before the agent tries, run this in a terminal:

```bash
earsay warmup
```

**Agent says "earsay not found" or "connection refused"?**

EarSay itself is not running. The MCP server tries to auto-start it, but if `earsay` isn't on PATH, it can't. Install EarSay first:
```bash
pipx install git+https://github.com/AlastorMordrek/earsay.git
```

**Agent says "port 3009 already in use"?**

Another instance of EarSay is already running. Stop it:
```bash
earsay stop
```

**"No module named mcp"?**

The MCP Python SDK didn't install. Re-run the install script:
```bash
./install.sh
```

## License

MIT
