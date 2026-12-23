#import "@local/nju-thesis:0.3.1": three-line-table

= 补充实验记录

== 补充数据

附录中的标题、图、表和公式采用独立编号。下面公式应显示为 (A.1)。

$ y = k x + b $ <eq:appendix>

#figure(
  three-line-table(
    columns: 2,
    header: ([参数], [数值]),
    rows: ([$k$], [1.0], [$b$], [0.0]),
  ),
  caption: [附录参数表],
  kind: table,
) <tbl:appendix-parameters>
