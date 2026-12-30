#import "numbering.typ": algorithms, chapter-item-number
#import "theme.typ": caption-gap, caption-separator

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
    if prev != none and prev.func() == math.equation and prev.at("block", default: false) {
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

#let outer-rule = 1.5pt
#let inner-rule = 1pt
// Word 的表格横线占据自身高度，不从表题和正文的留白中扣除半个线宽。
#let table-rule(span, height) = table.cell(colspan: span, inset: 0pt, fill: black, block(height: height)[])
// Word 重复表头时，栏目线画在续页首行的上边缘，不再单独占高。
#let table-divider(span) = table.cell(colspan: span, inset: 0pt, fill: black, context {
  let owner = query(selector(table).before(here())).last(default: none)
  let repeat = owner != none and here().page() > owner.location().page()
  if repeat {
    place(top + left, block(width: 100%, height: inner-rule, fill: black)[])
  } else {
    block(height: inner-rule)[]
  }
})

// 保留原生 figure 的表号、引用和附表清单。跨页时由表头补排续题。
#let three-line-table(columns: auto, header: (), rows: (), align: auto, source: none) = {
  let span = if type(columns) == array { columns.len() } else if type(columns) == int { columns } else { 1 }
  let continued = context {
    let item = query(figure.where(kind: table).before(here())).last(default: none)
    // 独立排印的三线表不能沿用前一张表的续题。
    if (item != none and here().page() > item.location().page() and item.caption != none
      and item.numbering != none and query(selector(table).after(item.location()).before(here())).len() == 1) {
      let n = counter(figure.where(kind: table)).at(item.location()).first()
      // 续页从版心顶部开始，续题与顶线之间的距离同首题。
      block(inset: (bottom: caption-gap))[
        #set text(weight: "bold")
        #text(cjk-latin-spacing: none)[续#item.supplement#numbering(item.numbering, n)]#caption-separator#item.caption.body
      ]
    }
  }
  // 各页预留同样的来源高度，防止末行和来源分到两页。
  let note = if source != none { context {
    let owner = query(selector(table).before(here())).last(default: none)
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
      table-rule(span, outer-rule),
      ..header,
      ..if header.len() > 0 { (table-divider(span),) } else { () },
    ),
    ..rows,
    table.footer(
      table-rule(span, outer-rule),
      table.cell(colspan: span, inset: 0pt, align: left)[#note],
    ),
  )
}

// 算法的标题在三线表内，续页重复标题，不查询普通表格的续表题。
#let algorithm(title, body, number: auto) = {
  assert(type(body) == array and body.len() > 0, message: "算法至少需要一行伪代码。")
  let depth = 0
  for row in body {
    assert(type(row) == array and row.len() == 2, message: "算法每行应为 (层级, 语句)。")
    let level = row.first()
    assert(type(level) == int and level >= 0, message: "算法层级必须是非负整数。")
    depth = calc.max(depth, level)
  }
  let fmt = if number == auto { chapter-item-number } else { _ => number }
  let gutter = calc.max(2em, (0.6 + 0.4 * str(body.len()).len()) * 1em)
  let columns = (gutter,) + (1.5em,) * depth + (1fr,)
  let span = columns.len()
  let rows = body.enumerate().map(((i, row)) => {
    let (level, statement) = row
    let num = table.cell(align: right + horizon, inset: (right: 0.6em, y: 2pt),
      text(size: 0.8em, weight: "bold", str(i + 1)))
    let guides = range(level).map(_ => table.cell(stroke: (left: 0.5pt), inset: 0pt)[])
    let code = table.cell(colspan: span - 1 - level, inset: (x: 0pt, y: 2pt), statement)
    (num, ..guides, code)
  }).flatten()
  figure(
    kind: "algorithm", supplement: [算法], numbering: fmt,
    table(
      columns: columns, align: left + horizon, stroke: none,
      table.header(
        table-rule(span, outer-rule),
        table.cell(colspan: span, inset: (x: 6pt, y: 3pt))[
          #set text(weight: "bold")
          算法 #context counter(algorithms).display(fmt)#caption-separator#title
        ],
        table-divider(span),
      ),
      ..rows,
      table.footer(table-rule(span, outer-rule)),
    ),
  )
}

#let thesis-figure(body, title: none, content: none, ..args) = {
  assert("caption" not in args.named(), message: "thesis-figure 已移除 caption，请改用 title。")
  let caption-body = if title != none {
    [#title#if content != none { text(weight: "regular")[#content] }]
  }
  std.figure(body, caption: caption-body, ..args)
}
