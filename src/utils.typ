#import "numbering.typ": reset-chapter-counters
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

// 无编号的大标题用于摘要、目录等前置页面。
#let section-title(config, title, font: auto) = {
  let selected-font = if font == auto { config.fonts.hei } else { font }
  align(center)[
    #set text(font: selected-font, size: 18pt, weight: "bold")
    #set par(first-line-indent: 0pt)
    #title
  ]
}

// 统一绘制正文、附录及后置部分的标题，保留目录所需的原标题元素。
#let render-heading(config, it) = {
  if it.level == 1 {
    pagebreak(weak: true)
    reset-chapter-counters()
    v(15pt)
    align(center)[
      #set text(font: config.fonts.hei, size: 18pt, weight: "bold")
      #set par(first-line-indent: 0pt, leading: 0.95em)
      #block(above: 0pt, below: 37pt)[
        #if it.numbering != none {
          counter(heading).display(it.numbering)
          h(0.75em)
        }
        #it.body
      ]
    ]
  } else {
    let size = if it.level == 2 { 15pt } else { 12pt }
    let above = if it.level == 2 { 32pt } else { 31pt }
    let below = if it.level == 2 { 33pt } else { 32pt }
    let alignment = if it.level == 2 { center } else { left }
    align(alignment)[
      #block(above: above, below: below)[
        #set text(font: config.fonts.hei, size: size, weight: "bold")
        #set par(first-line-indent: 0pt, leading: 0.95em)
        #if it.numbering != none {
          counter(heading).display(it.numbering)
          h(0.6em)
        }
        #it.body
      ]
    ]
  }
}

