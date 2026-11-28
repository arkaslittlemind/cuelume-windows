$ErrorActionPreference = 'Stop'

try {
    . "$PSScriptRoot/audio.ps1"
    [Console]::InputEncoding = [Text.Encoding]::UTF8
    $hook = [Console]::In.ReadToEnd() | ConvertFrom-Json
    if ($hook.hook_event_name -eq 'PermissionRequest') {
        Invoke-CuelumeSound attention
        exit 0
    }

    if ($hook.agent_id -or $hook.session_id -cnotmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]{0,127}$') { exit 0 }
    $turnPath = Join-Path $cuelumeData "turns/$($hook.session_id).txt"

    switch ($hook.hook_event_name) {
        'UserPromptSubmit' {
            Write-CuelumeState $turnPath ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds().ToString())
        }
        'Stop' {
            # Claim the marker once, including when two Stop hooks overlap.
            $claimed = "$turnPath.$([guid]::NewGuid()).stop"
            try { [IO.File]::Move($turnPath, $claimed) }
            catch [IO.FileNotFoundException] { exit 0 }
            catch [IO.DirectoryNotFoundException] { exit 0 }

            try {
                $started = [long][IO.File]::ReadAllText($claimed)
                $elapsed = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() - $started
                if (!$hook.stop_hook_active -and $elapsed -ge 10000 -and (Get-CuelumeTheme) -ne 'off') {
                    $arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}/cuelume.ps1" -Cue ready' -f $PSScriptRoot
                    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arguments -WindowStyle Hidden
                }
            }
            finally { [IO.File]::Delete($claimed) }
        }
        'StopFailure' { [IO.File]::Delete($turnPath) }
        'SessionEnd' { [IO.File]::Delete($turnPath) }
    }
}
catch {
    # Audio and state failures must leave the Claude action alone.
    [Console]::Error.WriteLine("Cuelume: $($_.Exception.Message)")
}
exit 0
