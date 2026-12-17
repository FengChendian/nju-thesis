#import "../numbering.typ": thesis-part, appendix-numbering, chapter-item-number, chapter-numbering, equation-number
#import "../utils.typ": render-heading

#let page-header(config) = {
  set text(font: config.fonts.song, size: 9pt)
  align(center)[南京大学博士学位论文]
  // v(1mm)
  line(length: 100%, stroke: 0.6pt)
}

#let page-footer(config, number-format) = {
  align(center)[
    #set text(font: config.fonts.song, size: 9pt)
    #context counter(page).display(number-format)
  ]
}

// 正文与附录共享图表、公式及标题样式。
#let numbered-style(config, body) = {
  set figure(numbering: chapter-item-number, gap: 12pt)
  show figure: set block(above: 1.95em, below: 1.95em)
  set figure.caption(separator: [  ])
  show figure.caption: set text(font: config.fonts.fang, size: 12pt, weight: "bold")
  show figure.where(kind: image): set figure(supplement: [图])
  show figure.where(kind: table): set figure(supplement: [表])
  show figure.where(kind: table): set figure.caption(position: top)
  set math.equation(numbering: equation-number)
  show heading: it => render-heading(config, it)
  body
}

#let front-layout(config, body) = {
  pagebreak(weak: true)
  counter(page).update(1)
  thesis-part.update("front")
  // 只启用前置部分的页眉和罗马数字页脚，其余页面参数继承 base-layout。
  set page(
    header: page-header(config),
    footer: page-footer(config, "I"),
  )
  body
}

#let main-layout(config, body) = {
  pagebreak(weak: true, to: if config.twoside { "odd" } else { none })
  counter(page).update(1)
  counter(heading).update(0)
  thesis-part.update("main")
  // 正文改用阿拉伯数字页脚，纸张、页边距和页眉页脚位置不变。
  set page(
    header: page-header(config),
    footer: page-footer(config, "1"),
  )
  set heading(numbering: chapter-numbering)
  show: numbered-style.with(config)
  body
}

#let appendix-layout(config, body) = {
  pagebreak(weak: true, to: if config.twoside { "odd" } else { none })
  counter(heading).update(0)
  thesis-part.update("appendix")
  set heading(numbering: appendix-numbering)
  show: numbered-style.with(config)
  body
}

// 致谢、参考文献等与正文连续使用阿拉伯页码，但一级标题不编号。
#let back-layout(config, body) = {
  pagebreak(weak: true)
  thesis-part.update("back")
  set heading(numbering: none)
  show: numbered-style.with(config)
  body
}
