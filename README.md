# Cuelume for Windows

Cuelume plays a short sound when a turn finishes after at least ten seconds or when a tool approval needs your attention. This independent Windows port bundles the four original themes and uses Windows PowerShell for WAV playback. The Claude Code plugin and T3 Code watcher share one theme setting.

## Claude Code

Run these commands in PowerShell, then start or restart Claude Code. Tested with Claude Code 2.1.332.

```powershell
claude plugin marketplace add arkaslittlemind/cuelume-windows
claude plugin install cuelume-windows@cuelume-windows
```

To try an unpacked copy for one session, run this from its directory:

```powershell
claude --plugin-dir .
```

Use `/cuelume-windows:cuelume` to show the current theme or append `default`, `mech`, `bubble`, `press`, or `off`. A theme change previews its completion sound. The skill uses a shell tool, so Claude Code may ask you to approve it.

The hooks use `UserPromptSubmit`, `Stop`, and `PermissionRequest`. Interrupted turns and API failures stay silent. Claude Code can run other Stop hooks that continue a turn after this plugin has already observed it ending.

## T3 Code

Download **Source code (zip)** from the [latest release](https://github.com/arkaslittlemind/cuelume-windows/releases/latest) and extract it. With T3 Code running, open PowerShell in the extracted directory and start the watcher. It requires Node.js 22.13 or newer.

```powershell
node --no-warnings .\scripts\watch-t3.cjs
```

The watcher reads the local T3 Code V2 SQLite projections once per second. It plays cues for successful runs and pending tool approvals across providers. It ignores events from before startup, failed or interrupted runs, subagent threads, and question prompts. An approval needs to stay pending through a poll to be heard. Stop the watcher with Ctrl+C.

This integration targets the local Windows desktop database layout verified with T3 Code 0.1.13. If your state lives elsewhere, pass `--db "path\to\statev2.sqlite"`. Add `--once` to verify schema compatibility without starting playback. Run one copy per database. If you enable the standalone Claude Code plugin inside a T3-managed Claude session too, the integrations can both play a cue.

## Theme and playback from PowerShell

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\cuelume.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\cuelume.ps1 -Theme bubble
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\cuelume.ps1 -Cue attention
```

The tools write the theme and Claude Code turn markers under `%LOCALAPPDATA%\CuelumeWindows`. They play local audio without network access or approval decisions.

## Credits

The theme WAVs come from Daniel Belyi's [Cuelume Claude Code plugin](https://github.com/danielwh2/cuelume/tree/304a013750de56e7b0d563ea36d6dd47e288f098/claude-code). The Windows copies have the upstream player's 1.4× gain applied to the PCM samples. See [LICENSE](LICENSE) for the MIT license.
