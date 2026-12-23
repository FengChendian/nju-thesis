#import "../numbering.typ": thesis-part
#import "../utils.typ": running-title, section-title, spaced-text

#let contents-number-width = 15mm
#let contents-number-gap = 6pt

#let distribute-prefix(prefix) = {
  let value = prefix.children.map(child => if child.has("text") { child.text } else { "" }).join()
  // “第十一章”等较长章号需要超过默认的三字宽度。
  let width = calc.max(contents-number-width, measure(prefix).width)
  box(width: width)[#value.clusters().join(h(1fr))]
}

// 一级编号分散对齐，二级编号右端对齐；三级编号从二级标题文字的起点开始左对齐。
// 无编号一级标题顶格，与分散对齐后的“第”字对齐。
#let contents-entry(it) = context {
  let prefix = it.prefix()
  let entry = if it.level == 1 and prefix == none {
    it.indented(none, it.inner(), gap: contents-number-gap)
  } else {
    it.indented(
      if it.level == 1 {
        distribute-prefix(prefix)
      } else if it.level == 2 {
        box(width: contents-number-width, align(right, prefix))
      } else if prefix == none {
        none
      } else {
        box(prefix)
      },
      it.inner(),
      gap: contents-number-gap,
    )
  }
  link(it.element.location(), entry)
}

// 目录标题不进入目录本身，章标题 14pt，其余级别 12pt。
#let contents-page(config, depth: 3) = {
  running-title[目录]
  section-title(config, spaced-text("目录", gap: 1em))
  set par(first-line-indent: 0pt, leading: 1.26em)
  show outline.entry: it => {
    set text(
      font: config.fonts.song,
      size: if it.level == 1 { 14pt } else { 12pt },
      weight: if it.level == 1 { "bold" } else { "regular" },
    )
    contents-entry(it)
  }
  outline(
    title: none,
    depth: depth,
    indent: n => if n < 2 {
      0pt
    } else {
      contents-number-width + contents-number-gap + (n - 2) * 2em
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
