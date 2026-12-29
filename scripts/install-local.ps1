# 将包安装到 Typst 的本地包目录；也可指定项目内目录供开发验证。
[CmdletBinding()]
param(
    [string]$PackagePath = (Join-Path $env:APPDATA 'typst/packages')
)

$ErrorActionPreference = 'Stop'
$sourceRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$manifest = Get-Content -Raw -LiteralPath (Join-Path $sourceRoot 'typst.toml')
$packageName = [regex]::Match($manifest, '(?m)^name\s*=\s*"([^"]+)"').Groups[1].Value
$packageVersion = [regex]::Match($manifest, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
if ($packageName -notmatch '^[a-z][a-z0-9-]*$' -or $packageVersion -notmatch '^\d+\.\d+\.\d+$') {
    throw 'Invalid package name or version in typst.toml.'
}
# Set-Location 只切换 PowerShell 的位置，进程工作目录可能仍指向别处。
$provider = $drive = $null
$packageBase = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PackagePath, [ref]$provider, [ref]$drive)
if ($provider.Name -ne 'FileSystem') { throw 'PackagePath must be a file system path.' }
$destination = [IO.Path]::GetFullPath((Join-Path $packageBase "local/$packageName/$packageVersion"))
$separator = [IO.Path]::DirectorySeparatorChar
if (-not $destination.StartsWith($packageBase.TrimEnd($separator) + $separator, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Package destination escaped the package directory.'
}
foreach ($directory in @('src', 'assets', 'template')) {
    $sourceDirectory = Join-Path $sourceRoot $directory
    if ($destination.StartsWith($sourceDirectory + $separator, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Do not install inside src, assets, or template.'
    }
}
New-Item -ItemType Directory -Force -Path $destination | Out-Null
# 仅复制运行包与初始化项目需要的文件，不携带规范文档、构建产物或个人论文。
foreach ($item in @('typst.toml', 'lib.typ', 'README.md', 'src', 'assets', 'template')) {
    Copy-Item -LiteralPath (Join-Path $sourceRoot $item) -Destination $destination -Recurse -Force
}
Write-Output "Installed @local/${packageName}:$packageVersion to $destination"
