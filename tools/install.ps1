<#
.SYNOPSIS
  把插件加载器装进 WSE2 游戏目录，或用 -Uninstall 去掉。
  Installs the plugin loader into a WSE2 game folder, or removes it with -Uninstall.
.EXAMPLE
  .\tools\install.ps1 -GameDir 'D:\Games\MountBlade Warband' -Module Native
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $GameDir,
    [string[]] $Module = @('Native'),
    # 用哪种程序玩就装哪种 DLL。两种程序在同一个文件夹里，winhttp.dll 只能放一个
    [ValidateSet('x64', 'x86', 'none')] [string] $Dll,
    [switch] $Uninstall
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$chinese = (Get-UICulture).Name -like 'zh*'
function Pick([string] $Zh, [string] $En) { if ($chinese) { $Zh } else { $En } }
function Say([string] $Zh, [string] $En) { Write-Host (Pick $Zh $En) }

# 用 -File 运行时，Native,Pendor 会当成一个词传进来
$Module = @($Module -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if (-not (Test-Path -LiteralPath $GameDir -PathType Container)) { throw (Pick "没有文件夹 $GameDir。" "No folder $GameDir.") }
$GameDir = (Resolve-Path -LiteralPath $GameDir).ProviderPath.TrimEnd('\')
if ($root.TrimEnd('\') -eq $GameDir) {
    throw (Pick '安装包不能直接解压在游戏文件夹里。换一个文件夹解压，再运行安装。' 'The package must not be unpacked right in the game folder. Unpack it somewhere else and run the installer again.')
}

$line = 'dofile("../../../plugins/loader/init.lua")'
$begin = '# >>> plugin loader'
$end = '# <<< plugin loader'
$latin = [Text.Encoding]::GetEncoding(28591)   # 逐字节保留文件其余内容
$plugins = Join-Path $GameDir 'plugins'
$dllFile = Join-Path $GameDir 'winhttp.dll'

if (-not (Get-ChildItem -LiteralPath $GameDir -Filter 'mb_warband_wse2*.exe' -ErrorAction SilentlyContinue)) {
    throw (Pick "$GameDir 里没有 WSE2 的程序。先安装 WSE2，再选择有 mb_warband_wse2_x64.exe 的文件夹。" "No WSE2 program in $GameDir. Install WSE2 first, then choose the folder with mb_warband_wse2_x64.exe.")
}
foreach ($name in $Module) {
    if ($name -match '[\\/]' -or -not (Test-Path -LiteralPath (Join-Path $GameDir "Modules\$name\module.ini"))) {
        throw (Pick "没有模组 $name。" "No module $name.")
    }
}
$folder = $GameDir + '\'
if (Get-Process mb_warband* -ErrorAction SilentlyContinue | Where-Object { "$($_.Path)".StartsWith($folder, 'OrdinalIgnoreCase') }) {
    throw (Pick '战团正在运行，先退出。' 'Warband is running. Quit it first.')
}

# 加载器的 DLL 里有这个名称，以此和其他工具的 winhttp.dll 区分
function Test-Own([string] $Path) { $latin.GetString([IO.File]::ReadAllBytes($Path)).Contains('PLUGIN_NATIVE') }

function Read-Text([string] $Path) { if (Test-Path -LiteralPath $Path) { $latin.GetString([IO.File]::ReadAllBytes($Path)) } else { '' } }
function Write-Text([string] $Path, [string] $Text) { [IO.File]::WriteAllBytes($Path, $latin.GetBytes($Text)) }

# 命令表里的名称 -> 编号，和三张分类表
function Read-Operations([string] $Text) {
    $lists = @{}
    foreach ($match in [regex]::Matches($Text, '(?ms)^(\w+_operations)\s*\+?=\s*\[(.*?)\]')) {
        $body = $match.Groups[2].Value -replace '#.*', ''
        $lists[$match.Groups[1].Value] = @($lists[$match.Groups[1].Value]) + @([regex]::Matches($body, '\w+') | ForEach-Object { $_.Value }) | Where-Object { $_ }
    }
    $numbers = [ordered]@{}
    foreach ($match in [regex]::Matches($Text, '(?m)^(\w+)\s*=\s*(\d+)\b')) { $numbers[$match.Groups[1].Value] = $match.Groups[2].Value }
    @{ Numbers = $numbers; Lists = $lists }
}
function Remove-Block([string] $Text) { [regex]::Replace($Text, "(?s)(\r?\n)?$([regex]::Escape($begin)).*?$([regex]::Escape($end))\r?\n?", '') }

# 模组没有命令表时放一份完整的，有时只在末尾补上缺少的，不动原来的内容
function Install-Operations([string] $Folder) {
    $target = Join-Path $Folder 'msfiles\header_operations.py'
    $ours = Read-Text "$PSScriptRoot\header_operations.py"
    New-Item -ItemType Directory -Force (Split-Path $target -Parent) | Out-Null
    if (-not (Test-Path -LiteralPath $target)) { Write-Text $target "$begin`n$ours$end`n"; return }
    $text = Remove-Block (Read-Text $target)
    if (-not $text.Trim()) { Write-Text $target "$begin`n$ours$end`n"; return }
    $have = Read-Operations $text
    $all = Read-Operations $ours
    $added = @($all.Numbers.Keys | Where-Object { -not $have.Numbers.Contains($_) })
    $block = @($added | ForEach-Object { "$_ = $($all.Numbers[$_])" })
    foreach ($list in $all.Lists.Keys) {
        $old = [Collections.Generic.HashSet[string]]::new([string[]]@($have.Lists[$list] | Where-Object { $_ }))
        $new = @($all.Lists[$list] | Where-Object { -not $old.Contains($_) })
        if ($new) { $block += "$list $(if ($have.Lists.ContainsKey($list)) { '+=' } else { '=' }) ["; $block += $new | ForEach-Object { "`t$_," }; $block += ']' }
    }
    if ($block) { Write-Text $target "$text`n$begin`n$($block -join "`n")`n$end`n" }
}
function Uninstall-Operations([string] $Folder) {
    $target = Join-Path $Folder 'msfiles\header_operations.py'
    if (-not (Test-Path -LiteralPath $target)) { return }
    $text = Read-Text $target
    $rest = Remove-Block $text
    if ($rest -eq $text) { return }
    if ($rest.Trim()) { Write-Text $target $rest } else { Remove-Item -LiteralPath $target }
}
function Remove-Empty([string] $Folder) {
    if ((Test-Path -LiteralPath $Folder) -and -not (Get-ChildItem -LiteralPath $Folder -Force)) { Remove-Item -LiteralPath $Folder }
}

if ($Uninstall) {
    foreach ($name in $Module) {
        $lua = Join-Path $GameDir "Modules\$name\lua"
        $main = Join-Path $lua 'main.lua'
        if (Test-Path -LiteralPath $main) {
            $text = Read-Text $main
            $rest = $text.Replace("$line`r`n", '').Replace("$line`n", '').Replace($line, '')
            if (-not $rest.Trim()) { Remove-Item -LiteralPath $main } elseif ($rest -ne $text) { Write-Text $main $rest }
        }
        Uninstall-Operations $lua
        Remove-Empty "$lua\msfiles"
        Remove-Empty $lua
        Say "模组 $name 不再使用插件。" "Module $name no longer uses plugins."
    }
    $users = Get-ChildItem -LiteralPath (Join-Path $GameDir 'Modules') -Directory | Where-Object { (Read-Text (Join-Path $_.FullName 'lua\main.lua')).Contains($line) }
    if ($users) {
        Say "还有模组在用：$($users.Name -join '、')，加载器留着。" "Still used by $($users.Name -join ', '), so the loader stays."
        exit 0
    }
    if ((Test-Path -LiteralPath $dllFile) -and (Test-Own $dllFile)) { Remove-Item -LiteralPath $dllFile }
    # 只去掉自己带来的文件，玩家装的其他插件留着
    foreach ($pair in @('loader', 'loader'), @('plugins', '.')) {
        $from = Join-Path $root $pair[0]
        foreach ($file in Get-ChildItem -LiteralPath $from -Recurse -File) {
            $target = Join-Path (Join-Path $plugins $pair[1]) $file.FullName.Substring($from.Length + 1)
            if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target }
        }
    }
    if (Test-Path -LiteralPath $plugins) {
        Get-ChildItem -LiteralPath $plugins -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending | ForEach-Object { Remove-Empty $_.FullName }
        Remove-Empty $plugins
    }
    Say '已卸载。存档里的插件数据留在各模组的 lua\plugin_data。' 'Uninstalled. Plugin data of your saves stays in lua\plugin_data of each module.'
    exit 0
}

if (-not $Dll) { $Dll = if (Test-Path -LiteralPath (Join-Path $GameDir 'mb_warband_wse2_x64.exe')) { 'x64' } else { 'x86' } }
New-Item -ItemType Directory -Force $plugins | Out-Null
Copy-Item -LiteralPath "$root\loader" $plugins -Recurse -Force
Get-ChildItem -LiteralPath "$root\plugins" | ForEach-Object { Copy-Item -LiteralPath $_.FullName $plugins -Recurse -Force }
if ($Dll -ne 'none') {
    $built = "$root\dll\$Dll\winhttp.dll"
    if (-not (Test-Path -LiteralPath $built)) {
        Say '这一份没有编译好的 DLL，只装 Lua 部分。带 DLL 的插件不会加载。' 'This copy has no compiled DLL, so only the Lua part is installed. Plugins with a DLL will not load.'
    }
    elseif ((Test-Path -LiteralPath $dllFile) -and -not (Test-Own $dllFile)) {
        Write-Warning (Pick '游戏目录里已有另一个工具的 winhttp.dll，没有覆盖。带 DLL 的插件不会加载。' 'The game folder already has a winhttp.dll of another tool. It was left alone, and plugins with a DLL will not load.')
    }
    else { Copy-Item -LiteralPath $built $dllFile -Force }
}
foreach ($name in $Module) {
    $lua = Join-Path $GameDir "Modules\$name\lua"
    New-Item -ItemType Directory -Force $lua | Out-Null
    $main = Join-Path $lua 'main.lua'
    $text = Read-Text $main
    # 放在最前面，模组自己的脚本登记的钩子才能和插件共用
    if (-not $text.Contains($line)) {
        # 文件开头的 UTF-8 标记要留在最前面
        $mark = $latin.GetString([byte[]](0xEF, 0xBB, 0xBF))
        $head = if ($text.StartsWith($mark, 'Ordinal')) { $mark } else { '' }
        Write-Text $main "$head$line`n$($text.Substring($head.Length))"
    }
    Install-Operations $lua
    Say "模组 $name 已经可以用插件。" "Module $name can use plugins now."
}
Say '装好了。进游戏后在大地图或战斗里按 F10 打开插件菜单。' 'Done. Press F10 on the map or in battle to open the plugin menu.'
