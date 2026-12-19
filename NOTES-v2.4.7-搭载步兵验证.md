# NOTES-v2.4.7-搭载步兵验证

- 适用：Realism+ v2.4.7（基线 v2.4.6）
- 目标：普通击毁时，`bay` 的 `inside`/`on_top` 搭载步兵随车全灭，不再跳车/甩出；车外独立步兵不受影响；门控关闭时回退原版。

## 实现核对
- `crew/inject/vehicle_refined.gd::_knocked_out(from)`：
  1. 若 `gate.cr_is_active()` 为真且 `bay != null and is_instance_valid(bay)`：先调用 `bay.lost_with_hull(global_position)`。
  2. 再调用 `super._knocked_out(from)`（原版 `vehicle.gd::_knocked_out` 不动）。
  3. 最后保持 `crew.cr_on_vehicle_knocked_out(from)`（v2.4.6 逻辑不变）。
- 原版 `TroopBay.lost_with_hull(centre)`（`troop_bay.gd:3939-3974`）：合并 `inside`/`on_top` → `release_claims()` → 清空两列表 → 对每个未死士兵 `_release_body(...)`、`take_damage(hp+500)`、必要时 `_die()` → `lost += all.size()`。之后基类 `vehicle.gd::_knocked_out` 调 `bay.on_hull_killed(from)` 时两列表已空：`inside_capacity()>0` 分支 `bail_out` 在开头 `if all.is_empty(): return`；否则 `throw_riders` 的 `on_top` 为空，不再放人/甩人，`_exit_queue` 无新增。
- 已下车/车外独立步兵不在 `bay.inside`/`on_top` 中，`lost_with_hull` 不遍历、不伤害。
- 门控关闭/原版难度/联机/PvE/`active=false`：`cr_is_active()` 为假，`_knocked_out` 不预清 `bay`，基类按原版走 `bay.on_hull_killed(from)`。

## 测试方式（`crew/test/crew_selftest.gd::_test_bay_v247`）与边界
- `BAY.lost_with_hull_clears_inside_top` / `BAY.lost_with_hull_repeat_no_double`：使用**实际 `TroopBay` 类**实例（`TroopBay.new()`），向 `inside` 放 1 人、`on_top` 放 1 人、车外另放 1 人，直接调用真实 `lost_with_hull(Vector3)`。士兵用动态脚本 `extends "res://scripts/units/soldier.gd"` 的测试替身，只覆写 `clear_pending_knock/stop_aiming/set_bay_hidden/face/take_damage/_die` 来记录伤害并使 `dead=true`，其余 `hp/dead/carrier/ride_pose/...` 字段沿用真实 `Soldier` 定义。验证：`inside`/`on_top` 都清空、两名车内士兵 `dead` 且受伤计数 1、车外士兵不死且受伤 0、`_exit_queue` 为空、`TroopBay.lost` 仅 +2；再次调用列表空不再加 `lost`、伤害计数仍 1。
- `BAY.knocked_out_clears_inside_top`：实例化真实注入子类 `vehicle_refined_script.new()` 与 `TestBayV247 extends TroopBay`（继承实际 `TroopBay`，在 `lost_with_hull`/`on_hull_killed`/`bail_out`/`throw_riders` 记录调用并用 `super` 执行真实逻辑）。`kind=1`（舱内容量分支），`bay.vehicle` 指向载具，`bay.inside/on_top` 各 1 人，调用注入后的 `_knocked_out(Vector3.ZERO)`（运行真实 `super._knocked_out`）。验证：`lost_with_hull` 调用 1 次、随后 `on_hull_killed` 1 次、`bail_out` 时 `inside+on_top` 人数 0、`_exit_queue` 空、两人 `dead`、车外士兵不死、`TroopBay.lost` 仅 +2、`lost_with_hull` 的 `on_hull_killed` 之后没有剩余可逃人员。
- `BAY.crew_and_bay_both_all_dead`：`kind=12` 注入载具挂真实 `crew_refined_script`（3 人层）+ `TestBayV247` 带 1 名 `inside` 步兵；调用 `_knocked_out`：乘员 `cr_total_dead()==3`、`living==0`、`_escape_queue` 空、`killed==3`，步兵 `dead`、`bay.inside` 空、`lost_calls==1`。
- `BAY.crew_only_empty_bay_same_v246`：`kind=12` 挂乘员 3 人 + 空 `TestBayV247`（`inside`/`on_top` 均空）；`_knocked_out` 后乘员 3 人全灭、无逃生队列、`TroopBay.lost` 不变、`lost_with_hull` 仍被调用 1 次但 `lost += 0`、`bail_out` 人数 0，行为与 v2.4.6 的“只有车组全灭”结果一致。
- `BAY.gate_off_fallback_original_branch`：`crew_refinement=false` 使门控 `active=false`（`gate._check_gate(false)` 后 `reason=disabled_by_setting`），`StubFallbackBayV247 extends TroopBay` 只记录 `lost_with_hull`/`on_hull_killed` 次数（不调用 super 以避免无头下真实 `bail_out` 依赖），载具 `kind=1` 挂该 `bay`（`inside` 1 人）调用注入后的 `_knocked_out`：`lost_calls==0`、`on_hull_killed==1`、车内士兵未死、未受伤、`inside` 仍非空 → 确认门控关闭时仍走原版 `on_hull_killed`，没有被新代码预清。随后恢复 `crew_refinement=true` 并检查门控 `active=true reason=ok`。
- `BAY.gate_restored`：确认测试结束后门控恢复。

## 验证边界（未覆盖 / 替身限制）
- 未进行实机对局；无头测试没有完整载具模型、真实士兵动画/物理/`_ready` 流程，测试用 `Soldier` 子类替身只为 `TroopBay.lost_with_hull` 提供 `hp/dead/必填方法`，不验证死亡动画、尸体、搜刮/军衔、`vehicle.bay.on_hull_killed` 的场景视觉表现。
- `_knocked_out` 集成测试在无头自测树中直接调用注入后的 `_knocked_out(Vector3.ZERO)`，未接入完整 Game/Sfx/战斗循环；基础 `vehicle.gd::_knocked_out` 的燃烧/信号等外围行为未变更也未逐项验证，仅确认调用顺序、bay 清空/致死、乘员全灭与门控回退分支。
- 门控关闭回退测试使用 `StubFallbackBayV247` 替身记录 `on_hull_killed`（原版 `active=false` 时本应走真实 `bay.on_hull_killed`），验证的是“`lost_with_hull` 未被调用 + `on_hull_killed` 被调用”的调用路径；真实 `TroopBay.on_hull_killed` 本体未改，原版模式仍由未改的游戏逻辑执行。
- 未改 `troop_bay.gd`、`vehicle.gd`、直升机 `cr_on_vehicle_knocked_out`；未新增开关。
