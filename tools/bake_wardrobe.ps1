# Bakes the Wardrobe's pictures (tools/bake_wardrobe.gd): every missing or stale one, in hidden runs until all are done,
# then imports them (so the game and an export load them as textures). One command, at release time:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/bake_wardrobe.ps1          (what tests/test_wardrobe.gd says)
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/bake_wardrobe.ps1 -All     (every picture again)
param([switch]$All, [string]$Only = '')
$proj = Split-Path -Parent $PSScriptRoot
$console = 'C:\devtools\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64_console.exe'
$hidden = Join-Path $PSScriptRoot 'render_hidden.ps1'
$first = $true
for ($run = 1; $run -le 12; $run++) {
    $opts = @('-s', 'res://tools/bake_wardrobe.gd', '--')
    if ($All -and $first) { $opts += '--all' }
    if ($Only -ne '') { $opts += "--only=$Only" }
    $first = $false
    $out = & $hidden @opts
    $out | ForEach-Object { $_ }
    if (-not ($out | Where-Object { $_ -match '^MORE ' })) { break }
    if ($Only -ne '') { break }
}
# (the editor, headless, imports the new pictures and quits; no window)
& $console --headless --path $proj --import *> $null
'Imported. Check: ' + $console + ' --headless -s res://tests/test_wardrobe.gd'
