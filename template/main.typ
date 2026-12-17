// 在安装本地包后直接编译：typst compile main.typ
#import "@local/nju-thesis:0.3.0": thesis, cover, defense, title-page, declaration, front-matter, abstract-zh, abstract-en, contents, list-of-figures, list-of-tables, main-matter, references, appendices, acknowledgements

#show: thesis.with(
  title: "基于××的××研究",
  title-en: "Research on ×× Based on ××",
  author: "某 某",
  author-en: "Candidate Name",
  major: "××学",
  supervisor: "某某 教授",
  supervisor-en: "Prof. Example",
  date: "20XX 年 X 月 X 日",
  // fonts: (kai: ("Times New Roman", "KaiTi")),
  twoside: false,
  anonymous: false, // 匿名送审时设为 true，并自行检查正文和引用等内容。
  include-cover: true,
)

#cover(
  student-id: "DGXXXXXXXX",
  school-code: "10284",
  classification: "",
  security: "公开",
  udc: "",
  research: "××研究方向",
  // logo: path("figures/my-logo.svg"),
)

#defense(
  date: "20XX 年 X 月 X 日",
  chair: "某某 教授",
  reviewers: ("评阅人 1", "评阅人 2", "评阅人 3", "评阅人 4", "评阅人 5"),
)

#title-page(
  school: "南京大学××学院",
  school-en: "School of Example Studies, Nanjing University",
  laboratory: "××实验室",
  laboratory-en: "Example Laboratory",
)

#declaration()

// 摘要与目录从罗马页码 I 开始。
#show: front-matter

#abstract-zh(grade: "20XX", keywords: ("关键词一", "关键词二", "关键词三"))[
  #include "abstracts/chinese.typ"
]

#abstract-en(major: "Example Major", keywords: ("keyword one", "keyword two", "keyword three"))[
  #include "abstracts/english.typ"
]

#contents(depth: 3)
#list-of-figures()
#list-of-tables()

// 正文从此处开始，页码重置为 1。
#show: main-matter

// 此处仅为示例代码块设置样式，不属于模板的固定排版规则。
#show raw.where(block: true): it => block(
  width: 100%, fill: luma(245), inset: 8pt, radius: 2pt, it,
)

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
