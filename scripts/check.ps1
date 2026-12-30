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
if ($PackageCachePath) {
    # 后续会切换到初始化的论文目录，先按调用位置解析缓存路径。
    $packageArgs += @('--package-cache-path', $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PackageCachePath))
}

function Invoke-TemplateChecks {
    # 在临时目录内模拟 PowerShell 切换目录后，进程仍停在原位置的情形。
    $processDir = [Environment]::CurrentDirectory
    $other = New-Item -ItemType Directory -Path (Join-Path $checkRoot 'other dir') -Force
    Push-Location -LiteralPath $checkRoot
    try {
        [Environment]::CurrentDirectory = $other.FullName
        & (Join-Path $PSScriptRoot 'install-local.ps1') -PackagePath './packages'
        if (-not (Test-Path -LiteralPath (Join-Path $packagePath "local/$packageName/$packageVersion/typst.toml"))) {
            throw 'Relative installation did not use the PowerShell working directory.'
        }
        & (Join-Path $PSScriptRoot 'uninstall-local.ps1') -PackagePath './packages'
        if (Test-Path -LiteralPath (Join-Path $packagePath "local/$packageName/$packageVersion")) {
            throw 'Relative uninstall did not use the PowerShell working directory.'
        }
    } finally {
        [Environment]::CurrentDirectory = $processDir
        Pop-Location
    }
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
        $labels = & typst eval '{ let fmt = query(heading).first().numbering; let chapter(n) = fmt(n).children.map(i => i.text).join(); (chapter(1), chapter(10), chapter(11), chapter(21), fmt(2, 1), fmt(11, 2, 3)) }' --in main.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or (($labels | ConvertFrom-Json) -join ',') -ne '第一章,第十章,第十一章,第二十一章,2.1,11.2.3') {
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
#import "@local/nju-thesis:0.12.0": thesis, cover, defense, title-page, declaration, main-matter, references, appendices, acknowledgements, abstract-en, abstract-zh, thesis-figure, algorithm
'@
        $paperInfo = @'
  title: "Test thesis",
  author: "Test author",
  major: "Example Major",
  supervisor: "Test supervisor",
  date: datetime(year: 2000, month: 1, day: 1),
'@
        # 仅在目录内标记章号各字及标题起点，分别检查默认栏宽和长章号。
        ($preamble + ", front-matter, contents`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: front-matter
#[
  // 用零宽行内框标记字边界，避免段首、段末的元数据落在对齐框的左端。
  #let mark(s) = box(width: 0pt)[#metadata(s)<toc-test>]
  #show regex("[第一十章]|绪论|研究背景|1\.1\.1|技术路线|结论"): it => mark(it.text) + it
  #show regex("^(1|2|11)\.1$"): it => it + mark("节号末尾")
  #contents()
]
#show: main-matter
= 绪论
== 研究背景
=== 技术路线
#if "long" in sys.inputs { counter(heading).update(10) }
= 结论
== 研究背景
'@) | Set-Content -Encoding utf8 contents.typ
        $contentsCheck = @'
{
  let marks = query(<toc-test>)
  let offsets(s) = marks.filter(m => m.value == s).map(m => m.location().position().x - 26mm)
  let long = "long" in sys.inputs
  let edge = if long { 48pt } else { 36pt }
  let start = edge + 6pt
  assert.eq(offsets("第"), (edge - 36pt, 0pt))
  assert.eq(offsets("一"), if long { (24pt, 24pt) } else { (12pt,) })
  assert.eq(offsets("章"), (edge - 12pt, edge - 12pt))
  assert.eq(offsets("节号末尾"), (edge, edge))
  assert.eq(offsets("绪论") + offsets("结论"), (start, start))
  assert.eq(offsets("研究背景"), (start, start))
  assert.eq(offsets("1.1.1"), (start,))
  assert.eq(offsets("技术路线"), (start + 30pt,))
}
'@
        & typst eval $contentsCheck --in contents.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Contents chapter spacing or title alignment regression.' }
        & typst eval $contentsCheck --in contents.typ --input long=true @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Long chapter number alignment regression.' }

        # 在行内标记基线，扣除基线到行框顶端的距离，测量实际段距（磅）。
        ($preamble + "`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#let mark(level, gap) = context [#metadata((level, gap, text.font, text.weight)) <spacing-test>]
= 章#mark(1, 24)标题
== 一级#mark(2, 24)节标题
=== 二级#mark(3, 12)节标题
==== 三级#mark(4, 12)节标题
正#mark(0, 6)文

换#mark(0, 0)段

== 一级#mark(2, 24)节标题
正#mark(0, 6)文

=== 二级#mark(3, 12)节标题
正#mark(0, 6)文

==== 三级#mark(4, 12)节标题
正#mark(0, 6)文

= 另#mark(1, 24)一章
正#mark(0, 18)文

#appendices[
  = 附#mark(1, 24)录
  == 一级#mark(2, 24)节标题
  正#mark(0, 6)文
]
'@) | Set-Content -Encoding utf8 spacing.typ
        # 过滤页眉中的章名。第 0 级是正文，正文和节标题均使用完整的 20pt 行框。
        $spacingCheck = @'
{
  let marks = query(<spacing-test>).filter(m => m.location().position().y >= 30mm)
  assert.eq(marks.len(), 17)
  let bottom = 0
  let baselines = marks.map(m => m.location().position().y.pt())
  for (i, word) in ((1, 44.76), (2, 31.92), (3, 32.04), (4, 25.95), (5, 20.04), (6, 44.04), (7, 25.92)) {
    assert(calc.abs(baselines.at(i) - baselines.at(i - 1) - word) < 0.2)
  }
  for m in marks {
    let (level, expected, font, weight) = m.value
    if m.location().page() <= 2 {
      assert.eq(font, ("times new roman", "simsun"))
      assert.eq(weight, if level == 0 { "regular" } else { "bold" })
    }
    let offset = if level == 1 { 16.13 } else { 16.1 }
    let top = (m.location().position().y - 30mm).pt() - offset
    if level == 1 { bottom = 0 }
    assert(calc.abs(top - bottom - expected) < 0.05)
    bottom = top + if level == 1 { 20.76 } else { 20 }
  }
}
'@
        & typst eval $spacingCheck --in spacing.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Heading or paragraph spacing regression.' }

        # 标记放在首字之后，避免段首元数据定位在缩进之前。
        ($preamble + ", noindent`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#let mark = [#metadata(none) <indent-test>]
= 测试
// 放大误换段的影响，同时直接统计正文段落。
#show par: it => { metadata("indent-par"); it }
#set par(spacing: 9pt)
正#mark;文首段。\
#noindent 强#mark;制换行。

#noindent 空#mark;行后续写。
#noindent 直#mark;接续写。
$ Y = W dot X $ <continued-equation>

#noindent 其#mark;中，$W$为阵列的权重矩阵。\
续#mark;行文字。

下#mark;一段恢复缩进。

#noindent
顶#mark;格段落。

#set par(first-line-indent: (amount: 1em, all: true), spacing: 9pt)
#noindent 自#mark;定义缩进。

普#mark;通段落。\
#noindent 再#mark;次续写，见@continued-equation。

#let edge = [#metadata(none) <continuation-edge>]
#pagebreak()
#noindent 手#edge;动分页后。
#figure(table(columns: 1, [甲]), kind: table)
#noindent 表#edge;后。
#pagebreak()
首#edge;行。
#for i in range(36) { linebreak(); [中间行。] }
#noindent 自#edge;然分页后。\
末#edge;行。
'@) | Set-Content -Encoding utf8 indent.typ
        $indentCheck = @'
{
  let points = query(<indent-test>).map(m => m.location().position())
  let paragraphs = query(metadata.where(value: "indent-par"))
  assert.eq(paragraphs.filter(m => m.location().page() == points.first().page).len(), 6)
  let offsets = (24, 0, 0, 0, 0, 0, 24, 0, 0, 12, 0)
  assert.eq(points.len(), offsets.len())
  for (i, p) in points.enumerate() {
    assert(calc.abs(p.x - 26mm - 12pt - offsets.at(i) * 1pt) < 0.05pt)
    if i > 0 {
      // 普通公式单倍行高 14.04pt，两个边界各取 max(9pt, 6pt)。
      let gap = if i == 4 { 20pt + 14.04pt + 2 * 9pt } else if i in (6, 8, 9) { 29pt } else { 20pt }
      assert(calc.abs(p.y - points.at(i - 1).y - gap) < 0.05pt, message: repr((i, points)))
    }
  }
  let edges = query(<continuation-edge>).map(m => m.location().position())
  assert.eq(edges.len(), 5)
  assert.eq(edges.at(0).page, points.last().page + 1)
  assert.eq(edges.at(3).page, edges.at(2).page + 1)
  for i in (0, 1, 3, 4) { assert(calc.abs(edges.at(i).x - 26mm - 12pt) < 0.05pt) }
  assert(calc.abs(edges.last().y - edges.at(3).y - 20pt) < 0.05pt)
}
'@
        & typst eval $indentCheck --in indent.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Paragraph indentation regression.' }

        # 与模板外同字号的 Typst 默认公式比较。
        ($preamble + "`n" + '#context [ #metadata(measure(text(size: 12pt)[$infinity$]).width) <default-width> ]' + "`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#let mark = box(width: 0pt)[#metadata("math-position")]
采用#mark$infinity$#mark;-范数。

甲#mark;正文。
'@) | Set-Content -Encoding utf8 inline-math.typ
        & typst eval '{
          let pos = query(metadata.where(value: "math-position")).map(m => m.location().position())
          assert.eq(pos.len(), 3)
          assert(calc.abs(pos.at(1).x - pos.first().x - query(<default-width>).first().value) < 0.05pt)
          assert(calc.abs(pos.last().y - pos.first().y - 20pt) < 0.05pt)
        }' --in inline-math.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Inline math font or baseline spacing regression.' }

        # 比较同一内容的自然宽度和排版宽度。标记置于整段样例两端，不打断公式与汉字。
        ($preamble + ", front-matter, contents, list-of-figures, list-of-tables`n#show: thesis.with(`n" + $paperInfo + @'

  ..if "default" in sys.inputs { (:) } else { (cjk-math-spacing: "on" in sys.inputs) },
)
#let probe(n, body, latin: false) = {
  box(width: 0pt, context {
    let gap = if "off" in sys.inputs and not latin { 0pt } else { 0.25em }
    // 关闭原生混排测量基准宽度，否则 measure 也会给公式两侧的汉字加宽。
    let base = text(cjk-latin-spacing: none, body)
    [#metadata((measure(base).width + n * gap).to-absolute()) <gap-start>]
  })
  body
  box(width: 0pt)[#metadata(none) <gap-end>]
}
#show: front-matter
#abstract-zh[#probe(2)[摘$n$要]]
#contents()
#list-of-figures()
#list-of-tables()
#show: main-matter
= 章$n$节
== #probe(2)[节$n$题]
#probe(2)[前$n$后]

#probe(1)[其中，$n$为]

#probe(1)[前$n$，后]

#probe(0)[前（$n$）后]

#probe(0)[前 $n$ 后]

#probe(0)[A$n$B]

#probe(0)[1$n$2]

#probe(2)[前$n$、$m$后]

#probe(2)[前$n$$x$后]

#probe(2)[前$x_1$后]

#probe(2)[*前*$n$后]。#footnote[#probe(2)[注$n$文]]

#probe(2)[前#text(fill: blue)[$n$]后]

#probe(2)[前#math.equation([n])后]

#probe(2, latin: true)[前n后]

// 整段关闭中西文混排时，两种间距一起关闭。
#[
  #set text(cjk-latin-spacing: none)
  #probe(0)[前$n$后]，#probe(0, latin: true)[前n后]
]

#probe(0)[前“$n$”后]

#figure(table(columns: 1, [#probe(2)[格$n$内]]), caption: [#probe(2)[表$n$题]])

#thesis-figure(rect(), kind: image, title: [#probe(2)[图$n$题]])

- #probe(2)[列$n$表]

#algorithm([示例], ((0, [#probe(1)[返回$n$]]),))

#block(width: 26pt, breakable: false)[
  #set par(first-line-indent: 0pt, justify: false)
  #set align(center)
  #let mark = box(width: 0pt, context [#metadata(measure($n$).width)<wrap-edge>])
  #mark;甲甲$n$后#mark

  #mark;甲$n$后后#mark
]

#appendices[
= 附录
#probe(2)[前$n$后]
]
'@) | Set-Content -Encoding utf8 math-gaps.typ
        $gapCheck = @'
{
  let starts = query(<gap-start>)
  let ends = query(<gap-end>)
  assert.eq(starts.len(), 29)
  assert.eq(ends.len(), starts.len())
  for (i, (a, b)) in starts.zip(ends).enumerate() {
    let actual = b.location().position().x - a.location().position().x
    assert(calc.abs(actual - a.value) < 0.05pt, message: repr((i, actual, a.value)))
  }
  // 宽 26pt，居中两行。两字行各余 1pt，公式行的宽度包含且只包含一个间距。
  let marks = query(<wrap-edge>).map(m => m.location().position())
  assert.eq(marks.len(), 4)
  let gap = if "off" in sys.inputs { 0pt } else { 3pt }
  let edge = (26pt - 12pt - query(<wrap-edge>).first().value - gap) / 2
  for (i, x) in (1pt, 26pt - edge, edge, 25pt).enumerate() {
    assert(calc.abs(marks.at(i).x - 26mm - x) < 0.05pt, message: repr(marks))
    assert(calc.abs(marks.at(i).y - marks.first().y - i * 20pt) < 0.05pt)
  }
}
'@
        foreach ($mode in 'default', 'on', 'off') {
            $result = & typst eval $gapCheck --in math-gaps.typ --input "$mode=true" @packageArgs 2>&1
            if ($LASTEXITCODE -ne 0 -or ($result -join "`n") -match 'did not converge|did not stabilize') {
                throw "Inline formula spacing regression ($mode): $result"
            }
        }

        # 仅比较整行宽度不能区分独立的 h 和汉字本身的加宽。
        # SVG 中“后”的字形在自身文字组内偏移 3pt，原生公式与普通数字应一致。
        ($preamble + "`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#set page(header: none, footer: none)
前2后

前$2$后

#context [前$2$后]

#set text(cjk-latin-spacing: none)
前$2$后
'@) | Set-Content -Encoding utf8 math-selection.typ
        & typst compile math-selection.typ math-selection.svg @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Inline math selection sample failed.' }
        [xml]$svg = Get-Content -Raw -LiteralPath math-selection.svg
        $glyphs = $svg.SelectNodes("//*[local-name()='use']")
        if ($glyphs.Count -ne 12 -or [double]$glyphs[2].x -ne 3 -or
            $glyphs[5].x -ne $glyphs[2].x -or $glyphs[8].x -ne $glyphs[2].x -or [double]$glyphs[11].x -ne 0) {
            throw 'Inline math spacing is not part of the adjacent CJK glyph run.'
        }

        # Word 16 原生公式，兼容模式 15、无网格。由公式编号标记公式基线。
        ($preamble + ", noindent`n#show: thesis.with(`n" + $paperInfo + @'

  fonts: if "cambria" in sys.inputs { (math: "Cambria Math") } else { (:) },
)
#show: main-matter
#show par: it => context { metadata(("formula-par", par.spacing)); it }
#let mark = metadata("baseline")
#show regex("[0-9]+\\.[0-9]+"): it => { mark; it }
甲#mark;正文。
$ Y = W X $
#noindent 乙#mark;说明。

甲#mark;正文。
$ Y = W X $
乙#mark;说明。

甲#mark;正文。
$ Y = a/b $
#noindent 乙#mark;说明。

甲#mark;正文。
$ Y = sum_(i=1)^n i $
#noindent 乙#mark;说明。

丙#mark;正文。
$ X = Y \ X = Y \ X = Y $
#noindent 丁#mark;说明。
'@) | Set-Content -Encoding utf8 formula-paragraphs.typ
        $formulaCheck = @'
{
  let marks = query(metadata.where(value: "baseline")).map(m => m.location().position())
  let paras = query(metadata).filter(m => type(m.value) == array and m.value.first() == "formula-par")
  // 多行公式用可分页块承载，单行公式与正文使用 par。
  assert.eq(paras.len(), 14)
  for (i, para) in paras.enumerate() {
    assert.eq(para.value.last(), if i in (1, 4, 7, 10) { 6pt } else { 0pt })
  }
  assert.eq(marks.len(), 15)
  // 普通公式沿用 Word 基线。分式、求和及多行公式的字形高度随字体变化。
  let cambria = "cambria" in sys.inputs
  let gaps = (21.36, 24.72, 20, 21.36, 24.72, 20) + if cambria {
    (26.52, 30.12, 20, 33.87, 37.44, 20)
  } else {
    (25.13, 30.46, 20, 29.29, 35.17, 20)
  }
  for (i, p) in marks.enumerate() {
    if i > 0 and i <= gaps.len() {
      assert(calc.abs((p.y - marks.at(i - 1).y).pt() - gaps.at(i - 1)) < 0.2, message: repr(marks.map(m => m.y)))
    }
    if i in (1, 4, 7, 10, 13) {
      assert(p.x > 170mm)
    } else {
      let indent = if i in (2, 8, 11, 14) { 0pt } else { 24pt }
      assert(calc.abs(p.x - 26mm - 12pt - indent) < 0.05pt)
    }
  }
  // 三行普通表达式只在段落两端留空，同时检查中间编号，防止整块平移。
  assert(calc.abs(marks.at(13).y - marks.at(12).y - (if cambria { 34.62pt } else { 34.93pt })) < 0.2pt)
  assert(calc.abs(marks.last().y - marks.at(12).y - (20pt + 3 * 14.04pt + 12pt)) < 0.5pt)
}
'@
        & typst eval $formulaCheck --in formula-paragraphs.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Display equation paragraph regression.' }

        & typst eval $formulaCheck --in formula-paragraphs.typ --input cambria=true @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Custom math font regression.' }

        # 长公式须在版心内分行跨页，不能装进不可分页的行内盒子。
        $mathRows = (1..57 | ForEach-Object { 'X=Y #metadata("equation-row")' }) -join ' \ '
        @'
#pagebreak()
#show math.equation.where(block: true): set block(breakable: true)
$ ROWS $
#noindent 说#metadata("after-equation")明。
'@.Replace('ROWS', $mathRows) | Add-Content -Encoding utf8 formula-paragraphs.typ
        $splitCheck = @'
{
  let rows = query(metadata.where(value: "equation-row")).map(m => m.location().position())
  assert.eq(rows.len(), 57)
  assert.eq(rows.last().page, rows.first().page + 1)
  assert(rows.all(p => 30mm <= p.y and p.y <= 272mm))
  let after = query(metadata.where(value: "after-equation")).first().location().position()
  assert.eq(after.page, rows.last().page)
  assert(calc.abs(after.x - 26mm - 12pt) < 0.05pt)
}
'@
        & typst eval $splitCheck --in formula-paragraphs.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Multi-page equation regression.' }

        # Word 16（无文档网格）独立对照。用模拟文献和排版标记测量，避免读取实现内部的行框参数。
        1..101 | ForEach-Object { "@book{book$_,title={文献$_},author={张三},publisher={出版社},year={2000}}" } | Set-Content -Encoding utf8 word.bib
        ($preamble + ", front-matter, three-line-table`n#show: thesis.with(`n" + $paperInfo + @'
)
#show line: it => { metadata("rule"); it }
#show regex("[张①②]"): it => { metadata(it.text); it }
#show regex("\]"): it => { it; metadata("end"); box(width: 0pt)[] }
#show: front-matter
#abstract-zh[摘要。#footnote[甲#metadata("note")乙\ 丙#metadata("note")丁]第二注。#footnote[下一条。]]
#show: main-matter
= #("名" * 44)长#metadata("last")章
正文首段。#footnote[正文注释。]
#figure(
  three-line-table(columns: (140pt,), rows: ([甲#metadata("cell")乙\ 丙#metadata("cell")丁

    戊#metadata("cell")己],), source: [来#metadata("src")源\ 末#metadata("src")行]),
  kind: table, caption: [表#metadata("cap")题\ 续#metadata("cap")行])
== 节#metadata("post")标题
正文
#figure(three-line-table(columns: 1, rows: ([数据],), source: [末#metadata("after")行]),
  kind: table, caption: [来源后接正文])
正#metadata("after")文
= 手动#metadata("wrap")断行\ 第二#metadata("wrap")行
正文
= #("名" * 92)长#metadata("last")章
正文
#for i in range(1,102) { cite(label("book" + str(i))) }
#references(path("word.bib"))
'@) | Set-Content -Encoding utf8 word.typ
        $wordCheck = @'
{
  let pos(key) = query(metadata.where(value: key)).map(m => m.location().position())
  // 直接对照 Word 的基线间距，允许 PDF 导出的舍入误差。
  let near(a, b) = assert(calc.abs(a - b) < 0.2pt, message: repr((a, b)))
  let step(key, n: 1) = pos(key).at(n).y - pos(key).at(n - 1).y
  near(step("note"), 11.7pt)
  near(pos("note").first().x - 26mm, 13.5pt + 9pt)
  assert.eq(pos("①").map(p => p.page), (1, 1, 3, 3))
  assert.eq(pos("②").map(p => p.page), (1, 1))
  near(step("cap"), 15.6pt)
  near(step("cell"), 15.6pt)
  near(step("cell", n: 2), 18.6pt)
  near(step("src"), 13.68pt)
  near(pos("post").first().y - pos("src").last().y, 43.08pt)
  // 来源后接正文留 20pt，接一级节标题取 max(20pt, 24pt)。
  near(step("after"), 39.08pt)
  near(step("wrap"), 20.76pt)
  let heads = pos("last").filter(p => p.y < 30mm)
  assert.eq(heads.len(), 2)
  for head in heads {
    let rule = pos("rule").find(p => p.page == head.page)
    near(head.y, 20mm + 10.5pt * 1.85)
    assert(head.y + 10.5pt * 0.15 < rule.y and rule.y + 0.375pt < 30mm)
  }
  // 序号右缘到作者至少留一个西文空格，三位数也保持 21pt 悬挂缩进。
  let authors = pos("张")
  assert.eq(authors.len(), 101)
  let ends = pos("end").filter(p => p.page >= authors.first().page and p.x < 26mm + 30pt)
  assert.eq(ends.len(), authors.len())
  for (author, end) in authors.zip(ends) {
    near(author.x - 26mm, 21pt)
    assert(end.x + 2.6pt <= author.x)
  }
  near(ends.first().y, 160.70pt)
  near(ends.at(1).y - ends.first().y, 16pt + 3pt)
}
'@
        & typst eval $wordCheck --in word.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Word line height, header, footnote, table or bibliography regression.' }

        # 用图片和表格的实际起点测量块间距，基线处扣除行框内的留白。
        ($preamble + ", three-line-table`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#let sample() = three-line-table(columns: 1, header: ([样品温度测量结果],), rows: ([数据],))
#let numbered() = figure(sample(), kind: table, caption: [示例表格])
图#metadata("before")前正文
#thesis-figure(image("figures/nju-logo.jpg", height: 40pt),
  title: [图#metadata("title-first")题首行\ 图#metadata("title-next")题续行。],
  content: [补#metadata("caption")充说明。\ 说#metadata("caption-next")明第二行。])
图#metadata("between")后正文
#numbered()
表#metadata("after")后正文
#sample()
独#metadata("plain")立表后
#numbered()
#algorithm([计数], ((0, [计数加一]),))
#pagebreak()
#numbered()
#for _ in range(28) { [换页测试]; parbreak() }
#numbered()
'@) | Set-Content -Encoding utf8 figure-spacing.typ
        $figureSpacingCheck = @'
{
  let near(a, b) = assert(calc.abs(a - b) < 0.2pt, message: repr((a, b)))
  let y(key) = query(metadata.where(value: key)).first().location().position().y
  let points(kind) = query(kind).map(it => it.location().position())
  let photo = points(image).first()
  let captions = points(figure.caption)
  let tables = points(table)
  near(photo.y - y("before") - 3.9pt, 20pt)
  near(captions.first().y - photo.y - 40pt, 12pt)
  // Word 16，兼容模式 15，无网格。12pt 仿宋单倍行距，首行基线距行顶约 12.1pt。
  near(y("title-first") - captions.first().y, 12.1pt)
  near(y("title-next") - y("title-first"), 15.6pt)
  near(y("caption") - y("title-next"), 0pt)
  near(y("caption-next") - y("caption"), 15.6pt)
  near(y("between") - y("caption-next"), 39.48pt)
  near(captions.at(1).y - y("between") - 3.9pt, 20pt)
  // 表题单倍行高 15.6pt。两行单元格各有上下 3pt 留白，三条横线共 4pt。
  let height = 2 * (15.6pt + 6pt) + 4pt
  // 让表头宽于表题。自动列宽为八个汉字加两侧各 6pt，横线不能将表格撑满版心。
  near(tables.first().x, 105mm - 54pt)
  near(tables.first().y - captions.at(1).y - 15.6pt, 12pt)
  near(y("after") - tables.first().y - height - 16.1pt, 20pt)
  near(tables.at(1).y - y("after") - 3.9pt, 20pt)
  near(y("plain") - tables.at(1).y - height - 16.1pt, 20pt)
  near(tables.at(3).y - tables.at(2).y - height, 20pt)
  // 手动分页与自然分页后，页首先排表题，不额外插入空行。
  assert.eq(captions.map(p => p.page), (1, 1, 1, 2, 3))
  for p in captions.slice(-2) { near(p.y, 30mm) }
}
'@
        & typst eval $figureSpacingCheck --in figure-spacing.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Figure, table or adjacent block spacing regression.' }

        ($preamble + ", front-matter, list-of-figures, list-of-tables, three-line-table`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: front-matter
// 在编号末尾和题名开头标记字框边界，不把字形自身的留白计入间距。
#let mark(key) = box(width: 0pt, metadata(key))
#show regex("1[.]1"): it => it + mark("number-end")
#show regex("南京大学标识示例|样品温度|统计超过"): it => mark("name-start") + it
#list-of-figures()
#list-of-tables()
#show: main-matter
// 正文另用黑体，确保图表与算法使用独立的仿宋配置。
#set text(font: "SimHei")
#show regex("示意|南京大学标识示例|补充说明|样品温度|列名|数据|资料来源|统计超过|返回"): it => context {
  assert.eq(text.font, ("times new roman", "fangsong"), message: it.text)
  it
}
= 测试
#thesis-figure([示意], kind: image, title: [南京大学标识示例], content: [补充说明])
#figure(three-line-table(columns: (180pt,), header: ([列名],), rows: ([数据],) * 42, source: [示例]),
  kind: table, caption: [样品温度])
#pagebreak()
// 首页和续页的算法标题均加粗，普通语句保持常规字重。
#let check-weight(weight) = context { assert.eq(text.weight, weight) }
#algorithm([统计超过阈值的测量值个数#check-weight("bold")], ((0, [返回#check-weight("regular")]),) * 42)
'@) | Set-Content -Encoding utf8 caption-gap.typ
        $captionGapCheck = @'
{
  let points(key) = query(metadata.where(value: key)).map(m => m.location().position())
  let ends = points("number-end")
  let starts = points("name-start")
  // 清单各一条，正文图题一条，首表和续表、算法首页和续页各一条。
  assert.eq(ends.len(), 7)
  assert.eq(starts.len(), ends.len())
  for (end, start) in ends.zip(starts) {
    assert.eq(start.page, end.page)
    assert.eq(start.y, end.y)
    assert(calc.abs(start.x - end.x - 12pt) < 0.01pt, message: repr((end, start)))
  }
}
'@
        & typst eval $captionGapCheck --in caption-gap.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Figure, table, algorithm or list number-to-title gap regression.' }


        # 用真实分页验证续题、表头和表号。表题、表头中的标记应在每页各出现一次。
        ($preamble + ", three-line-table`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
#let check-style(size: 12pt, weight: "regular") = context {
  assert.eq(text.size, size)
  assert.eq(text.weight, weight)
}
= 测试
#figure(
  three-line-table(
    columns: (100pt, 120pt),
    header: ([样#metadata("head")品#check-style()], [温度 T / °C]),
    rows: range(82).map(i => (str(i), [2#metadata("data")0#check-style()])).flatten(),
    source: [模拟数据。#check-style(size: 10.5pt)],
  ),
  kind: table,
  caption: [样品#metadata("title")温度\ 表题#metadata("title-next")续行#check-style(weight: "bold")],
)
'@) | Set-Content -Encoding utf8 continued-table.typ
        $facts = & typst eval '(query(figure.where(kind: table)).len(), query(metadata.where(value: "head")).map(it => it.location().page()), query(metadata.where(value: "title")).map(it => it.location().page()))' --in continued-table.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Continued table query failed.' }
        $tableCount, $heads, $titles = $facts | ConvertFrom-Json
        if ($tableCount -ne 1 -or $heads.Count -lt 3 -or ($heads -join ',') -ne ($titles -join ',') -or ($heads -join ',') -ne (1..$heads.Count -join ',')) {
            throw "Continued table numbering, caption or header regression: $facts"
        }
        $continuedSpacing = @'
{
  let pos(key) = query(metadata.where(value: key)).map(m => m.location().position())
  let rows = pos("data")
  let next-lines = pos("title-next")
  assert.eq(next-lines.len(), pos("title").len())
  for (i, (title, head)) in pos("title").zip(pos("head")).enumerate() {
    let last = next-lines.at(i)
    assert.eq(last.page, title.page)
    assert(calc.abs(last.y - title.y - 15.6pt) < 0.2pt)
    // 题末行高 + 题后距 + 顶线 + 表头上留白。
    assert(calc.abs(head.y - last.y - (15.6pt + 12pt + 1.5pt + 3pt)) < 0.2pt)
    if i > 0 { assert(calc.abs(title.y - 30mm - 12.1pt) < 0.2pt) }
    // Word 的表头到首行数据基线距，首页含 1pt 栏目线，续页不另计。
    let first = rows.find(row => row.page == head.page)
    let step = if i == 0 { 22.6pt } else { 21.6pt }
    assert(calc.abs(first.y - head.y - step) < 0.2pt)
  }
}
'@
        & typst eval $continuedSpacing --in continued-table.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Continued table caption spacing regression.' }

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

        # Word 16，兼容模式 15，无文档网格。标记文字基线，分别检查块外段距和表内留白。
        ($minimal + @'
#let rows = (
  (0, [初#metadata("step")始化计数器]),
  (0, [逐#metadata("step")个检查元素\ 若#metadata("step")为正数则计数]),
  (0, [返#metadata("step")回结果]),
)
#let title = [统#metadata("algo-title")计正数]
正文前段。\ 正#metadata("before-algo")文续行。

#algorithm(title, rows) <alg:first>

正#metadata("after-algo")文后段。

== 节#metadata("section")标题
#algorithm(title, rows)
== 下#metadata("section")节标题
#pagebreak()
#algorithm(title, rows + (rows.last(),) * 45) <alg:long>
末#metadata("last-algo")页正文。

= 后章
#algorithm([嵌套], range(4).map(i => (i, [语#metadata("level")句]))) <alg:next>
#algorithm([自定], ((0, [返回]),), number: "7-9") <alg:manual>
#figure(table([甲]), caption: [普通表]) <tbl:independent>
#[
  #show regex("[0-9A]+[-.][0-9]+"): it => { [#metadata(it.text)<algo-ref>]; it }
  见@alg:first、@alg:long、@alg:next、@alg:manual、@tbl:independent、@alg:appendix。
]
#appendices[
= 附录示例
#algorithm([附录算法], rows) <alg:appendix>
]
'@) | Set-Content -Encoding utf8 algorithm.typ
        $algorithmCheck = @'
{
  let pos(key) = query(metadata.where(value: key)).map(m => m.location().position())
  let near(a, b) = assert(calc.abs(a - b) < 0.2pt, message: repr((a, b)))
  let titles = pos("algo-title")
  let steps = pos("step")
  let after = pos("after-algo").first()
  near(titles.first().y - pos("before-algo").first().y, 40.64pt)
  near(steps.first().y - titles.first().y, 21.60pt)
  near(steps.at(2).y - steps.at(1).y, 15.60pt)
  near(after.y - steps.at(3).y, 43.04pt)
  near(after.x - 26mm, 24pt + 12pt)
  near(titles.at(1).y - pos("section").first().y, 40.52pt)
  near(pos("section").last().y - steps.at(7).y, 47.04pt)
  assert.eq(titles.map(p => p.page), (1, 1, 2, 3))
  near(titles.at(2).y, 101.66pt)
  near(titles.at(3).y, 101.66pt)
  // 第 2 页放下 32 行，第 2 行分两行排印。续页从行号 33 开始。
  assert.eq(steps.filter(p => p.page == 2).len(), 33)
  near(steps.find(p => p.page == 3).y, 122.30pt)
  near(pos("last-algo").first().y, 458.65pt)
  for (i, p) in pos("level").enumerate() { near(p.x - 26mm, 36pt + i * 18pt) }
  assert.eq(query(<algo-ref>).map(it => it.value), ("1.1", "1.3", "2.1", "7-9", "2.1", "A.1"))
}
'@
        & typst eval $algorithmCheck --in algorithm.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Algorithm spacing, pagination, indentation or reference regression.' }

        # 只采集引用排出的文字，避免把图题、表题误当成引用。图和表分别计数。
        ($minimal + @'
#let refs(body) = {
  show regex("图|表|示意|[0-9AB]+\.[0-9]+"): it => {
    [#metadata(it.text) <ref-run>]
    it
  }
  body
}
#thesis-figure([甲], kind: image, title: [甲]) <fig:one>
#thesis-figure([乙], kind: image, title: [乙。], content: [说明]) <fig:two>
#figure(table([甲]), caption: [甲]) <tbl:one>
#refs[见@fig:later、@tbl:later、@fig:a、@tbl:b。]
= 后章
#figure([丙], kind: image, caption: [丙]) <fig:later>
#figure(table([乙]), caption: [乙]) <tbl:later>
#refs[见@fig:two、@tbl:one、@tbl:later。]
#appendices[
= 甲
#figure([丁], kind: image, caption: [丁]) <fig:a>
#figure(table([丙]), caption: [丙]) <tbl:a>
#refs[见@fig:two、@tbl:later、@fig:b、@tbl:b。]
= 乙
#figure([戊], kind: image, caption: [戊]) <fig:b>
#figure(table([丁]), caption: [丁]) <tbl:b>
#refs[见@fig:a、@tbl:a、#ref(<fig:two>, supplement: [示意])、#ref(<tbl:one>, supplement: none)。]
]
'@) | Set-Content -Encoding utf8 figure-refs.typ
        $facts = & typst eval 'query(<ref-run>).map(it => it.value)' --in figure-refs.typ @packageArgs
        $expectedRefs = @(
            '图 2.1 表 2.1 图 A.1 表 B.1'
            '图 1.2 表 1.1 表 2.1'
            '图 1.2 表 2.1 图 B.1 表 B.1'
            '图 A.1 表 A.1 示意 1.2 1.1'
        ) -join ' '
        if ($LASTEXITCODE -ne 0 -or (($facts | ConvertFrom-Json) -join ' ') -cne $expectedRefs) {
            throw "Unexpected cross-chapter or appendix figure/table references: $facts"
        }

        # 逐段捕获实际排出的引用和公式行编号，覆盖跨章、附录及前向引用。
        ($minimal + @'
#counter(heading).update(2)
= 测试
#show regex("式|[0-9A]+\.[0-9]+|[()]"): it => context {
  [#metadata((it.text, text.font, text.size)) <eq-style>]
  it
}
见@eq:test。
$ x = y $ <eq:test>
= 后章
见@eq:test 和@eq:app。
#appendices[
= 附录
$ x = y $ <eq:app>
]
'@) | Set-Content -Encoding utf8 equation.typ
        $facts = & typst eval 'query(<eq-style>).map(it => it.value)' --in equation.typ @packageArgs
        if ($LASTEXITCODE -ne 0) { throw 'Equation style query failed.' }
        $runs = $facts | ConvertFrom-Json
        if (($runs | ForEach-Object { $_[0] }) -join '' -cne '式3.1(3.1)式3.1式A.1(A.1)') {
            throw "Unexpected equation references or labels: $facts"
        }
        foreach ($index in 1, 6, 8) {
            if ($runs[$index][1][0] -ne 'times new roman' -or $runs[$index][2] -ne '12pt') {
                throw "Unexpected equation reference font or size: $facts"
            }
        }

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
        # 测量实际排版的位置和字号。分区标记在无页眉的页面上也会存在。
        $pageProbe = @'
#show line: it => { metadata("rule"); it }
#show regex("南京大学博士学位论文|首页用纸|目录|绪论|研究背景与意义|技术路线|参考文献|补充实验记录|致谢"): it => context { metadata((it.text, text.size)); it }
'@
        ($pageProbe + "`n" + $mainSource) | Set-Content -Encoding utf8 page-layout.typ
        $pageCheck = @'
{
  let positions(value) = query(metadata.where(value: value)).map(m => m.location().position())
  let parts = query(<nju-running-title>).map(m => m.location().page())
  let forms = positions(("首页用纸", 18pt))
  assert.eq(forms.map(p => p.page), parts.slice(0, 2))
  // 默认楷体字形上沿距纸顶约 30.36 mm，对应基线 101.09 pt。
  for p in forms { assert(calc.abs(p.y - 101.09pt) < 0.05pt) }
  // 标题须连续匹配，防止两字间再次插入空格或水平间距。
  assert(positions(("目录", 16pt)).any(p => p.page == parts.at(2)))
  // 在目录页检查章、节、子节和后置部分，避免把正文标题的字号计入。
  for entry in ("绪论", "研究背景与意义", "技术路线", "参考文献", "补充实验记录", "致谢") {
    assert(positions((entry, 12pt)).any(p => parts.at(2) <= p.page and p.page < parts.at(3)), message: entry)
  }
  let rules = positions("rule").filter(p => p.y < 30mm)
  let chapters = query(heading.where(level: 1)).map(h => h.location().page())
  // 页眉横线从中文摘要开始，含双面排版的补页。示例致谢占一页。
  assert.eq(rules.map(p => p.page), range(parts.first(), chapters.last() + 1))
  let headers(title) = positions((title, 10.5pt)).filter(p => p.y < 30mm).map(p => p.page)
  let front = range(parts.first(), chapters.first())
  let main = range(chapters.first(), chapters.at(3))
  assert.eq(headers("南京大学博士学位论文"), front + main.filter(calc.even))
  // 直接检查页眉使用的章标题，避免在测量长标题时插入额外标记。
  let marks = query(<nju-running-title>)
  let heads = query(heading.where(level: 1))
  for (i, chapter) in heads.slice(0, 3).enumerate() {
    let mark = marks.find(m => m.location().page() == chapter.location().page())
    assert.eq(mark.value, (chapter.numbering)(i + 1) + h(1em) + chapter.body)
    assert.eq(chapter.supplement, [])
  }
  assert.ne(query(heading.where(level: 2)).first().supplement, [])
  assert.ne(heads.at(4).supplement, [])
  assert.eq(headers("绪论"), (chapters.first(),))
  for (i, title) in ("参考文献", "补充实验记录", "致谢").enumerate() {
    let start = chapters.at(3 + i)
    let end = chapters.at(4 + i, default: chapters.last() + 1)
    assert.eq(headers(title), range(start, end))
  }
}
'@
        & typst eval $pageCheck --in page-layout.typ @packageArgs | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Abstract form, contents layout or running header regression.' }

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

        # 核对实际排出的文献文本，覆盖 CSL-M 双语适配和卷期、访问路径。
        @'
@article{zh, author={张三 and 李四 and 王五 and 钱六},
  title={研究},
  journal={学报},
  year={2024},
  volume={36},
  number={1},
  pages={12-20},
  langid={chinese},
  url={https://example.org},
  doi={10.1234/test}}
@article{en, author={Smith, Tom and Brown, Jack and Green, Tony and West, John},
  title={Test},
  journal={Journal},
  year={2025},
  volume={37},
  number={2},
  pages={10-20},
  langid={english},
  url={https://example.org},
  doi={10.1234/test}}
@book{zhbook, author={张三}, title={文集}, volume={3}, edition={2}, year={2024}, publisher={出版社}}
@book{enbook, author={Smith, Tom}, title={Works}, volume={3}, edition={2}, year={2025}, publisher={Press}, langid={english}}
'@ | Set-Content -Encoding utf8 bilingual.bib
        ($preamble + "`n#show: thesis.with(`n" + $paperInfo + @'
)
#show: main-matter
@zh @en @zhbook @enbook
#show regex(".+"): it => { [#metadata(it.text)<ref-text>]; it }
#references(path("bilingual.bib"))
'@) | Set-Content -Encoding utf8 bilingual.typ
        $refs = & typst eval 'query(<ref-text>).map(it => it.value).join()' --in bilingual.typ @packageArgs
        if ($LASTEXITCODE -ne 0 -or $refs -notlike '*张三, 李四, 王五, 等. 研究*36(1): 12-20*' -or
            $refs -notlike '*Smith T, Brown J, Green T, et al. Test*37(2): 10-20*' -or
            $refs -notlike '*第3卷*2版*v. 3*2nd ed.*' -or
            $refs -match '⟦|⟧|example\.org|10\.1234|https?://|DOI') {
            throw "Unexpected bilingual bibliography: $refs"
        }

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
            @{ Name = 'math-spacing-length'; Options = 'cjk-math-spacing: 0.25em,'; Content = ''; Expected = 'cjk-math-spacing' },
            @{ Name = 'math-spacing-none'; Options = 'cjk-math-spacing: none,'; Content = ''; Expected = 'cjk-math-spacing' },
            @{ Name = 'removed-figure-caption'; Options = ''; Content = '#thesis-figure([甲], caption: [旧图题])'; Expected = '请改用 title' },
            @{ Name = 'empty-algorithm'; Options = ''; Content = '#algorithm([空], ())'; Expected = '至少需要一行' },
            @{ Name = 'invalid-algorithm-row'; Options = ''; Content = '#algorithm([缺少语句], ((1,),))'; Expected = '层级, 语句' },
            @{ Name = 'invalid-algorithm-level'; Options = ''; Content = '#algorithm([错误缩进], ((-1, [返回]),))'; Expected = '非负整数' },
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
