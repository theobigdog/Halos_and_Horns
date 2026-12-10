# Runs a Godot tool that needs a real window (contact sheets, thumbnails, previews) with that window hidden
# and never focused: Ted plays other games while Claude works, and pop-ups stole his focus (Nov 27).
#
#   tools\render_hidden.ps1 -s res://tools/contact_sheet.gd '--' --set=props:restaurant --out=kitchen
#   tools\render_hidden.ps1 --resolution 640x480 -s res://tools/make_thumbs.gd '--' --missing
#
# Quote the bare '--' : PowerShell swallows an unquoted one, and Godot then never sees the tool's own options.
# The tools draw into a SubViewport, so the window itself can be 64 x 64 and hidden (override.cfg, written here
# for the run and removed after; it's git-ignored). Prints the tool's own lines and any script errors.
# Never use this to run the game itself: in a round it captures the mouse, hidden or not.
$proj = Split-Path -Parent $PSScriptRoot
$godot = 'C:\devtools\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64.exe'
$cfg = Join-Path $proj 'override.cfg'
# One render at a time (several Claude sub-agents may be rendering at once: they share override.cfg, and one
# removing it as another starts would let a window take the focus).
$mutex = New-Object System.Threading.Mutex($false, 'Global\HalosAndHornsRenderHidden')
try { [void]$mutex.WaitOne(900000) } catch [System.Threading.AbandonedMutexException] { }
# Holding the mutex, no other render is running, so this run writes override.cfg and always removes it after, even
# when the run is cut short (Dec 6: a killed run left it behind and the game itself opened as a 64 x 64 box).
# No pipeline cache (Dec 9): every preview compiles new shaders, and the renders had grown the game's own cache
# (user://vulkan/pipelines...cache, shared with the real game) to the 2 GB limit, where new shaders crash Godot silently.
try {
    # (Dec 9, Ted: "your testing still opens windows... very frequently": Godot draws its own window whatever
    # -WindowStyle says, so the 64 x 64 box still sat on his screen. It now opens far off every monitor.)
    "[display]`nwindow/size/viewport_width=64`nwindow/size/viewport_height=64`nwindow/size/no_focus=true`nwindow/size/borderless=true`nwindow/size/initial_position_type=0`nwindow/size/initial_position=Vector2i(-32000, -32000)`n[rendering]`nrendering_device/pipeline_cache/enable=false`n" | Out-File -Encoding ascii $cfg
    $log = Join-Path $env:TEMP ("hh_render_{0}.log" -f ([guid]::NewGuid().ToString('N').Substring(0, 8)))
    $all = @('--path', $proj, '--position', '-32000,-32000') + $args
    if (-not ('HHWin' -as [type])) {
        Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class HHWin {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint f);
  public static int HideAll(uint target) {
    int n = 0;
    EnumWindows((h, l) => { uint pid; GetWindowThreadProcessId(h, out pid);
      if (pid == target && IsWindowVisible(h)) { SetWindowPos(h, IntPtr.Zero, -32000, -32000, 0, 0, 0x0415); ShowWindow(h, 0); n++; }
      return true; }, IntPtr.Zero);
    return n;
  }
}
"@
    }
    $p = Start-Process -FilePath $godot -ArgumentList $all -WindowStyle Hidden -PassThru -RedirectStandardOutput $log -RedirectStandardError ($log + '.err')
    # Godot puts its window on screen whatever -WindowStyle or --position say (it clamps to a monitor), so the
    # moment the window exists it is moved off every screen from out here (measured: on screen for one ~40 ms poll,
    # a 64 px box in the corner; Godot shows it again after ShowWindow(0), so moving it is what counts). Not minimised:
    # Godot keeps drawing, and the tools only read their SubViewports.
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while (-not $p.HasExited -and $sw.ElapsedMilliseconds -lt 300000) {
        [void][HHWin]::HideAll([uint32]$p.Id)
        Start-Sleep -Milliseconds 5
    }
    if (-not $p.HasExited) { try { $p.Kill() } catch {} ; 'TIMED OUT after 5 minutes' }
    Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -and $_ -notmatch '^Godot Engine|^Vulkan|^OpenGL|^$' } | Select-Object -First 40
    Get-Content ($log + '.err') -ErrorAction SilentlyContinue | Where-Object { $_ -match 'SCRIPT ERROR|SHADER ERROR|Parse Error|   at: .*\.gd|^E +\d+-> ' } | Select-Object -First 12
    Remove-Item $log, ($log + '.err') -ErrorAction SilentlyContinue
} finally {
    Remove-Item $cfg -ErrorAction SilentlyContinue
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
}
