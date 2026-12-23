#import "../utils.typ": bold-text, running-title, section-title, spaced-text

// 用单元格底边框代替文字下划线，底部留白可容纳 g、y、p 等下行字母。
#let ruled-cell(font, body) = {
  box(
    width: 100%,
    inset: (x: 1mm, bottom: 1.2mm),
    stroke: (bottom: 0.5pt),
  )[#align(center)[#text(font: font)[#body]]]
}

// 标签与填写框使用相同下部留白，确保两者基线一致。
#let form-label(font, body) = {
  box(inset: (bottom: 1.2mm))[#text(font: font)[#body]]
}

#let abstract-form-title(config, language) = {
  let title = if language == "zh" {
    [南京大学研究生毕业论文中文摘要首页用纸]
  } else {
    [南京大学研究生毕业论文英文摘要首页用纸]
  }
  align(center)[
    #set text(font: config.fonts.kai, size: 18pt, top-edge: 0.85em)
    // 对齐样本的字形上沿（距纸顶约 30.36 mm），保持下方信息栏原位。
    #move(dy: 0.75pt)[
      #underline(offset: 5.5pt, stroke: 0.5pt)[
        #underline(offset: 3pt, stroke: 0.5pt)[#bold-text[#title]]
      ]
    ]
  ]
}

#let chinese-abstract-page(config, keywords, body, grade: "") = {
  running-title[摘要]
  abstract-form-title(config, "zh")
  v(-0.5mm)
  set text(font: config.fonts.kai, size: 14pt)
  // 信息栏按 1.2 倍行距设置，并补偿字体自身行高。
  set par(first-line-indent: 0pt, leading: 0.48em)

  grid(
    columns: (auto, 1fr),
    align: bottom,
    form-label(config.fonts.kai)[毕业论文题目：],
    ruled-cell(config.fonts.kai, config.info.title),
  )
  v(0.5mm)

  if not config.anonymous {
    grid(
      columns: (28mm, auto, 18mm, auto, 1fr),
      column-gutter: 1mm,
      align: bottom,
      ruled-cell(config.fonts.kai, config.info.major), form-label(config.fonts.kai)[专业],
      ruled-cell(config.fonts.kai, grade), form-label(config.fonts.kai)[级博士生姓名：],
      ruled-cell(config.fonts.kai, config.info.author),
    )
    v(0.5mm)

    grid(
      columns: (auto, 1fr),
      align: bottom,
      form-label(config.fonts.kai)[指导教师（姓名、职称）：],
      ruled-cell(config.fonts.kai, config.info.supervisor),
    )
  }

  section-title(config, spaced-text("摘要", gap: 1em))
  set text(font: config.fonts.song, size: 12pt)
  set par(justify: true, leading: 1.26em, first-line-indent: (amount: 2em, all: true))
  body

  v(1em)
  par(first-line-indent: 0pt)[
    #text(weight: "bold")[关键词：]
    #keywords.join("；")
  ]
  pagebreak()
}

#let english-abstract-page(config, keywords, body, major: "") = {
  running-title[Abstract]
  abstract-form-title(config, "en")
  v(-1.5mm)
  set text(font: config.fonts.latin, size: 14pt)
  set par(first-line-indent: 0pt, leading: 0.48em)

  grid(
    columns: (auto, 1fr),
    column-gutter: 0.3em,
    align: bottom,
    form-label(config.fonts.latin)[THESIS:],
    ruled-cell(config.fonts.latin, config.info.title-en),
  )
  v(0mm)

  if not config.anonymous {
    grid(
      columns: (auto, 1fr),
      column-gutter: 0.3em,
      align: bottom,
      form-label(config.fonts.latin)[SPECIALIZATION:],
      ruled-cell(config.fonts.latin, major),
    )
    v(6.2mm)

    grid(
      columns: (auto, 1fr),
      column-gutter: 0.3em,
      align: bottom,
      form-label(config.fonts.latin)[POSTGRADUATE:],
      ruled-cell(config.fonts.latin, config.info.author-en),
    )
    v(6.2mm)

    grid(
      columns: (auto, 1fr),
      column-gutter: 0.3em,
      align: bottom,
      form-label(config.fonts.latin)[MENTOR:],
      ruled-cell(config.fonts.latin, config.info.supervisor-en),
    )
  }
  section-title(config, latin: true)[Abstract]
  set text(font: config.fonts.latin, size: 12pt)
  set par(justify: true, leading: 1.26em, first-line-indent: (amount: 2em, all: true))
  body

  v(1em)
  par(first-line-indent: 0pt)[
    #text(weight: "bold")[KEY WORDS: ]
    #keywords.join("; ")
  ]
  pagebreak()
}
