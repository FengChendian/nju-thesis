# 南京大学博士学位论文 Typst 模板

需要 **Typst 0.15.0 或更新版本**。`thesis` 只接收跨页面共享的论文信息和全局编译选项。封面、答辩页、题名页、声明、摘要、目录、正文和后置部分在主文件中按阅读顺序独立配置、调用。当前支持博士论文；不提供尚未实现的 `degree` 切换。

## 安装与使用

可从任意目录安装。在 PowerShell 中用 `&` 调用脚本的完整路径，将示例路径替换为本机仓库路径：

```powershell
& 'D:\path\to\big_thesis_template\scripts\install-local.ps1'
```

如果已在仓库根目录，可简写为 `./scripts/install-local.ps1`。安装后，在希望存放论文的目录中运行：

```powershell
typst init @local/nju-thesis:0.12.0 my-thesis
Set-Location my-thesis
typst compile main.typ
```

默认安装位置为 `%APPDATA%/typst/packages/local/nju-thesis/0.12.0/`。`typst info` 可查看本机实际包路径。安装脚本按 `typst.toml` 中的名称和版本复制包文件；同版本重新安装会覆盖同名文件，不删除目标目录中的其他文件。

在生成的项目中：

- `main.typ`：直接填写论文信息和排版选项，按阅读顺序插入各部分内容。
- `abstracts/`、`chapters/`、`acknowledgements.typ`：撰写论文。
- `references.bib`：维护参考文献。
- `figures/`：放置自己的插图。

生成的论文不依赖模板仓库，也不需要 `--root` 指向仓库。首次使用第三方依赖 `@preview/cuti:0.4.0` 时，Typst 需要下载该包；此依赖用于中文伪粗体。字体需在系统中安装。

也可手动将 `typst.toml`、`lib.typ`、`src/`、`assets/`、`template/`、`README.md` 放入上述版本目录，再进行包导入。

### 卸载

以下示例在仓库根目录运行。在其他目录中可同样用 `&` 调用卸载脚本的完整路径。安装、卸载的 `-PackagePath` 如果使用相对路径，均以调用时 PowerShell 的当前目录为准。跨目录操作同一个自定义包目录时，建议使用绝对路径。

```powershell
./scripts/uninstall-local.ps1
# 升级后指定卸载旧版本：
./scripts/uninstall-local.ps1 -Version 0.11.1
# 自定义包目录需与安装时一致：
./scripts/uninstall-local.ps1 -PackagePath .build/packages
# 只预览将删除的版本：
./scripts/uninstall-local.ps1 -WhatIf
```

卸载脚本默认删除仓库 `typst.toml` 指定的包版本；用 `-Version` 可指定旧版本。只删除指定版本，不删除其他版本、其他包或个人论文。未安装时可重复执行；目标包清单不匹配或包含目录链接时拒绝删除。

## 最小用法

```typst
#import "@local/nju-thesis:0.12.0": thesis, main-matter

#show: thesis.with(
  title: "论文题目",
  author: "某某",
  major: "××学",
  supervisor: "某某 教授",
  date: "20XX 年 X 月 X 日",
)

#show: main-matter

= 绪论

这里开始撰写正文。
```

最小用法仅生成正文。封面等页面、摘要、目录与后置部分均通过独立函数按需插入，不调用就不生成。完整示例见 `template/main.typ`。

## 跨页面共享的论文信息

题目、姓名、专业、导师、提交日期等会在多个页面使用，直接作为 `thesis(...)` 的命名参数传入，不需要额外的信息构造函数或配置文件。未知参数、必填项为空、日期类型错误都会报错。

下表列出完整稿的要求。除特别注明外，字段类型都是字符串。编号使用字符串，以保留前导零。

| 字段 | 含义 | 默认值 / 要求 |
| --- | --- | --- |
| `title` | 中文论文题目 | 必填，非空 |
| `author` | 中文姓名 | 必填，非空 |
| `major` | 中文专业名称 | 必填，非空 |
| `supervisor` | 中文导师姓名及职称 | 必填，非空 |
| `date` | 提交日期 | 必填，非空字符串或含年月日的 `datetime` |
| `title-en` | 英文论文题目 | 空字符串；启用英文摘要时必填 |
| `author-en` | 英文姓名 | 空字符串；启用英文摘要时必填 |
| `supervisor-en` | 英文导师姓名及职称 | 空字符串；启用英文摘要时必填 |

模板提供的示例个人信息均为占位内容，撰写论文时需自行替换。

## 排版入口：thesis

在主文件中使用一次 `#show: thesis.with(...)`，传入上表的共享信息及下列全局编译选项。需要撰写的内容均放在 `with` 外。

| 参数 | 默认值 | 含义 |
| --- | --- | --- |
| `fonts` | `(:)` | 按字体组覆盖默认值，未知组名报错 |
| `cjk-math-spacing` | `true` | 在汉字与行内公式之间使用原生中西文间距，设为 `false` 关闭 |
| `twoside` | `true` | 正文和附录另起右页（物理奇数页），单面草稿可设为 `false`。打印时需另选双面打印，详见[页面设置](docs/format.md#页面设置与印刷) |
| `anonymous` | `false` | 匿名送审，优先于以下四个页面开关 |
| `include-cover` | `true` | 是否输出调用处的 `cover(...)` |
| `include-defense` | `true` | 是否输出调用处的 `defense(...)` |
| `include-title-page` | `true` | 是否输出调用处的 `title-page(...)` |
| `include-declaration` | `true` | 是否输出调用处的 `declaration(...)` |

页面开关只控制对应页面。没有调用的页面不会自动生成。

### 匿名送审

在 `main.typ` 的 `#show: thesis.with(...)` 中将 `anonymous: false` 改为 `anonymous: true`，再运行 `typst compile main.typ review.pdf`。单独关闭封面等页面仍会保留摘要的身份信息。

- 匿名模式跳过封面、答辩页、题名页、声明页和通过 `acknowledgements` 插入的致谢。中英文摘要保留论文题目、正文和关键词，省略专业、年级、作者和导师信息。南京大学校名和正文中引用的校徽仍会显示。
- 共享信息只需提供 `title`，使用英文摘要时另填 `title-en`。可省略英文摘要的 `major`。完整稿和匿名稿都不自动写入 PDF 作者和编译日期，匿名稿还会省略 PDF 属性中的题目。
- 此开关只控制模板生成的内容。送审前请核对题目、关键词、正文、自引、附录、图片及文件名。源码中的个人信息仍会保留，分享源码前请单独清理。

### 按阅读顺序编写内容

以下内容接在 `#show: thesis.with(...)` 后。先导入需要的内容函数，再按阅读顺序调用：

```typst
#import "@local/nju-thesis:0.12.0": cover, defense, title-page, declaration, front-matter, abstract-zh, abstract-en, contents, list-of-figures, list-of-tables, main-matter, references, appendices, acknowledgements

#cover(
  student-id: "DGXXXXXXXX",
  classification: "",
  research: "××研究方向",
)
#defense(
  date: "20XX 年 X 月 X 日",
  chair: "某某 教授",
  reviewers: ("评阅人 1", "评阅人 2", "评阅人 3"),
)
#title-page(
  school: "南京大学××学院",
  school-en: "School of Example Studies, Nanjing University",
)
#declaration()

#show: front-matter

#abstract-zh(grade: "20XX", keywords: ("关键词一", "关键词二"))[
  #include "abstracts/chinese.typ"
]
#abstract-en(major: "Example Major", keywords: ("keyword one", "keyword two"))[
  #include "abstracts/english.typ"
]

#contents(depth: 3)
#list-of-figures()
#list-of-tables()

#show: main-matter

#include "chapters/01-introduction.typ"
#include "chapters/02-method.typ"
#include "chapters/03-conclusion.typ"

#references(path("references.bib"))
#appendices[
  #include "chapters/appendix.typ"
]
#acknowledgements[
  #include "acknowledgements.typ"
]
```

| 调用 | 含义 |
| --- | --- |
| `cover(...)` | 封面；学号、分类号、Logo 等在调用处配置 |
| `defense(...)` | 答辩页；日期、主席、评阅人在调用处配置 |
| `title-page(...)` | 中英文题名页；学院与实验室在调用处配置 |
| `declaration(...)` | 原创性声明；可覆盖日期和声明正文 |
| `#show: front-matter` | 在封面等页面之后、摘要之前使用一次，从罗马页码 I 开始 |
| `abstract-zh(body, grade: "", keywords: ())` | 中文摘要，年级为字符串，关键词为字符串数组 |
| `abstract-en(body, major: none, keywords: ())` | 英文摘要；在此处填写英文专业，同时须在 `thesis` 中填写英文题目、姓名和导师 |
| `contents(depth: 3)` | 目录；深度为正整数，`none` 表示不限深度；不需要目录时删除此调用 |
| `list-of-figures()` / `list-of-tables()` | 插图 / 附表清单；不需要时删除对应调用 |
| `#show: main-matter` | 在正文开始前使用一次，从此处将页码重置为 1，并启用章节编号 |
| `references(sources, style: auto)` | 参考文献；源为 `.bib` / `.yaml` 的 `path` 或非空 `path` 数组 |
| `appendices(body)` | 附录内容，可包含多个一级标题，编号从 A 开始 |
| `acknowledgements(body)` | 致谢内容，自动添加“致谢”标题 |

示例顺序为：封面 → 答辩页 → 题名页 → 声明 → 中文摘要 → 英文摘要 → 目录 / 清单 → 正文 → 参考文献 → 附录 → 致谢。摘要和后置部分也可直接在内容块里撰写，无须单独建文件；后置部分的输出顺序完全由调用位置决定。

封面至声明不编页码；摘要与目录使用大写罗马数字；正文从 1 开始，参考文献、附录和致谢继续使用阿拉伯页码。每章单独起页，章标题、目录和奇数页页眉中的章序号写作“第一章”“第十章”“第十一章”等，节、图、表和公式编号使用阿拉伯数字（如“1.1”）。章标题和各级节标题（含序号）均加粗，与正文共用字体设置，中文默认使用宋体，英文和数字使用 Times New Roman。附录的章、图表及公式编号使用 A、A.1 等前缀。

正文用 `@eq:sum` 引用带有 `<eq:sum>` 标签的公式，显示为“式 2.1”。公式右侧仍显示“(2.1)”。

### 行内公式

直接写 `前$n$个正整数`、`其中，$n$为正整数。` 或 `令$x=1$，则…`。行内公式紧邻汉字的一侧会自动留出四分之一个字宽。遇到标点、英文、数字或相邻公式时不补间距，已有的空格会保留。

间距由 Typst 原生中西文混排控制，计入相邻汉字的宽度，Tinymist 预览的选区也随之延伸。在 `#show: thesis.with(...)` 中设置 `cjk-math-spacing: false,` 可以只关闭公式间距。对整段设置 `#set text(cjk-latin-spacing: none)` 会同时关闭该段的中西文间距和公式间距。

从 0.11.x 升级时，请将原来的 `none` 改为 `false`，将长度值改为 `true` 或删除该参数。

### 段内续行与公式后顶格说明

在章节文件中导入 `noindent`。普通正文之间的 `#noindent` 会在同一段内顶格换行，前面已经写了 `\` 时只换行一次。独立公式后的 `#noindent` 则让说明另起一段，首行顶格。

```typst
#import "@local/nju-thesis:0.12.0": noindent

第一行文字。\
#noindent 这一行仍属于第一段。

理想的模拟存算阵列满足

$ Y = W dot X $

#noindent 其中，$W$为阵列的权重矩阵。

下一段恢复首行缩进。
```

公式前的正文、独立公式和公式后的说明各占一段。独立公式使用单倍行距，段前、段后各 6 磅。前后正文仍用固定 20 磅行距，段前段后均为 0 磅。省略 `#noindent` 时，说明段正常缩进两个汉字符，公式间距不变。

请把上文和续写放在同一排版作用域内。标题、图表或手动分页后没有可续接的正文，此时 `#noindent` 只让首行顶格。

### 页面专用配置

页面参数只在对应页面调用中使用，未知参数或错误类型会报错。

| 调用 | 专用参数及默认值 |
| --- | --- |
| `cover(...)` | `student-id`：必填非空字符串；`school-code: "10284"`；`classification: ""`；`security: "公开"`；`udc: ""`；`research: ""`；`logo: auto` |
| `defense(...)` | `date: none`（使用共享提交日期）；`chair: ""`；`reviewers`：默认五个空字符串，可传任意长度的字符串数组 |
| `title-page(...)` | `school: "南京大学"`；`school-en: "Nanjing University"`；`laboratory: ""`；`laboratory-en: ""`（空字符串不显示该行） |
| `declaration(...)` | `date: none`（使用共享提交日期）；`originality`：声明正文内容，默认使用学校示例表述 |

封面、答辩页、题名页和声明不会自动插入。各页从调用处读取共享信息和字体，页面专用参数直接写在该页调用中。

### 路径与资源

个人资源在调用处用 `path(...)` 解析，内容文件用 `include` 插入：

```typst
// 封面 Logo 在封面调用处配置：
#cover(student-id: "DGXXXXXXXX", logo: path("figures/my-logo.svg"))

// 写在正文结束后：
#references(path("references.bib"), style: path("styles/custom.csl"))
#appendices[
  #include "chapters/appendix.typ"
]
```

也可以使用 `logo: image("figures/my-logo.svg")`。图片宽度默认由封面设为 38.3mm。普通字符串不作为 Logo 或文献源参数接收，防止相对路径被错误解析到包内。`references` 的 `style` 可传内置样式名、CSL 的 `path` 或原始字节；默认使用 [GB/T 7714—2025（顺序编码，双语，半角符号，无URL，无DOI）](https://zotero-chinese.com/styles/GB-T-7714—2025（顺序编码，双语，半角符号，无URL，无DOI）) 的 Typst 适配版。英文条目请在 BibTeX 中填写 `langid = {english}`，四位及以上作者使用“et al.”，中文使用“等”。普通有卷期的期刊文章省略 URL 和 DOI，在线首发文章、网站、网页和预印本按上游规则保留访问路径。

### 字体

章、节标题连续出现时，段后与下一段段前取较大值。例如章标题直接接 2.1 时，段距为 24 磅。各级标题的字号、行距、段距和编号示例见[论文格式基本要求](docs/format.md#各级标题)。

Word 的单倍行距随字体变化。模板按默认宋体、仿宋、黑体和 Times New Roman 的实测值设置行框。正文与节标题固定 20 磅，参考文献固定 16 磅。更换字体或使用文档网格时，请重新核对换行和段落衔接效果。

长章名在页眉中自动换行，横线位于末行下方。超过两行时，页眉中的章名会水平收窄。参考文献序号过宽时只收窄序号，作者与续行仍对齐在左边界内 21 磅处。

```typst
fonts: (
  body: ("Times New Roman", "SimSun"),
  kai: ("Times New Roman", "KaiTi"),
),
```

| 字体组 | 默认值 | 用途 |
| --- | --- | --- |
| `math` | Typst 默认字体（New Computer Modern Math） | 行内公式和独立公式，可指定其他支持数学排版的字体 |
| `latin` | `"Times New Roman"` | 独立英文信息栏 |
| `body` | Times New Roman、SimSun | 正文、正文章标题和各级节标题 |
| `song` | Times New Roman、SimSun | 宋体信息、页眉页脚、目录、插图清单和附表清单条目 |
| `hei` | Times New Roman、SimHei | 摘要、目录、参考文献、附录等标题 |
| `kai` | Times New Roman、KaiTi | 楷体信息栏 |
| `fang` | Times New Roman、FangSong | 原创性声明正文及签名、日期，图表及其题注、算法标题和伪代码 |
| `cover-title` | Times New Roman、STZhongsong | 封面“博士学位论文” |

修改 `latin` 不会自动重写其他字体数组；每个字体组可单独覆盖。

## 图表组件

章节文件有独立的变量作用域，需要用到组件时自行从包导入；主文件的导入不会自动传递给 `include` 的文件。

```typst
#import "@local/nju-thesis:0.12.0": thesis-figure, three-line-table

#thesis-figure(
  image("../figures/nju-logo.jpg", width: 45mm),
  title: [图片标题。],
  content: [补充说明使用常规字重。],
) <fig:example>
```

图序与图名、表序与表名之间均空一个汉字符宽度（12 磅），续表和图表清单同样适用。插图和表格整体与上下正文各空一行（20 磅）。图片到下方图题、表题到下方表格均留 12 磅。表格带资料来源时，表格底线到资料来源留 6 磅，资料来源到正文留 20 磅。

`thesis-figure(body, title: none, content: none, ..args)` 用 `title` 设置图题，有补充说明时再传入 `content`。图序、标题和补充说明同段居中排印，使用单倍行距。图序和标题加粗，说明紧跟标题，使用常规字重。其他参数转交内置 `figure`。

从旧版升级时，将 `thesis-figure` 的 `caption` 改为 `title`。直接调用 Typst 内置 `figure` 时仍使用 `caption`。

`three-line-table` 绘制顶线、栏目线和底线（1.5、1、1.5 磅）。用 `figure` 包裹并指定 `kind: table` 和表题，模板会按章编号。表序、表题及续表题用 12 磅粗体，表头和数据单元格用 12 磅常规字重。将完整表头放入 `header`，跨页时自动重复表头并生成续题，附表清单只列一次。

```typst
#figure(
  three-line-table(
    columns: 2,
    header: ([样品], [电阻 R / Ω]),
    rows: ([A], [120], [B], [145]),
    source: [模拟数据。],
  ),
  kind: table,
  caption: [20 °C 下两种样品的电阻],
) <tbl:resistance>
```

`source` 可省略。填写时只写来源内容，模板在末页表下左对齐排印“资料来源：”及其内容。单元格默认上下、左右居中。长说明可用 `table.cell(align: left + horizon)[#set par(justify: true); 说明文字]`，并为该列指定宽度。必要时可在 `rows` 中加入 `table.hline` 辅助线。复杂表格可自行使用原生 `table` 并设置线条和续页格式。详见[表格规范](docs/format.md#表格)。

## 算法伪代码

`algorithm(title, body, number: auto)` 直接生成带标题的三线表。每一行写成 `(层级, [语句])`，从第 0 层开始。行号从 1 自动递增，每深入一层缩进 1.5 个汉字符并增加一条引导线。语句可包含行内公式和加粗的关键字。

```typst
#import "@local/nju-thesis:0.12.0": algorithm

@alg:count 统计超过阈值的测量值个数。

#algorithm([统计超过阈值的测量值个数], (
  (0, [$c <- 0$]),
  (0, [*for* $i <- 1$ *to* $n$ *do*]),
  (1, [*if* $x_i > t$ *then*]),
  (2, [$c <- c + 1$]),
  (1, [*end if*]),
  (0, [*end for*]),
  (0, [*return* $c$]),
)) <alg:count>
```

算法编号和标题自动加粗，两者之间空一个汉字符宽度（12 磅）。算法按章单独编号，如“算法 3.1”和“算法 A.1”。可通过 `number: "3.1"` 指定显示编号，引用同步显示该编号，自动计数仍前进一位。算法不列入附表清单。长算法跨页时，续页重复加粗的编号和标题，行号连续。

算法块与上下正文各空一行（20 磅）。与标题相邻时取两者段距的较大值。标题格上下各留 3 磅，语句格上下各留 2 磅，均为表内留白。

## 项目结构与开发

```text
lib.typ                 导出 thesis、按顺序调用的内容函数和图表组件
typst.toml              包与项目初始化清单
src/thesis.typ          共享信息校验与全局编译选项
src/sections.typ        摘要、目录、正文及后置部分的公开函数
src/context.typ         内容函数共享的内部排版配置
src/theme.typ           默认字体与基础排版参数
src/numbering.typ       编号和状态
src/components.typ      公开图表组件
src/utils.typ           内部排版辅助函数
src/layouts/            各部分布局
src/pages/              独立调用的封面等页面及摘要、目录排版
assets/                 包内 Logo 与 CSL
template/               typst init 复制给用户的完整论文示例
docs/references/        模板开发时参考的规范文件
scripts/                本地安装、卸载与编译检查
output/pdf/             本地生成的预览，不随包安装
```

开发时可安装到仓库内的包目录，不改动系统安装：

```powershell
./scripts/install-local.ps1 -PackagePath .build/packages
try {
  New-Item -ItemType Directory -Force output/pdf | Out-Null
  typst compile --package-path .build/packages template/main.typ output/pdf/thesis.pdf
} finally {
  ./scripts/uninstall-local.ps1 -PackagePath .build/packages
}
```

代码更新完成后按 `agents.md` 递增版本，同步所有版本引用，先运行隔离检查，再卸载旧版本并默认安装新版本。例如本次从 `0.11.1` 更新到 `0.12.0`：

```powershell
./scripts/check.ps1
./scripts/uninstall-local.ps1 -Version 0.11.1
./scripts/install-local.ps1
```

修复兼容问题递增补丁版本，新增功能递增次版本；不兼容接口变化在 `0.x` 阶段递增次版本，在 `1.0` 及以后递增主版本。同一任务内的修改与验证合并为一次发布。安装后实际使用默认包目录导入编译，并更新保留的 PDF 预览。

完整检查会安装到独立的临时包目录，通过 `typst init` 生成论文，再在论文自己的根目录检查指定旧版本卸载、完整示例、各页面编译开关、省略可选部分、用户 Logo / CSL / 文献资源、双面分页、连续页码、章节与附录编号、调整后置部分顺序，以及未知字段、空题目、页面专用参数、错误路径、英文摘要信息、关键词和未知字体组的错误提示：

```powershell
./scripts/check.ps1
# 如运行环境使用了不同的第三方包缓存目录：
./scripts/check.ps1 -PackageCachePath C:/path/to/typst/packages
```

检查始终使用隔离目录，不安装到系统包目录。无论成功或失败，都会主动卸载临时包并删除本次 `.build/check-*/`；`.build/` 为空时也会删除。需要排查问题时可使用 `-KeepBuild` 保留本次文件，临时包仍会卸载。

`.build/` 是可删除的构建目录；删除后，使用开发包目录编译前需重新安装。`output/pdf/thesis.pdf` 是保留的最新预览，不会被检查脚本清除。
