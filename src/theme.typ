// 校级排版默认值；用户通过 thesis(fonts: (...)) 覆盖字体，无须修改源码。
#let default-fonts = (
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
#let page-margin = (top: 30mm, bottom: 25mm, inside: 26mm, outside: 26mm)
#let header-edge = 20mm
#let footer-edge = 17.5mm
#let fixed-page-margin = (top: 35mm, bottom: 40mm, left: 28mm, right: 28mm)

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
