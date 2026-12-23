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

// 题目按实际栏宽换行，标签对齐首行，每行各画一条等宽底线。
#let title-field(title, row-gap) = context {
  let width = 80mm
  let available = width - 2mm
  let inset-bottom = 1.2mm
  let leading = row-gap + inset-bottom
  set par(justify: false, leading: leading)
  // 短题目沿用封面的疏排字距，长题目按正常字距排版。
  let spaced = spaced-text(title)
  let body = if measure(spaced).width <= available { spaced } else { text(title) }
  let title-box(w) = box(width: w, inset: (bottom: inset-bottom), body)
  let value = title-box(available)
  // 末行过短时尝试均分两行，保留 Typst 对标点和英文单词的断行规则。
  let natural = measure(body).width
  if available < natural and natural < 1.5 * available {
    let balanced = title-box(natural / 2 + 0.5em)
    if measure(balanced).height <= measure(value).height {
      value = balanced
    }
  }
  let pitch = measure([国]).height + leading
  let rows = calc.round((measure(value).height + row-gap) / pitch)
  grid(
    columns: (32mm, 88mm),
    column-gutter: 2mm,
    align: (right + top, center + top),
    pad(top: inset-bottom / 2, bold-text(spaced-text("论文题目"))),
    block(width: width, {
      for i in range(int(rows)) {
        place(bottom + center, dy: -i * pitch, line(length: width, stroke: 0.6pt))
      }
      value
    }),
  )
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
      #let row-gap = 5mm
      #grid(
        columns: 1fr,
        row-gutter: row-gap,
        title-field(config.info.title, row-gap),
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
