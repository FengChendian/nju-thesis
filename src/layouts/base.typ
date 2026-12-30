#import "@preview/cuti:0.4.0": show-cn-fakebold
#import "../theme.typ": body-size, body-leading, fixed-page-margin
#import "common.typ": note-style
#import "../numbering.typ": chapter-item-ref

// 文档基础样式。leading 还包含字体自身行高，不能按 1.95 - 1 计算。
// 对照原 PDF 的行坐标，12pt 宋体的 1.95 倍行距校准为 leading = 1.26em。
#let base-layout(config, body) = {
  // 即使仅编译正文，也不要把作者或本机编译时间写入 PDF 属性。
  set document(title: if not config.anonymous { config.info.title }, author: (), date: none)
  // 封面至声明页沿用固定版式，摘要和正文另设页边距。
  set page(
    paper: "a4",
    margin: fixed-page-margin,
    header: none,
    footer: none,
  )
  set text(
    font: config.fonts.body,
    size: body-size,
    lang: "zh",
    region: "cn",
  )
  // 默认中文字体没有 Bold 字重，由 cuti 生成伪粗体；西文保留字体自身的 Bold。
  show: show-cn-fakebold
  show: content => {
    if config.fonts.math == auto { return content }
    show math.equation: set text(font: config.fonts.math)
    content
  }
  show: note-style.with(config)
  // 让原生中西文间距计入汉字的选区。隐藏的零字号西文只用于判断边界。
  show: content => {
    if not config.cjk-math-spacing { return content }
    let boundary = hide(text(size: 0pt, tracking: 0pt)[A])
    show math.equation.where(block: false): it => boundary + it + boundary
    content
  }
  set par(
    justify: true,
    leading: body-leading,
    spacing: body-leading,
    first-line-indent: (amount: 2em, all: true),
  )
  set heading(numbering: none)
  show ref.where(form: "normal"): chapter-item-ref
  body
}
