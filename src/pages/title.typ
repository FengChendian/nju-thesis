#import "../context.typ": get-config

// 中英文题名页使用独立的 1.2 倍行距，不能继承正文段间距。
#let title-page(
  school: "南京大学",
  school-en: "Nanjing University",
  laboratory: "",
  laboratory-en: "",
) = context {
  let config = get-config()
  if config.include-title-page {
    for (key, value) in (school: school, school-en: school-en, laboratory: laboratory, laboratory-en: laboratory-en) {
      assert(type(value) == str, message: "题名页 " + key + " 必须是字符串。")
    }
    set par(first-line-indent: 0pt, leading: 0.48em, spacing: 0.48em)
    v(-1mm)
    align(center)[
      #text(font: config.fonts.hei, size: 18pt, weight: "bold")[南京大学博士学位论文]

      #v(15mm)
      #text(font: config.fonts.song, size: 16pt)[#config.info.title]

      #v(15mm)
      #text(font: config.fonts.song, size: 16pt)[作者：#config.info.author]

      #v(4mm)
      #text(font: config.fonts.song, size: 16pt)[导师：#config.info.supervisor]

      #v(16mm)
      #text(font: config.fonts.song, size: 16pt)[#school]
      #if laboratory != "" {
        v(4mm)
        text(font: config.fonts.song, size: 16pt)[#laboratory]
      }

      #v(21mm)
      #set text(font: config.fonts.latin, size: 16pt, weight: "bold")
      #config.info.title-en

      #v(21mm)
      by #config.info.author-en

      #v(4mm)
      Supervised by #config.info.supervisor-en

      #v(16mm)
      #school-en
      #if laboratory-en != "" {
        v(4mm)
        laboratory-en
      }
    ]
    pagebreak()
  }
}
