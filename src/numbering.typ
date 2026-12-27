// 前置、正文和附录的编号状态。
#let thesis-part = state("nju-thesis-part", "front")

// 每章重置图、表和公式计数器。
#let reset-chapter-counters() = {
  counter(figure.where(kind: image)).update(0)
  counter(figure.where(kind: table)).update(0)
  counter(math.equation).update(0)
}

// 图表编号形如 1.2；附录自动变为 A.2。
#let item-number-at(loc, n) = {
  let chapters = counter(heading).at(loc)
  let chapter = if chapters.len() == 0 { 1 } else { chapters.first() }
  let prefix = if thesis-part.at(loc) == "appendix" {
    numbering("A", chapter)
  } else {
    str(chapter)
  }
  prefix + "." + str(n)
}

#let chapter-item-number(n) = context item-number-at(here(), n)

#let equation-number(n) = context {
  [(#chapter-item-number(n))]
}

// 引用按目标公式所在章取号，保留链接和自定义前缀。
#let equation-ref(it) = {
  let eq = it.element
  if eq == none or eq.func() != math.equation or eq.numbering != equation-number {
    return it
  }
  let loc = eq.location()
  let number = item-number-at(loc, counter(math.equation).at(loc).first())
  let prefix = if it.supplement == auto {
    eq.supplement
  } else if type(it.supplement) == function {
    it.supplement(eq)
  } else {
    it.supplement
  }
  link(loc, if prefix == none or prefix == [] { number } else { [#prefix~#number] })
}

// 正文一级标题显示“第一章”，下级标题显示“1.1”。
#let chapter-numbering(..numbers) = {
  let values = numbers.pos()
  if values.len() == 1 {
    [第#numbering("一", ..values)章]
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

