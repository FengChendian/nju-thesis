// 正文组段前识别这个标记。标题后等没有上文可接的位置才需要抵消首行缩进。
// 单独的 context 元素在内容比较时无法区分，加上专用标记以免匹配其他命令。
#let noindent = [#metadata("nju-thesis.noindent")#context {
  let indent = par.first-line-indent
  if indent.all { h(-indent.amount) }
}]

// Typst 的 set/show 会把后续内容包在 styled 元素中。
#let styled = [#set text(size: 12pt);x].func()

#let multiline-equation(eq) = {
  eq.body.func() == [].func() and eq.body.children.any(c => c.func() == linebreak)
}

// 保留局部 set/show 的作用域，只改写同一作用域中紧邻续写标记的分隔符。
#let join-continuations(body) = {
  if body.func() == styled {
    let child = join-continuations(body.child)
    return if child == body.child { body } else { styled(child, body.styles) }
  }
  if body.func() != [].func() { return body }

  let parts = ()
  let changed = false
  for item in body.children {
    if item != noindent {
      let part = join-continuations(item)
      if part != item { changed = true }
      parts.push(part)
      continue
    }

    changed = true
    while parts.last(default: none) in ([ ], parbreak()) { let _ = parts.pop() }
    let prev = parts.last(default: none)
    // 复用已有的强制换行，包括公式标签之后的换行。
    let br = linebreak()
    if prev != none and prev.func() == linebreak {
      br = parts.pop()
      while parts.last(default: none) == [ ] { let _ = parts.pop() }
      prev = parts.last(default: none)
    }
    // 单行公式使用 par，后续说明段总有缩进。可分页的多行公式使用 block。
    if prev != none and prev.func() == math.equation and prev.block {
      parts.push(if multiline-equation(prev) { noindent } else { context h(-par.first-line-indent.amount) })
    } else if (prev == none or prev.func() in (heading, figure, block, pagebreak, table, par)
      or (prev.func() == raw and prev.block)) {
      parts.push(noindent)
    } else if prev.func() != linebreak {
      parts.push(br)
    }
  }
  if changed { parts.join() } else { body }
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
