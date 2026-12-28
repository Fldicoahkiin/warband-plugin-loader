<#
.SYNOPSIS
  在真实游戏里跑一个用例：准备模组、启动、进场景、截图、收日志。
.DESCRIPTION
  需要登录的桌面会话。运行期间会占用鼠标、键盘和屏幕。已有战团在运行时拒绝启动。
  返回 0 全部通过，1 有失败，2 没有跑完。
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $GameDir,
    [Parameter(Mandatory)] [string] $Module,
    [Parameter(Mandatory)] [string] $Case,
    [Parameter(Mandatory)] [string] $Opcodes,
    [Parameter(Mandatory)] [string] $Out,
    [ValidateSet('x64', 'x86')] [string] $Arch = 'x64',
    [string] $Template = 'mst_ai_training',
    [int] $Scene = 4,
    [int] $Seconds = 40,
    # 主菜单里“开始新游戏”的位置。各模组不同，看 <用例>-0menu.png 来定
    [double[]] $NewGame = @(0.144, 0.414),
    # 开新游戏后第一页上“继续”的位置
    [double[]] $Continue = @(0.333, 0.668),
    # 从自定义战斗进场景，用于开局流程不同的模组。-NewGame 是主菜单里“自定义战斗”的位置，
    # -Continue 是下一页“开始”的位置，-Template 写 mst_quick_battle_battle
    [switch] $Custom,
    # 载入第一个存档，而不是开新游戏。三次点击的位置，占窗口宽、高的比例
    [switch] $Load,
    [double[]] $LoadGame = @(0.144, 0.459),
    [double[]] $LoadSlot = @(0.18, 0.18),
    [double[]] $LoadButton = @(0.777, 0.928),
    # cmake --install 的输出目录。给出时装上 DLL 加载器和 DLL 插件
    [string] $Native,
    [switch] $KeepLua
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\input.ps1"
Add-Type -AssemblyName System.Drawing
Add-Type 'using System; using System.Runtime.InteropServices; public static class LabWindow { [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr canvas, uint flags); }'
$name = [IO.Path]::GetFileNameWithoutExtension($Case)
$lua = Join-Path $GameDir "Modules\$Module\lua"
$log = "$lua\lab.log"
$exe = Join-Path $GameDir $(if ($Arch -eq 'x64') { 'mb_warband_wse2_x64.exe' } else { 'mb_warband_wse2.exe' })
New-Item -ItemType Directory -Force $Out, "$lua\msfiles" | Out-Null
$report = "$Out\$name-$Arch.txt"
function Say([string] $Text) { Add-Content -LiteralPath $report -Value $Text -Encoding UTF8 }
Get-ChildItem $Out -Filter "$name-*.png" | Move-Item -Destination (New-Item -ItemType Directory -Force "$Out\old") -Force
Set-Content -LiteralPath $report -Value "$name $Arch $(Get-Date -Format s)" -Encoding UTF8

$game = $null; $status = 2
try {
    if (Get-Process mb_warband* -ErrorAction SilentlyContinue) { throw '战团正在运行，先退出。' }
    Copy-Item $Opcodes "$lua\msfiles\header_operations.py" -Force
    Copy-Item "$PSScriptRoot\lab.lua" "$lua\lab.lua" -Force
    Copy-Item $Case "$lua\case.lua" -Force
    # 有的用例要在进战场以前先改好兵种，写在同名的 .map.lua 里
    $before = $Case -replace '\.lua$', '.map.lua'
    if (Test-Path $before) { Copy-Item $before "$lua\map.lua" -Force } else { [IO.File]::WriteAllText("$lua\map.lua", '') }
    # 与玩家的安装方式相同：加载器和插件放在游戏根目录，模组里只有一行
    $repo = Resolve-Path "$PSScriptRoot\..\.."
    Copy-Item "$repo\docs\tutorial.md" "$lua\tutorial.md" -Force
    robocopy "$repo\plugins" "$GameDir\plugins" /E /NFL /NDL /NJH /NJS | Out-Null
    robocopy "$PSScriptRoot\plugins" "$GameDir\plugins" /E /NFL /NDL /NJH /NJS | Out-Null
    robocopy "$repo\examples" "$GameDir\plugins" /E /NFL /NDL /NJH /NJS | Out-Null
    robocopy "$repo\loader" "$GameDir\plugins\loader" /E /NFL /NDL /NJH /NJS | Out-Null
    if ($Native) {
        Copy-Item "$Native\$Arch\winhttp.dll" "$GameDir\winhttp.dll" -Force
        robocopy "$Native\plugins" "$GameDir\plugins" /E /NFL /NDL /NJH /NJS | Out-Null
    }
    if (Test-Path $log) { Clear-Content $log }
    [IO.File]::WriteAllText("$lua\lab_done", '0')
    # 上一次中断的用例可能留下关掉的插件和改过的设置
    foreach ($file in 'switches.lua', 'settings\keeper.lua') {
        if (Test-Path "$lua\plugin_data\$file") { [IO.File]::WriteAllText("$lua\plugin_data\$file", 'return {}') }
    }
    $plain = New-Object Text.UTF8Encoding $false
    [IO.File]::WriteAllText("$lua\lab_config.lua", "return { template = `"$Template`", scene = $Scene, seconds = $Seconds, arch = `"$Arch`", load = $("$Load".ToLower()), custom = $("$Custom".ToLower()) }`n", $plain)
    if (-not $KeepLua) { [IO.File]::WriteAllText("$lua\main.lua", "dofile(`"../../../plugins/loader/init.lua`")`ndofile(`"lab.lua`")`n", $plain) }
    $settings = Join-Path $Out 'config'
    New-Item -ItemType Directory -Force $settings | Out-Null
    [IO.File]::WriteAllText("$settings\rgl_config.ini", "[General]`r`nbFirstRun=false`r`nbSuppressScriptErrors=false`r`nbSuppressWarnings=false`r`n")
    $game = Start-Process $exe -WorkingDirectory $GameDir -PassThru -ArgumentList "--module $Module --no-intro --config-path `"$settings\\`""

    function Read-Log {
        if (-not (Test-Path -LiteralPath $log)) { return '' }
        $stream = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
        try { (New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $stream.Dispose() }
    }
    function Assert-Running {
        if ($game.HasExited) { throw "游戏退出了，代码 $($game.ExitCode)" }
        $game.Refresh()
        if ($game.MainWindowTitle -eq 'Critical Error') { throw '引擎报错退出，原因见下面的 rgl 日志' }
    }
    function Wait-Log([string] $Pattern, [int] $Timeout) {
        $until = (Get-Date).AddSeconds($Timeout)
        while ((Get-Date) -lt $until) {
            if ((Read-Log) -match $Pattern) { return $true }
            Assert-Running
            Start-Sleep -Milliseconds 250
        }
        return $false
    }
    function Save-Window([string] $Path) {
        $rect = New-Object GameInput+Rect
        $game.Refresh()
        [void][GameInput]::GetClientRect($game.MainWindowHandle, [ref] $rect)
        $image = New-Object Drawing.Bitmap $rect.Right, $rect.Bottom
        $draw = [Drawing.Graphics]::FromImage($image)
        # 让窗口自己画到位图上，盖在上面的其他窗口不会进入截图
        $canvas = $draw.GetHdc()
        [void][LabWindow]::PrintWindow($game.MainWindowHandle, $canvas, 3)
        $draw.ReleaseHdc($canvas)
        $image.Save($Path, [Drawing.Imaging.ImageFormat]::Png)
        $draw.Dispose(); $image.Dispose()
    }

    if (-not (Wait-Log 'LAB ready' 90)) { throw '脚本没有加载' }
    # 脚本先于资源载入，大模组还要几十秒才到主菜单
    $until = (Get-Date).AddSeconds(240)
    while (-not (Select-String -LiteralPath "$GameDir\rgl_log.txt" -Pattern 'Loading time:' -Quiet)) {
        if ((Get-Date) -gt $until) { throw '资源没有载入完' }
        Assert-Running
        Start-Sleep -Milliseconds 500
    }
    Start-Sleep 3
    Set-GameFront $game
    Save-Window "$Out\$name-0menu.png"
    if ($Load) {
        Send-GameClick $game $LoadGame[0] $LoadGame[1]; Start-Sleep 3
        Save-Window "$Out\$name-1slots.png"
        Send-GameClick $game $LoadSlot[0] $LoadSlot[1]; Start-Sleep 1
        Send-GameClick $game $LoadButton[0] $LoadButton[1]; Start-Sleep 5
        Save-Window "$Out\$name-2loaded.png"
    }
    else {
        Send-GameClick $game $NewGame[0] $NewGame[1]; Start-Sleep 5
        for ($i = 0; $i -lt 10 -and -not (Wait-Log 'LAB skipped|LAB mission' 2); $i++) { Send-GameClick $game $Continue[0] $Continue[1] }
    }
    for ($i = 0; $i -lt 8 -and -not (Wait-Log 'LAB map|LAB mission' 2); $i++) { Send-GameKey $game 0x39 800 }
    if (-not (Wait-Log 'LAB mission' 60)) { Save-Window "$Out\$name-stuck.png"; throw '没有进入场景' }
    $shots = 0; $until = (Get-Date).AddSeconds($Seconds + 15)
    while ((Get-Date) -lt $until) {
        $text = Read-Log
        $wanted = [regex]::Matches($text, '\b(SHOT|KEY|CLICK) (\S+)')
        while ($shots -lt $wanted.Count) {
            Start-Sleep -Milliseconds 120
            $what = $wanted[$shots].Groups[2].Value
            switch ($wanted[$shots].Groups[1].Value) {
                'SHOT' { Save-Window "$Out\$name-$what.png" }
                'KEY' { Send-GameKey $game ([int] $what) 120 }
                'CLICK' { $at = $what.Split(','); Send-GameClick $game ([double] $at[0]) ([double] $at[1]) }
            }
            $shots++
            [IO.File]::WriteAllText("$lua\lab_done", "$shots")
        }
        if ($text -match 'LAB RESULT (\d+) passed, (\d+) failed') {
            $status = if ([int] $Matches[1] -gt 0 -and $Matches[2] -eq '0') { 0 } else { 1 }
            break
        }
        Assert-Running
        Start-Sleep -Milliseconds 100
    }
    if ($status -eq 2) { Save-Window "$Out\$name-stuck.png"; throw '用例没有跑完' }
}
catch { Say "ERROR $($_.Exception.Message)" }
finally {
    if ($game -and -not $game.HasExited) { Stop-Process -Id $game.Id -Force; $game.WaitForExit() }
    if (Test-Path $log) { Get-Content -LiteralPath $log -Encoding UTF8 | ForEach-Object { Say $_ } }
    if (Test-Path "$lua\plugins.log") { Get-Content "$lua\plugins.log" -Encoding UTF8 | ForEach-Object { Say "plugins: $_" } }
    $rgl = Join-Path $GameDir 'rgl_log.txt'
    if (Test-Path $rgl) { Get-Content $rgl | Select-String -Pattern 'error|warning|unable|cannot|missing|invalid' | Where-Object { $_ -notmatch 'Duplicate language|SetFile|could not process line' } | Select-Object -Last 25 | ForEach-Object { Say "rgl: $_" } }
}
Say "EXIT $status"
exit $status
