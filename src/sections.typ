#import "context.typ": get-config
#import "layouts/common.typ": front-layout, main-layout, appendix-layout, back-layout
#import "pages/abstract.typ": chinese-abstract-page, english-abstract-page
#import "pages/outline.typ": contents-page, figures-page, tables-page
#import "pages/back.typ": references-page, acknowledgement-page

#let check-content(body) = {
  assert(type(body) == content, message: "请提供内容，例如 [#include \"chapters/appendix.typ\"]。")
}

#let check-keywords(keywords) = {
  assert(type(keywords) == array, message: "关键词必须是字符串数组。")
  assert(keywords.all(item => type(item) == str), message: "关键词必须是字符串数组。")
}

#let abstract-zh(grade: "", keywords: (), body) = context {
  let config = get-config()
  check-content(body)
  check-keywords(keywords)
  assert(type(grade) == str, message: "摘要 grade 必须是字符串。")
  chinese-abstract-page(config, keywords, body, grade: grade)
}

#let abstract-en(major: none, keywords: (), body) = context {
  let config = get-config()
  check-content(body)
  check-keywords(keywords)
  let required = if config.anonymous { ("title-en",) } else { ("title-en", "author-en", "supervisor-en") }
  for key in required {
    assert(config.info.at(key).trim() != "", message: "启用英文摘要时必须填写 " + key + "。")
  }
  if not config.anonymous {
    assert(type(major) == str, message: "英文摘要 major 必须是字符串。")
    assert(major.trim() != "", message: "英文摘要 major 不能为空。")
  }
  english-abstract-page(config, keywords, body, major: major)
}

#let contents(depth: 3) = context {
  let config = get-config()
  assert(depth == none or (type(depth) == int and depth > 0), message: "目录 depth 必须是正整数或 none。")
  contents-page(config, depth: depth)
}

#let list-of-figures() = context { figures-page(get-config()) }
#let list-of-tables() = context { tables-page(get-config()) }

// 固定页面后切换到摘要和目录，从罗马页码 I 开始。
#let front-matter(body) = context { front-layout(get-config(), body) }

// 作为 show 规则只使用一次；之后的章节、参考文献、附录和致谢连续编页码。
#let main-matter(body) = context { main-layout(get-config(), body) }

#let references(sources, style: auto) = context {
  let config = get-config()
  assert(type(sources) in (path, array), message: "references 请传入 path(\"references.bib\")，或 path 数组。")
  if type(sources) == array {
    assert(sources.len() > 0 and sources.all(item => type(item) == path), message: "文献文件数组不能为空，且每一项必须是 path。")
  }
  assert(style == auto or type(style) in (str, path, bytes), message: "文献 style 应为 auto、内置样式名、path 或 bytes。")
  back-layout(config, references-page(config, sources, style: style))
  pagebreak(weak: true)
}

#let appendices(body) = context {
  let config = get-config()
  check-content(body)
  appendix-layout(config, body)
  pagebreak(weak: true)
}

#let acknowledgements(body) = context {
  let config = get-config()
  if not config.anonymous {
    check-content(body)
    back-layout(config, acknowledgement-page(config, body))
    pagebreak(weak: true)
  }
}
