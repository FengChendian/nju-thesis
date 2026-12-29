// 包的公开接口。论文信息直接传给 thesis，内容按阅读顺序调用。
#import "src/thesis.typ": thesis
#import "src/pages/cover.typ": cover
#import "src/pages/defense.typ": defense
#import "src/pages/title.typ": title-page
#import "src/pages/declaration.typ": declaration
#import "src/sections.typ": front-matter, abstract-zh, abstract-en, contents, list-of-figures, list-of-tables, main-matter, references, appendices, acknowledgements
#import "src/components.typ": noindent, thesis-figure, three-line-table, algorithm
