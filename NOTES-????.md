# NOTES-接口探查（Realism+ v2.4.5 / 游戏 v0.1.246；v0.1.247 复核接口未变）

## 目的
确认 v0.1.246 步兵受击是否能拿到真实命中数据（命中位置 / 骨骼 / 局部坐标 / 碰撞盒 / 命中点 / 攻击者 / 弹道方向 / 武器或爆炸类型），以及是否存在类似载具组件受击（`hit_point`、组件碰撞盒、按命中部位结算）的可复用接口。

> v0.1.247 复核（17 Dec 09:19）：`soldier.gd` 只增加 `medevac_ride.body_rests(self)` 的医护后送钩子；`take_damage(amount, from)` / `_take_hit(amount, from)` 等受击接口未变，仍无命中位置数据，因此继续沿用 55% 概率表回退。

## 检查方法（只读）
1. 基线导出资料：`D:\Nw246Dump\dump\scripts\**\*.gdc`（v0.1.246 只读导出，未修改游戏文件）。
2. 在隔离测试副本 `D:\Nw240Check`（硬链接官方 `Defilade.exe`/`Defilade.pck`，独立 APPDATA `D:\NwV240App`）中临时放入只读探针模组 `mods/zz_probe`，以 `--headless` 运行，通过 GDScript 反射输出：
   - `get_script_property_list()` / `get_script_method_list()` / `get_script_signal_list()`（`res://scripts/units/soldier.gd`、`soldier_class.gd`、`core/game.gd`、`weapons/shell.gd`、`weapons/rocket.gd`、`weapons/grenade.gd`、`weapons/smoke_grenade.gd`、`fx/smoke_cloud.gd`、`fx/blast_smoke.gd`、`ai/cover_system.gd`、`world/trench.gd`）。
   - 实例化 `soldier.gd` 并调用 `take_damage(30, null)`、`take_damage(80, null)`、`_go_down(null)`、`surrender_now()`、`add_suppression(0.5)`、`go_prone(1.0, Vector3.ZERO)`、`stop_aiming()`、`resupply(1,1)`、`take_nades(1)`、`_tick_downed(1.0)` 观察状态字段变化。
3. 探查结束后已删除测试副本中的探针模组，未进入发布包。

## 探查结果（关键接口）
### 步兵受击/受伤入口（`res://scripts/units/soldier.gd`）
- `take_damage(amount: float, from: Object) -> void`：扣 `hp`（同时叠加 suppression，30 伤害约 +0.32）；无命中坐标/骨骼/武器类型参数。
- `_take_hit(amount: float, from: Object) -> void`：同上，内部命中入口。
- `_go_down(from: Object) -> void`：进入原版倒地（`downed=true`、`hp=0`、`downed_t=0`）。
- `_die() -> void`、`revive() -> void`、`surrender_now() -> void`、`go_prone(urgency: float, face: Vector3) -> bool`、`get_up_from_prone(urgency: float, run: bool) -> void`、`stop_aiming() -> void`、`add_suppression(v: float) -> void`、`resupply(mag_count: int, nades: int) -> bool`、`take_nades(n: int) -> int`。
- 信号：`died(who)`、`went_down(who)`、`fired(who, from, to, hit)`、`cover_entry_finished(point)`、`posted_round(who)`。
- 相关字段：`hp`、`dead`、`downed`、`downed_t`（原版倒地计时）、`downed_from: Vector3`、`hit_from: Vector3`、`being_healed`、`suppression`、`aim_spread`、`hit_limp`、`stagger`、`surrendered`、`aiming`、`crawling`、`crawl_to`、`prone`、`is_leader`、`_rifle_grade`、`spare_mags`、`grenades`、`smokes`、`rockets`、`salvage_mags`、`salvage_nades`。
- 原版倒地计时：`_tick_downed(delta)` 使 `downed_t` 递增，达到 `bleed_limit()`（实测 104.0 秒）调用 `_die()`；`being_healed=true` 时 `downed_t` 暂停不增（实测 150 秒不死）。

### 爆炸/声音/掩体/烟尘（`res://scripts/core/game.gd`、`world/trench.gd`、`weapons/*.gd`、`fx/smoke_cloud.gd`）
- `game.apply_blast(at: Vector3, _team: int, source: Object, lethal: float, radius: float, max_damage: float, armour: float, skip: Object, fling: float, steel: bool, sure_r: float) -> void`：原版爆炸结算（含半径），但为直接方法调用，模组无法在不改游戏脚本的前提下拦截。
- `game.on_explosion(at, _team, normal, size, kind, sound_db, ground_shock, air, frag_seed, drone, light_tint, struck)`：爆炸表现/事件入口，同样无法直接挂钩。
- 弹体信号：`shell.gd` / `rocket.gd`：`detonated(where: Vector3, normal: Vector3)`；`grenade.gd` / `smoke_grenade.gd`：`exploded(where: Vector3)`。弹体属性只有 `blast_k`/`armour_k` 等系数，没有可直接读取的爆炸半径字段。
- `game.on_sound(from: Object, at: Vector3, kind: int, hostile: bool, db: float, boom_cls: int, boom_size: float, quiet: bool) -> void`：原版声音/警戒接口（可传声源位置）。
- `game.register_smoke(c)`、`game.smoke_blocks(a, b) -> bool`：烟雾注册/遮挡查询；`smoke_cloud.gd` 提供 `ignite(at, in_team, k, held)`、`blocks(a,b)`、`cover_left()` 等，但需要完整场景资源，未作为稳定生成接口使用。
- `game.trench`（`res://scripts/world/trench.gd`）：`blast_shelter(burst: Vector3, feet: Vector3) -> float`（原版战壕/掩体/遮挡综合结果）、`sheltered(feet) -> bool`、`near_dug(p, r) -> bool`。
- `game._corpse_at`（Dictionary）、`remove_body(s)`、`spawn_evac_body(dead, sq)`：尸体数据存在；搜刮直接使用 `soldiers` 中 `dead=true` 的士兵对象及其库存字段。

## 判定结论：**无真实命中部位接口**
- 步兵没有命中位置 / 命中骨骼 / 局部坐标 / 碰撞盒 / 命中点参数；`take_damage` / `_take_hit` 只收 `(amount, from)`，`from` 为攻击者对象，不携带弹道方向、武器类型或爆炸类型。
- `downed_from` / `hit_from` 只是由攻击者位置派生的向量，不是弹着点；`wound_point()`、`chest_pt`、`_hit_j/_hit_b` 是动画/血迹表现辅助，不是按部位结算的命中区。
- 不存在类似载具组件受击（`hit_point`、组件盒、`cr_resolve_shot`）的步兵可复用部位接口。
- 因此按提示词“没有接口”分支处理：**保留现有 55% 概率表与原有效果**（腿 30%：`hit_limp=0.38` 25 秒；臂 30%：`aim_spread ×1.5` 25 秒；头 15%：`stagger` 1.5 秒；躯干 25%：流血），不编造接口、不用攻击者名字或距离猜部位。

## 回退路径
- 部位判定：`_sol_effects` 中 `randf() < 0.55` + 30/30/15/25 概率表（与 v2.3.4 相同）。
- 流血数值：躯干流血改由 `_rp_add_bleed` 写入（平衡 +28/上限 60；硬核 +22/上限 48），仍走同一 `_sol_p["bleed"]` 与 `_sol_tick`。
- 爆炸半径：弹体无稳定半径字段、`apply_blast` 无法拦截，**未启用 50%/100% 半径分级**，沿用原 `dmg >= 40` 近失弹判定。
- 烟尘：不新建粒子系统；监听弹体 `detonated` / `exploded` 信号记录爆点，生成 6 秒逻辑烟尘区（瞄准 ×1.2、每秒 suppression +0.1）；无信号时（例如近战/环境爆炸）不生成。
- 掩体：使用原版 `game.trench.blast_shelter(burst, feet)`；无 `trench` 或方法时系数回退 1.0（无掩体加成）。

## 未实现 / 降级的原版接口（已记录）
1. 真实命中部位/骨骼/碰撞盒：原版无此接口 → 55% 概率表回退（已自测）。
2. 爆炸半径分级：原版无稳定可读半径 → 沿用现有近失弹逻辑。
3. 投降/装死：使用原版 `surrender_now()`、`go_prone(1.0, Vector3.ZERO)`、`get_up_from_prone(1.0, false)`、`stop_aiming()`；`go_prone` 在不可趴下环境返回 false 时退化为 `stop_aiming` 4 秒。
4. 惨叫警戒：调用原版 `game.on_sound(...)`；无 `on_sound` 时仅记录内部搜索计时（不影响伤害）。
5. 搜刮：使用原版士兵库存字段 `spare_mags/grenades/smokes/rockets` 直接上限 +1（未调用可能语义不一致的 `take_nades`），不换武器。

## v2.4.5 复核（0.1.247，只读源码；未改游戏/源工程）
- 兵牌数据流（`scripts/ui/unit_marks.gd` + `scripts/ui/mark_crowd.gd`）：`_refresh` 每 0.2s 重建成员 `m.e`（原版 `str`）→ `_stack`/`MarkCrowd.step` 每 0.1s 调 `entry(m)` 生成 `show_e`（合并牌绘制源）→ `Mark._draw` 用 `e`（单牌）或 `show_e`（合并牌）。`show_e.merged` 保存成员 `e` 引用，`entry` 对 `fe["str"]` 求平均。因此只在模组里改 `m.e["str"]` 必然被游戏下一轮 `show_e` 覆盖而抖动；v2.4.5 改为同一帧统一维护 `e["str"]` 与 `show_e["str"]`。
- 发动机相关接口（`scripts/vehicles/vehicle.gd`）：`_drive(delta)` 是 `_tick_b` 的唯一驱动入口（油门/倒车/原地转向/脱困均汇入），`mobility` 只参与 `_drive` 的 `want * mobility`（`HullMotion.speed_step` 同）；`top_speed()` 独立。v2.4.5 的注入 `_drive` 开头拦截 + `top_speed()=0` + `mobility=0` 锁（乘员关闭兜底）不写 `tracks_dead`。
- 前哨驻军姿态相关（`scripts/logistics/outpost_garrison.gd`、`scripts/ai/soldier_brain.gd`、`scripts/units/soldier.gd`、`scripts/units/prone_body.gd`）：前哨小队带 `op_garrison`/`op_unit` meta；驻军位（炮手/观察员/迫击炮/无人机）以 `brain.suspended` 表示挂起、`Soldier.go_prone` 仅做 `prone.go_down`（内部才检查 `may_go_prone`，其排除 `garrisoned`/`in_trench` 但不排除 `brain.suspended`/`glassing`）。压力崩溃的 `go_prone`/`get_up_from_prone`/`stop_aiming` 若落在挂起/前哨单位上会与原版驻军姿态/瞄准调度互相拉扯，v2.4.5 对其一律跳过，并给装死加最短保持与状态检查。
- 限制：当前环境无头自测无法驱动前哨战/前哨驻军实机对局，抽搐归因的实机对照与日志方案见交付清单；不对实机复现与否作虚构结论。
