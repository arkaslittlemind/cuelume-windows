param(
    [ValidateSet('default', 'mech', 'bubble', 'press', 'off')][string]$Theme,
    [ValidateSet('ready', 'attention')][string]$Cue
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/audio.ps1"

if ($Theme) {
    $Theme = $Theme.ToLowerInvariant()
    Write-CuelumeState $cuelumeThemePath $Theme
    if (!$Cue) { $Cue = 'ready' }
}

$current = Get-CuelumeTheme
if ($Cue) { Invoke-CuelumeSound -Cue $Cue -Theme $current }
if (!$Cue -or $Theme) {
    Write-Output "Cuelume theme is $current. Options are $($cuelumeChoices -join ', ')."
}
