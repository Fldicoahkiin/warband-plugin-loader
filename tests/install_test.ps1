<#
.SYNOPSIS
  安装脚本的测试：在临时目录里搭一个只有必要文件的游戏目录，安装、重复安装、和模组自己的脚本共存、卸载。不启动游戏。
.DESCRIPTION
  返回 0 表示全部通过。
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$install = "$root\tools\install.ps1"
$game = Join-Path ([IO.Path]::GetTempPath()) ('loader-install-' + [guid]::NewGuid().ToString('n'))
$failures = 0
function Check([bool] $Ok, [string] $Name) {
    if (-not $Ok) { $script:failures++ }
    Write-Host "$(if ($Ok) { 'PASS' } else { 'FAIL' })  $Name"
}
function Get-Hashes { @(Get-ChildItem -LiteralPath $game -Recurse -File | ForEach-Object { "$($_.FullName.Substring($game.Length)) $((Get-FileHash -LiteralPath $_.FullName).Hash)" }) }
function Install([hashtable] $More = @{}) { & $install -GameDir $game @More 6>$null }
$line = 'dofile("../../../plugins/loader/init.lua")'
$table = 'lua\msfiles\header_operations.py'

try {
    foreach ($name in 'Native', 'Own') {
        New-Item -ItemType Directory "$game\Modules\$name" | Out-Null
        Set-Content "$game\Modules\$name\module.ini" 'module_name = x'
    }
    Set-Content "$game\mb_warband_wse2_x64.exe" 'program'
    # 一个已经在用 Lua 的模组：有自己的 main.lua 和只写了几个命令的命令表
    New-Item -ItemType Directory "$game\Modules\Own\lua\msfiles" | Out-Null
    [IO.File]::WriteAllText("$game\Modules\Own\lua\main.lua", "print('own')`r`n")
    [IO.File]::WriteAllText("$game\Modules\Own\$table", "key_is_down = 70`r`nmy_operation = 9999`r`n`r`ncan_fail_operations = [`r`n`tkey_is_down,`r`n]`r`n")
    $before = Get-Hashes

    $message = try { Install @{ Module = 'Missing' } } catch { "$_" }
    Check ($message -match 'Missing' -and -not (Compare-Object $before (Get-Hashes))) 'an unknown module is refused before anything is written'

    Install @{ Module = 'Native', 'Own' }
    Check ((Get-Content "$game\Modules\Native\lua\main.lua" -TotalCount 1) -eq $line) 'a module without scripts gets the line'
    Check ([IO.File]::ReadAllText("$game\Modules\Own\lua\main.lua") -eq "$line`nprint('own')`r`n") 'an existing script keeps its content below the line'
    Check ((Test-Path "$game\plugins\loader\init.lua") -and (Test-Path "$game\plugins\creatures\plugin.lua")) 'the loader and its plugins are copied'
    $own = [IO.File]::ReadAllText("$game\Modules\Own\$table")
    Check ($own.StartsWith("key_is_down = 70`r`nmy_operation = 9999") -and $own -match '(?m)^agent_set_animation = 1740$') 'missing operations are added after the module''s own'
    Check ([regex]::Matches($own, '(?m)^key_is_down\s*=').Count -eq 1 -and $own -match 'can_fail_operations \+= \[') 'existing operations are not written twice'

    $first = Get-Hashes
    Install @{ Module = 'Native', 'Own' }
    Check (-not (Compare-Object $first (Get-Hashes))) 'installing again changes nothing'

    # 记事本存的 UTF-8 带标记，标记要留在最前面
    $bom = [byte[]](0xEF, 0xBB, 0xBF)
    New-Item -ItemType Directory "$game\Modules\Marked\lua" | Out-Null
    Set-Content "$game\Modules\Marked\module.ini" 'module_name = x'
    $script = $bom + [Text.Encoding]::ASCII.GetBytes("print('own')`r`n")
    [IO.File]::WriteAllBytes("$game\Modules\Marked\lua\main.lua", $script)
    Install @{ Module = 'Marked' }
    $now = [IO.File]::ReadAllBytes("$game\Modules\Marked\lua\main.lua")
    Check ("$($now[0..2])" -eq "$bom" -and [Text.Encoding]::UTF8.GetString($now, 3, $line.Length) -eq $line) 'the mark of a UTF-8 script stays in front'
    Install @{ Module = 'Marked'; Uninstall = $true }
    Check ("$([IO.File]::ReadAllBytes("$game\Modules\Marked\lua\main.lua"))" -eq "$script") 'and uninstalling restores that script byte for byte'
    Remove-Item -LiteralPath "$game\Modules\Marked" -Recurse -Force

    Push-Location (Split-Path $game)
    & $install -GameDir (Split-Path $game -Leaf) -Module 'Native,Own' 6>$null
    Pop-Location
    Check (-not (Compare-Object $first (Get-Hashes))) 'a relative path and a list in one word work too'

    # 把游戏文件夹拖到 install.cmd 上，当前文件夹在别处
    Push-Location $env:SystemRoot
    Remove-Item -LiteralPath "$game\plugins\creatures" -Recurse -Force
    '' | & "$root\install.cmd" $game Native Own | Out-Null
    Check (-not (Compare-Object $first (Get-Hashes))) 'install.cmd finds its script from another folder'
    Remove-Item -LiteralPath "$game\plugins\creatures" -Recurse -Force
    'Own' | & "$root\install.cmd" $game | Out-Null
    Check (-not (Compare-Object $first (Get-Hashes))) 'install.cmd asks for the module when only the folder is given'
    Pop-Location

    # 解压在带方括号的文件夹里，和直接解压在游戏文件夹里
    $odd = Join-Path $game '[new] loader'
    New-Item -ItemType Directory $odd | Out-Null
    foreach ($name in 'loader', 'plugins', 'tools') { Copy-Item -LiteralPath "$root\$name" -Destination $odd -Recurse }
    Remove-Item -LiteralPath "$game\plugins\creatures" -Recurse -Force
    powershell -NoProfile -ExecutionPolicy Bypass -File "$odd\tools\install.ps1" -GameDir $game | Out-Null
    Check (Test-Path "$game\plugins\creatures\plugin.lua") 'brackets in the folder name of the package do no harm'
    Remove-Item -LiteralPath $odd -Recurse -Force
    New-Item -ItemType Directory "$game\tools" | Out-Null
    Copy-Item "$root\tools\*" "$game\tools"
    $message = try { & "$game\tools\install.ps1" -GameDir $game -Uninstall 6>$null } catch { "$_" }
    Check ($message -and (Test-Path "$game\plugins\loader\init.lua")) 'a package unpacked right in the game folder is refused'
    Remove-Item -LiteralPath "$game\tools" -Recurse -Force

    # 其他工具的 winhttp.dll
    [IO.File]::WriteAllText("$game\winhttp.dll", 'another tool')
    New-Item -ItemType Directory "$game\plugins\mine" | Out-Null
    [IO.File]::WriteAllText("$game\plugins\mine\plugin.lua", 'return {}')
    $null = Install 3>$null
    Check ([IO.File]::ReadAllText("$game\winhttp.dll") -eq 'another tool') 'a winhttp.dll of another tool is left alone'

    Install @{ Module = 'Native'; Uninstall = $true }
    Check ((Test-Path "$game\plugins\loader\init.lua") -and -not (Test-Path "$game\Modules\Native\lua")) 'the loader stays while another module uses it'
    Install @{ Module = 'Own'; Uninstall = $true }
    $expected = '\plugins\mine\plugin.lua', '\winhttp.dll'
    $left = Compare-Object $before (Get-Hashes) | Where-Object { ($_.InputObject -split ' ')[0] -notin $expected -or $_.SideIndicator -eq '<=' }
    Check (-not $left) "uninstalling restores every file and keeps the player's own plugins$(if ($left) { ': ' + ($left.InputObject -join '; ') })"
}
finally { if (Test-Path -LiteralPath $game) { Remove-Item -LiteralPath $game -Recurse -Force } }
Write-Host $(if ($failures) { "FAILED: $failures" } else { 'OK' })
exit [int]($failures -ne 0)
