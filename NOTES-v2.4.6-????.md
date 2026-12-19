# NOTES-v2.4.6-数据核对（组件位置盒修正）

- 版本：Realism+ v2.4.6（基线 v2.4.5）
- 游戏源复核：`C:\Users\枫\Desktop\Defilade_EA_源工程_v0.1.246`（0.1.246 与 0.1.247 的 `vehicle_crew.gd`、`vehicle.gd`、`shell.gd`、`rocket.gd` 未变）
- 坐标约定（`component_table.json` 表头）：车体局部坐标，x 横向（+x 为车体右侧），y 自车底向上，z 车头为负；`hull` 为 `[宽, 高, 长]`，来自运行时 `Vehicle.HULL`（`vehicle.gd::HULL_BASE` 对应 kind）。
- 本轮只改 `crew/data/component_table.json` 中 4 辆地面载具的 `engine.boxes`；**未改** `armor_table.json` 任何数值、`through_per_mm`/`armor_k`、穿深公式、组件 HP/mult、`crew_table.json` 乘员数/角色、`tyres` 元数据。

## 一、只读审计基线（全部 31 辆地面载具）

- 边界：全部组件盒中心 ± 半尺寸基本都在 `hull` 内；基线通用模板存在系统性 0.005 的取整越界（如 `track_*` 的 x、`optics`/`ammo_rack`/`fuel_tank` 的 y 或 x 边缘），最大超出 0.005。本轮仅记录，不为了测试强改非本次车辆；自测 `POS.bounds_all_ground` 使用容差 0.006。
- 关键组件重叠（engine/transmission/turret_drive/ammo_rack/fuel_tank，交叠体积 / 较小盒体积）：
  - 基线通用模板普遍存在 `engine–ammo_rack` 约 0.06–0.07、`turret_drive–ammo_rack` 约 0.15–0.155、`turret_drive–fuel_tank` 约 0.01、少数 `engine–fuel_tank` 约 0.003–0.005 的轻微重叠；最大基线 0.155（`turret_drive–ammo_rack`）。
  - 自测 `POS.key_overlap_budget` 阈值取 0.20（明显重叠 >20%），保留基线不改非本次车辆；本轮 4 辆的 engine 与关键组件交叠均为 0。
- 其他明显动力舱位置疑点（**只读审计，本轮未改，列入后续核对**）：
  - 轮式/卡车底盘模板当前 engine 全在车尾 z>0，与公开布局明显不符的候选：kind 2 TRUCK、3 GRAD（卡车底盘）、4 武装皮卡、21/22 MRAP、23 4X4、28 BM-13（卡车底盘）；kind 11 雷达车、13 防空、5 2S35、10 弹药车、24 挖掘机、25 地面无人车等缺少逐车布局依据，未判定。
  - 其余履带主战/步战（T-90/T-72/T-90M/M1A2/Leopard 2A7V/BMP-3/BTR-80/TOS-1A 等）后置动力舱与通用模板一致，本轮未改。

## 二、M2A3（kind 9，Bradley）

- hull：`[3.39, 2.92, 6.55]`（`Vehicle.HULL[9]` 一致）
- 原值：engine `c=[0.0, 0.95, +2.13]`，`s=[2.03, 1.61, 2.29]`（车尾）；transmission `c=[0.0, 0.58, -2.46]`，`s=[2.03, 0.88, 1.64]`（车前）。
- 新值：engine `c=[0.48, 1.60, -2.45]`，`s=[0.95, 0.72, 1.50]` → x `[0.005, 0.955]`、y `[1.24, 1.96]`、z `[-3.20, -1.70]`。
- 依据：M2 Bradley 动力舱在车体前部右侧（驾驶员右侧），发动机与传动位于前部；提示词明确要求 `x>0, z<0` 并按 hull 调整、避免与 transmission 大面积重叠。transmission 原盒占据车前中央 `x∈[-1.015,1.015], y∈[0.14,1.02], z∈[-3.28,-1.64]`；新 engine 置于其上方（y 底 1.24 > transmission 顶 1.02），并向右偏移（x>0），按前动力舱收窄并缩短 z 长度避免与 breech 重叠过大。
- 与关键组件重叠：transmission 0（y 分离）、turret_drive 0（z 分离：engine z≤-1.70 < turret z 最小 -0.655）、ammo_rack 0（z 分离）、fuel_tank 0（x 分离）；与 breech 仅约 2.4% 轻微交叠。
- 未改：transmission 仍为原车前中央盒（本轮只修 engine；实车传动同属前动力舱，后续可单独评估）、ammo_rack/fuel_tank 未动。
- 不确定性（`pending_verify`）：新盒中心/尺寸为按 hull 与公开布局推算的近似值，未经游戏模型碰撞体/实车蓝图核对；从车前/车顶/右侧的射线命中可达性由 `COMP.box_hit_all_31` 覆盖。

## 三、MT-LB（kind 17）

- hull：`[3.12, 1.83, 6.45]`（`Vehicle.HULL[17]` 一致）
- 原值：engine `c=[0.0, 0.59, +2.10]`，`s=[1.87, 1.01, 2.26]`（车尾）。
- 新值：engine `c=[-1.27, 1.14, -0.50]`，`s=[0.50, 0.72, 2.10]` → x `[-1.52, -1.02]`、y `[0.78, 1.50]`、z `[-1.55, 0.55]`。
- 依据：公开资料（中国社会科学院俄罗斯东欧中亚研究所《苏联MT-ЛБ多用途履带式装甲车》；百度百科 MT-LB 装甲输送车）——车体前部为传动装置与乘员舱（驾驶员左前、车长右前），发动机位于乘员舱之后的车体左侧中部（车体左侧、中部，驾驶员/乘员舱后方），不是车尾。提示词要求 `x<0, z 约 0 附近`。
- 与关键组件重叠：track_l（y∈[-0.005,0.765]）y 分离（engine y 底 0.78）；turret_drive（x∈[-1.0,1.0]）x 分离（engine x 最大 -1.02）；transmission（z≤-1.615）z 分离；ammo_rack（x∈[-0.875,0.875]）x 分离；fuel_tank x 分离。关键组件重叠均 0。
- 未改：乘员数 3（`crew_table.json` 未改）；ammo_rack/fuel_tank 位置未动。
- 不确定性（`pending_verify`）：左侧盒宽度 0.50m/高度 0.72m 为避开履带上部与炮塔旋转机构的近似收窄，未对照 MT-LB 真实动力舱宽度；x 负方向/左侧依据来自公开资料文字描述，未在游戏模型上逐点比对。

## 四、M1130 Stryker（kind 19）

- hull：`[3.14, 2.62, 7.29]`（`Vehicle.HULL[19]` 一致）
- 原值：engine `c=[0.0, 0.85, +2.37]`，`s=[1.88, 1.44, 2.55]`（车尾）。
- 新值：engine `c=[0.54, 1.22, -2.50]`，`s=[0.78, 0.54, 1.80]` → x `[0.15, 0.93]`、y `[0.95, 1.49]`、z `[-3.40, -1.60]`。
- 依据：Stryker 族（M1126/M1130，基于 LAV III）为前部动力舱，驾驶员位于车体左前，发动机/变速箱位于车体前部右侧；参考 2026-12-18 检索：AFV Database M1126/M1130 页面（“Driver in hull left front”，车长位于发动机后方右侧）、凤凰网《浅谈美军M1126型装甲车》（“左侧前面有一个控制室…发动机变速箱位于壳体前部的右侧”）。提示词要求先确认再把 engine 移到 `z<0`；确认后按 `x>0, z<0` 前部偏右布置，置于 transmission 上方、收窄按前动力舱。
- 与关键组件重叠：transmission（y∈[0.125,0.915]）y 分离（engine y 底 0.95）；turret_drive（z≥-0.73）z 分离；ammo_rack（z≥0.44）z 分离；fuel_tank（z≥0.36）z 分离；tracks x 从 0.945 起（engine x 最大 0.93，x 分离）。关键组件重叠均 0；与 breech 约 1.4% 轻微交叠。
- 未改：transmission 仍为原车前中央盒；`tyres=0`、乘员数 3 未改。
- 不确定性（`pending_verify`）：公开资料确认前部右侧动力舱布局，但新盒尺寸/中心为按 hull 7.29m 推算的近似；transmission 是否需同步移向前右侧未在本轮修改。

## 五、飞毛腿 Scud（kind 26，MAZ-543）

- hull：`[2.75, 3.62, 13.55]`
- 原值：engine `c=[0.0, 1.18, +4.40]`，`s=[1.65, 1.99, 4.74]`（车尾）；`tyres=5`。
- 新值：engine `c=[0.0, 1.95, -4.60]`，`s=[1.50, 1.30, 3.00]` → x `[-0.75, 0.75]`、y `[1.30, 2.60]`、z `[-6.10, -3.10]`。
- 依据：MAZ-543 为分体式左右双驾驶室、发动机舱居中位于两驾驶室之间/车体前端（cab-behind-engine：驾驶员与车长坐在 D-12A 发动机之后）；参考 2026-12-18 检索：GlobalSecurity.org MAZ-543（“two separate fiberglass cabs…placed either side of a forward-mounted engine”）、Legion Library MAZ-543（“Cab-behind-engine layout: Driver and commander seated behind the D-12A-525A engine”）、百度百科 马兹543（“左右两个独立的封闭式玻璃钢驾驶室，中间被发动机舱隔开”）。提示词要求 `z<0` 车头方向、与 transmission/ammo_rack/fuel_tank 协调，过大则按前动力舱缩小。
- 与关键组件重叠：transmission 位于 `y∈[0.175,1.265], z∈[-6.775,-3.385]`，engine y 底 1.30 > 1.265（y 分离，约 0.035 间隙）；ammo_rack（z∈[0.81,3.79]）z 分离；fuel_tank（z∈[0.675,5.685]）z 分离；tracks x∈[±0.825,±1.375] 与 engine x `[-0.75,0.75]` 分离（约 0.075 间隙）；前方 `cr_comp_pick` 命中测试可达。
- 未改：`tyres=5` 元数据、乘员数 3、HP 135/162（算术核对正确：300×0.30×1.5=135、300×0.30×1.8=162，来自 `KIND_SCALE[26]=0.30`，非重复乘算）。
- 不确定性（`pending_verify`）：Scud 乘员来源仍为原 `assumed/pending_verify`（`crew_table.json` 未改，3 人沿用）；engine 新盒位置/尺寸按公开 MAZ-543 前置动力舱布局与 hull 13.55m 推算，未取得游戏内发射车模型精确发动机舱几何。

## 六、自测覆盖（v2.4.6 新增/更新）

- `T3.escape_all_dead`：T-90 3 人编组 `escape()` 后 `_escape_queue` 为空、`cr_total_living()==0`、`cr_total_dead()==3`、`killed==3`、无 ESCAPED。
- `T3.escape_no_escaped_state`：无成员状态为 4（ESCAPED）。
- `T3.escape_then_lost_no_double_kill`：再调 `lost_with_hull()` 不重复增加 `killed`。
- `T3.escape_no_queue_no_out`：推进 2.4 秒后无逃生队列/逃生小人（`_out` 为空）。
- `T3.escape_fallback_vanilla_queue`：门控 inactive（`crew_refinement=false`）时 `escape()` 走原版 `super.escape()` 队列（T-90 原版 2 人队列）。
- `POS.bounds_all_ground`：31 辆地面载具全部组件盒在 hull 内（容差 0.006，记录基线 0.005 取整）。
- `POS.key_overlap_budget`：关键组件盒最大交叠比 ≤ 0.20（基线最大 0.155，保留不改非本次车辆）。
- `POS.fix_m2a3_engine_front_right` / `POS.fix_mtlb_engine_mid_left` / `POS.fix_m1130_engine_front` / `POS.fix_scud_engine_front`：4 辆 engine 方向、hull 内、与关键组件交叠 ≤ 0.02（实测 0）。
- `POS.unchanged_meta`：M2A3 乘员 3、Scud 乘员 3、Scud `tyres=5` 未改。
- `COMP.box_hit_all_31` 等原有 287 项继续通过（覆盖新盒的表面射线可达性）。
