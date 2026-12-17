// 三线表是基础库提供的轻量辅助函数，不引入第三方包。
#let three-line-table(columns: auto, header: (), rows: (), align: auto) = {
  table(
    columns: columns,
    align: align,
    stroke: none,
    inset: (x: 6pt, y: 5pt),
    table.hline(stroke: 1pt),
    ..header,
    table.hline(stroke: 0.6pt),
    ..rows,
    table.hline(stroke: 1pt),
  )
}

#let thesis-figure(body, title: none, content: none, caption: none, ..args) = {
  let caption-body = if title != none {
    [#title#if content != none { text(weight: "regular")[#content] }]
  } else {
    caption
  }
  std.figure(body, caption: caption-body, ..args)
}
