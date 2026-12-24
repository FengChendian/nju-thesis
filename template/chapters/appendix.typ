#import "@local/nju-thesis:0.5.13": three-line-table

= 补充实验记录

== 补充数据

附录中的标题、图、表和公式采用独立编号。下面公式应显示为 (A.1)。

$ y = k x + b $ <eq:appendix>

#figure(
  three-line-table(
    columns: 2,
    header: ([无量纲参数], [数值]),
    rows: ([斜率 k], [1.0], [截距 b], [0.0]),
  ),
  caption: [线性模型的无量纲参数],
  kind: table,
) <tbl:appendix-parameters>
