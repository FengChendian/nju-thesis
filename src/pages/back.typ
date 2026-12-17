// sources 在用户项目中通过 path(...) 解析；默认 CSL 始终从包内读取。
#let references-page(config, sources, title: [参考文献], style: auto) = {
  heading(level: 1, numbering: none, title)
  set text(font: config.fonts.body, size: 12pt)
  set par(first-line-indent: 0pt, leading: 0.8em)
  bibliography(sources, title: none, style: if style == auto {
    path("../../assets/gb-t-7714-2025-numeric.csl")
  } else { style })
}

#let acknowledgement-page(config, body) = {
  heading(level: 1, numbering: none, [致谢])
  set text(font: config.fonts.body, size: 12pt)
  body
}
