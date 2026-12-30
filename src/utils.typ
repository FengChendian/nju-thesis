#import "numbering.typ": reset-chapter-counters, thesis-part
#import "theme.typ": fixed-line, single-line
#import "components.typ": styled

// 共享提交日期和页面专用日期使用相同校验。
#let check-date(value, name: "date") = {
  assert(type(value) in (str, datetime), message: name + " 必须是日期字符串或 datetime。")
  if type(value) == str {
    assert(value.trim() != "", message: name + " 不能为空。")
  } else {
    assert(value.year() != none and value.month() != none and value.day() != none, message: name + " 必须包含年月日。")
  }
}

// 同时接受日期字符串和 Typst datetime，便于固定论文提交日期。
#let format-date(value) = {
  if type(value) == datetime {
    value.display("[year] 年 [month padding:none] 月 [day padding:none] 日")
  } else {
    value
  }
}

// 中文伪粗体由文档级 cuti show 规则统一处理，英文使用字体自身的 Bold。
#let bold-text(body) = {
  text(weight: "bold", body)
}

// 以 Typst 间距展开字符，避免在源码中插入全角空格。
#let spaced-text(value, gap: 0.4em) = {
  value.replace(" ", "").clusters().join(h(gap))
}

// 在固定宽度内两端分布，用于答辩标签和签名栏。
#let distribute-text(value, width) = {
  box(width: width)[#value.replace(" ", "").clusters().join(h(1fr))]
}

// 封面使用固定字间距；答辩标签使用 7em 两端分布。
#let field-line(
  font,
  label,
  value,
  label-width: 32mm,
  value-width: 90mm,
  label-align: right,
  value-align: center,
  justify-label: false,
  spread-value: true,
  rule: true,
  rule-width: auto,
) = {
  let shown-label = if justify-label {
    distribute-text(label, 7em)
  } else {
    spaced-text(label)
  }
  let shown-value = if spread-value and type(value) == str {
    spaced-text(value)
  } else {
    value
  }
  grid(
    columns: (label-width, value-width),
    column-gutter: 2mm,
    align: (label-align + horizon, value-align + horizon),
    text(font: font)[#bold-text(shown-label)],
    box(
      width: if rule-width == auto { 100% } else { rule-width },
      inset: (x: 1mm, bottom: 1.2mm),
      stroke: (bottom: if rule { 0.6pt } else { none }),
    )[#text(font: font)[#shown-value]],
  )
}

// 相邻块的 below 和 above 取较大值。章标题另起页，用内边距保留页首段前距。
#let section-title(config, title, level: 1, prefix: none, latin: false, font: auto, weight: "regular") = {
  let chapter = level == 1
  let size = (16pt, 14pt, 13pt, 12pt).at(calc.min(level, 4) - 1)
  let above = if level <= 2 { 24pt } else { 12pt }
  let below = if chapter { 18pt } else { 6pt }
  let edges = if chapter { single-line(latin: latin) } else { fixed-line(20pt) }
  block(
    width: 100%, breakable: false, sticky: true,
    above: if chapter { 0pt } else { above },
    below: below,
    inset: (top: if chapter { above } else { 0pt }),
  )[
    #set align(if chapter { center } else { left })
    #set text(font: if latin { config.fonts.latin } else if font == auto { config.fonts.hei } else { font },
      size: size, weight: weight, ..edges)
    #set par(first-line-indent: 0pt, justify: false, leading: 0pt, spacing: 0pt)
    #if prefix != none {
      prefix
      h(1em)
    }#title
  ]
}

// 标记实际起始页，供页眉查找本页或最近一页的标题。
#let running-title(title) = [#metadata(title) <nju-running-title>]

// 页眉单独测量章名。复制其中的公式，避免与目录和原标题共用定位标记。
#let running-heading(item) = {
  let kind = item.func()
  if kind == math.equation and not item.at("block", default: false) {
    return math.equation(block: false, numbering: none, item.body)
  }
  if kind == [].func() { return item.children.map(running-heading).join() }
  if kind == styled { return styled(running-heading(item.child), item.styles) }
  if (kind in (strong, emph, underline, highlight, link, par, box, block, align)
    and item.has("body") and type(item.body) == content) {
    let inner = running-heading(item.body)
    if inner == item.body { return item }
    let (body: _, ..fields) = item.fields()
    if "label" in fields { let _ = fields.remove("label") }
    let args = if kind == link { (fields.remove("dest"),) }
      else if kind == align and "alignment" in fields { (fields.remove("alignment"),) }
      else { () }
    return kind(..args, ..fields, inner)
  }
  item
}

// 保留原生标题的目录、书签与计数器行为。
#let render-heading(config, it, ..style) = {
  if it.level == 1 {
    pagebreak(weak: true)
    reset-chapter-counters()
    // 在章标题处取号，避免跨页后读到节号或下一章的编号。
    context {
      let title = running-heading(it.body)
      if it.numbering != none and thesis-part.get() == "main" {
        title = numbering(it.numbering, ..counter(heading).get()) + h(1em) + title
      }
      running-title(title)
    }
  }
  let prefix = if it.numbering != none { counter(heading).display(it.numbering) }
  section-title(config, it.body, level: it.level, prefix: prefix, ..style)
}
