#import "@local/nju-thesis:0.10.4": noindent, thesis-figure, three-line-table, algorithm

= 研究方法

== 图示与交叉引用

@fig:nju-logo 演示按章编号的插图，图题位于图下方。

#thesis-figure(
  image("../figures/nju-logo.jpg", width: 45mm),
  title: [南京大学标识示例],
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

@tbl:results 在表头标明了量的名称、符号和单位。表题放在表格上方，资料来源放在末页表格下方。

#figure(
  three-line-table(
    columns: 3,
    header: ([样品], [温度 T / °C], [电阻 R / Ω]),
    rows: ([A], [20], [120], [B], [20], [145]),
    source: [教学示例，数据为模拟值。],
  ),
  kind: table,
  caption: [相同温度下两种样品的电阻],
) <tbl:results>

上述三线表的完整源码如下：

```typst
#figure(
  three-line-table(
    columns: 3,
    header: ([样品], [温度 T / °C], [电阻 R / Ω]),
    rows: ([A], [20], [120], [B], [20], [145]),
    source: [教学示例，数据为模拟值。],
  ),
  kind: table,
  caption: [相同温度下两种样品的电阻],
) <tbl:results>
```

跨页时，模板自动重复表头并在表序前加“续”字。附录中的@tbl:appendix-parameters 展示了附录表号的写法。

== 数学公式

公式按章连续编号，编号右对齐。公式前的正文、公式和公式后的说明各自成段。在说明前加 `#noindent` 可以让该段首行顶格。例如，@eq:sum 下方的说明写作：

```typst
#noindent 其中，$n$ 为正整数。
```

前 $n$ 个正整数之和为

$ sum_(i=1)^n i = (n (n + 1)) / 2 $ <eq:sum>

#noindent 其中，$n$ 为正整数。

== 算法伪代码

给定一组测量值 $x_1, dots, x_n$ 和阈值 $t$，@alg:count 统计严格超过阈值的测量值个数。

#algorithm([统计超过阈值的测量值个数], (
  (0, [$c <- 0$]),
  (0, [*for* $i <- 1$ *to* $n$ *do*]),
  (1, [*if* $x_i > t$ *then*]),
  (2, [$c <- c + 1$]),
  (1, [*end if*]),
  (0, [*end for*]),
  (0, [*return* $c$]),
)) <alg:count>

当测量值为 $3, 5, 8, 9$ 且阈值为 $5$ 时，只有 $8$ 和 $9$ 超过阈值，返回值为 $2$。

== 本章小结

本章给出了插图、表格、算法伪代码、公式和交叉引用的基本写法。
