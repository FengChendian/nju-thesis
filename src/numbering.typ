// 前置、正文和附录的编号状态。
#let thesis-part = state("nju-thesis-part", "front")

// 每章重置图、表和公式计数器。
#let reset-chapter-counters() = {
  counter(figure.where(kind: image)).update(0)
  counter(figure.where(kind: table)).update(0)
  counter(math.equation).update(0)
}

// 图表编号形如 1.2；附录自动变为 A.2。
#let chapter-item-number(n) = context {
  let chapters = counter(heading).get()
  let chapter = if chapters.len() == 0 { 1 } else { chapters.first() }
  let prefix = if thesis-part.get() == "appendix" {
    numbering("A", chapter)
  } else {
    str(chapter)
  }
  [#prefix.#n]
}

#let equation-number(n) = context {
  [(#chapter-item-number(n))]
}

// 正文一级标题显示“第 1 章”，下级标题显示“1.1”。
#let chapter-numbering(..numbers) = {
  let values = numbers.pos()
  if values.len() == 1 {
    [第 #numbering("1", ..values) 章]
  } else {
    numbering("1.1", ..values)
  }
}

// 附录一级标题显示“附录A”，下级标题显示“A.1”。
#let appendix-numbering(..numbers) = {
  let values = numbers.pos()
  if values.len() == 1 {
    [附录#numbering("A", ..values)]
  } else {
    numbering("A.1", ..values)
  }
}

