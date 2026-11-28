$cuelumeChoices = @('default', 'mech', 'bubble', 'press', 'off')
$cuelumeData = Join-Path $env:LOCALAPPDATA 'CuelumeWindows'
$cuelumeThemePath = Join-Path $cuelumeData 'theme.txt'
$cuelumeSounds = Join-Path (Split-Path $PSScriptRoot -Parent) 'sounds'

function Get-CuelumeTheme {
    if ([IO.File]::Exists($cuelumeThemePath)) {
        $stored = [IO.File]::ReadAllText($cuelumeThemePath).Trim()
        if ($stored -cin $cuelumeChoices) { return $stored }
    }
    return 'default'
}

function Write-CuelumeState([string]$Path, [string]$Value) {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    $temp = "$Path.$([guid]::NewGuid()).tmp"
    try {
        [IO.File]::WriteAllText($temp, $Value)
        try { [IO.File]::Move($temp, $Path) }
        catch [IO.IOException] {
            [IO.File]::Replace($temp, $Path, [NullString]::Value)
        }
    }
    finally { [IO.File]::Delete($temp) }
}

function Invoke-CuelumeSound {
    param(
        [ValidateSet('ready', 'attention')][string]$Cue,
        [ValidateSet('default', 'mech', 'bubble', 'press', 'off')][string]$Theme = (Get-CuelumeTheme)
    )
    if ($Theme -eq 'off') { return }

    $player = New-Object System.Media.SoundPlayer (Join-Path $cuelumeSounds "$Theme/$Cue.wav")
    try { $player.PlaySync() }
    finally { $player.Dispose() }
}
