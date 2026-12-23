# 在独立项目根目录中验证包导入和模板初始化，不依赖仓库相对路径。
[CmdletBinding()]
param(
    [string]$PackageCachePath,
    [switch]$KeepBuild
)

$ErrorActionPreference = 'Stop'
$sourceRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$buildRoot = [IO.Path]::GetFullPath((Join-Path $sourceRoot '.build'))
if ((Test-Path -LiteralPath $buildRoot) -and ((Get-Item -LiteralPath $buildRoot -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'Refusing to create check files through a linked build directory.'
}
$checkRoot = Join-Path $buildRoot ('check-' + [guid]::NewGuid().ToString('N'))
$packagePath = Join-Path $checkRoot 'packages'
$projectPath = Join-Path $checkRoot 'paper'
$manifest = Get-Content -Raw -LiteralPath (Join-Path $sourceRoot 'typst.toml')
$packageName = [regex]::Match($manifest, '(?m)^name\s*=\s*"([^"]+)"').Groups[1].Value
$packageVersion = [regex]::Match($manifest, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
$packageArgs = @('--package-path', $packagePath)
if ($PackageCachePath) { $packageArgs += @('--package-cache-path', $PackageCachePath) }

function Invoke-TemplateChecks {
    & (Join-Path $PSScriptRoot 'install-local.ps1') -PackagePath $packagePath
    # 模拟升级前的已安装版本，验证指定旧版本卸载不会影响新版本。
    $oldVersion = '0.0.0'
    $oldPackage = Join-Path $packagePath "local/$packageName/$oldVersion"
    New-Item -ItemType Directory -Path $oldPackage -Force | Out-Null
    $manifest.Replace("version = `"$packageVersion`"", "version = `"$oldVersion`"") | Set-Content -Encoding utf8 (Join-Path $oldPackage 'typst.toml')
    & (Join-Path $PSScriptRoot 'uninstall-local.ps1') -PackagePath $packagePath -Version $oldVersion
    if ((Test-Path -LiteralPath $oldPackage) -or -not (Test-Path -LiteralPath (Join-Path $packagePath "local/$packageName/$packageVersion/typst.toml"))) {
        throw 'Version-specific uninstall removed the wrong package version.'
    }
    & typst init "@local/${packageName}:$packageVersion" $projectPath @packageArgs
    if ($LASTEXITCODE -ne 0) { throw 'typst init failed.' }

    Push-Location $projectPath
    try {
        # 不传 --root；验证复制后的项目完全独立。
        & typst compile main.typ thesis.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Standalone template compilation failed.' }
        $headingFacts = & typst eval 'query(heading).map(it => (level: it.level, counters: counter(heading).at(it.location()), page: counter(page).at(it.location()).first(), physical: it.location().page(), numbered: it.numbering != none))' --in main.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Heading query failed.' }
        $headingFacts | Set-Content -Encoding utf8 headings.json
        $chapters = @($headingFacts | ConvertFrom-Json | Where-Object { $_.level -eq 1 })
        if ($chapters.Count -ne 6 -or $chapters[0].page -ne 1 -or $chapters[2].counters[0] -ne 3 -or $chapters[3].numbered -or $chapters[4].counters[0] -ne 1 -or -not $chapters[4].numbered -or $chapters[5].numbered) {
            throw 'Chapter, appendix, or back-matter numbering regression.'
        }
        $labels = & typst eval '{ let fmt = query(heading).first().numbering; let chapter(n) = fmt(n).children.map(i => i.text).join(); (chapter(1), chapter(10), chapter(11), fmt(2, 1)) }' --in main.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or (($labels | ConvertFrom-Json) -join ',') -ne '第一章,第十章,第十一章,2.1') {
            throw "Chapter or section label regression: $labels"
        }
        foreach ($chapter in $chapters) {
            if (($chapter.page - $chapters[0].page) -ne ($chapter.physical - $chapters[0].physical)) {
                throw 'Page numbering is not continuous after the main matter starts.'
            }
        }
        $equationFacts = & typst eval 'query(<eq:appendix>).map(it => counter(math.equation).at(it.location()).first())' --in main.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or ($equationFacts | ConvertFrom-Json)[0] -ne 1) { throw 'Appendix equation counter did not restart at 1.' }
        $equationFacts | Set-Content -Encoding utf8 appendix.json

        $preamble = @'
#import "@local/nju-thesis:0.5.2": thesis, cover, defense, title-page, declaration, main-matter, references, appendices, acknowledgements, abstract-en, abstract-zh
'@
        $paperInfo = @'
  title: "Test thesis",
  author: "Test author",
  major: "Example Major",
  supervisor: "Test supervisor",
  date: datetime(year: 2000, month: 1, day: 1),
'@
        # 用真实分页验证续题、表头和表号。表题、表头中的标记应在每页各出现一次。
        ($preamble + ", three-line-table`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
= 测试
#figure(
  three-line-table(
    columns: (100pt, 120pt),
    header: ([样品#metadata("head")], [温度 T / °C]),
    rows: range(82).map(i => (str(i), [20])).flatten(),
    source: [模拟数据。],
  ),
  kind: table,
  caption: [样品温度#metadata("title")],
)
'@) | Set-Content -Encoding utf8 continued-table.typ
        $facts = & typst eval '(query(figure.where(kind: table)).len(), query(metadata.where(value: "head")).map(it => it.location().page()), query(metadata.where(value: "title")).map(it => it.location().page()))' --in continued-table.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Continued table query failed.' }
        $tableCount, $heads, $titles = $facts | ConvertFrom-Json
        if ($tableCount -ne 1 -or $heads.Count -lt 3 -or ($heads -join ',') -ne ($titles -join ',') -or ($heads -join ',') -ne (1..$heads.Count -join ',')) {
            throw "Continued table numbering, caption or header regression: $facts"
        }

        # 独立检查封面每行题目都有底线，且下一页仍从第 2 页开始。
        foreach ($title in @('短题目', '基于机器学习的图像识别与分类方法研究', '基于过渡金属氧化物忆阻器的物理计算及应用研究')) {
            $info = $paperInfo.Replace('Test thesis', $title)
            ($preamble + "`n#show: thesis.with(`n" + $info + @'
)
#show line: it => { metadata("rule"); it }
#show regex("[基与]"): it => { it; metadata("marker") }
#cover(student-id: "001")
= After cover
'@) | Set-Content -Encoding utf8 cover-title.typ
            $facts = & typst eval '(query(metadata.where(value: "rule")).len(), query(heading).first().location().page(), query(metadata.where(value: "marker")).map(it => it.location().position().y))' --in cover-title.typ @packageArgs
            if ($LASTEXITCODE -ne 0) { throw 'Cover title query failed.' }
            $rules, $afterCover, $markers = $facts | ConvertFrom-Json
            # 第 1 字和第 12 字应在同一行，避免重新均分两行造成大块留白。
            if ($title.Contains('图像识别') -and ($markers.Count -ne 2 -or $markers[0] -ne $markers[1])) {
                throw "Cover title first line is too short: $title"
            }
            $expected = if ($title -eq '短题目') { 1 } else { 2 }
            if ($rules -ne $expected -or $afterCover -ne 2) { throw "Cover title layout regression: $title" }
        }
        $minimalOptions = @'
  include-cover: false,
  include-defense: false,
  include-title-page: false,
  include-declaration: false,
'@
        $minimal = $preamble + "`n#show: thesis.with(`n" + $paperInfo + $minimalOptions + ")`n#show: main-matter`n= Minimal paper`nBody.`n"
        $minimal | Set-Content -Encoding utf8 minimal.typ
        & typst compile minimal.typ minimal.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Compilation with all optional parts disabled failed.' }
        $firstPage = & typst eval 'query(heading).first().location().page()' --in minimal.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or [int]$firstPage -ne 1) { throw 'thesis generated unrequested pages.' }

        # 调用依然保留时，全局编译开关应跳过对应页面。
        $mainSource = Get-Content -Raw -LiteralPath main.typ
        if ($chapters[0].physical % 2 -ne 1 -or $chapters[4].physical % 2 -ne 1) {
            throw 'Main matter and appendix must start on physical odd pages by default.'
        }
        $marks = & typst eval 'query(<nju-running-title>).map(it => it.location().page())' --in main.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Running title query failed.' }
        $markPages = @($marks | ConvertFrom-Json)
        if ($markPages.Count -ne 5 + $chapters.Count -or $markPages[0] -ne 5) {
            throw 'Expected running titles starting at the Chinese abstract.'
        }
        for ($i = 0; $i -lt $chapters.Count; $i++) {
            if ($markPages[5 + $i] -ne $chapters[$i].physical) { throw 'Running title on wrong chapter page.' }
        }
        # 单面模式下逐页验证开关，避免自动补页抵消被移除的页面。
        $mainSource = $mainSource.Replace('twoside: true', 'twoside: false')
        $mainSource | Set-Content -Encoding utf8 singleside.typ
        $defaultMainPage = & typst eval 'query(heading).first().location().page()' --in singleside.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Single-sided page query failed.' }
        $defaultMainPage = [int]$defaultMainPage
        # 校徽在 Windows 上可能附带下载来源路径。检查包内和初始化后的副本。
        if ($env:OS -eq 'Windows_NT') {
            $installed = Join-Path $packagePath "local/$packageName/$packageVersion"
            foreach ($logo in @("$installed/assets/nju_name_logo.jpg", "$installed/template/figures/nju-logo.jpg", "$projectPath/figures/nju-logo.jpg")) {
                $zone = Get-Content -LiteralPath $logo -Stream Zone.Identifier -ErrorAction SilentlyContinue
                if ($zone -match '(?i)(?:ReferrerUrl|HostUrl)=.*(?:[a-z]:[\\/]|/Users/)') {
                    throw 'Logo contains a local download path.'
                }
            }
        }

        # 用正文匹配规则捕获摘要、致谢等页面意外显示的测试身份。
        $review = $mainSource.Replace('anonymous: false', 'anonymous: true')
        $review = $review.Replace('#show: thesis.with(', "#show regex(`"PRIVATE`"): it => panic(`"Identity in anonymous output`")`n#show: thesis.with(")
        $review = $review -replace '(?m)\b(author(?:-en)?|supervisor(?:-en)?|major|grade): "[^"]+"', '$1: "PRIVATE"'
        $review = $review.Replace('#include "acknowledgements.typ"', 'PRIVATE')
        $review | Set-Content -Encoding utf8 anonymous.typ
        & typst compile anonymous.typ anonymous.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Anonymous compilation failed.' }
        $reviewStart = & typst eval 'query(heading).first().location().page()' --in anonymous.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or [int]$reviewStart -ne ($defaultMainPage - 4)) { throw 'Anonymous front matter regression.' }
        foreach ($pdf in @('thesis.pdf', 'minimal.pdf', 'anonymous.pdf')) {
            $raw = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes((Join-Path $projectPath $pdf)))
            if ($raw -match '/(Author|CreationDate|ModDate)\b|<dc:creator\b|<xmp:(CreateDate|ModifyDate)\b' -or
                ($pdf -eq 'anonymous.pdf' -and $raw -match '<dc:title\b')) {
                throw "Unexpected PDF metadata in $pdf"
            }
        }

        foreach ($flag in @('include-cover', 'include-defense', 'include-title-page', 'include-declaration')) {
            $disabledSource = if ($flag -eq 'include-cover') {
                $mainSource.Replace('include-cover: true', 'include-cover: false')
            } else {
                $mainSource.Replace('include-cover: true,', "include-cover: true,`n  ${flag}: false,")
            }
            $disabledName = $flag + '.typ'
            $disabledSource | Set-Content -Encoding utf8 $disabledName
            & typst compile $disabledName ($flag + '.pdf') @packageArgs
            if ($LASTEXITCODE -ne 0) { throw "Page switch compilation failed: $flag" }
            $startPage = & typst eval 'query(heading).first().location().page()' --in $disabledName @packageArgs
            if ($LASTEXITCODE -ne 0 -or [int]$startPage -ne ($defaultMainPage - 1)) { throw "Page switch did not remove exactly one page: $flag" }
        }
        ($preamble + "`n#show: thesis.with(`n" + $paperInfo + $minimalOptions + ")`n#cover()`n#defense()`n#title-page()`n#declaration()`n#show: main-matter`n= Draft`nBody.") | Set-Content -Encoding utf8 draft.typ
        & typst compile draft.typ draft.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Draft with all fixed pages disabled failed.' }
        $firstPage = & typst eval 'query(heading).first().location().page()' --in draft.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or [int]$firstPage -ne 1) { throw 'Disabled pages left blank pages.' }

        # Both files live in the copied user project, outside the package root.
        '<svg xmlns="http://www.w3.org/2000/svg" width="180" height="50"><rect width="180" height="50" fill="#663399"/><text x="20" y="32" fill="white" font-size="22">CUSTOM LOGO</text></svg>' | Set-Content -Encoding utf8 custom-logo.svg
        Copy-Item -LiteralPath (Join-Path $packagePath "local/$packageName/$packageVersion/assets/gb-t-7714-2025-numeric.csl") -Destination custom.csl
        ($preamble + "`n#show: thesis.with(`n" + $paperInfo + @'
  fonts: (body: ("Times New Roman", "SimSun")),
)
#cover(student-id: "001", logo: path("custom-logo.svg"))
#show: main-matter
= Resource paths
A citation @knuth1984.
#references((path("references.bib"),), style: path("custom.csl"))
'@) | Set-Content -Encoding utf8 custom-paths.typ
        & typst compile custom-paths.typ custom-paths.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'User-project logo, CSL, or bibliography path failed.' }

        # 后置内容的顺序取决于调用位置，不由 thesis 固定。
        $reordered = $minimal + @'
#acknowledgements[Thanks.]
#references(path("references.bib"))
#appendices[
= Extra material
$ x = 1 $
]
'@
        $reordered | Set-Content -Encoding utf8 reordered.typ
        & typst compile reordered.typ reordered.pdf @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Reordered back matter compilation failed.' }
        $titles = & typst eval 'query(heading.where(level: 1)).map(it => it.body.text)' --in reordered.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or (($titles | ConvertFrom-Json) -join '|') -ne 'Minimal paper|致谢|参考文献|Extra material') {
            throw 'Back matter did not follow source order.'
        }

        $invalidCases = @(
            @{ Name = 'invalid-anonymous'; Options = 'anonymous: "false",'; Content = ''; Expected = 'anonymous' },
            @{ Name = 'unknown-field'; Options = 'studnet-id: "typo",'; Content = ''; Expected = 'studnet-id' },
            @{ Name = 'missing-title'; Options = ''; Content = ''; EmptyTitle = $true; Expected = 'title' },
            @{ Name = 'string-resource'; Options = ''; Content = '#references("references.bib")'; Expected = 'references' },
            @{ Name = 'empty-resources'; Options = ''; Content = '#references(())'; Expected = 'path' },
            @{ Name = 'unknown-font'; Options = 'fonts: (bdy: "SimSun"),'; Content = ''; Expected = 'bdy' },
            @{ Name = 'missing-english-info'; Options = ''; Content = '#abstract-en[Abstract.]'; Expected = 'title-en' },
            @{ Name = 'invalid-keywords'; Options = ''; Content = '#abstract-zh(keywords: (1,))[摘要]'; Expected = '关键词' },
            @{ Name = 'invalid-cover'; Options = ''; Content = '#cover(student-id: "")'; Expected = 'student-id' },
            @{ Name = 'invalid-reviewers'; Options = ''; Content = '#defense(reviewers: (1,))'; Expected = 'reviewers' },
            @{ Name = 'invalid-defense-date'; Options = ''; Content = '#defense(date: 1)'; Expected = '答辩日期' },
            @{ Name = 'invalid-title-page'; Options = ''; Content = '#title-page(laboratory: 1)'; Expected = 'laboratory' },
            @{ Name = 'invalid-declaration'; Options = ''; Content = '#declaration(originality: "text")'; Expected = 'originality' },
            @{ Name = 'invalid-grade'; Options = ''; Content = '#abstract-zh(grade: 1)[摘要]'; Expected = 'grade' },
            @{ Name = 'invalid-english-major'; Options = 'title-en: "Thesis", author-en: "Author", supervisor-en: "Supervisor",'; Content = '#abstract-en(major: "")[Abstract.]'; Expected = 'major' }
        )
        foreach ($case in $invalidCases) {
            $inputName = $case.Name + '.typ'
            $caseInfo = if ($case.EmptyTitle) { $paperInfo.Replace('title: "Test thesis"', 'title: ""') } else { $paperInfo }
            ($preamble + "`n#show: thesis.with(`n" + $caseInfo + $case.Options + ")`n#show: main-matter`n= Invalid input`n" + $case.Content) | Set-Content -Encoding utf8 $inputName
            $diagnostic = & typst compile $inputName ($case.Name + '.pdf') @packageArgs 2>&1
            if ($LASTEXITCODE -eq 0 -or ($diagnostic -join "`n") -notmatch [regex]::Escape($case.Expected)) {
                throw "Invalid input was not rejected with the expected diagnostic: $($case.Name)"
            }
            $diagnostic | Set-Content -Encoding utf8 ($case.Name + '.log')
        }
    } finally {
        Pop-Location
    }
}

try {
    Invoke-TemplateChecks
    Write-Output 'Standalone compilation, numbering, resource, and input validation checks passed.'
} finally {
    # 无论检查成功或失败，均主动卸载本次临时安装。
    try {
        & (Join-Path $PSScriptRoot 'uninstall-local.ps1') -PackagePath $packagePath
    } finally {
        if (-not $KeepBuild -and (Test-Path -LiteralPath $checkRoot)) {
            $resolvedCheckRoot = [IO.Path]::GetFullPath($checkRoot)
            if ((Split-Path -Parent $resolvedCheckRoot) -ne $buildRoot -or (Split-Path -Leaf $resolvedCheckRoot) -notmatch '^check-[a-f0-9]{32}$') {
                throw 'Refusing to clean an unexpected check directory.'
            }
            if (((Get-Item -LiteralPath $resolvedCheckRoot -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or ((Get-Item -LiteralPath $buildRoot -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'Refusing to clean a linked check directory.'
            }
            Remove-Item -LiteralPath $resolvedCheckRoot -Recurse -Force
            if (@(Get-ChildItem -LiteralPath $buildRoot -Force).Count -eq 0) {
                Remove-Item -LiteralPath $buildRoot
            }
            Write-Output 'Removed temporary check files.'
        } elseif ($KeepBuild) {
            Write-Output "Kept check files for inspection: $checkRoot"
        }
    }
}
