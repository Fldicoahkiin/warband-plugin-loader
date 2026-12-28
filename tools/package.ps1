<#
.SYNOPSIS
  把加载器、自带插件、两种架构的 DLL、示例和文档打成发布包 dist\warband-plugin-loader-<版本>.zip。
.DESCRIPTION
  先构建：cmake --build --preset win-x64 与 win-x86。包里只有本仓库的文件。
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$version = [regex]::Match([IO.File]::ReadAllText("$root\CMakeLists.txt"), 'VERSION (\d+\.\d+)\.\d+ LANGUAGES').Groups[1].Value
if (-not [IO.File]::ReadAllText("$root\loader\init.lua").Contains("local VERSION = `"$version`"")) { throw "CMakeLists.txt 和 loader\init.lua 的版本不同。" }
$built = @(foreach ($arch in 'x64', 'x86') { "dll\$arch\winhttp.dll"; "plugins\bridge\bridge_$arch.dll"; "plugins\engine\engine_$arch.dll"; "plugins\limits\limits_$arch.dll"; "plugins\prop_rigs\prop_rigs_$arch.dll" })
foreach ($file in $built) { if (-not (Test-Path "$root\$file")) { throw "没有 $file，先构建两种架构。" } }
$name = "warband-plugin-loader-$version"
$stage = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('n'))
try {
    $target = "$stage\$name"
    New-Item -ItemType Directory $target, "$target\tools", "$root\dist" -Force | Out-Null
    foreach ($item in 'install.cmd', 'README.md', 'README.zh-CN.md', 'LICENSE', 'loader', 'plugins', 'dll', 'examples', 'docs') { Copy-Item "$root\$item" $target -Recurse }
    Copy-Item "$root\tools\install.ps1", "$root\tools\header_operations.py" "$target\tools"
    New-Item -ItemType Directory "$target\native\include" -Force | Out-Null
    Copy-Item "$root\native\include\plugin_host.h" "$target\native\include"
    $zip = "$root\dist\$name.zip"
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
    # Compress-Archive 在 PowerShell 5 里用反斜杠写路径，其他系统解压会出错
    & "$env:SystemRoot\System32\tar.exe" -a -c -f $zip -C $stage $name; if ($LASTEXITCODE) { throw '打包失败。' }
    Write-Host "已生成 $zip"
}
finally { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force } }
