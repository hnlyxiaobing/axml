# axml · 二进制 XML 与资源表解析

> 文档边界声明：本文件是仓库对外入口说明；模块划分、设计不变量与测试体系见 `docs/ARCHITECTURE.md`，验收逐条自证与发布记录见 `docs/ACCEPTANCE.md`。

目标：把 Android 二进制 XML（AXML）与 `resources.arsc` 解析成可读的节点树、属性、字符串池与资源引用值，并提供格式级回编（`encode` / `encode_arsc`），支撑 APK 逆向分析「解析→查询→修改→回编」工作流。纯值 API、零第三方依赖，wasm/native 双目标运行同一套测试。错误模型带字节偏移、fail-closed：截断/畸形输入必报错，不 panic。

## 能做什么

- AXML chunk（字符串池 / resource map / namespace / start-end element）解析与 tree / sem / pool 三种视图
- AXML 格式级回编 `encode`（字符串池 / resource map / 元素 / 属性 / CDATA，语义往返）
- `resources.arsc` 全链：package / typeSpec / type entry / 字符串池，bag 压平，`?attr` 主题求值
- `resources.arsc` 值级回编 `encode_arsc`（dense 布局语义往返；sparse/offset16/compact 显式拒绝）
- qualifier 匹配与 aapt2 式最优匹配；引用链深度上限 + 路径集环检测（引用链 / bag / attr 链均判环）
- `--config` 设备限定符取值（`from_qualifiers_ext` + `resolve_attr_value_with_config`）
- 主题感知联合解析（`resolve_attr_value_with_theme` / `eval_theme_attr`）
- 动态引用映射视图（`dynamic_ref_view`，暴露映射事实、不改写）
- 多表联合解析（`ResTableSet` + `resolve_attr_value_multi`，框架表由调用方提供）
- CLI：`dump`（`--view tree|sem|pool` / `--entry` / `--resolve` / `--arsc` / `--config` / `--json`），APK 直读

## 不做什么

- 不做 aapt2 的构建期资源编译与打包（含 XML 文本→AXML 编译）
- 不解析 overlay/idmap（idmap 属 AXML/ARSC 之外的第三种二进制格式）
- 不解析框架资源：`0x01…` 引用在无框架资源表时保持原样（多表联合需调用方提供框架表）
- 不提供容器完整性结论（CLI 内 zipmin 不做 CRC-32，只声明「尽力读取」）
- 不导出 trait；不 import 任何其他工作区模块

## 安装

作为库（MoonBit 包管理器）：

```bash
moon add hnlyxiaobing/axml@0.1.4
```

- 要求工具链 `moonc >= 1.0.0-rc1`。
- 零第三方依赖：`moon add` 后自动解析，无需 `moon update`（仓库 CI 亦不执行 `moon update`）。
- `moon add` 只安装库，**不**安装 CLI 可执行文件。

安装后在包内直接以 `@axml.` 调用（公开签名以 `pkg.generated.mbti` 为准）：

```mbt
let doc = @axml.parse(axml_bytes)          // AXML → 节点树 / 字符串池 / typed 属性
let table = @axml.parse_arsc(arsc_bytes)   // resources.arsc → 可查询资源表
let resolved = @axml.resolve_attr_value(doc, table, attr)   // 引用 → 可读值 + origin
```

从源码运行 CLI：

```bash
git clone https://github.com/hnlyxiaobing/axml && cd axml
moon run cmd/main --target native -- dump <apk|axml> [选项]
```

`--target native` 需要本机 C 工具链；本包默认目标为 wasm（`preferred_target = "wasm"`）。

## 五分钟上手（可复现示例）

在仓库根目录执行（2026-11-30 本机实跑，EXIT 0）：

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-config.AndroidManifest.xml \
  --resolve --arsc tests/fixtures/fx-config.resources.arsc --config zh
```

```text
EL|0||manifest
EL|1||application
AT|1|application|http://schemas.android.com/apk/res/android|label|Fx 多维
```

去掉 `--config zh` 时同一命令输出 label 为 `Fx Multidex`（默认配置优先），EXIT 0。（fx-config fixture 对由 `tools/genconfig` 确定性生成，账本见 `tests/ASSETS.md` §1。）

## 命令行与验证

- 记录行契约：`EL|depth|ns|name`、`AT|depth|elem|ns|name|value`、`SEM|key|value`、`POOL|count`、`STR|i|text`（完整规范化口径见 `tests/ASSETS.md` §3）。
- 退出码：0=成功；1=解析或 I/O 错误；2=用法错误。
- `--view tree`（默认）输出元素树与 typed 属性；`--view sem` 输出 package/versionCode/versionName/minSdk/targetSdk/label/activity/exported/permission 等语义字段（label 与 tree 视图同源解析，`--resolve` 时还原引用型 label；exported 按 AOSP 默认规则列导出组件（显式 `android:exported` 优先；缺省时 activity/service/receiver 看是否声明 intent-filter，provider 看 targetSdkVersion 是否 < 17））；`--view pool` 输出字符串池计数与内容。
- `--entry <name>` 指定 APK 内条目（默认 AndroidManifest.xml）；`--resolve --arsc <file>` 把资源引用解析为可读值；`--config <qualifiers>` 按设备限定符最优匹配取值（仅与 `--resolve` 同用）；`--json` 输出单行 JSON（stdout），错误信息一律走 stderr。
- APK 直读：对 `.apk` 输入自动取清单条目，输出与裸 AXML dump 一致；CLI 不做 CRC 校验、不输出容器完整性结论。
- L4 CLI 场景 E2E：`cmd/cli/cli_e2e_test.mbt` 在 `moon test` 内原生承载（18 例，退出码 0/1/2 矩阵 + 记录行冻结 + APK 直读）；字节冻结基线 `tests/cli-golden/`（22 场景）由 `cmd/cli/cli_golden_test.mbt` 逐字节比较。
- fixture 一致性门禁：`moon run tools/check_fixtures`（SHA-256 + 内嵌块逐字节 + 反向登记，fail-closed）。

## 测试与持续集成

- 常驻：`moon test` 176/176（2026-12-07 实测；wasm 与 native 同套用例，各 176/176）+ 3 个显式 `#skip`（清单与等价覆盖见 `docs/ACCEPTANCE.md` §3）。
- 五门禁本机复验全部 EXIT 0（check --deny-warn / build / test / fmt --check / info + 快照 diff）；复验命令见 `docs/ARCHITECTURE.md` §7。
- CI（`.github/workflows/ci.yml`）：five-gates（check --deny-warn → build → test → `moon run tools/check_fixtures` → fmt --check → info + 快照 diff）+ 独立 job l5-dual-target（`moon test --target native`）；工具链跟随官方 latest。
- 云端 GitHub Actions 上 five-gates 与 l5-dual-target 近期全绿（run 记录见 `docs/ACCEPTANCE.md`）。
- 复验：`moon clean` 后按 `docs/ARCHITECTURE.md` §7 命令块串行执行，即可得到上文计数。
- 实测记录、命令与日期见 `docs/ACCEPTANCE.md`；测试体系全貌见 `docs/ARCHITECTURE.md` §6。

## 发布

发布到 mooncakes.io：`hnlyxiaobing/axml@0.1.4`（安装见上文）。上一版 0.1.3 保持可用，0.1.2 / 0.1.1 亦可用，0.1.0 已弃用。发布记录与资产处置见 `docs/ACCEPTANCE.md` §5。

---

许可：Apache-2.0（见 `LICENSE`；分发归属见 `NOTICE`）。仓库：https://github.com/hnlyxiaobing/axml
