#import "../theme.typ": fixed-line

// sources 在用户项目中通过 path(...) 解析；默认 CSL 始终从包内读取。
#let references-page(config, sources, title: [参考文献], style: auto) = {
  heading(level: 1, numbering: none, title)
  set text(font: config.fonts.body, size: 10.5pt, ..fixed-line(16pt))
  set par(first-line-indent: 0pt, leading: 0pt, spacing: 3pt)
  // 默认 CSL 为双栏。序号列和 Typst 自带的 0.65em 栏距合计两字宽。
  set grid.cell(breakable: false)
  show grid.cell.where(x: 0): it => context {
    let label = box(it)
    let width = measure(label).width
    // 保留两字悬挂缩进和一个西文空格。仅在序号过宽时按可用宽度水平收窄。
    let available = (2em - 0.25em).to-absolute()
    box(width: 2em - 0.65em, if width > available {
      scale(x: available / width * 100%, y: 100%, origin: left, reflow: true, label)
    } else { label })
  }
  // 首条段前 3pt 已包含在标题段后 18pt 中。其余条目由上面的 spacing 留出段前距。
  bibliography(sources, title: none, style: if style == auto {
    path("../../assets/gb-t-7714-2025-numeric.csl")
  } else { style })
}

#let acknowledgement-page(config, body) = {
  heading(level: 1, numbering: none, [致谢])
  set text(font: config.fonts.body, size: 12pt)
  body
}
