// 正文每段都缩进时，在段首抵消当前缩进量，保留后续段落的设置。
#let noindent = context {
  let indent = par.first-line-indent
  if indent.all { h(-indent.amount) }
}

// 保留原生 figure 的表号、引用和附表清单。跨页时由表头补排续题。
#let three-line-table(columns: auto, header: (), rows: (), align: auto, source: none) = {
  let span = if type(columns) == array { columns.len() } else if type(columns) == int { columns } else { 1 }
  let continued = context {
    let item = query(figure.where(kind: table).before(here())).last(default: none)
    if item != none and here().page() > item.location().page() and item.caption != none and item.numbering != none {
      let n = counter(figure.where(kind: table)).at(item.location()).first()
      block(inset: (top: 12pt, bottom: 6pt))[
        #set text(weight: "bold")
        #text(cjk-latin-spacing: none)[续#item.supplement#numbering(item.numbering, n)]#h(1em)#item.caption.body
      ]
    }
  }
  // 各页预留同样的来源高度，防止末行和来源分到两页。
  let note = if source != none { context {
    let owner = query(figure.where(kind: table).before(here())).last(default: none)
    let key = ("nju-table-source", if owner != none { owner.location() })
    metadata(key)
    let last = query(metadata.where(value: key)).last(default: none)
    // 表尾只负责与表底线之间的留白。来源段后距归外层表格，与下一段合并。
    let content = block(inset: (top: 6pt))[
      #set text(size: 10.5pt)
      #set par(spacing: 12pt)
      资料来源：#source
    ]
    if last == none or here().page() == last.location().page() { content } else { hide(content) }
  } }
  table(
    columns: columns,
    align: if align == auto { center + horizon } else { align },
    stroke: none,
    inset: (x: 6pt, y: 3pt),
    table.header(
      table.cell(colspan: span, inset: 0pt, align: center, continued),
      table.hline(stroke: 1.5pt),
      ..header,
      ..if header.len() > 0 { (table.hline(stroke: 1pt),) } else { () },
    ),
    ..rows,
    table.footer(table.cell(colspan: span, inset: 0pt, align: left, stroke: (top: 1.5pt))[#note]),
  )
}

#let thesis-figure(body, title: none, content: none, ..args) = {
  assert("caption" not in args.named(), message: "thesis-figure 已移除 caption，请改用 title。")
  let caption-body = if title != none {
    [#title#if content != none { text(weight: "regular")[#content] }]
  }
  std.figure(body, caption: caption-body, ..args)
}
