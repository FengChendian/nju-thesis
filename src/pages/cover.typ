#import "../context.typ": get-config

#import "../utils.typ": bold-text, distribute-text, field-line, format-date, spaced-text

// 9pt 填写栏仅保留少量下部留白，使下划线刚好避开文字。
#let code-value(value) = {
  box(
    width: 100%,
    inset: (x: 1mm, bottom: 0.4mm),
    stroke: (bottom: 0.5pt),
  )[#align(center)[#value]]
}

// 国家图书馆版博士论文封面。
#let cover(
  student-id: none,
  school-code: "10284",
  classification: "",
  security: "公开",
  udc: "",
  research: "",
  logo: auto,
) = context {
  let config = get-config()
  if config.include-cover {
    for (key, value) in (student-id: student-id, school-code: school-code, classification: classification, security: security, udc: udc, research: research) {
      assert(type(value) == str, message: "封面 " + key + " 必须是字符串。")
    }
    assert(student-id.trim() != "", message: "封面 student-id 不能为空。")
    assert(logo in (auto, none) or type(logo) in (path, content), message: "logo 应为 auto、none、path(...) 或 image(...)。")
    set par(first-line-indent: 0pt)
    v(-6.5mm)

    move(dx: -0.5mm, align(left)[
      #set text(font: config.fonts.song, size: 9pt)
      #grid(
        columns: (20mm, 26mm),
        row-gutter: 5.6mm,
        align: (right, center),
        distribute-text("学校代码：", 5em), code-value(school-code),
        distribute-text("分类号：", 5em), code-value(classification),
        distribute-text("密级：", 5em), code-value(security),
        distribute-text("UDC：", 5em), code-value(udc),
        distribute-text("学号：", 5em), code-value(student-id),
      )
    ])
    v(3mm)
    {
      set image(width: 38.3mm)
      align(center, if logo == auto {
        image("../../assets/nju_name_logo.jpg")
      } else if type(logo) == path {
        image(logo)
      } else if logo != none {
        logo
      })
    }
    v(23mm)

    align(center)[
      #set text(font: config.fonts.cover-title, size: 28pt)
      #bold-text[博#h(0.5em)士#h(0.5em)学#h(0.5em)位#h(0.5em)论#h(0.5em)文]
    ]
    v(19.5mm)

    align(center)[
      #set text(font: config.fonts.kai, size: 16pt)
      #set par(leading: 0.8em)
      #grid(
        columns: 1fr,
        row-gutter: 5mm,
        field-line(config.fonts.kai, "论文题目", config.info.title, value-width: 88mm, rule-width: 80mm),
        field-line(config.fonts.kai, "作者姓名", config.info.author, value-width: 88mm, rule-width: 80mm),
        field-line(config.fonts.kai, "专业名称", config.info.major, value-width: 88mm, rule-width: 80mm),
        field-line(config.fonts.kai, "研究方向", research, value-width: 88mm, rule-width: 80mm),
        field-line(config.fonts.kai, "导师姓名", config.info.supervisor, value-width: 88mm, rule-width: 80mm),
      )
    ]

    v(1fr)
    align(center)[
      #set text(font: config.fonts.song, size: 14pt, weight: "bold")
      #format-date(config.info.date)
    ]
    pagebreak()
  }
}
