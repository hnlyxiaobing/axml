# hnlyxiaobing/axml

把 Android 二进制 XML（AXML）与 `resources.arsc` 解析成可读的节点树、属性、字符串池与资源引用值，并提供格式级回编（AXML / ARSC 值级）。

- 解析：AXML chunk、字符串池、resource map、命名空间、元素与属性，支持 tree / sem / pool 三种视图
- 资源表：`resources.arsc` 的 package / typeSpec / type entry / 字符串池，bag 压平，`?attr` 主题求值
- 解析辅助：qualifier 最优匹配、`ResTableSet` 多表联合解析、`--config` 设备限定符取值
- 回编：`encode` 生成 AXML、`encode_arsc` 生成 `resources.arsc`（值级语义往返）
- 零第三方依赖；`preferred_target = wasm`，wasm/native 双目标运行同一套测试

## 安装

作为库（MoonBit 包管理器）：

```bash
moon add hnlyxiaobing/axml
```

`moon add` 后 `moon check` 会自动解析依赖；本包零第三方依赖，无额外安装步骤。
注意：`moon add` 只安装库，**不会**安装命令行程序——CLI 需从源码运行（见下节）。

## 快速开始

库调用示例（`moon add` 后可用；省略了 `main`）：

```mbt nocheck
///|
fn dump_names(raw : Bytes) -> Unit raise {
  let doc = @axml.parse(raw)
  for node in doc.elements() {
    guard node.chunk is StartElement else { continue }
    println(node.name)
    for attr in node.attrs() {
      println("\{attr.name} = \{attr.raw_value.unwrap_or("")}")
    }
  }
}

///|
fn resolve_label(raw_axml : Bytes, raw_arsc : Bytes) -> Unit raise {
  let doc = @axml.parse(raw_axml)
  let table = @axml.parse_arsc(raw_arsc)
  for node in doc.elements() {
    for attr in node.attrs() {
      let resolved = @axml.resolve_attr_value(doc, table, attr)
      println("\{attr.name} -> \{resolved}")
    }
  }
}
```

## 命令行

需源码检出本仓库（`moon add` 仅安装库）；以下命令在仓库根目录执行，输出为 2026-11-30 本机实跑：

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-config.AndroidManifest.xml \
  --view sem --resolve --arsc tests/fixtures/fx-config.resources.arsc
```

```text
SEM|package|
SEM|versionCode|
SEM|versionName|
SEM|minSdk|
SEM|targetSdk|
```

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-config.AndroidManifest.xml \
  --json --resolve --config zh-rCN-sw600dp --arsc tests/fixtures/fx-config.resources.arsc
```

```json
{"tool":"axml-cli","file":"tests/fixtures/fx-config.AndroidManifest.xml","view":"tree","nodes":[{"ns":"","name":"manifest","attributes":[],"children":[{"ns":"","name":"application","attributes":[{"ns":"http://schemas.android.com/apk/res/android","name":"label","value":"Fx 多维","value_type":"Reference"}],"children":[]}]}]}
```

`--config` 仅与 `--resolve` 同用；`--config` 命中 zh 配置时 `label` 取 `Fx 多维`。

## 链接

- 完整说明（能力边界、公开 API、验证、风险）：仓库 `README.md`
- 公开签名以 `pkg.generated.mbti` 为准
- 归属与第三方声明：仓库 `NOTICE`
- 许可：Apache-2.0
