# axml · 验收自证清单（ACCEPTANCE）

> 文档边界声明：本文件只引用本仓库内路径；所有数字均附命令与日期（以 2026-12-07 本机实测为准）；发布与云端 CI 的最终提交号/run 号/包哈希已于 2026-12-07 回填完毕。

## 1. 逐条验收自证（R0–R9）

| # | 要求（原文） | 仓库内证据 | 复现方式 | 判定 |
|---|---|---|---|---|
| R0 | 审核通过者无需提交表格，持续开发并上传 GitHub | `docs/CHANGELOG.md`：W1–W9 工作包与 2026-11-30 验收整改全过程登记；GitHub 仓库持续提交 | 查看仓库提交历史与 `docs/CHANGELOG.md` | 符合 |
| R1 | MoonBit 为主要实现语言，moonc ≥ 1.0.0-rc1 | `moon.mod` + 全仓库 `.mbt` 源码；实测 `moonc v1.0.0-rc1+3c0520448`（2026-11-26） | `moon version --all`（输出见 §4） | 符合 |
| R2 | GitHub 仓库公开可访问、提交记录清晰 | https://github.com/hnlyxiaobing/axml：public、master 分支、MoonBit 语言、Apache-2.0 | 浏览器访问 / `git log` | 符合 |
| R3 | 源码结构清晰、完成立项声明的核心功能 | 模块地图与分层见 `docs/ARCHITECTURE.md` §3；核心功能兑现见本文 §2 | 阅读源码结构与 `docs/ARCHITECTURE.md` | 符合 |
| R4 | README 说明项目目标、安装方式、使用方法、示例并保证可复现 | `README.md`：目标 / 安装 / 五分钟上手（可复现示例）/ 命令行与验证 | 照抄 `README.md` 示例执行，EXIT 0（输出见 §2） | 符合 |
| R5 | 使用持续集成工具且覆盖检查、构建、测试 | `.github/workflows/ci.yml`：five-gates + Gate 3b + l5-dual-target（native 复跑同套用例） | GitHub Actions 云端运行（run 记录见 §4） | 符合 |
| R6 | 至少提供一个可运行示例或最小样例 | `README.md` 五分钟上手：fx-config fixture 对（`tools/genconfig` 确定性生成，账本见 `tests/ASSETS.md` §1） | 照抄命令，EXIT 0 | 符合 |
| R7 | 提供覆盖核心功能路径的完整测试 | `docs/ARCHITECTURE.md` §6：L0–L5 分层、176/176 + 3 `#skip`（本文 §3） | `moon test`（wasm/native 同套用例） | 符合 |
| R8 | 发布到 mooncakes.io | `hnlyxiaobing/axml@0.1.4`（发布记录见 §5） | `moon add hnlyxiaobing/axml@0.1.4` | 符合 |
| R9 | 使用 OSI 认可的开源许可证，参考/移植需符合原许可证 | `LICENSE`（Apache-2.0，版权行 `Copyright 2026 hnlyxiaobing`）；`NOTICE`（AOSP `ResourceTypes.h`/`LoadedArsc.cpp` 规范参照归属 Apache-2.0、apktool 行为参照无代码拷贝）；fixture 逐类归属见 `tests/ASSETS.md` §1 | 阅读 `LICENSE` / `NOTICE` | 符合 |

判定口径：每条要求的证据、复现命令与结论全部落在仓库内；数字以 2026-12-07 实测为准。

## 2. 预期使用场景与核心能力兑现

预期使用场景：

- ① APK 逆向分析：`parse` 得到 AXML 节点树/字符串池/typed 属性，tree/sem/pool 三视图可读输出。
- ② 资源引用解析：`parse_arsc` + `resolve_attr_value*` 把 `@string/…`、`?attr/…` 解析为可读值与解析路径（origin）。
- ③ 修改后回编：`encode`/`encode_arsc` 完成「解析→修改→回编→再解析」闭环，往返律闭合。
- ④ 设备配置感知：CLI `--config` 按 qualifier 最优匹配取值（`--config zh` → `Fx 多维`，缺省 → `Fx Multidex`）。
- ⑤ manifest 语义提取：sem 视图输出 package/versionCode/versionName/minSdk/targetSdk/label/activity/exported/permission 等字段；label 与 tree 视图同源解析（`--resolve` 时还原引用型 label），exported 列出导出组件。

核心能力兑现（含加分项）：

| 能力 | 状态 | 证据 |
|---|---|---|
| AXML 解析（tree/sem/pool 三视图） | 已交付 | `parse`（`axml.mbt`）、`cmd/cli/cli_e2e_test.mbt` 18 例、`tests/cli-golden/` 22 场景字节冻结 |
| 字符串池 / resource map / 命名空间 | 已交付 | `axml_test.mbt`、`fixtures_test.mbt` golden |
| `resources.arsc` 全链（package/typeSpec/entry/池） | 已交付 | `arsc_test.mbt`、`arsc_match_test.mbt` |
| qualifier 匹配与 aapt2 式最优匹配 | 已交付 | `arsc_match.mbt`、`ResConfig::is_better_than` |
| bag 压平与 `?attr` 主题求值 | 已交付 | `flatten_bag`、`eval_theme_attr`、`resolve_attr_value_with_theme` |
| 引用链深度上限 + 环检测（引用链 / bag / attr） | 已交付 | 引用链路径集环检测（`arsc.mbt` / `arsc_match.mbt`，`arsc_cycle_test.mbt`）；`BagCycle`/`AttrCycle` 错误簿记（20/20） |
| 多表联合解析 | 已交付 | `ResTableSet`、`resolve_attr_value_multi` |
| `--config` 设备限定符取值 | 已交付 | `from_qualifiers_ext`、`resolve_attr_value_with_config`、CLI `--config`（`README.md` 示例） |
| AXML 格式级回编 `encode` | 已交付（超申报基线） | `encode_fixtures_test.mbt` 语义往返 |
| ARSC 值级回编 `encode_arsc` | 已交付（超申报基线） | `arsc_encode_test.mbt` W9 往返 |
| 动态引用视图 | 已交付 | `dynamic_ref_view`（`arsc.mbt`） |
| manifest 语义提取（sem 视图） | 已交付 | `cmd/cli/render.mbt` sem 字段 + `cli_e2e_test.mbt` SEM 记录行冻结；引用型 label 与导出组件见 `cli_e2e_test.mbt`「L4 sem」两例 |
| APK 直读（zipmin 宽松读取） | 已交付 | `cmd/cli/zipmin.mbt` + `cli_e2e_test.mbt`「APK 直读 == 裸 dump」 |
| L4 CLI 契约自动化 + 字节冻结 | 已交付 | `cmd/cli/cli_e2e_test.mbt` 18 例 + `cmd/cli/cli_golden_test.mbt` 22 基线 |
| L1 模糊（截断/位翻转/变异） | 已交付 | `fuzz_test.mbt` |
| 性质测试（确定性/配置退化/渲染一致/防火墙） | 已交付 | `property_test.mbt` |

示例（2026-11-30 本机实跑，EXIT 0）：

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-config.AndroidManifest.xml \
  --resolve --arsc tests/fixtures/fx-config.resources.arsc --config zh
```

```text
EL|0||manifest
EL|1||application
AT|1|application|http://schemas.android.com/apk/res/android|label|Fx 多维
```

去掉 `--config zh` 时同一命令输出 label 为 `Fx Multidex`（默认配置优先），EXIT 0。该示例同时兑现 R4（README 可复现）与 R6（可运行示例）两条要求。

## 3. 测试口径

常驻通过（2026-11-30 实测，命令见 `docs/ARCHITECTURE.md` §7）：

- `moon test`：Total tests 176, passed 176, failed 0（+ 3 个显式 `#skip`，2026-12-07 实测）；`moon test --target native` 同套用例 176/176。
- 五门禁全部 EXIT 0：`moon check --deny-warn` / `moon build` / `moon test` / `moon fmt --check` / `moon info` + 快照 diff（5 个 `pkg.generated.mbti` 零 diff）。
- 双通道门禁：`moon run tools/check_fixtures` → `registered=12 embedded=9 failures=0`，EXIT 0。
- 常驻计数同时由 CI 云端复跑（five-gates wasm 后端 + l5-dual-target native 后端，同套用例）。
- T-W2-3 门禁为 fail-closed：篡改 `arsc_test.mbt` 内嵌块 1 字节 → `failures=1`、EXIT 1（2026-11-30 红→绿实证）；还原后复绿。
- T-W3-4 冻结基线（`tests/cli-golden/` 22 场景）包含在 `moon test` 内（`cmd/cli/cli_golden_test.mbt` 逐字节比较）；基线缺失时落盘并判失败，恒 fail-closed。

显式 `#skip` 3 条（永不计入通过）及等价覆盖：

- `fixtures_malformed_test.mbt`「axml malformed: checksum 污染 [SKIPPED: AXML 无 checksum 字段]」——AXML 无 checksum 字段（N/A），完整性由结构校验（chunk size/索引/NUL/严格 UTF）承担。
- `fixtures_test.mbt`「golden axml tree framework-res [SKIPPED: tree/pool 黄金过大未登记]」——sem 差分已启用（`fixtures_test.mbt`「golden axml sem framework-res」）。
- `fixtures_test.mbt`「axml L3 device [SKIPPED: 本轮不执行真机测试]」——需真机 + adb 样本；R runner 启用条件。

等价覆盖：L1 截断扫描 9188 + 343 例、位翻转 564 例、变异 1050 例（`fuzz_test.mbt`，确定性无 panic + 错误属声明集合）；性质测试 P3/P4/P6/P10（`property_test.mbt`）；错误变体簿记 20/20。
- 测试分布（`moon test` 原生承载）：库层单测/白盒 6 文件、fixture 黄金 2 文件、性质与模糊 2 文件、L4 CLI E2E 18 例、门禁自测 4 例。
- 计数纪律：`#skip`/SKIPPED 永不计入通过；「通过」表述须附命令 + 日期 + 计数。

外部 oracle：aapt2 差分（L3）与真机 R runner 为可选人工验证，未立项，不计入通过。

## 4. 工具链留痕

`moon version --all`（2026-11-30 本机实测）：

```text
moon 0.1.20261126 (ccd306a 2026-11-26)
moonc v1.0.0-rc1+3c0520448 (2026-11-26)
moonrun 0.1.20261126 (ccd306a 2026-11-26)
```

CI 工具链策略：官方 latest（`cli.moonbitlang.com` 仅提供 latest/nightly，版本化产物 403；安装完整性校验替代精确版本断言，见 `.github/workflows/ci.yml` 注释）。云端 five-gates 与 l5-dual-target（native `moon test`）在发布源提交 `0e2f87b` 上均为 success：`https://github.com/hnlyxiaobing/axml/actions/runs/47790878767`（master，conclusion success）、`https://github.com/hnlyxiaobing/axml/actions/runs/47790887271`（tag `v0.1.4`，conclusion success），均为 2026-12-07。

- 本机门禁留痕：`moon fmt --check` EXIT 0（5 包 37 任务）；其余门禁结果与命令见 §3 与 `docs/ARCHITECTURE.md` §7。

## 5. 发布、资产处置与冻结留痕

| 项 | 记录 |
|---|---|
| 版本 | `hnlyxiaobing/axml@0.1.4` |
| 发布源提交 | `0e2f87bc04be7c839abdac14f054bc5108874392`（`chore(release): bump version to 0.1.4`） |
| git tag | `v0.1.4`（annotated，tag 对象 `2c275c6bfa721f790b751c17ac9a430c26a4c9f2` → 发布源；本仓库第四个 git tag） |
| 发布包 SHA-256 | `786dea903d8d2496291f16c998b13cbcfad9ff7006d6a3ed74b72e804a544440`（85 文件 / 282,309 B；GET `https://download.mooncakes.io/user/hnlyxiaobing/axml/0.1.4.zip` → HTTP 200，下载包 SHA-256 与本地 `moon publish` 产物一致） |
| 冷检出复核 | 干净临时项目 `moon add hnlyxiaobing/axml@0.1.4` 解析到 0.1.4，EXIT 0；`moon check` EXIT 0；包内含 `docs/ARCHITECTURE.md` / `docs/ACCEPTANCE.md` / `docs/CHANGELOG.md` / `tests/ASSETS.md` / `NOTICE` / `LICENSE` / `README.md` 与新增 `arsc_cycle_test.mbt`，无已删文档与临时产物 |
| 冻结记录 | 发布源始终为标签 `v0.1.4` / commit `0e2f87b`；本文件所在提交为纯留痕回填提交；`git rev-parse HEAD` == `git rev-parse origin/master`；`git status --short` 为空；云端 `five-gates` 与 `l5-dual-target` 在 `0e2f87b` 上全绿（run 见 §4） |

- 上一版 0.1.3 保持可用，0.1.2 / 0.1.1 亦可用；0.1.0 已弃用（曾随包分发未清权样本 `tvshell-debug.AndroidManifest.xml`；22 次公开下载无法收回，已在 `NOTICE` 与 `docs/CHANGELOG.md` 如实披露）。
- 上一版 0.1.3 发布复核（2026-11-30）：`moon publish` EXIT 0（Server 200 OK）；发布包 84 文件 / 276,179 B，SHA-256 `4eccdd506f54c21e6c28f9d31781ddcf77c0ec47d6ddad2f88de13edf0728fa5`，对应代码提交 `887e5ba`（tag `v0.1.3`）；下载包与本地产物 SHA-256 一致，隔离目录 `moon add hnlyxiaobing/axml@0.1.3` 解析到 0.1.3（EXIT 0）。
- 上一版 0.1.1 发布复核（2026-11-30）：`moon publish` EXIT 0（Server 200 OK）；发布包 SHA-256 `9b11f6598a659767d4dbdaa5192a737e4d0a1a095906473af6cf6b386654ac97`，对应代码提交 `a72214e`；隔离目录 `moon add hnlyxiaobing/axml` 解析到 0.1.1（EXIT 0），注册表缓存 zip SHA-256 与发布包一致，包内零 `tvshell-debug.AndroidManifest.xml`、含 `NOTICE`。
- 资产处置：`tvshell-debug.AndroidManifest.xml` 已全量移除；替代样本 `fx-rich.AndroidManifest.xml` 由 `tools/genconfig` 确定性生成（账本见 `tests/ASSETS.md` §1）；`tvshell-debug.resources.arsc` 为与 `base.resources.arsc` 同字节的受控自建文件（保留，登记注明）。
- 残留披露：`enc_pack_locale` 的 3 位 locale 压缩编码仅与本库 `unpack_locale` 自洽，未与 aapt2 真实产物差分（现有真实 fixture 均为 2 位 ASCII locale）。
- 冻结口径：发布前 HEAD==origin/master、工作树干净、云端 CI 全绿；回填项见上表「冻结记录」。
