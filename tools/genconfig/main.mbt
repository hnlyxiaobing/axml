///|
/// fx-config fixture 生成器（受控自产，T-W2-3 证据链溯源工具）。
///
/// 程序化构造一对 manifest + resources.arsc：
/// - AXML：manifest > application，`android:label` 为 Reference 型属性
///   （raw_data = 0x7f010000 = string/app_name），经 `@axml.encode` 回编；
/// - ARSC：包 0x7f "com.fx.config"，string/app_name 双配置——
///   默认 "Fx Multidex" + zh "Fx 多维"（与真实样本 fx-multidex.resources.arsc
///   的取值同构），经 `@axml.encode_arsc` 回编（构造型配置零填充路径）。
///
/// 用途：真实 fx-multidex manifest 的 label 为内嵌字面量（池串 "Fx Multidex"，
/// 不含 `@string/app_name` 引用），无法演示 `--config` 选值；本 fixture 补齐
/// 该演示能力。生成产物写入 `tests/fixtures/`，并把可内嵌的
/// `FIXTURE-BEGIN/END` 块打印到 stdout（供 `fixtures_test.mbt` 内嵌）。
///
/// 运行：`moon run tools/genconfig`（在仓库根目录）。
async fn main {
  let doc : @axml.AxmlDoc = gen_doc()
  let axml_bytes = @axml.encode(doc)
  let arsc_bytes = @axml.encode_arsc(gen_table())
  let axml_path = "tests/fixtures/fx-config.AndroidManifest.xml"
  let arsc_path = "tests/fixtures/fx-config.resources.arsc"
  @fs.write_binary(axml_path, axml_bytes[:])
  @fs.write_binary(arsc_path, arsc_bytes[:])
  println("written: \{axml_path} (\{axml_bytes.length()} bytes)")
  println("written: \{arsc_path} (\{arsc_bytes.length()} bytes)")
  println("")
  println("// FIXTURE-BEGIN axml/tests/fixtures/fx-config.AndroidManifest.xml")
  print_fn_block("fixture_fx_config_manifest", axml_bytes)
  println("// FIXTURE-END axml/tests/fixtures/fx-config.AndroidManifest.xml")
  println("")
  println("// FIXTURE-BEGIN axml/tests/fixtures/fx-config.resources.arsc")
  print_fn_block("fixture_fx_config_arsc", arsc_bytes)
  println("// FIXTURE-END axml/tests/fixtures/fx-config.resources.arsc")
  // —— fx-rich：合成丰富结构 manifest（UTF-8 池；替代原来源待核样本） ——
  let rich_bytes = @axml.encode(gen_rich_doc())
  let rich_path = "tests/fixtures/fx-rich.AndroidManifest.xml"
  @fs.write_binary(rich_path, rich_bytes[:])
  println("")
  println("written: \{rich_path} (\{rich_bytes.length()} bytes)")
  println("")
  println("// FIXTURE-BEGIN axml/tests/fixtures/fx-rich.AndroidManifest.xml")
  print_fn_block("fixture_rich_manifest", rich_bytes)
  println("// FIXTURE-END axml/tests/fixtures/fx-rich.AndroidManifest.xml")
  let rich_doc = @axml.parse(rich_bytes)
  println("")
  println("// GOLDEN-BEGIN axml/fx-rich.tree.norm.txt")
  print_string_block("golden_rich_tree", fx_canon_tree(rich_doc))
  println("// GOLDEN-END axml/fx-rich.tree.norm.txt")
  println("")
  println("// GOLDEN-BEGIN axml/fx-rich.pool.norm.txt")
  print_string_block("golden_rich_pool", fx_canon_pool(rich_doc))
  println("// GOLDEN-END axml/fx-rich.pool.norm.txt")
  println("")
  println("// GOLDEN-BEGIN axml/fx-rich.sem.norm.txt")
  print_string_block("golden_rich_sem", fx_canon_sem(rich_doc))
  println("// GOLDEN-END axml/fx-rich.sem.norm.txt")
}

///|
/// manifest > application，`android:label` 为 Reference 型（0x7f010000）。
fn gen_doc() -> @axml.AxmlDoc {
  let android_ns = "http://schemas.android.com/apk/res/android"
  {
    pool: {
      encoding: @axml.StringEncoding::Utf8,
      strings: ["manifest", "application", android_ns, "label"],
      styles: Bytes::make(0, b'\x00'),
    },
    nodes: [
      {
        line: 1,
        ns: None,
        name: "manifest",
        attributes: [],
        children: [1],
        parent: None,
        chunk: @axml.ChunkType::StartElement,
      },
      {
        line: 1,
        ns: None,
        name: "application",
        attributes: [
          {
            ns: Some(android_ns),
            name: "label",
            raw_value: None,
            value_type: @axml.ValueType::Reference,
            res0: b'\x00',
            raw_data: 0x7f010000U,
            line: 1,
          },
        ],
        children: [],
        parent: Some(0),
        chunk: @axml.ChunkType::StartElement,
      },
    ],
    roots: [0],
    resource_map: [],
  }
}

///|
/// 双配置资源表：string/app_name 默认 "Fx Multidex" + zh "Fx 多维"。
fn gen_table() -> @axml.ResTable {
  fn pool(strings : Array[String]) -> @axml.StringPool {
    {
      encoding: @axml.StringEncoding::Utf8,
      strings,
      styles: Bytes::make(0, b'\x00'),
    }
  }

  let def = @axml.ResConfig::from_qualifiers("") catch { _ => abort("def") }
  let zh = @axml.ResConfig::from_qualifiers("zh") catch { _ => abort("zh") }
  let entry_def : @axml.ResEntry = {
    key: 0,
    key_name: "app_name",
    flags: 0,
    value: @axml.ResEntryValue::Simple({
      data_type: @axml.ResDataType::String,
      data: 0U,
    }),
  }
  let entry_zh : @axml.ResEntry = {
    key: 0,
    key_name: "app_name",
    flags: 0,
    value: @axml.ResEntryValue::Simple({
      data_type: @axml.ResDataType::String,
      data: 1U,
    }),
  }
  let spec : @axml.ResTypeSpec = {
    id: 1,
    types_count: 2,
    entry_count: 1,
    spec_flags: [0x40000000U],
    configs: [
      { id: 1, flags: 0, config: def, entries: [Some(entry_def)], },
      { id: 1, flags: 0, config: zh, entries: [Some(entry_zh)], },
    ],
  }
  let pkg : @axml.ResPackage = {
    id: 0x7f,
    name: "com.fx.config",
    type_id_offset: 0,
    type_pool: pool(["string"]),
    key_pool: pool(["app_name"]),
    types: [spec],
    libraries: [],
  }
  {
    global_pool: pool(["Fx Multidex", "Fx 多维"]),
    packages: [pkg],
    package_count: 1,
  }
}

///|
/// 把字节渲染为 `fn <name>() -> Bytes { b"..."... }` 形态（每行 4096 字节，
/// 与 fixtures_test.mbt 既有内嵌块口径一致）。
fn print_fn_block(name : String, data : Bytes) -> Unit {
  println("fn \{name}() -> Bytes {")
  let digits : Array[Char] = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f',
  ]
  let total = data.length()
  let chunk = 4096
  let mut off = 0
  while off < total {
    let end = if off + chunk < total { off + chunk } else { total }
    let line : StringBuilder = StringBuilder(capacity=chunk * 4 + 16)
    line.write_string("  b\"")
    for i in off..<end {
      let b = data[i].to_int()
      line.write_string("\\x")
      line.write_char(digits[(b >> 4) & 0xF])
      line.write_char(digits[b & 0xF])
    }
    line.write_string("\"")
    println(line.to_string())
    off = end
  }
  println("}")
}

///|
/// fx-rich manifest 文档：manifest 属性（package / versionCode / versionName /
/// compileSdkVersion）+ uses-sdk + 2 个 uses-permission + application
/// （label / debuggable）+ 2 个 activity（其一 exported + MAIN/LAUNCHER
/// intent-filter）。全部取值为合成值（com.example.rich / Rich Sample 等），
/// 不复用任何真实样本字符串；UTF-8 字符串池。
fn gen_rich_doc() -> @axml.AxmlDoc {
  let android_ns = "http://schemas.android.com/apk/res/android"
  fn attr(
    ns : String?,
    name : String,
    raw_value : String?,
    value_type : @axml.ValueType,
    raw_data : UInt32,
  ) -> @axml.XmlAttribute {
    { ns, name, raw_value, value_type, res0: b'\x00', raw_data, line: 1, }
  }

  fn elem(
    name : String,
    attributes : Array[@axml.XmlAttribute],
    children : Array[Int32],
    parent : Int32?,
  ) -> @axml.XmlNode {
    {
      line: 1,
      ns: None,
      name,
      attributes,
      children,
      parent,
      chunk: @axml.ChunkType::StartElement,
    }
  }

  {
    pool: {
      encoding: @axml.StringEncoding::Utf8,
      strings: [
        "manifest", "uses-sdk", "uses-permission", "application", "activity", "intent-filter",
        "action", "category", android_ns, "package", "versionCode", "versionName",
        "compileSdkVersion", "minSdkVersion", "targetSdkVersion", "label", "debuggable",
        "name", "exported", "com.example.rich", "1.0.0", "Rich Sample", ".RichMain",
        ".Settings", "android.intent.action.MAIN", "android.intent.category.LAUNCHER",
        "android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE",
      ],
      styles: Bytes::make(0, b'\x00'),
    },
    nodes: [
      elem(
        "manifest",
        [
          attr(
            None,
            "package",
            Some("com.example.rich"),
            @axml.ValueType::String,
            0U,
          ),
          attr(None, "versionCode", None, @axml.ValueType::IntDec, 42U),
          attr(None, "versionName", Some("1.0.0"), @axml.ValueType::String, 0U),
          attr(
            Some(android_ns),
            "compileSdkVersion",
            None,
            @axml.ValueType::IntDec,
            35U,
          ),
        ],
        [1, 2, 3, 4],
        None,
      ),
      elem(
        "uses-sdk",
        [
          attr(
            Some(android_ns),
            "minSdkVersion",
            None,
            @axml.ValueType::IntDec,
            21U,
          ),
          attr(
            Some(android_ns),
            "targetSdkVersion",
            None,
            @axml.ValueType::IntDec,
            28U,
          ),
        ],
        [],
        Some(0),
      ),
      elem(
        "uses-permission",
        [
          attr(
            Some(android_ns),
            "name",
            Some("android.permission.INTERNET"),
            @axml.ValueType::String,
            0U,
          ),
        ],
        [],
        Some(0),
      ),
      elem(
        "uses-permission",
        [
          attr(
            Some(android_ns),
            "name",
            Some("android.permission.ACCESS_NETWORK_STATE"),
            @axml.ValueType::String,
            0U,
          ),
        ],
        [],
        Some(0),
      ),
      elem(
        "application",
        [
          attr(
            Some(android_ns),
            "label",
            Some("Rich Sample"),
            @axml.ValueType::String,
            0U,
          ),
          attr(
            Some(android_ns),
            "debuggable",
            None,
            @axml.ValueType::IntBoolean,
            1U,
          ),
        ],
        [5, 9],
        Some(0),
      ),
      elem(
        "activity",
        [
          attr(
            Some(android_ns),
            "name",
            Some(".RichMain"),
            @axml.ValueType::String,
            0U,
          ),
          attr(
            Some(android_ns),
            "exported",
            None,
            @axml.ValueType::IntBoolean,
            1U,
          ),
        ],
        [6],
        Some(4),
      ),
      elem("intent-filter", [], [7, 8], Some(5)),
      elem(
        "action",
        [
          attr(
            Some(android_ns),
            "name",
            Some("android.intent.action.MAIN"),
            @axml.ValueType::String,
            0U,
          ),
        ],
        [],
        Some(6),
      ),
      elem(
        "category",
        [
          attr(
            Some(android_ns),
            "name",
            Some("android.intent.category.LAUNCHER"),
            @axml.ValueType::String,
            0U,
          ),
        ],
        [],
        Some(6),
      ),
      elem(
        "activity",
        [
          attr(
            Some(android_ns),
            "name",
            Some(".Settings"),
            @axml.ValueType::String,
            0U,
          ),
          attr(
            Some(android_ns),
            "exported",
            None,
            @axml.ValueType::IntBoolean,
            0U,
          ),
        ],
        [],
        Some(4),
      ),
    ],
    roots: [0],
    resource_map: [],
  }
}

///|
/// 把规范化文本渲染为 `fn <name>() -> String { "..." }` 金块形态
/// （换行/引号/反斜杠转义，与 fixtures_test.mbt 既有 GOLDEN 块口径一致）。
fn print_string_block(name : String, text : String) -> Unit {
  let sb = StringBuilder(capacity=text.length() + 16)
  sb.write_string("fn \{name}() -> String {\n  \"")
  for c in text {
    match c {
      '\n' => sb.write_string("\\n")
      '"' => sb.write_string("\\\"")
      '\\' => sb.write_string("\\\\")
      _ => sb.write_char(c)
    }
  }
  sb.write_string("\"\n}")
  println(sb.to_string())
}

///|
/// 无符号 32 位小写十六进制（至少 8 位；与测试侧 fx_hex8 同口径）。
fn fx_hex8(v : UInt32) -> String {
  let digits = "0123456789abcdef"
  let mut s = ""
  let mut x = v
  let mut n = 0
  while x != 0U {
    let d = (x & 15U).to_byte().to_int()
    s = digits[d:d + 1].to_owned() + s
    x = x >> 4
    n = n + 1
  }
  while n < 8 {
    s = "0" + s
    n = n + 1
  }
  s
}

///|
/// 有符号十进制（aapt2 对 TYPE_INT_DEC 按有符号渲染）。
fn fx_int_dec(v : UInt32) -> String {
  "\{v.reinterpret_as_int()}"
}

///|
/// 属性值规范化（与 fixtures_test.mbt 测试侧逐字段同口径）。
fn fx_attr_value(a : @axml.XmlAttribute) -> String {
  match a.raw_value {
    Some(v) => v
    None =>
      match a.value_type {
        @axml.ValueType::Null => "@null"
        @axml.ValueType::Reference => "@0x" + fx_hex8(a.raw_data)
        @axml.ValueType::Attribute => "?0x" + fx_hex8(a.raw_data)
        @axml.ValueType::String => ""
        @axml.ValueType::Float => "?float"
        @axml.ValueType::Dimension => "?dim"
        @axml.ValueType::Fraction => "?frac"
        @axml.ValueType::IntDec => fx_int_dec(a.raw_data)
        @axml.ValueType::IntHex => "0x" + fx_hex8(a.raw_data)
        @axml.ValueType::IntBoolean =>
          if a.raw_data == 0U {
            "false"
          } else {
            "true"
          }
        @axml.ValueType::Unknown(_) => "?unknown"
      }
  }
}

///|
fn fx_opt(v : String?) -> String {
  match v {
    Some(s) => s
    None => ""
  }
}

///|
fn fx_attr_str(n : @axml.XmlNode, name : String) -> String? {
  let mut res : String? = None
  let mut found = false
  for a in n.attrs() {
    if a.name == name && !found {
      found = true
      res = Some(fx_attr_value(a))
    }
  }
  res
}

///|
fn fx_attr_raw(n : @axml.XmlNode, name : String) -> String? {
  let mut res : String? = None
  let mut found = false
  for a in n.attrs() {
    if a.name == name && !found {
      found = true
      res = a.raw_value
    }
  }
  res
}

///|
fn fx_join(lines : Array[String]) -> String {
  let mut s = ""
  let mut first = true
  for l in lines {
    if first {
      first = false
    } else {
      s = s + "\n"
    }
    s = s + l
  }
  s + "\n"
}

///|
fn fx_walk(
  doc : @axml.AxmlDoc,
  idx : Int32,
  depth : Int32,
  out : Array[String],
) -> Unit {
  let n = doc.nodes.at(idx)
  match n.chunk {
    @axml.ChunkType::StartElement => {
      out.push("EL|\{depth}|\{fx_opt(n.ns)}|\{n.name}")
      for a in n.attrs() {
        out.push(
          "AT|\{depth}|\{n.name}|\{fx_opt(a.ns)}|\{a.name}|\{fx_attr_value(a)}",
        )
      }
      for c in n.children {
        fx_walk(doc, c, depth + 1, out)
      }
    }
    _ => ()
  }
}

///|
fn fx_canon_tree(doc : @axml.AxmlDoc) -> String {
  let out : Array[String] = []
  for r in doc.roots {
    fx_walk(doc, r, 0, out)
  }
  fx_join(out)
}

///|
fn fx_canon_pool(doc : @axml.AxmlDoc) -> String {
  let out : Array[String] = []
  let n = doc.pool.strings.length()
  out.push("POOL|\{n}")
  let mut i = 0
  while i < n {
    out.push("STR|\{i}|\{doc.pool.strings.at(i)}")
    i = i + 1
  }
  fx_join(out)
}

///|
fn fx_is_launcher(doc : @axml.AxmlDoc, act : @axml.XmlNode) -> Bool {
  let mut main = false
  let mut launcher = false
  for ci in act.children {
    let n = doc.nodes.at(ci)
    if n.name == "intent-filter" {
      for ai in n.children {
        let m = doc.nodes.at(ai)
        let v = fx_attr_str(m, "name")
        if m.name == "action" && v == Some("android.intent.action.MAIN") {
          main = true
        }
        if m.name == "category" && v == Some("android.intent.category.LAUNCHER") {
          launcher = true
        }
      }
    }
  }
  main && launcher
}

///|
fn fx_resolve_activity(pkg : String, raw : String) -> String {
  if raw.has_prefix(".") {
    pkg + raw
  } else if raw.contains(".") {
    raw
  } else {
    pkg + "." + raw
  }
}

///|
fn fx_canon_sem(doc : @axml.AxmlDoc) -> String raise @axml.AxmlError {
  let mut pkg = ""
  let mut vc = ""
  let mut vn = ""
  let mut min_sdk = ""
  let mut tgt_sdk = ""
  let mut label = ""
  let mut has_label = false
  let mut act = ""
  let perms : Array[String] = []
  for e in doc.elements() {
    if e.name == "manifest" && pkg == "" {
      pkg = fx_opt(fx_attr_str(e, "package"))
      vc = fx_opt(fx_attr_str(e, "versionCode"))
      vn = fx_opt(fx_attr_str(e, "versionName"))
    } else if e.name == "uses-sdk" && min_sdk == "" {
      min_sdk = fx_opt(fx_attr_str(e, "minSdkVersion"))
      tgt_sdk = fx_opt(fx_attr_str(e, "targetSdkVersion"))
    } else if e.name == "application" && !has_label {
      match fx_attr_raw(e, "label") {
        Some(v) => {
          label = v
          has_label = true
        }
        None => ()
      }
    } else if e.name == "uses-permission" {
      match fx_attr_str(e, "name") {
        Some(v) => perms.push(v)
        None => ()
      }
    } else if e.name == "activity" && act == "" {
      if fx_is_launcher(doc, e) {
        act = fx_resolve_activity(pkg, fx_opt(fx_attr_str(e, "name")))
      }
    }
  }
  let out : Array[String] = []
  out.push("SEM|package|\{pkg}")
  out.push("SEM|versionCode|\{vc}")
  out.push("SEM|versionName|\{vn}")
  out.push("SEM|minSdk|\{min_sdk}")
  out.push("SEM|targetSdk|\{tgt_sdk}")
  if has_label {
    out.push("SEM|label|\{label}")
  }
  if act != "" {
    out.push("SEM|activity|\{act}")
  }
  for p in perms {
    out.push("SEM|permission|\{p}")
  }
  fx_join(out)
}
