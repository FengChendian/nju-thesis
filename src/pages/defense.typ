#import "../context.typ": get-config

#import "../utils.typ": bold-text, distribute-text, field-line, format-date, check-date

// 答辩信息及签名页，评阅人数量在此页调用处调整。
#let defense(date: none, chair: "", reviewers: ("", "", "", "", "")) = context {
  let config = get-config()
  if config.include-defense {
    let date = if date == none { config.info.date } else { date }
    check-date(date, name: "答辩日期")
    assert(type(chair) == str, message: "答辩主席 chair 必须是字符串。")
    assert(type(reviewers) == array, message: "reviewers 必须是字符串数组。")
    assert(reviewers.all(item => type(item) == str), message: "reviewers 中的每一项必须是字符串。")
    set text(font: config.fonts.kai, size: 16pt)
    set par(first-line-indent: 0pt)
    v(54.5mm)

    align(center)[
      #grid(
        columns: 1fr,
        row-gutter: 6mm,
        field-line(
          config.fonts.kai,
          "答辩委员会主席",
          chair,
          label-width: 45mm,
          value-width: 58mm,
          label-align: right,
          justify-label: true,
          spread-value: false,
        ),
        ..reviewers.enumerate().map(((index, reviewer)) => field-line(
          config.fonts.kai,
          if index == 0 { "评阅人" } else { "" },
          reviewer,
          label-width: 45mm,
          value-width: 58mm,
          label-align: right,
          justify-label: true,
          spread-value: false,
        )),
      )
    ]

    v(0mm)
    align(center)[
      #field-line(
        config.fonts.kai,
        "论文答辩日期",
        move(dy: 0.5mm)[#h(4.5mm)#format-date(date)],
        label-width: 45mm,
        value-width: 58mm,
        label-align: right,
        value-align: left,
        justify-label: true,
        spread-value: false,
        rule: false,
      )
    ]

    v(1fr)
    pad(left: 7mm)[
      #bold-text(distribute-text("研究生签名：", 6em))

      #v(0mm)
      #bold-text(distribute-text("导师签名：", 6em))
    ]
    v(26mm)
    pagebreak()
  }
}
