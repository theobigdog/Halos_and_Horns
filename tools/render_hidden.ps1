# Runs a Godot tool that needs a real window (contact sheets, thumbnails, previews) with that window on a Windows
# desktop of its own that is never shown: Ted plays other games while Claude works, and pop-ups stole his focus (Nov 27).
#
#   tools\render_hidden.ps1 -s res://tools/contact_sheet.gd '--' --set=props:restaurant --out=kitchen
#   tools\render_hidden.ps1 --resolution 640x480 -s res://tools/make_thumbs.gd '--' --missing
#
# Quote the bare '--' : PowerShell swallows an unquoted one, and Godot then never sees the tool's own options.
# The tools draw into a SubViewport, so the window itself can be 64 x 64 and hidden (override.cfg, written here
# for the run and removed after; it's git-ignored). Prints the tool's own lines and any script errors.
# Never use this to run the game itself: in a round it captures the mouse, hidden or not (all desktops share one mouse).
$proj = Split-Path -Parent $PSScriptRoot
$godot = 'C:\devtools\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64.exe'
$cfg = Join-Path $proj 'override.cfg'
# One render at a time (several Claude sub-agents may be rendering at once: they share override.cfg and the desktop).
$mutex = New-Object System.Threading.Mutex($false, 'Global\HalosAndHornsRenderHidden')
try { [void]$mutex.WaitOne(900000) } catch [System.Threading.AbandonedMutexException] { }
# Holding the mutex, no other render is running, so this run writes override.cfg and always removes it after, even
# when the run is cut short (Dec 6: a killed run left it behind and the game itself opened as a 64 x 64 box).
# No pipeline cache (Dec 9): every preview compiles new shaders, and the renders had grown the game's own cache
# (user://vulkan/pipelines...cache, shared with the real game) to the 2 GB limit, where new shaders crash Godot silently.
try {
    "[display]`nwindow/size/viewport_width=64`nwindow/size/viewport_height=64`nwindow/size/no_focus=true`nwindow/size/borderless=true`nwindow/size/initial_position_type=0`nwindow/size/initial_position=Vector2i(-32000, -32000)`n[rendering]`nrendering_device/pipeline_cache/enable=false`n" | Out-File -Encoding ascii $cfg
    $log = Join-Path $env:TEMP ("hh_render_{0}.log" -f ([guid]::NewGuid().ToString('N').Substring(0, 8)))
    $all = @('--path', $proj, '--position', '-32000,-32000', '--audio-driver', 'Dummy') + $args   # (Dummy audio, Dec 20: Ted heard a render's music)
    # A desktop of its own (Dec 22). Until then the window was moved off every screen the moment it appeared, and it still
    # took the keyboard: Godot ignores no_focus for its main window, so it was the front window in 29 of 60 looks while Ted
    # was playing. A window on another desktop can't be seen, focused or typed into from his (0 of 3,284 looks).
    if (-not ('HHDesk' -as [type])) {
        Add-Type -TypeDefinition @"
using System; using System.ComponentModel; using System.Text; using System.Runtime.InteropServices;
public static class HHDesk {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct StartInfo { public int cb; public string r1; public string desktop; public string title; public int x, y, xs, ys, xc, yc, fill, flags; public short show, cb2; public IntPtr r2, hin, hout, herr; }
  [StructLayout(LayoutKind.Sequential)] struct ProcInfo { public IntPtr process, thread; public int pid, tid; }
  [StructLayout(LayoutKind.Sequential)] struct Security { public int n; public IntPtr sd; public bool inherit; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktopW(string name, IntPtr dev, IntPtr mode, int flags, uint access, IntPtr sa);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr h);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string app, StringBuilder cmd, IntPtr a, IntPtr b, bool inherit, uint flags, IntPtr env, string dir, ref StartInfo si, out ProcInfo pi);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateFileW(string name, uint access, uint share, ref Security sa, uint how, uint flags, IntPtr t);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr h, uint code);
  static IntPtr desk = IntPtr.Zero, proc = IntPtr.Zero;
  public static int Start(string exe, string args, string dir, string log) {
    desk = CreateDesktopW("HHRender", IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
    if (desk == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
    Security sa = new Security(); sa.n = Marshal.SizeOf(sa); sa.inherit = true;
    IntPtr o = CreateFileW(log, 0x40000000, 3, ref sa, 2, 0x80, IntPtr.Zero);
    IntPtr e = CreateFileW(log + ".err", 0x40000000, 3, ref sa, 2, 0x80, IntPtr.Zero);
    IntPtr n = CreateFileW("NUL", 0x80000000, 3, ref sa, 3, 0, IntPtr.Zero);
    StartInfo si = new StartInfo(); si.cb = Marshal.SizeOf(si); si.desktop = @"WinSta0\HHRender"; si.flags = 0x100; si.hin = n; si.hout = o; si.herr = e;
    ProcInfo pi; bool ok = CreateProcessW(exe, new StringBuilder("\"" + exe + "\" " + args), IntPtr.Zero, IntPtr.Zero, true, 0, IntPtr.Zero, dir, ref si, out pi);
    int err = Marshal.GetLastWin32Error();
    CloseHandle(o); CloseHandle(e); CloseHandle(n);
    if (!ok) throw new Win32Exception(err);
    CloseHandle(pi.thread); proc = pi.process;
    return pi.pid;
  }
  public static bool Running() { return proc != IntPtr.Zero && WaitForSingleObject(proc, 0) == 258; }
  public static void Kill() { if (Running()) { TerminateProcess(proc, 1); WaitForSingleObject(proc, 5000); } }
  public static void Done() {
    if (proc != IntPtr.Zero) { CloseHandle(proc); proc = IntPtr.Zero; }
    if (desk != IntPtr.Zero) { CloseDesktop(desk); desk = IntPtr.Zero; }
  }
}
"@
    }
    # (an option with a space in it goes over in quotes, as one)
    $line = ($all | ForEach-Object { if ("$_" -match '\s' -and "$_" -notmatch '"') { '"' + $_ + '"' } else { "$_" } }) -join ' '
    [void][HHDesk]::Start($godot, $line, (Get-Location -PSProvider FileSystem).ProviderPath, $log)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ([HHDesk]::Running() -and $sw.ElapsedMilliseconds -lt 300000) { Start-Sleep -Milliseconds 20 }
    if ([HHDesk]::Running()) { [HHDesk]::Kill(); 'TIMED OUT after 5 minutes' }
    Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -and $_ -notmatch '^Godot Engine|^Vulkan|^OpenGL|^$' } | Select-Object -First 40
    Get-Content ($log + '.err') -ErrorAction SilentlyContinue | Where-Object { $_ -match 'SCRIPT ERROR|SHADER ERROR|Parse Error|   at: .*\.gd|^E +\d+-> ' } | Select-Object -First 12
    Remove-Item $log, ($log + '.err') -ErrorAction SilentlyContinue
} finally {
    if ('HHDesk' -as [type]) { [HHDesk]::Kill(); [HHDesk]::Done() }   # (cut short: never leave one running where nobody can see it)
    Remove-Item $cfg -ErrorAction SilentlyContinue
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
}
