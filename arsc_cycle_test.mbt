// 引用链环检测回归：间接引用环 vs 普通深链必须可区分。
//
// 覆盖 `ResTable::resolve_id`（默认配置优先）与 `resolve_attr_value_with_config`
// （`--config` 路径）两条引用链解析主路径。

///|
/// 环/深链合成表（包 0x7f）：
/// - 类型 1 `cycle`：c0→c1→c0（2 节点间接环）、c2→c3→c4→c2（3 节点间接环）、
///   c5→c5（直接自引用）；
/// - 类型 2 `chain`：h0→h1→…→h19，h19 为字符串 "Deep"（19 跳无环深链）。
fn cyc_table_bytes() -> Bytes {
  let global = ar_pool_utf8(["Deep"])
  let type_pool = ar_pool_utf16(["cycle", "chain"])
  let key_pool = ar_pool_utf16([
    "c0", "c1", "c2", "c3", "c4", "c5", "h0", "h1", "h2", "h3", "h4", "h5", "h6",
    "h7", "h8", "h9", "h10", "h11", "h12", "h13", "h14", "h15", "h16", "h17", "h18",
    "h19",
  ])
  let default_cfg = ar_config64(0, 0, "", "", 0, 0, 0, 0)
  let cycle_spec = ar_spec(1, [0U, 0U, 0U, 0U, 0U, 0U])
  let cycle_entries = ar_cat([
    ar_simple(0, 0x01, ar_id(0x7f, 1, 1)),
    ar_simple(1, 0x01, ar_id(0x7f, 1, 0)),
    ar_simple(2, 0x01, ar_id(0x7f, 1, 3)),
    ar_simple(3, 0x01, ar_id(0x7f, 1, 4)),
    ar_simple(4, 0x01, ar_id(0x7f, 1, 2)),
    ar_simple(5, 0x01, ar_id(0x7f, 1, 5)),
  ])
  let cycle_chunk = ar_type_chunk(
    1,
    0,
    6,
    default_cfg,
    ar_slots([0, 16, 32, 48, 64, 80]),
    cycle_entries,
  )
  let chain_masks : Array[UInt32] = []
  let chain_slots : Array[Int32] = []
  let mut chain_entries = b""
  let mut i = 0
  while i < 20 {
    chain_masks.push(0U)
    chain_slots.push(i * 16)
    if i < 19 {
      chain_entries = chain_entries +
        ar_simple(6 + i, 0x01, ar_id(0x7f, 2, i + 1))
    } else {
      chain_entries = chain_entries + ar_simple(6 + i, 0x03, 0U)
    }
    i = i + 1
  }
  let chain_spec = ar_spec(2, chain_masks)
  let chain_chunk = ar_type_chunk(
    2,
    0,
    20,
    default_cfg,
    ar_slots(chain_slots),
    chain_entries,
  )
  let children = ar_cat([cycle_spec, cycle_chunk, chain_spec, chain_chunk])
  let pkg = ar_package(
    127, "com.example.cycle", type_pool, key_pool, children, 0,
  )
  let body = ar_cat([global, pkg])
  ar_cat([ar_w2(0x0002), ar_w2(12), ar_w4(12 + body.length()), ar_w4(1), body])
}

///|
/// 间接引用环必须报 `(cycle)`，且 id 指向闭合环的那个条目。
test "arsc cycle: 间接引用环与自引用可区分" {
  let table = @axml.parse_arsc(cyc_table_bytes())
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 1, 0)),
    "@0x7f010000 (cycle)",
    msg="2 节点间接环在闭合点 c0 处报环",
  )
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 1, 1)),
    "@0x7f010001 (cycle)",
    msg="从环内任一节点进入都在闭合点报环",
  )
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 1, 2)),
    "@0x7f010002 (cycle)",
    msg="3 节点间接环在闭合点 c2 处报环",
  )
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 1, 5)),
    "@0x7f010005 (self reference)",
    msg="直接自引用保持既有标注",
  )
}

///|
/// 无环深链仍按深度上限报 `(too deep)`——与环标记可区分，且深度内正常取值。
test "arsc cycle: 普通深链仍按深度上限降级" {
  let table = @axml.parse_arsc(cyc_table_bytes())
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 2, 10)),
    "Deep",
    msg="9 跳深链正常取到终点字符串",
  )
  assert_eq(
    @axml.ResTable::resolve_id(table, ar_id(0x7f, 2, 0)),
    "@0x7f020011 (too deep)",
    msg="19 跳无环深链仍报深度上限，不误判为环",
  )
}

///|
/// `--config` 路径（`resolve_attr_value_with_config`）与默认路径同构判环。
test "arsc cycle: config 路径同样区分环与深链" {
  let table = @axml.parse_arsc(cyc_table_bytes())
  let cfg = @axml.ResConfig::from_qualifiers("") catch {
    _ => abort("default config")
  }
  let cyc = @axml.resolve_attr_value_with_config(
    ar_doc(),
    table,
    ar_attr(Reference, ar_id(0x7f, 1, 0), None),
    cfg,
  )
  assert_eq(cyc.text, "@0x7f010000 (cycle)", msg="config 路径报环")
  let deep = @axml.resolve_attr_value_with_config(
    ar_doc(),
    table,
    ar_attr(Reference, ar_id(0x7f, 2, 0), None),
    cfg,
  )
  assert_eq(
    deep.text,
    "@0x7f020011 (too deep)",
    msg="config 路径深链仍报深度",
  )
}
