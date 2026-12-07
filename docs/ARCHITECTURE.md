# axml 架构与测试体系

> 文档边界声明：本文件是架构、设计不变量、契约与测试体系的唯一权威来源；逐条验收证据见 `docs/ACCEPTANCE.md`，变更历史见 `docs/CHANGELOG.md`。只引用本仓库内路径；文中数字均为 2026-11-30 本机实测（复验命令见 §7）。

## 1. 定位与正确性

axml 把 Android 二进制 XML（AXML）与 `resources.arsc` 忠实解码为可查询的纯值结构，并在给定表集合内把资源引用解析为可读值。数学形态：

```text
Bytes → (AxmlDoc | ResTable 纯值结构) | 带字节偏移的 Error
(结构, 引用 id [, 表集合, 设备配置, 主题 id]) → (可读值, 解析路径 origin)
```

全部公开函数为纯函数：同字节输入两次解析逐字段相等（`property_test.mbt`「P3: 同字节两次 parse/parse_arsc 逐字段相等」）。错误全部带字节偏移、可恢复、禁止 panic。

能力面：AXML chunk/节点树/typed 属性、UTF-8/UTF-16 严格字符串池、resource map；ARSC 全结构（dense/sparse/offset16/compact/bag/library/config）；Res_value 16 类型渲染（aapt2 风格 `hex_min`/`fixed6`）；qualifier 匹配与最优取值；bag 压平与 `?attr` 主题求值；多表联合解析；动态引用映射视图；AXML 格式级回编 `encode` 与 ARSC 值级回编 `encode_arsc`。

正确性不可约简为 6 条断言，每条均有测试层承载（承载关系见 §6）：

| # | 断言 | 含义 |
|---|---|---|
| A1 | 寻址忠实 | chunk 偏移、字符串索引、节点顺序、属性 typed 值、config 字段与 AOSP `ResourceTypes` 语义一致 |
| A2 | 完整性 fail-closed | 可校验项不一致必被报告（size/headerSize/索引/NUL/严格 UTF/尾随垃圾）；未校验 ≠ 通过；CLI zipmin 不做 CRC-32，只声明「尽力读取」，永不输出容器完整性结论 |
| A3 | 边界纯净 | 只输出声明的纯值类型；不产容器信任结论、不做 manifest 业务风险判断、动态引用不改写、无框架表时 `0x01…` 引用保持原样 |
| A4 | 输入安全 | 任意畸形输入不 panic/不越界/内存有界（attributeCount 先于读取预检；inflate 上限取中央目录 usize、未知退化 1GiB） |
| A5 | 契约稳定 | `pkg.generated.mbti` 只加法；CLI 记录行与退出码 0/1/2 冻结；旧函数语义永不改变 |
| A6 | 平台等价 | wasm 与 native 同输入同输出（同套用例各 176/176，2026-12-07） |

## 2. 设计不变量

1. **API 冻结**：`pkg.generated.mbti` 为冻结基线，只允许纯加法（新 pub fn / 新 struct / 新 enum）；禁止给既有 `pub(all)` struct 加字段。
2. **禁止新增错误变体**：`AxmlError` 8 变体、`ArscError` 12 变体冻结（§4.3 实数表）。解析失败复用既有变体，校验失败用值字段表达；破坏性变更须 ADR + 用户裁决 + CHANGELOG + 主版本四件例外流程。
3. **语义防火墙**：接受原被拒输入属行为变更，走新函数/新选项（`from_qualifiers_ext`、`resolve_attr_value_with_config`、`resolve_attr_value_with_theme`、`ResTableSet`）；旧 API 语义永不改变。
4. **零第三方依赖**：`moon.mod` 无 import；CLI 仅用 moonbitlang/core；`classfile` 仅作设计参照、不纳入构建。
5. **边界**：不导出 trait；不 import 任何其他工作区模块；不做 aapt2 构建期资源编译与打包；不解析 overlay/idmap。跨库归属声明：`resources.arsc` 完整展开归本库，APK 容器模块只产原始字节（归属声明，非链接）。
6. **许可红线**：第三方 APK/.so/模型不入库；许可不明真实样本只允许「仓库外本地路径 + SHA-256 登记 + 显式 SKIPPED」；入库资产用确定性生成器自产或受控自建（账本见 `tests/ASSETS.md`）。
7. **门禁全绿才可合入**：check --deny-warn / build / test / fmt --check / info + 快照 diff（§7）；`#skip`/SKIPPED/退出码 78 不得写成通过。

## 3. 分层与模块地图

依赖方向单向无环：`cmd/main → cmd/cli → 根库 → decode/arsc_decode`；`tools/*` 为独立 executable 包，仅由 `moon run` 使用，不入库公开 API。

| 文件/包 | 职责 |
|---|---|
| `axml.mbt` | AXML 公开类型与导出函数（`parse` 等） |
| `decode.mbt` | 字节读取、严格 UTF-8/UTF-16 解码、字符串池解析（不导出） |
| `encode.mbt` | AXML 格式级回编 `encode` |
| `arsc.mbt` | ARSC 公开类型、查询/解析 API、16 类型格式化 |
| `arsc_decode.mbt` | ARSC chunk 级字节解析（不导出） |
| `arsc_encode.mbt` | ARSC 值级回编 `encode_arsc`（含 `encode_config_bytes`） |
| `arsc_match.mbt` | qualifier 匹配、bag 压平、`?attr` 求值、`--config` 取值 |
| `cmd/cli` | CLI 逻辑核心（库包，公开入口 `cli_run`，L4 E2E 原生承载） |
| `cmd/main` | 仅进程入口：转发 argv、按退出码结束进程 |
| `tools/genconfig` | fx-config/fx-rich fixture 对确定性生成器（executable 包） |
| `tools/check_fixtures` | fixture 双通道一致性门禁（fail-closed，退出码 0/1） |

## 4. 公开 API、降级登记与错误模型

### 4.1 公开 API 概览

- 入口与回编：`parse` / `parse_arsc` / `encode` / `encode_arsc`（`raise AxmlError/ArscError`）。
- 文档访问：`AxmlDoc::{elements, node_at, string_at}`、`XmlNode::attrs`。
- 表查询与格式化：`ResTable::{lookup, lookup_all, lookup_with, find_id, package_by_id, resolve_id, format_value, flatten_bag, eval_theme_attr, library_by_id, dynamic_ref_view}`。
- 引用解析（全部不抛错，降级为 `Unresolved(原因)`）：`resolve_attr_value` / `resolve_attr_value_multi` / `resolve_attr_value_with_config` / `resolve_attr_value_with_theme`。
- 配置：`ResConfig::{from_qualifiers, from_qualifiers_ext, is_default, matches, is_better_than}`。
- 类型面：AXML 侧 `AxmlDoc/XmlNode/XmlAttribute/StringPool/ChunkType/ValueType/StringEncoding`；ARSC 侧 `ResTable/ResPackage/ResTypeSpec/ResTypeConfig/ResEntry/ResEntryValue/ResBag/ResMap/ResLibrary/ResConfig/ResValue/ResDataType/ResTableSet/DynamicRefView/FlattenedBag/ResLookup/ResolvedAttr/ResolveOrigin`。

完整签名以 `pkg.generated.mbti` 为准（`moon info` 生成，禁手工编辑）；变更必须纯加法 + CHANGELOG 登记 + 快照门禁绿。

### 4.2 降级登记 D1–D15（冻结语义）

| # | 能力 | 现状语义 | 归属裁决 |
|---|---|---|---|
| D1 | 动态引用（ResDataType 0x07/0x08） | 旧 API `resolve_id` 恒输出 `(dynamic)` 文本；`resolve_attr_value` 恒 `Unresolved`。**不改写** | 库求值职责（真缺口）；已由 `dynamic_ref_view` 暴露映射事实 |
| D2 | overlayable / policy / staged alias chunk | 按大小跳过，不解析 | 格式级信任归属 APK 容器模块；本库仅做结构跳过 |
| D3 | styles chunk | 保留原始字节，不解析 | 语义未确定，保留原值 |
| D4 | namespace 前缀→URI 映射 | chunk 仅校验字符串引用后跳过，**不记录映射** | 解析侧可用，未暴露 |
| D5 | `from_qualifiers` qualifier 子集 | 不支持 `vNN`（SDK）、`long/round/widecg/hdr`、输入设备族、`b+<lang>[+<region>]` BCP47 | 接受新 token 属行为变更，走新函数 `from_qualifiers_ext` 防火墙 |
| D6 | `resolve_id` 引用链深度 | 深度 > 16 输出 `(too deep)`；路径集命中输出 `(cycle)`（环闭合处 id）；直接自引用 `(self reference)` | 环检测已落地：环判定先于深度上限，`(too deep)` 现在只表示「无环但超过 16 跳」 |
| D7 | CLI zipmin | Store/Deflate，**不做 CRC-32 校验**；inflate 上限退化为 1GiB | 保留为 CLI 便利层，文档声明「尽力读取、不提供容器完整性结论」 |
| D8 | sem 视图 label | 与 tree 视图同源走 `attr_value`：`--resolve` 时解析引用型 label，未开启时保留 `@0x%08x` 原值 | 已落地：sem 不再漏掉引用型 label |
| D9 | 单表 API 无框架表时 `0x01…` 引用 | 保持原样/Unresolved | 非目标边界；多表联合走 `ResTableSet` |
| D10 | ResConfig 构造路径区分 | `from_qualifiers` 构造的 config `size=64`、`raw` 为空字节；解析所得 config `raw`=原始字节 | 恒等式断言须按构造路径区分，不得混用 |
| D11 | overlay/idmap 求值 | 不解析 idmap（AXML/ARSC 之外的第三种二进制格式）；overlayable 可由上层用现有 AXML+sem 组合 | 复核维持不立项（已关闭） |
| D12 | `resources.arsc` 回写 | `encode_arsc(ResTable) -> Bytes raise ArscError` 已交付；sparse/offset16/compact 显式拒绝（`BadTable`），dense 往返语义等价 | 值级回编职责（与 AXML `encode` 同类） |
| D13 | XML 文本→AXML 编译 | 不提供；文本构建继续交给 aapt2/上层工具 | 构建期资源编译非本库职责；裁决不立项（已关闭） |
| D14 | `encode_arsc` 的 `ResConfig` 回写 | 已修复落地：`size < 4` → `BadTable`；`raw.length() >= size` → 取前 `size` 字节原样回写（解析产物 raw 长度恒等于 size，与旧口径一致）；空/短 `raw`（`from_qualifiers` 构造型配置）→ 由 `encode_config_bytes` 按已解码 qualifier 字段序列化 `size` 字节镜像：前 4 字节写 `size`（自描述），按 AOSP `ResTable_config` 偏移写入 mcc/mnc/locale（2 位 ASCII 原样/3 位 15 位压缩，与 `unpack_locale` 对应）/…/localeScript/colorMode，其余零填充；config 镜像在 type chunk 内补齐 4 字节对齐（`entriesStart` 对齐要求，`size` 字段保持真实值）。往返后已解码字段逐字段等价（`raw` 为序列化镜像，不参与语义等价） | 值级回编要求 config 自描述；实证 `arsc_encode_test.mbt` W9-5（含 size=4/63/64/65 边界与 `size<4` 拒绝） |
| D15 | CLI `--config` 的设备配置选值 | 已修复落地：提供 `--config` 时取值主路径走 `resolve_attr_value_with_config`（`lookup_with` qualifier 最优匹配命中优先 → 未命中回退 `lookup` 默认优先 → 再未命中 `Unresolved`）；未提供 `--config` 时继续走旧 `resolve_attr_value`（既有输出逐字节不变）；名字级回退 `resolve_res_ref` 同走 `lookup_with`。库层新公开函数为纯加法（`pkg.generated.mbti` diff 仅 1 行），旧 `resolve_attr_value` 语义冻结 | 实证：库层 `arsc_match_test.mbt` W3 config 2 例 + L4 `cli_e2e_test.mbt` 双配置 4 断言 + `moon run` 端到端（fx-config fixture 对，见 `tests/ASSETS.md` §1；真实 fx-multidex manifest 的 label 为内嵌字面量，非引用，不适用该演示） |

### 4.3 错误模型实数（冻结，不可新增错误变体）

`AxmlError`（8 变体）：

| 变体 | 语义 |
|---|---|
| `UnexpectedEof(Int32)` | 输入在声明长度前耗尽（偏移为被截断项的起始偏移） |
| `BadChunkType(Int32, UInt32)` | chunk 类型非法或位置非法（偏移 + 实际类型） |
| `BadHeaderSize(Int32, Int32)` | headerSize 不符合类型声明（偏移 + 实际值） |
| `BadStringPool(Int32, String)` | 字符串池结构损坏：NUL 缺失、重复池、坏编码等 |
| `InvalidStringIndex(Int32)` | 字符串引用越界 |
| `InvalidNodeIndex(Int32)` | 节点引用越界 |
| `UnsupportedEncoding(String)` | 字符串池标志位不支持（原因详情） |
| `VendorVariant(String)` | 厂商变体布局（原因详情，含偏移与字段值） |

`ArscError`（12 变体）：

| 变体 | 语义 |
|---|---|
| `Eof(Int32)` | ARSC 外层 size 超出输入 |
| `BadChunk(Int32, UInt32)` | chunk 类型/结构损坏 |
| `BadHeader(Int32, Int32)` | chunk 头字段异常（偏移 + 实际值） |
| `BadPool(Int32, String)` | 字符串池语义错误 |
| `BadIndex(Int32)` | 字符串/条目索引越界（ARSC 侧的 InvalidStringIndex 等价） |
| `BadTable(Int32, String)` | 表级结构损坏（继承包、type chunk 边界等） |
| `BadQualifier(String)` | qualifier token 不支持 |
| `BagNotComplex(UInt32)` | 目标条目存在但非 bag（Simple 值）或目标不存在 |
| `BagMissingParent(UInt32)` | bag parent 链中某 parent id 在表中不存在（根 id 为 Complex） |
| `BagCycle(UInt32)` | bag parent 链成环 |
| `AttrMissing(UInt32)` | `?attr` 主题 id 不存在 |
| `AttrCycle(UInt32)` | `?attr` 主题链成环 |

20 个变体全部有显式断言用例（错误簿记 20/20，双向核对见 §6）。

### 4.4 CLI 记录行与退出码（冻结契约）

记录行：`EL|depth|ns|name`、`AT|depth|elem|ns|name|value`、`SEM|key|value`、`POOL|count`、`STR|i|text`（完整规范化口径见 `tests/ASSETS.md` §3；`--json` 为单行 JSON）。

退出码：0=成功；1=解析或 I/O 错误；2=用法错误（`--arsc` 缺 `--resolve`、`--resolve` 无表、`--entry` 对非 ZIP 输入、`--config` 缺 `--resolve` 等均为 2）。

## 5. 关键口径

- **AXML chunk**：外层 type/headerSize/size fail-closed（size 短于输入报尾随垃圾、长于输入立即报截断）；重复字符串池拒绝；节点 chunk 必须在池后；node 头固定 16；attributeCount 先于读取预检；结束标签名称/命名空间匹配校验；未闭合元素报错；未知 chunk 按 headerSize/size 跳过；厂商变体布局（attributeStart/attributeSize < 20）报 `VendorVariant`。
- **字符串池**：UTF-8/UTF-16 严格解码（拒绝过长编码、代理项码点、超 U+10FFFF、坏续延字节、孤立代理、缺 NUL 终止符）；支持 8/16 位扩展长度前缀；styles 保留原始字节不解析（D3）。
- **resource map**：解析为 `Array[UInt32]`；namespace chunk 仅校验字符串引用后跳过，不记录 prefix→URI 映射（D4）。
- **qualifier 匹配**：`from_qualifiers` 支持 mcc/mnc/语言码/rXX/rNNN/sw·w·hdp/port/land/night/notnight/car/desk/television/appliance/watch/dpi 族；`from_qualifiers_ext` 增 `vNN`/`long`/`round`/`widecg`/`highdr`/输入设备族/`b+` BCP47；未知 token 报 `BadQualifier`。`matches`/`is_better_than` 按 AOSP 优先级顺序子集；`--config` 取值主路径见 D15。
- **bag 压平与 `?attr` 主题求值**：`flatten_bag`/`eval_theme_attr` 带 visited 集环检测（`BagCycle`/`AttrCycle`），parent 缺失报 `BagMissingParent`；`resolve_attr_value_with_theme` 把求值错误全部捕获降级为 `Unresolved(原因)`，保持不抛错契约。
- **引用链边界**：`resolve_id` / `resolve_id_with_config_depth` 带路径集环检测——路径上重复出现同一 id 即报 `@0x%08x (cycle)`（环闭合处 id），直接自引用仍报 `(self reference)`；环判定先于深度上限，无环但超过 16 跳才报 `(too deep)`。两条路径与 `flatten_bag` / `eval_theme_attr` 的 visited 集语义同构。
- **回编**：`encode`（AXML 格式级）重建字符串池（保留编码与顺序）、resource map、元素/属性/CDATA；不重建 namespace 声明 chunk（`AxmlDoc` 不保留前缀与声明位置）；样式块/厂商变体显式拒绝（`VendorVariant`），不静默丢信息；往返律 `parse(encode(doc))` ≡ 规范化 `doc`。`encode_arsc`（ARSC 值级）默认 dense 布局写出口径；sparse/offset16/compact 显式拒绝（`BadTable`）；往返律 `parse_arsc(encode_arsc(t))` ≡ normalize(t)，不保证与 aapt2 字节一致；config 回写见 D14。
- **黄金规范化口径**：hex 渲染用 `hex_min` 最小宽度语义（高位非零输出更多数位）；定点 `fixed6` 六位；fraction **不乘 100**（与 aapt2 dump 一致）；动态引用保持 `(dynamic)`/`Unresolved`；引用链成环输出 `(cycle)`、无环超深输出 `(too deep)`。
- **LF 教训一句**：`.gitattributes`（`* text=auto eol=lf`）锁定文本一律 LF——2026-11-27 曾因 Windows 检出 CRLF 使 `tests/cli-golden/` 22 个基线逐字节比较误红（commit d7288b2 修复，非代码缺陷）。

## 6. 测试体系

分层（L0–L5 + R）：

| 层 | 内容 | 载体 |
|---|---|---|
| L0 | 单元与程序化 fixture（每个 pub fn 行为样例） | `axml_test.mbt`、`arsc_test.mbt`、`arsc_match_test.mbt`、`arsc_wbtest.mbt`、`axml_wbtest.mbt` 等 |
| L1 | 性质与变异（截断扫描/位翻转/变异/边界值） | `fuzz_test.mbt`、`property_test.mbt` |
| L2 | 受控黄金差分（入库 fixture + 逐字段黄金） | `fixtures_test.mbt` |
| L3 | 外部 oracle 差分（aapt2，本地可选，SKIPPED 纪律，未立项） | 仓库外，不计入通过 |
| L4 | CLI 场景 E2E（退出码矩阵 + 记录行冻结） | `cmd/cli/cli_e2e_test.mbt` 18 例 + `cmd/cli/cli_golden_test.mbt` 22 基线 |
| L5 | 元契约门禁（快照/错误簿记/双目标等价/变异自检） | CI 与本地命令（§7） |
| R | 真实样本本地 runner（仓库外路径 + SHA-256 门禁 + 显式 SKIPPED） | 未启用（真机用例 `#skip` 保留） |

fixture 体系（12 文件，账本见 `tests/ASSETS.md` §1）：base 对与 `tvshell-debug.resources.arsc`（受控自建，后两者同字节）；fx-multidex 对（官方工具链自产）；fx-config 对 + `fx-rich.AndroidManifest.xml`（`tools/genconfig` 程序化确定性生成，经 `@axml.encode`/`@axml.encode_arsc` 回编）；`framework-res.AndroidManifest.xml`（AOSP，Apache-2.0）；3 个 edge-* 畸形派生物（仅哈希登记）。

双通道一致性：回归主力依赖测试文件内嵌字节常量；`tools/check_fixtures` 执行 fail-closed 三链校验（文件存在 + SHA-256 实测一致、内嵌块逐字节一致、内嵌块反向登记完备），2026-11-30 实测 `registered=12 embedded=9 failures=0`；CI Gate 3b 执行。

恒等式（语义契约）：`resolve_attr_value` 全路径不抛错（origin ∈ {FromId, FromName, Literal, Unresolved}）；动态引用恒 `Unresolved`/`(dynamic)`；无框架表时 `0x01…` 保持原样；配置构造恒等式（`from_qualifiers` 产物 `size=64`、`raw` 空 vs 解析所得 `raw`=原始字节，按构造路径区分，见 D10）；防火墙恒等式（新函数合入后旧函数既有用例零改动绿，`property_test.mbt`「P10: 新增函数防火墙律」）；zipmin 诚实恒等式（CLI 输出无任何「CRC 通过/容器完好」类结论字段）。

显式 `#skip` 3 条（永不计入通过）：

| 用例 | 原因 |
|---|---|
| `fixtures_malformed_test.mbt`「axml malformed: checksum 污染 [SKIPPED: AXML 无 checksum 字段]」 | AXML 无 checksum 字段（N/A），完整性由结构校验承担 |
| `fixtures_test.mbt`「golden axml tree framework-res [SKIPPED: tree/pool 黄金过大未登记]」 | 规范化黄金体积过大未内嵌；sem 差分已启用 |
| `fixtures_test.mbt`「axml L3 device [SKIPPED: 本轮不执行真机测试]」 | 需真机 + adb 样本；R runner 启用条件 |

当前计数（2026-12-07 实测）：`moon test` wasm/native 各 **176/176**（failed 0，同套用例）+ 3 `#skip`；L1 截断扫描 9188（fixture）+ 343（W8/W9 编码产物）例、位翻转 564 例、变异 1050 例；错误变体簿记 20/20。

## 7. 构建、CI 与复验入口

CI（`.github/workflows/ci.yml`，官方 latest 工具链策略——安装完整性校验替代精确版本断言，版本漂移由门禁暴露）：

- five-gates（顺序执行，任一非 0 即失败）：Gate 1 `moon check --deny-warn` → Gate 2 `moon build` → Gate 3 `moon test` → **Gate 3b `moon run tools/check_fixtures`** → Gate 4 `moon fmt --check` → Gate 5 `moon info` + 快照 diff（范围：`pkg.generated.mbti`、`cmd/main/`、`cmd/cli/`、`tools/check_fixtures/`、`tools/genconfig/` 共 5 个快照）。
- 独立 job l5-dual-target：`moon test --target native` 复跑同一套用例（wasm/native 等价）。
- 云端 five-gates 与 l5-dual-target 近期全绿（run 记录见 `docs/ACCEPTANCE.md`）。

本地复验命令（仓库根目录；2026-11-30 本机全部 EXIT 0）：

```powershell
moon check --deny-warn
moon build
moon test                    # 176/176 + 3 #skip（wasm）
moon test --target native    # 176/176 + 3 #skip（native）
moon run tools/check_fixtures   # registered=12 embedded=9 failures=0
moon fmt --check
moon info
git diff --exit-code -- pkg.generated.mbti cmd/main/pkg.generated.mbti cmd/cli/pkg.generated.mbti tools/check_fixtures/pkg.generated.mbti tools/genconfig/pkg.generated.mbti
```

## 8. 文档与维护规则

| 文档 | 职责 |
|---|---|
| `docs/ARCHITECTURE.md`（本文件） | 架构、设计不变量、契约与测试体系唯一来源 |
| `docs/ACCEPTANCE.md` | 验收逐条自证（R0–R9）、发布与冻结留痕 |
| `docs/CHANGELOG.md` | 每次变更簿记（日期 / 范围 / API 快照 / 测试增量 / 门禁） |
| `tests/ASSETS.md` | fixture 哈希与许可账本、黄金规范化口径 |
| `README.md` / `README.mbt.md` / `NOTICE` / `LICENSE` | 对外说明、包页指针、第三方归属、许可 |

维护规则：

1. 新增 pub API ⇒ 同提交附 L0 样例（必要时 L1 性质）+ CHANGELOG 登记 + `.mbti` 纯加法 diff；无测试的 API 不合入。
2. 新增解析路径 ⇒ 必须进入畸形/截断语料，且只允许既有错误变体，不允许 panic。
3. fixture 哈希变更 ⇒ `tests/ASSETS.md`、内嵌副本与黄金记录同提交更新；`tools/check_fixtures` 红即停。
4. 任何「通过」表述须可复验：命令 + 日期 + 计数；`SKIPPED`/`#skip` 永远单列，不冒充通过。
5. 本文件与源码注释中的路径必须指向仓库内真实存在的文件；文档之间不引用仓库外材料。
