#import "@local/nju-thesis:0.3.1": thesis-figure

= 研究方法

== 图示与交叉引用

@fig:nju-logo 演示按章编号的插图，图题位于图下方。

#thesis-figure(
  image("../figures/nju-logo.jpg", width: 45mm),
  caption: [南京大学标识示例],
) <fig:nju-logo>

@fig:example-system 展示包含标题和补充说明的图题。模板提供的 `thesis-figure` 函数使用 `title` 和 `content` 分别接收标题与补充说明：编号和标题加粗，补充说明使用常规字重并紧跟在标题后面。

#thesis-figure(
  rect(
    width: 100%,
    height: 30mm,
    stroke: 0.6pt,
    align(center + horizon)[输入 → 处理 → 输出],
  ),
  title: [示例系统结构图。],
  content: [系统由输入、处理和输出三个模块组成。],
) <fig:example-system>

上述图题的源码如下：

```typst
#thesis-figure(
  rect(
    width: 100%,
    height: 30mm,
    stroke: 0.6pt,
    align(center + horizon)[输入 → 处理 → 输出],
  ),
  title: [示例系统结构图。],
  content: [系统由输入、处理和输出三个模块组成。],
) <fig:example-system>
```

== 表格

@tbl:results 演示三线表，表题位于表上方。下面的示例直接使用 Typst 内置的 `table`，通过三条 `table.hline` 分别绘制顶线、栏目线和底线。

#thesis-figure(
  table(
    columns: 3,
    align: (left, center, center),
    stroke: none,
    inset: (x: 6pt, y: 5pt),
    table.hline(stroke: 1pt),
    [样品], [条件], [结果],
    table.hline(stroke: 0.6pt),
    [A], [条件一], [0.123],
    [B], [条件二], [0.456],
    table.hline(stroke: 1pt),
  ),
  caption: [实验结果示例],
  kind: table,
) <tbl:results>

上述三线表的完整源码如下：

```typst
#thesis-figure(
  table(
    columns: 3,
    align: (left, center, center),
    stroke: none,
    inset: (x: 6pt, y: 5pt),
    table.hline(stroke: 1pt),
    [样品], [条件], [结果],
    table.hline(stroke: 0.6pt),
    [A], [条件一], [0.123],
    [B], [条件二], [0.456],
    table.hline(stroke: 1pt),
  ),
  caption: [实验结果示例],
  kind: table,
) <tbl:results>
```

模板也提供 `three-line-table` 辅助函数，适合快速创建结构相同的三线表；附录中的@tbl:appendix-parameters 展示了该函数的用法。

== 数学公式

公式按章连续编号，编号右对齐，如@eq:sum 所示。

$ sum_(i=1)^n i = (n (n + 1)) / 2 $ <eq:sum>

== 本章小结

本章给出了插图、表格、公式和交叉引用的基本写法。
