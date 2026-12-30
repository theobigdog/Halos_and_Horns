# Makes assets/shaders/shaders.pack on Windows: tools/make_shader_pack.gd with its windows hidden (render_hidden.ps1's desktop) and a user folder of its own.
#   tools\make_shader_pack.ps1 [-Maps last_resort,last_call] [-Keep <folder>] [-Most 3600]
# -Keep: the user folder it used stays there (its shader_cache is what a player without the pack would have made), else it goes.
param([string]$Maps='',[string]$Keep='',[int]$Most=3600,[string]$Godot='C:\devtools\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64.exe',[string]$Desk="$PSScriptRoot\render_hidden.ps1")
$proj=Split-Path -Parent $PSScriptRoot; $app=if ($Keep) { $Keep } else { Join-Path $env:TEMP ("hh_shaders_" + [guid]::NewGuid().ToString('N').Substring(0,8)) }
if (Test-Path "$app\Godot") { "$app is not new"; exit 1 }
New-Item -ItemType Directory -Force $app | Out-Null
$src=[IO.File]::ReadAllText($Desk); Add-Type -TypeDefinition ([regex]::Match($src,'(?s)Add-Type -TypeDefinition @"\r?\n(.*?)\r?\n"@').Groups[1].Value)
$mutex=New-Object Threading.Mutex($false,'Global\HalosAndHornsRenderHidden'); try { [void]$mutex.WaitOne(900000) } catch [Threading.AbandonedMutexException] {}
$cfg="$proj\override.cfg"; $log="$app\log.txt"; $was=$env:APPDATA; $code=1
try {
  "[display]`nwindow/size/viewport_width=64`nwindow/size/viewport_height=64`nwindow/size/no_focus=true`nwindow/size/borderless=true`nwindow/size/initial_position_type=0`nwindow/size/initial_position=Vector2i(-32000, -32000)`n[rendering]`nrendering_device/pipeline_cache/enable=false`n" | Out-File -Encoding ascii $cfg
  $env:APPDATA=$app
  $more=if ($Maps) { " -- --maps=$Maps" } else { '' }
  $id=[HHDesk]::Start($Godot,"--headless --path `"$proj`" -s res://tools/make_shader_pack.gd$more",$proj,$log); $p=Get-Process -Id $id -ErrorAction SilentlyContinue
  $sw=[Diagnostics.Stopwatch]::StartNew(); while ([HHDesk]::Running() -and $sw.Elapsed.TotalSeconds -lt $Most) { Start-Sleep -Milliseconds 200 }
  if ([HHDesk]::Running()) { "STOPPED after $Most s" }
  $runs=@(Get-ChildItem "$app\Godot\app_userdata\*\shader_pack\run*.log" -ErrorAction SilentlyContinue | Sort-Object Name | % { $_.FullName })
  Get-Content (@($runs)+$log) | ? { $_ -match '^\[shader_pack\]' }
  Get-Content (@($runs)+"$log.err") -ErrorAction SilentlyContinue | ? { $_ -match 'SCRIPT ERROR|SHADER ERROR|Parse Error|at: .*\.gd' } | Select-Object -First 12
  if ($p) { "in $([math]::Round($sw.Elapsed.TotalSeconds)) s" }
  if (Select-String -Quiet -Path $log -Pattern '^\[shader_pack\].*shaders\.pack: ') { $code=0 }
} finally { [HHDesk]::Kill(); if ($id) { Get-CimInstance Win32_Process -Filter "ParentProcessId=$id" | ? { $_.Name -like 'Godot*' } | % { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }; [HHDesk]::Done(); $env:APPDATA=$was; Remove-Item $cfg -ErrorAction SilentlyContinue; if (-not $Keep) { Remove-Item -Recurse -Force $app -ErrorAction SilentlyContinue }; $mutex.ReleaseMutex() }
exit $code
