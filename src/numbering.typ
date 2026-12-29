// 前置、正文和附录的编号状态。
#let thesis-part = state("nju-thesis-part", "front")

#let algorithms = figure.where(kind: "algorithm")

// 每章重置图、表、算法和公式计数器。
#let reset-chapter-counters() = {
  counter(figure.where(kind: image)).update(0)
  counter(figure.where(kind: table)).update(0)
  counter(algorithms).update(0)
  counter(math.equation).update(0)
}

// 图表编号形如 1.2；附录自动变为 A.2。
#let item-number-at(loc, n, separator: ".") = {
  let chapters = counter(heading).at(loc)
  let chapter = if chapters.len() == 0 { 1 } else { chapters.first() }
  let prefix = if thesis-part.at(loc) == "appendix" {
    numbering("A", chapter)
  } else {
    str(chapter)
  }
  prefix + separator + str(n)
}

#let chapter-item-number(n) = context item-number-at(here(), n)
#let algorithm-number(n) = context item-number-at(here(), n, separator: "-")

#let equation-number(n) = context {
  [(#chapter-item-number(n))]
}

// 清单和交叉引用共用图表所在位置的章号及该类图表的计数器。
#let figure-number(item) = {
  let loc = item.location()
  item-number-at(loc, item.counter.at(loc).first())
}

// 只接管使用模板编号的图表和公式，保留链接和自定义前缀。
#let chapter-item-ref(it) = {
  let target = it.element
  if target == none { return it }
  let loc = target.location()
  let number = if target.func() == figure and target.numbering == chapter-item-number {
    figure-number(target)
  } else if target.func() == figure and target.numbering == algorithm-number {
    item-number-at(loc, target.counter.at(loc).first(), separator: "-")
  } else if target.func() == math.equation and target.numbering == equation-number {
    item-number-at(loc, counter(math.equation).at(loc).first())
  } else {
    return it
  }
  let prefix = if it.supplement == auto {
    target.supplement
  } else if type(it.supplement) == function {
    it.supplement(target)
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

