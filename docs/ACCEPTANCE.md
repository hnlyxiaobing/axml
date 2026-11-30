# axml 验收自证

> 建立：2026-11-30 ｜ 本文件把验收所需证据内化到仓库；所有数字附命令 + 日期。
> 工作区级审查材料（《项目审查报告》《优化开发方案》）不入库、不随包分发；其处置结论已全部落在本文件与 `docs/CHANGELOG.md`。

## 1. 工具链（本机实测）

`moon version --all`（2026-11-30）：

```text
moon 0.1.20261126 (ccd306a 2026-11-26)
moonc v1.0.0-rc1+3c0520448 (2026-11-26)
moonrun 0.1.20261126 (ccd306a 2026-11-26)
```

## 2. 门禁（串行，含多目标）

| 命令 | 结果 | 日期 |
|---|---|---|
| `moon check --deny-warn` | EXIT 0 | 2026-11-30 |
| `moon build` | EXIT 0 | 2026-11-30 |
| `moon test`（wasm-gc） | 171/171 + 3 `#skip`，EXIT 0 | 2026-11-30 |
| `moon test --target native` | 171/171 + 3 `#skip`，EXIT 0 | 2026-11-30 |
| `moon run tools/check_fixtures` | registered=12 embedded=9 failures=0，EXIT 0 | 2026-11-30 |
| `moon fmt --check` | EXIT 0（5 包 37 任务） | 2026-11-30 |
| `moon info` + 快照 diff | 零 diff（5 个 `pkg.generated.mbti`） | 2026-11-30 |

- T-W3-4 冻结基线（`tests/cli-golden/` 22 场景）包含在 `moon test` 内（`cmd/cli/cli_golden_test.mbt` 逐字节比较）。
- T-W2-3 双通道门禁（`tools/check_fixtures`）为 fail-closed：篡改 `arsc_test.mbt` 内嵌块 1 字节 → `failures=1`、EXIT 1（2026-11-30 红→绿实证）；还原后复绿。
- 2026-11-27 曾记录 `moon test` 170/171：根因为 Windows 检出 CRLF 伪影（无 `.gitattributes` + `core.autocrlf=true`），Linux CI 同期始终为绿；`.gitattributes`（commit `d7288b2`）修复后本机冷检出 171/171，非代码缺陷。

## 3. 云端 CI

GitHub Actions run [`45996309990`](https://github.com/hnlyxiaobing/axml/actions/runs/45996309990)（commit `dd6ad7b`，2026-11-27，2026-11-30 经 `gh run view` 复核）：`five-gates` success ｜ `l5-dual-target` success（整改前基线）。

整改后最终 HEAD：run [`46364988818`](https://github.com/hnlyxiaobing/axml/actions/runs/46364988818)（commit `a72214e`，2026-11-30）：`five-gates` success ｜ `l5-dual-target` success。该 commit 为发布物对应的代码提交；本文件发布/CI 回填提交仅文档变更（其自身 CI 结果见仓库 Actions 历史）。

## 4. 示例（冷检出可复现）

在仓库根目录执行（2026-11-30 本机实跑）：

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-config.AndroidManifest.xml \
  --resolve --arsc tests/fixtures/fx-config.resources.arsc --config zh
```

EXIT 0，输出：

```text
EL|0||manifest
EL|1||application
AT|1|application|http://schemas.android.com/apk/res/android|label|Fx 多维
```

去掉 `--config zh` 时同一命令输出 label 为 `Fx Multidex`（默认配置优先），EXIT 0。

## 5. 发布

- 版本：`moon.mod` `version = "0.1.1"`；`moon.mod` 其余字段不变（API 快照零 diff）。
- 发布记录（2026-11-30）：`moon publish` EXIT 0（Server status 200 OK，发布前对解包副本重跑 `moon check` 通过）；发布包 86 文件，SHA-256 `9b11f6598a659767d4dbdaa5192a737e4d0a1a095906473af6cf6b386654ac97`，对应代码 commit `a72214e`。
- 冷检出复核（2026-11-30，隔离目录 `moon add hnlyxiaobing/axml`）：解析到 `0.1.1`（EXIT 0）；注册表缓存 zip `~/.moon/registry/cache/hnlyxiaobing/axml/0.1.1.zip` SHA-256 与发布包**完全一致**；zip 内零 `tvshell-debug.AndroidManifest.xml`；含 `NOTICE`。
- 弃用记录（2026-11-30）：`moon deprecate hnlyxiaobing/axml --reason "0.1.0 shipped a test fixture of unverified provenance (removed in 0.1.1); use 0.1.1 or later. See NOTICE in the repository."` EXIT 0（当时已发布版本仅 0.1.0；当前工具链为模块级弃用，此后再发布的新版本自动为非弃用）。`moon view hnlyxiaobing/axml --versions` 实测：`0.1.1`（最新）+ `0.1.0 (deprecated: …)`。
- 残余披露：0.1.0 已有 22 次公开下载，弃用无法收回；该事实在 `NOTICE` 与 `docs/CHANGELOG.md` 如实登记。仓库未打 git tag（保持现状；如需 tag 由维护者另行决定）。

## 6. 测试口径

- 常驻通过：171（wasm 与 native 各自；同套用例）。
- 显式 SKIPPED：3（`tests/ASSETS.md` §4：AXML checksum N/A、framework-res tree/pool 黄金未登记、真机 L3 不执行），永不计入通过。
- 证据等级：L5 双目标等价（同套用例 wasm/native 各 171/171）、L1 截断/位翻转/变异（`fuzz_test.mbt`，确定性无 panic + 错误属声明集合）、性质测试 P3/P4/P6/P10（`property_test.mbt`）。
- 可选外部验证（未立项，不计入）：L3 aapt2 差分、真机 R runner、`enc_pack_locale` 3 位 locale 与 aapt2 真实产物差分。

## 7. 承诺兑现与加分项

| 能力 | 状态 | 证据 |
|---|---|---|
| AXML 解析（tree/sem/pool 三视图） | 已交付 | `parse`、`cmd/cli` 三视图 E2E 18 例、字节冻结 22 场景 |
| 字符串池 / resource map / 命名空间 | 已交付 | `axml_test.mbt`、`fixtures_test.mbt` golden |
| `resources.arsc` 全链（package/typeSpec/entry/池） | 已交付 | `arsc_test.mbt`、`arsc_match_test.mbt` |
| qualifier 匹配与 aapt2 式最优匹配 | 已交付 | `arsc_match.mbt`、`ResConfig::is_better_than` |
| bag 压平与 `?attr` 主题求值 | 已交付 | `flatten_bag`、`eval_theme_attr`、`resolve_attr_value_with_theme` |
| 引用链深度上限 + 自引用/环检测 | 已交付 | `BagCycle`/`AttrCycle` 错误簿记（20 变体） |
| 多表联合解析 | 已交付 | `ResTableSet`、`resolve_attr_value_multi` |
| `--config` 设备限定符取值 | 已交付 | `from_qualifiers_ext`、`resolve_attr_value_with_config`、CLI `--config`（§4 示例） |
| AXML 格式级回编 `encode` | 已交付（超申报基线） | `encode_fixtures_test.mbt` 语义往返 |
| ARSC 值级回编 `encode_arsc` | 已交付（超申报基线） | `arsc_encode_test.mbt` W9 往返 |
| 动态引用视图 | 已交付 | `dynamic_ref_view` |
| L4 CLI 契约自动化 + 字节冻结 | 已交付 | `cli_e2e_test.mbt` 18 例 + `cli_golden_test.mbt` 22 基线 |
| L1 模糊（截断/位翻转/变异） | 已交付 | `fuzz_test.mbt` |
| 性质测试（确定性/配置退化/渲染一致/防火墙） | 已交付 | `property_test.mbt` |

- 零第三方依赖；`preferred_target = wasm`；Apache-2.0；分发归属见 `NOTICE`。
- 未清权样本处置：`tvshell-debug.AndroidManifest.xml`（0.1.0 曾随包分发）已从仓库全量移除，替代样本 `fx-rich.AndroidManifest.xml` 由 `tools/genconfig` 程序化确定性生成（SHA-256 `1e2a74ca961a7fcd409b6f3bba95c40b2ded74a57187eede74d6faaeda9af9c2`）；`0.1.0` 已计划弃用（授权后执行）。
