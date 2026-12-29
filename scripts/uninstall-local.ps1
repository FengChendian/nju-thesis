# 默认卸载清单中的版本；升级时用 -Version 指定旧版本。支持 -WhatIf 预览。
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [string]$PackagePath = (Join-Path $env:APPDATA 'typst/packages'),
    [string]$Version
)

$ErrorActionPreference = 'Stop'
$sourceRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$manifest = Get-Content -Raw -LiteralPath (Join-Path $sourceRoot 'typst.toml')
$packageName = [regex]::Match($manifest, '(?m)^name\s*=\s*"([^"]+)"').Groups[1].Value
$packageVersion = [regex]::Match($manifest, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
if ($Version) { $packageVersion = $Version }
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

# 拒绝通过目录链接递归删除，以保证实际目标仍在指定包目录中。
$ancestor = $destination
while ($ancestor) {
    if (Test-Path -LiteralPath $ancestor) {
        $item = Get-Item -LiteralPath $ancestor -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Refusing to uninstall through a directory link: $ancestor"
        }
    }
    $ancestor = Split-Path -Parent $ancestor
}
if (-not (Test-Path -LiteralPath $destination)) {
    Write-Output "Not installed: @local/${packageName}:$packageVersion"
    return
}
if (-not (Test-Path -LiteralPath (Join-Path $destination 'typst.toml') -PathType Leaf)) {
    throw "Refusing to remove a directory without a package manifest: $destination"
}
$installedManifest = Get-Content -Raw -LiteralPath (Join-Path $destination 'typst.toml')
$installedName = [regex]::Match($installedManifest, '(?m)^name\s*=\s*"([^"]+)"').Groups[1].Value
$installedVersion = [regex]::Match($installedManifest, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
if ($installedName -ne $packageName -or $installedVersion -ne $packageVersion) {
    throw "Refusing to remove a different package or version: $destination"
}
$links = @(Get-ChildItem -LiteralPath $destination -Recurse -Force | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
if ($links.Count -gt 0) { throw "Refusing to recursively remove a package containing links: $destination" }

if ($PSCmdlet.ShouldProcess($destination, "Uninstall @local/${packageName}:$packageVersion")) {
    Remove-Item -LiteralPath $destination -Recurse -Force
    # 只清除空的同名包目录，保留其他版本和其他包。
    $nameDirectory = Split-Path -Parent $destination
    if (@(Get-ChildItem -LiteralPath $nameDirectory -Force).Count -eq 0) {
        Remove-Item -LiteralPath $nameDirectory
    }
    Write-Output "Uninstalled @local/${packageName}:$packageVersion from $destination"
}
