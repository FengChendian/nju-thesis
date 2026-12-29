// 校级排版默认值；用户通过 thesis(fonts: (...)) 覆盖字体，无须修改源码。
#let default-fonts = (
  math: auto,
  latin: "Times New Roman",
  body: ("Times New Roman", "SimSun"),
  hei: ("Times New Roman", "SimHei"),
  kai: ("Times New Roman", "KaiTi"),
  fang: ("Times New Roman", "FangSong"),
  song: ("Times New Roman", "SimSun"),
  cover-title: ("Times New Roman", "STZhongsong"),
)

#let body-size = 12pt
#let body-leading = 1.26em
#let figure-spacing = 20pt
#let caption-gap = 12pt
#let caption-separator = h(1em)
#let page-margin = (top: 30mm, bottom: 25mm, inside: 26mm, outside: 26mm)
#let header-edge = 20mm
#let footer-edge = 17.5mm
#let fixed-page-margin = (top: 35mm, bottom: 40mm, left: 28mm, right: 28mm)

// 直接设置完整行框，基线以上为 top-edge，以下为负的 bottom-edge。
// Word 16 关闭文档网格时，固定 20pt 的基线距行顶约 16.1pt，
// 固定 16pt 约 12.9pt。使用同一基线比例，避免在每组相邻样式间修正距离。
#let fixed-line(height) = {
  let baseline = height * 0.805
  (top-edge: baseline, bottom-edge: baseline - height)
}

// 默认宋体、黑体、仿宋的 Word 单倍行距约为 1.297em。字体上升部占 220/256，
// 额外行高在字框上下均分。纯西文 Times New Roman 用自身的上升部、行隙和下降部。
#let single-line(latin: false) = {
  if latin {
    (top-edge: (1825 + 87) / 2048 * 1em, bottom-edge: -443 / 2048 * 1em)
  } else {
    let height = 1.297em
    let baseline = 220 / 256 * 1em + (height - 1em) / 2
    (top-edge: baseline, bottom-edge: baseline - height)
  }
}

#let make-fonts(fonts) = {
  assert(type(fonts) == dictionary, message: "fonts 必须是字体配置字典。")
  for (key, value) in fonts {
    assert(key in default-fonts, message: "未知字体配置：" + key)
    assert(type(value) in (str, array), message: "字体 " + key + " 必须是字符串或字符串数组。")
    if type(value) == array {
      assert(value.len() > 0 and value.all(item => type(item) == str), message: "字体数组不能为空，且每一项必须是字符串。")
    }
  }
  default-fonts + fonts
}
