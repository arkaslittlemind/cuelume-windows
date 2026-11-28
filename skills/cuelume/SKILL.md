---
name: cuelume
description: Show or change the Cuelume theme and preview it.
argument-hint: "[default|mech|bubble|press|off]"
disable-model-invocation: true
---

The user requested this theme: $ARGUMENTS

Run one command using the bundled script at `${CLAUDE_PLUGIN_ROOT}/scripts/cuelume.ps1`.

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/cuelume.ps1"
```

If the entire argument is one of `default`, `mech`, `bubble`, `press`, or `off` (case-insensitive), append `-Theme` and the corresponding literal from that list. With no argument or any other input, run the command as shown. Use only the literal choices and never insert raw arguments into the command. Report the script's output.
