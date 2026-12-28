#import "../theme.typ": fixed-line

// Typst 不支持 CSL-M 的多语言 layout。仅在包内渲染时给条目加语言标记，
// 让作者省略词、卷次和版次随 langid 切换，独立使用 CSL 时不输出标记。
#let default-style = bytes(read("../../assets/gb-t-7714-2025-numeric.csl").replace(
  `<text macro="entry-layout"`.text,
  `<text variable="language" prefix="⟦" suffix="⟧"/><text macro="entry-layout"`.text,
))

#let english-label(it) = {
  let s = it.text
  if s == ", 等" {
    [, et al]
  } else if s.contains(regex("^第[0-9]+卷$")) {
    "v. " + s.trim("第", at: start).trim("卷", at: end)
  } else if s.contains(regex("^[0-9]+版$")) {
    let n = int(s.trim("版", at: end))
    let suffix = if calc.rem(n, 100) in (11, 12, 13) {
      "th"
    } else {
      ("th", "st", "nd", "rd").at(calc.rem(n, 10), default: "th")
    }
    str(n) + suffix + " ed"
  } else {
    it
  }
}

#let localized-entry(cell) = {
  let entry = cell.body.fields().at("body", default: cell.body)
  let first = entry.fields().at("children", default: (entry,)).first()
  let lang = first.fields().at("text", default: "")
  show text: it => {
    if it.text == lang and lang.ends-with("⟧") and lang.starts-with("⟦") {
      none
    } else if lang.starts-with("⟦en") {
      english-label(it)
    } else {
      it
    }
  }
  cell
}

// sources 在用户项目中通过 path(...) 解析；默认 CSL 始终从包内读取。
#let references-page(config, sources, title: [参考文献], style: auto) = {
  heading(level: 1, numbering: none, title)
  set text(font: config.fonts.body, size: 10.5pt, ..fixed-line(16pt))
  set par(first-line-indent: 0pt, leading: 0pt, spacing: 3pt)
  // 默认 CSL 为双栏。序号列和 Typst 自带的 0.65em 栏距合计两字宽。
  set grid.cell(breakable: false)
  show grid.cell.where(x: 1): it => if style == auto { localized-entry(it) } else { it }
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
    default-style
  } else { style })
}

#let acknowledgement-page(config, body) = {
  heading(level: 1, numbering: none, [致谢])
  set text(font: config.fonts.body, size: 12pt)
  body
}
