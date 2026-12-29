#import "../numbering.typ": thesis-part, appendix-numbering, chapter-item-number, chapter-numbering, equation-number, algorithms
#import "../utils.typ": render-heading
#import "../components.typ": join-continuations, multiline-equation
#import "../theme.typ": body-leading, figure-spacing, caption-gap, caption-separator, page-margin, header-edge, footer-edge, fixed-line, single-line

// 以物理页判断左右，避免罗马页码与正文页码重置影响奇偶性。
#let page-header(config, part) = context {
  let physical = here().page()
  let title = [南京大学博士学位论文]
  if part != "front" and (part != "main" or calc.odd(physical)) {
    let titles = query(<nju-running-title>).filter(it => it.location().page() <= physical)
    if titles.len() > 0 and thesis-part.at(titles.last().location()) == part {
      title = titles.last().value
    }
  }
  set text(font: config.fonts.song, size: 10.5pt, top-edge: 0.85em, bottom-edge: -0.15em)
  set par(first-line-indent: 0pt, justify: false, leading: 0pt, spacing: 0pt)
  set align(center)
  // 标题中的手工折行只用于正文。页眉按版心重新换行，横线跟随排好的文字。
  show linebreak: it => h(0pt)
  let band = page-margin.top - header-edge
  layout(area => {
    let gap = 0.25em.to-absolute()
    let stroke = 0.75pt
    let limit = band - gap - stroke
    let width = area.width
    let lines = block(width: width, title)
    // 超出页眉高度时先放宽排版宽度，再等高收窄到版心，保留完整章名。
    if measure(lines).height > limit {
      let wide = calc.max(width, measure(title).width)
      let narrow = width
      for _ in range(10) {
        let mid = (narrow + wide) / 2
        if measure(block(width: mid, title)).height <= limit { wide = mid } else { narrow = mid }
      }
      lines = scale(x: width / wide * 100%, y: 100%, reflow: true, block(width: wide, title))
    }
    block(width: 100%, height: band, align(top + center, {
      lines
      v(gap)
      line(length: 100%, stroke: stroke)
    }))
  })
}

#let page-footer(config, number-format) = {
  block(width: 100%, height: page-margin.bottom - footer-edge, align(bottom + center)[
    #set text(font: config.fonts.song, size: 9pt, top-edge: "cap-height", bottom-edge: "baseline")
    #context counter(page).display(number-format)
  ])
}

// 保留原生脚注的链接和页底排版。按注号对应的正文位置取页，回引也沿用原号。
#let page-note-number(n) = context {
  let notes = query(footnote).filter(it => type(it.body) != label)
  let page = notes.at(n - 1).location().page()
  let first = notes.position(it => it.location().page() == page)
  numbering("①", n - first)
}

// 摘要、正文和后置部分共用同一组脚注规则。
#let note-style(config, body) = {
  set footnote(numbering: page-note-number)
  // 分隔线下单独留白，连续两条注释间不加段距。
  set footnote.entry(gap: 0pt, separator: block(inset: (bottom: 5pt), line(length: 30%, stroke: 0.05em)))
  show footnote.entry: set text(font: config.fonts.body, size: 9pt, ..single-line())
  show footnote.entry: set par(first-line-indent: 0pt, justify: true, leading: 0pt, spacing: 0pt)
  // 仅重排页底条目。圈号占一字，栏距半字，续行与注释首字对齐。
  show footnote.entry: it => context {
    let loc = it.note.location()
    let n = counter(footnote).at(loc).first()
    grid(
      columns: (1em, 1fr), column-gutter: 0.5em,
      link(loc, numbering(it.note.numbering, n)),
      it.note.body,
    )
  }
  body
}

// 正文与附录共享图表、公式及标题样式。
#let numbered-style(config, body, heading-style: (:)) = {
  set text(..fixed-line(20pt))
  set par(leading: 0pt, spacing: 0pt)
  // 非段落内容保留原有字体边界和行距。
  let standalone = selector(figure).or(raw.where(block: true))
  show standalone: set text(top-edge: "cap-height", bottom-edge: "baseline")
  show standalone: set par(leading: body-leading, spacing: body-leading)
  // 图、表和算法的外距参与相邻段距合并。表题与资料来源都计入表格整体。
  set figure(numbering: chapter-item-number, gap: caption-gap)
  show figure: set block(spacing: figure-spacing)
  show table: set block(spacing: figure-spacing)
  show algorithms: set block(breakable: true)
  set figure.caption(separator: caption-separator)
  show figure.caption: set text(font: config.fonts.fang, size: 12pt, weight: "bold")
  show figure.where(kind: image): set figure(supplement: [图])
  // 图序、标题和说明共用单倍行框，图片与行框之间的间距由 figure.gap 控制。
  let image-caption = figure.caption.where(kind: image)
  show image-caption: set text(..single-line())
  show image-caption: set par(first-line-indent: 0pt, leading: 0pt, spacing: 0pt, justify: false)
  let tables = figure.where(kind: table)
  show tables: set figure(supplement: [表])
  show tables: set block(breakable: true)
  show tables: set figure.caption(position: top)
  let table-content = selector(table).or(tables)
  show table-content: set text(font: config.fonts.song, size: 12pt, ..single-line())
  show table-content: set par(first-line-indent: 0pt, leading: 0pt, spacing: 0pt, justify: false)
  show figure.caption.where(kind: table): set text(font: config.fonts.song, size: 12pt, weight: "bold")
  // 页底放不下表头时，首题也应随表头移到下一页。
  show figure.caption.where(kind: table): it => block(sticky: true, breakable: false, spacing: 0pt, {
    if it.numbering != none {
      set text(cjk-latin-spacing: none)
      it.supplement
      it.counter.display(it.numbering)
      it.separator
    }
    it.body
  })
  set table(align: center + horizon, inset: (x: 6pt, y: 3pt))
  show table.cell: set par(spacing: 3pt)
  set math.equation(numbering: equation-number)
  // Word 16 中 12pt 普通表达式单倍行高 14.04pt。多行公式按字形高度加行间留白。
  let equation-gap = 6pt
  show math.equation.where(block: true): set par(first-line-indent: 0pt, leading: 0.5em, spacing: equation-gap)
  show math.equation.where(block: true): set text(top-edge: 0.8em, bottom-edge: -0.22em)
  show math.equation.where(block: true): it => {
    // 多行表达式保留原生分页，段距只由外层块参与合并。
    if multiline-equation(it) {
      return block(
        width: 100%, breakable: true, spacing: equation-gap,
        inset: (top: 0.27em, bottom: 0.22em),
        it,
      )
    }
    let strut = box(width: 0pt, height: 1.17em, baseline: 0.22em)[]
    par(strut + box(width: 100%, inset: (top: 0.15em), it))
  }
  show heading: it => render-heading(config, it, ..heading-style)
  join-continuations(body)
}

#let front-layout(config, body) = {
  pagebreak(weak: true)
  counter(page).update(1)
  thesis-part.update("front")
  // 摘要及目录用罗马页码。
  set page(
    binding: left,
    margin: page-margin,
    header-ascent: 0mm,
    footer-descent: 0mm,
    header: page-header(config, "front"),
    footer: page-footer(config, "I"),
  )
  show heading: it => render-heading(config, it)
  body
}

#let main-layout(config, body) = {
  pagebreak(weak: true, to: if config.twoside { "odd" } else { none })
  counter(page).update(1)
  counter(heading).update(0)
  thesis-part.update("main")
  // 正文奇数页显示章名，页脚改用阿拉伯数字。
  set page(
    binding: left,
    margin: page-margin,
    header-ascent: 0mm,
    footer-descent: 0mm,
    header: page-header(config, "main"),
    footer: page-footer(config, "1"),
  )
  set heading(numbering: chapter-numbering)
  // 章号已含“章”字，引用时省去默认的“小节”前缀。
  show heading.where(level: 1, numbering: chapter-numbering): set heading(supplement: none)
  show: numbered-style.with(config, heading-style: (font: config.fonts.body, weight: "bold"))
  body
}

#let appendix-layout(config, body) = {
  set page(header: page-header(config, "appendix"))
  pagebreak(weak: true, to: if config.twoside { "odd" } else { none })
  counter(heading).update(0)
  thesis-part.update("appendix")
  set heading(numbering: appendix-numbering)
  show: numbered-style.with(config)
  body
}

// 致谢、参考文献等与正文连续使用阿拉伯页码，但一级标题不编号。
#let back-layout(config, body) = {
  set page(header: page-header(config, "back"))
  pagebreak(weak: true)
  thesis-part.update("back")
  set heading(numbering: none)
  show: numbered-style.with(config)
  body
}
