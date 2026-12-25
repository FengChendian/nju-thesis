#import "../numbering.typ": thesis-part, chapter-numbering, appendix-numbering
#import "../utils.typ": running-title, section-title

#let contents-size = 12pt
#let min-number-width = 3 * contents-size
#let contents-number-gap = 6pt

// 附录保留原有的分散对齐。
#let appendix-prefix(prefix) = {
  let value = prefix.children.map(child => if child.has("text") { child.text } else { "" }).join()
  let width = calc.max(min-number-width, measure(prefix).width)
  box(width: width)[#value.clusters().join(h(1fr))]
}

// 章号保持自然字距，章号与节号右端对齐，三级编号从二级标题文字的起点开始。
#let contents-entry(it, number-width) = context {
  let prefix = it.prefix()
  let label = if it.level == 2 {
    box(width: number-width, align(right, prefix))
  } else if prefix == none {
    none
  } else if it.level == 1 {
    let body = if it.element.numbering == appendix-numbering { appendix-prefix(prefix) } else { prefix }
    box(width: number-width, align(right, body))
  } else {
    box(prefix)
  }
  let entry = it.indented(label, it.inner(), gap: contents-number-gap)
  link(it.element.location(), entry)
}

// “目录”标题不进入目录本身，各级条目同字号，一级条目加粗。
#let contents-page(config, depth: 3) = {
  running-title[目录]
  section-title(config)[目录]
  set par(first-line-indent: 0pt, leading: 1.26em)
  set text(font: config.fonts.song, size: contents-size)
  // “第十一章”等长章号需要更宽的编号栏，各级条目共用同一栏宽。
  let chapters = query(heading.where(level: 1, outlined: true, numbering: chapter-numbering))
  let number-width = chapters.fold(min-number-width, (width, chapter) => {
    let n = counter(heading).at(chapter.location()).first()
    calc.max(width, measure(text(weight: "bold", chapter-numbering(n))).width)
  })
  show outline.entry: it => {
    set text(weight: if it.level == 1 { "bold" } else { "regular" })
    contents-entry(it, number-width)
  }
  outline(
    title: none,
    depth: depth,
    indent: n => if n < 2 {
      0pt
    } else {
      number-width + contents-number-gap + (n - 2) * 2em
    },
  )
  pagebreak()
}

// 内置图表目录会在清单页重算编号，这里回到元素原位置读取计数器。
#let figure-outline-entry(it) = context {
  let item = it.element
  let location = item.location()
  let chapters = counter(heading).at(location)
  let chapter = if chapters.len() == 0 { 1 } else { chapters.first() }
  let prefix = if thesis-part.at(location) == "appendix" {
    numbering("A", chapter)
  } else {
    str(chapter)
  }
  let number = counter(figure.where(kind: item.kind)).at(location).first()
  let supplement = if item.kind == image { [图] } else { [表] }
  block(width: 100%, above: 0.5em, below: 0.5em)[
    #link(location)[#supplement #prefix.#number #h(0.5em) #item.caption.body]
    #box(width: 1fr, it.fill)
    #numbering("1", counter(page).at(location).first())
  ]
}

#let figures-page(config) = {
  running-title[插图清单]
  section-title(config)[插图清单]
  set par(first-line-indent: 0pt, leading: 0.8em)
  set text(font: config.fonts.song, size: 12pt)
  show outline.entry: it => figure-outline-entry(it)
  outline(title: none, target: figure.where(kind: image))
  pagebreak()
}

#let tables-page(config) = {
  running-title[附表清单]
  section-title(config)[附表清单]
  set par(first-line-indent: 0pt, leading: 0.8em)
  set text(font: config.fonts.song, size: 12pt)
  show outline.entry: it => figure-outline-entry(it)
  outline(title: none, target: figure.where(kind: table))
  pagebreak()
}
