#import "@preview/cuti:0.4.0": show-cn-fakebold
#import "../theme.typ": body-size, body-leading, page-margin

// 文档基础样式。leading 还包含字体自身行高，不能按 1.95 - 1 计算。
// 对照原 PDF 的行坐标，12pt 宋体的 1.95 倍行距校准为 leading = 1.26em。
#let base-layout(config, body) = {
  // 即使仅编译正文，也不要把作者或本机编译时间写入 PDF 属性。
  set document(title: if not config.anonymous { config.info.title }, author: (), date: none)
  // 所有页面共用纸张和页边距；前置与正文布局只覆盖页眉、页脚内容。
  // ascent/descent 从正文区域向页边距内计量；页眉内容约 8.3mm 高。
  // 页眉距上边缘 35 - 1.7 - 8.3 = 25mm，页脚距下边缘 40 - 10 = 30mm。
  set page(
    paper: "a4",
    margin: page-margin,
    header-ascent: 10mm,
    footer-descent: 10mm,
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
  set par(
    justify: true,
    leading: body-leading,
    spacing: body-leading,
    first-line-indent: (amount: 2em, all: true),
  )
  set heading(numbering: none)
  body
}
