import asyncio
import json
import subprocess
from typing import Optional

import httpx
from mcp.server.fastmcp import FastMCP


EARSAY_PORT = 3009
EARSAY_BASE = f"http://127.0.0.1:{EARSAY_PORT}"

mcp = FastMCP("earsay-mcp", json_response=True)


def _ensure_earsay() -> None:
    result = subprocess.run(
        ["pgrep", "-f", "earsay"],
        capture_output=True,
        text=True,
    )
    if not result.stdout.strip():
        subprocess.Popen(
            ["earsay", "listen", "--port", str(EARSAY_PORT)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


async def _request(method: str, path: str, params: Optional[dict] = None) -> dict:
    url = f"{EARSAY_BASE}{path}"
    async with httpx.AsyncClient(timeout=httpx.Timeout(10.0)) as client:
        if method == "GET":
            resp = await client.get(url, params=params)
        elif method == "POST":
            resp = await client.post(url, params=params)
        elif method == "DELETE":
            resp = await client.delete(url, params=params)
        else:
            raise ValueError(f"Unsupported method: {method}")
        resp.raise_for_status()
        return resp.json()


@mcp.tool()
async def voice_start() -> str:
    """Start the EarSay transcription server if not already running.

    Call this once before using any other voice_* tools. If the server is
    already running, this is a no-op.
    """
    try:
        status = await _request("GET", "/status")
        return json.dumps({"status": status.get("status", "unknown"), "action": "already running"})
    except (httpx.ConnectError, httpx.HTTPError):
        _ensure_earsay()
        await asyncio.sleep(1)
        return json.dumps({"status": "started", "action": "server launched"})


@mcp.tool()
async def voice_stop() -> str:
    """Stop the EarSay transcription server and release the microphone."""
    try:
        result = await _request("POST", "/stop")
        return json.dumps(result)
    except httpx.ConnectError:
        return json.dumps({"status": "not running"})


@mcp.tool()
async def voice_pause() -> str:
    """Pause transcription. The microphone is released but the server stays alive.

    Call voice_resume to start listening again.
    """
    result = await _request("POST", "/pause")
    return json.dumps(result)


@mcp.tool()
async def voice_resume() -> str:
    """Resume transcription after a pause. The microphone is re-opened."""
    result = await _request("POST", "/resume")
    return json.dumps(result)


@mcp.tool()
async def voice_get_text() -> str:
    """Get all transcribed text since the server started.

    Returns the complete transcript buffer.
    """
    result = await _request("GET", "/text")
    return json.dumps(result)


@mcp.tool()
async def voice_get_new() -> str:
    """Get text transcribed since the last checkpoint.

    Returns the new text and its potential checkpoint index.
    Use voice_set_checkpoint to mark what you've already read.
    """
    result = await _request("GET", "/new-text")
    return json.dumps(result)


@mcp.tool()
async def voice_set_checkpoint(char_position: int) -> str:
    """Set a checkpoint at the given character position.

    This marks all text up to char_position as 'read'. Subsequent calls to
    voice_get_new will only return text after this position.

    Args:
        char_position: Character position in the transcript buffer (1-indexed).
                       Must be after the last checkpoint and not exceed the
                       total available text.
    """
    result = await _request("POST", "/checkpoint", {"at": char_position})
    return json.dumps(result)


@mcp.tool()
async def voice_status() -> str:
    """Get the current status of the EarSay server.

    Returns status (listening/paused/stopped), uptime, character count,
    checkpoint count, and subscription count.
    """
    result = await _request("GET", "/status")
    return json.dumps(result)


def main() -> None:
    mcp.run(transport="stdio")


if __name__ == "__main__":
    main()
