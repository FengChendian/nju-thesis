// sources 在用户项目中通过 path(...) 解析；默认 CSL 始终从包内读取。
#let references-page(config, sources, title: [参考文献], style: auto) = {
  heading(level: 1, numbering: none, title)
  set text(font: config.fonts.body, size: 10.5pt)
  set par(first-line-indent: 0pt, leading: 5.5pt, spacing: 8.5pt)
  // 默认 CSL 为双栏。序号列和 Typst 自带的 0.65em 栏距合计两字宽。
  set grid.cell(breakable: false)
  show grid.cell.where(x: 0): it => box(width: 1.35em, box(it))
  // 首条前补 3pt，后续条目间距由 5.5pt 行间空白和 3pt 段前距组成。
  v(3pt)
  bibliography(sources, title: none, style: if style == auto {
    path("../../assets/gb-t-7714-2025-numeric.csl")
  } else { style })
}

#let acknowledgement-page(config, body) = {
  heading(level: 1, numbering: none, [致谢])
  set text(font: config.fonts.body, size: 12pt)
  body
}
