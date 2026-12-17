#import "../context.typ": get-config

#import "../utils.typ": format-date, check-date

// 声明正文采用学校示例表述，可按学院最新通知整体替换。
#let declaration(
  date: none,
  originality: [本人郑重声明，所提交的学位论文是本人在导师指导下独立进行科学研究工作所取得的成果。除本论文中已经注明引用的内容外，本论文不包含其他个人或集体已经发表或撰写过的研究成果，也不包含为获得南京大学或其他教育机构的学位证书而使用过的材料。对本文的研究做出重要贡献的个人和集体，均已在论文的致谢部分明确标明。

本人郑重声明愿承担本声明的法律责任。],
) = context {
  let config = get-config()
  if config.include-declaration {
    let date = if date == none { config.info.date } else { date }
    check-date(date, name: "声明日期")
    assert(type(originality) == content, message: "声明 originality 必须是内容。")
    pad(x: 11mm)[
      #v(-1mm)
      #align(center)[
        #set text(font: config.fonts.hei, size: 16pt, weight: "bold")
        南京大学学位论文原创性声明
      ]
      #v(8mm)
      #set text(font: config.fonts.fang, size: 14pt)
      #set par(leading: 1.58em, spacing: 1.58em)
      #originality
      #v(10mm)
      #align(right)[
        #set par(first-line-indent: 0pt)
        签名：#h(28mm)

        #v(0mm)
        日期：#format-date(date)#h(8mm)
      ]
    ]
    pagebreak()
  }
}
