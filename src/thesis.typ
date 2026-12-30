#import "context.typ": thesis-config
#import "theme.typ": make-fonts
#import "layouts/base.typ": base-layout
#import "utils.typ": check-date

// 只接收跨页面共享的信息与全局编译选项。每个页面均在调用处按阅读顺序编排。
// 显式命名参数使拼错字段名时直接报错，无需额外的信息构造函数。
#let thesis(
  title: none,
  author: none,
  major: none,
  supervisor: none,
  date: none,
  title-en: "",
  author-en: "",
  supervisor-en: "",
  fonts: (:),
  cjk-math-spacing: true,
  twoside: true,
  anonymous: false,
  include-cover: true,
  include-defense: true,
  include-title-page: true,
  include-declaration: true,
  body,
) = {
  assert(type(anonymous) == bool, message: "anonymous 必须是 true 或 false。")
  assert(type(cjk-math-spacing) == bool, message: "cjk-math-spacing 必须是 true 或 false。")
  let info = if anonymous {
    (title: title, title-en: title-en)
  } else {
    (
      title: title,
      author: author,
      major: major,
      supervisor: supervisor,
      date: date,
      title-en: title-en,
      author-en: author-en,
      supervisor-en: supervisor-en,
    )
  }

  let required = if anonymous { ("title",) } else { ("title", "author", "major", "supervisor") }
  for key in required {
    let value = info.at(key)
    assert(type(value) == str, message: "论文信息 " + key + " 必须填写字符串。")
    assert(value.trim() != "", message: "论文信息 " + key + " 不能为空。")
  }
  for (key, value) in info {
    if key == "date" {
      check-date(value)
    } else {
      assert(type(value) == str, message: key + " 必须是字符串。")
    }
  }
  for value in (twoside, include-cover, include-defense, include-title-page, include-declaration) {
    assert(type(value) == bool, message: "页面开关及 twoside 必须是 true 或 false。")
  }
  let config = (
    info: info,
    fonts: make-fonts(fonts),
    cjk-math-spacing: cjk-math-spacing,
    twoside: twoside,
    anonymous: anonymous,
    include-cover: include-cover and not anonymous,
    include-defense: include-defense and not anonymous,
    include-title-page: include-title-page and not anonymous,
    include-declaration: include-declaration and not anonymous,
  )

  show: base-layout.with(config)
  thesis-config.update(config)
  body
}
