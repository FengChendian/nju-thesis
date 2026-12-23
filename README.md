# 南京大学博士学位论文 Typst 模板

需要 **Typst 0.15.0 或更新版本**。`thesis` 只接收跨页面共享的论文信息和全局编译选项。封面、答辩页、题名页、声明、摘要、目录、正文和后置部分在主文件中按阅读顺序独立配置、调用。当前支持博士论文；不提供尚未实现的 `degree` 切换。

## 安装与使用

在本仓库根目录运行 PowerShell：

```powershell
./scripts/install-local.ps1
typst init @local/nju-thesis:0.3.2 ../my-thesis
Set-Location ../my-thesis
typst compile main.typ
```

默认安装位置为 `%APPDATA%/typst/packages/local/nju-thesis/0.3.2/`。`typst info` 可查看本机实际包路径。安装脚本按 `typst.toml` 中的名称和版本复制包文件；同版本重新安装会覆盖同名文件，不删除目标目录中的其他文件。

在生成的项目中：

- `main.typ`：直接填写论文信息和排版选项，按阅读顺序插入各部分内容。
- `abstracts/`、`chapters/`、`acknowledgements.typ`：撰写论文。
- `references.bib`：维护参考文献。
- `figures/`：放置自己的插图。

生成的论文不依赖模板仓库，也不需要 `--root` 指向仓库。首次使用第三方依赖 `@preview/cuti:0.4.0` 时，Typst 需要下载该包；此依赖用于中文伪粗体。字体需在系统中安装。

也可手动将 `typst.toml`、`lib.typ`、`src/`、`assets/`、`template/`、`README.md` 放入上述版本目录，再进行包导入。

### 卸载

```powershell
./scripts/uninstall-local.ps1
# 升级后指定卸载旧版本：
./scripts/uninstall-local.ps1 -Version 0.3.1
# 自定义包目录需与安装时一致：
./scripts/uninstall-local.ps1 -PackagePath .build/packages
# 只预览将删除的版本：
./scripts/uninstall-local.ps1 -WhatIf
```

卸载脚本默认删除仓库 `typst.toml` 指定的包版本；用 `-Version` 可指定旧版本。只删除指定版本，不删除其他版本、其他包或个人论文。未安装时可重复执行；目标包清单不匹配或包含目录链接时拒绝删除。

## 最小用法

```typst
#import "@local/nju-thesis:0.3.2": thesis, main-matter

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
| `twoside` | `false` | 为 `true` 时正文和附录起始部分从物理奇数页开始 |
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
#import "@local/nju-thesis:0.3.2": cover, defense, title-page, declaration, front-matter, abstract-zh, abstract-en, contents, list-of-figures, list-of-tables, main-matter, references, appendices, acknowledgements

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

封面至声明不编页码；摘要与目录使用大写罗马数字；正文从 1 开始，参考文献、附录和致谢继续使用阿拉伯页码。每章单独起页；附录的章、图表及公式编号使用 A、A.1 等前缀。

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

也可以使用 `logo: image("figures/my-logo.svg")`。图片宽度默认由封面设为 38.3mm。普通字符串不作为 Logo 或文献源参数接收，防止相对路径被错误解析到包内。`references` 的 `style` 可传内置样式名、CSL 的 `path` 或原始字节；默认使用包内的 `gb-t-7714-2025-numeric.csl`。

### 字体

```typst
fonts: (
  body: ("Times New Roman", "SimSun"),
  kai: ("Times New Roman", "KaiTi"),
),
```

| 字体组 | 默认值 | 用途 |
| --- | --- | --- |
| `latin` | `"Times New Roman"` | 独立英文信息栏 |
| `body` | Times New Roman、SimSun | 正文 |
| `song` | Times New Roman、SimSun | 宋体信息、页眉页脚、目录 |
| `hei` | Times New Roman、SimHei | 标题 |
| `kai` | Times New Roman、KaiTi | 楷体信息栏 |
| `fang` | Times New Roman、FangSong | 图表题 |
| `cover-title` | Times New Roman、STZhongsong | 封面“博士学位论文” |

修改 `latin` 不会自动重写其他字体数组；每个字体组可单独覆盖。

## 图表组件

章节文件有独立的变量作用域，需要用到组件时自行从包导入；主文件的导入不会自动传递给 `include` 的文件。

```typst
#import "@local/nju-thesis:0.3.2": thesis-figure, three-line-table

#thesis-figure(
  image("../figures/nju-logo.jpg", width: 45mm),
  title: [图片标题。],
  content: [补充说明使用常规字重。],
) <fig:example>
```

`thesis-figure(body, title: none, content: none, caption: none, ..args)` 增加标题与补充说明的组合，其余参数转交内置 `figure`。提供 `title` 时优先使用 `title` 与 `content`，否则使用 `caption`。普通图表仍可直接使用 Typst 内置 `figure`。

`three-line-table(columns: auto, header: (), rows: (), align: auto)` 返回三线表内容；配合内置 `figure(..., kind: table)` 生成表题，见附录示例。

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

代码更新完成后按 `agents.md` 递增版本，同步所有版本引用，先运行隔离检查，再卸载旧版本并默认安装新版本。例如本次从 `0.3.1` 更新到 `0.3.2`：

```powershell
./scripts/check.ps1
./scripts/uninstall-local.ps1 -Version 0.3.1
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

## 从旧版本迁移

- `0.3.2` 调整封面长题目的断行方式，优先排满首行，后续各行居中，减少首行两侧留白。

- `0.3.1` 修复封面长题目换行。继续使用 `title` 填写完整题目，封面会自动换行并逐行居中加下划线，“论文题目”与首行对齐。

- `0.3.0` 新增匿名送审开关。已有项目请同步更新主文件和各章的包导入。升级包不会自动替换已有论文中的示例文字和图片，沿用旧版校徽时请用新版同名图片替换。

- `0.2.0` 将封面等页面改为独立调用：在初始化后按顺序添加 `cover(...)`、`defense(...)`、`title-page(...)`、`declaration(...)`。
- 学号、学校代码、分类号、密级、UDC、研究方向和 Logo 移入 `cover(...)`；答辩日期、主席、评阅人移入 `defense(...)`（参数名为 `date`、`chair`、`reviewers`）；学院和实验室移入 `title-page(...)`。
- 中文摘要的年级移到 `abstract-zh(grade: ...)`，英文专业移到 `abstract-en(major: ...)`；固定页面之后、摘要之前添加一次 `#show: front-matter`。

- 删除独立的论文信息构造调用，将信息字段直接写入 `thesis.with(...)`；不再使用 `metadata` 参数和 `thesis-info`。
- 将摘要从初始化参数移到 `#abstract-zh[...]` / `#abstract-en[...]`，关键词放到对应摘要函数中。
- 将目录和图表清单改为 `#contents(...)`、`#list-of-figures()`、`#list-of-tables()`；不需要的部分省略调用。
- 在目录 / 清单之后、第一章之前添加一次 `#show: main-matter`。
- 删除 `bibliography-file`、`bibliography-style`、`appendices` 和 `acknowledgements` 初始化参数，在结论之后按所需顺序调用 `references(...)`、`appendices[...]` 和 `acknowledgements[...]`。
- `doc/example/thesis.typ` 迁至 `template/main.typ`，规范文件迁至 `docs/references/`。
- 自定义 `figure` 改为 `thesis-figure`；内置 `figure` 不受影响。章节通过 `@local/nju-thesis:0.3.2` 导入公开组件。
