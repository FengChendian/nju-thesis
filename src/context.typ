// 内容函数继承 thesis 的字体、论文信息和双面选项，无须逐次传递。
#let thesis-config = state("nju-thesis-config", none)

// 在内容函数的 context 内调用。
#let get-config() = {
  let config = thesis-config.get()
  assert(config != none, message: "请先使用 #show: thesis.with(...) 初始化论文。")
  config
}
