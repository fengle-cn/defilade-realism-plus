# NOTES v2.10.0 组件盒逐车布局

本文件由 `crew/data/component_table.json` 生成，记录 28 辆地面车（4 架直升机仍用 `heli_zone_map`，ERA 保持无盒）的布局类型、依据、置信度、pending_verify 与每个组件盒的中心/尺寸。
坐标：车体局部坐标，x 左右（左负右正）、y 自车底向上、z 前后（车头负、车尾正），单位米；`c` 中心、`s` 尺寸（AABB）。
置信度说明：high=公开资料明确且与游戏类别一致；medium=按公开车型/通用类别近似；low/assumed=具体车型不明，仅按类推断，必须视为 pending_verify。
“公开”依据为车型总体布置公开资料/通用三视图知识，未逐车核对拆解图或实车测量；标注 `pending_verify=1` 的条目仅为近似布局，不应视为实车精确值。

## kind 0 · TANK(坦克) · mbt_rear_powertrain_turret_center
- 布局类型：mbt_rear_powertrain_turret_center；动力：rear；置信度：medium；pending_verify：true
- 依据：公开:MBT总体布置(动力后置炮塔中部)；游戏:TANK默认映射T-90系列
- 说明：通用TANK未指模型号,按T-90近似
- `engine` c=[0.00, 1.43, 2.14] s=[1.92, 0.78, 1.88]
- `transmission` c=[0.00, 0.64, 2.28] s=[1.72, 0.60, 1.61]
- `turret_drive` c=[0.00, 1.54, 0.13] s=[1.85, 0.51, 1.21]
- `barrel` c=[0.00, 1.66, -2.41] s=[0.33, 0.23, 1.61]
- `breech` c=[0.00, 1.56, -0.94] s=[1.26, 0.55, 1.07]
- `track_l` c=[-1.29, 0.64, 0.00] s=[0.60, 1.20, 6.03]
- `track_r` c=[1.29, 0.64, 0.00] s=[0.60, 1.20, 6.03]
- `optics` c=[0.00, 2.14, -0.40] s=[0.99, 0.23, 0.94]
- `ammo_rack` c=[0.00, 0.97, 0.20] s=[1.85, 0.55, 1.88]
- `fuel_tank` c=[-1.26, 1.20, 1.74] s=[0.53, 0.78, 1.61]

## kind 1 · 多用途车(APC) · apc_front_right_engine_turret_center
- 布局类型：apc_front_right_engine_turret_center；动力：front；置信度：medium；pending_verify：true
- 依据：公开:M113类履带APC(发动机前置右/变速箱前置/后部载员舱)
- 说明：按M113类近似,待核对
- `engine` c=[0.61, 1.13, -1.46] s=[0.83, 0.82, 1.36]
- `transmission` c=[-0.44, 0.52, -1.51] s=[0.94, 0.52, 1.26]
- `turret_drive` c=[0.00, 1.43, -0.10] s=[1.27, 0.43, 0.88]
- `barrel` c=[0.00, 1.56, -1.75] s=[0.28, 0.22, 1.17]
- `breech` c=[0.00, 1.48, -0.68] s=[0.99, 0.52, 0.78]
- `track_l` c=[-1.08, 0.61, 0.00] s=[0.50, 1.13, 4.37]
- `track_r` c=[1.08, 0.61, 0.00] s=[0.50, 1.13, 4.37]
- `optics` c=[0.00, 2.04, -0.24] s=[0.83, 0.22, 0.68]
- `ammo_rack` c=[0.00, 0.82, 1.36] s=[1.27, 0.52, 1.07]
- `fuel_tank` c=[-0.99, 1.04, 1.26] s=[0.44, 0.69, 1.07]

## kind 2 · 卡车 · truck_front_engine_rear_bed
- 布局类型：truck_front_engine_rear_bed；动力：front；置信度：medium；pending_verify：true
- 依据：公开:6x6军用卡车通用布置(发动机前置/货厢后置/油箱侧面)
- 说明：未指模型号,按通用卡车近似
- `engine` c=[0.00, 1.05, -2.08] s=[1.03, 0.85, 1.27]
- `transmission` c=[0.00, 0.42, -2.02] s=[0.94, 0.40, 1.16]
- `track_l` c=[-0.85, 0.60, 0.00] s=[0.36, 0.90, 4.86]
- `track_r` c=[0.85, 0.60, 0.00] s=[0.36, 0.90, 4.86]
- `optics` c=[0.00, 2.19, -2.20] s=[0.68, 0.25, 0.58]
- `ammo_rack` c=[0.00, 1.44, 1.39] s=[1.22, 0.75, 1.73]
- `fuel_tank` c=[-0.85, 1.05, 0.00] s=[0.36, 0.85, 1.27]

## kind 3 · 冰雹(Grad) · truck_front_engine_mlrs_rear
- 布局类型：truck_front_engine_mlrs_rear；动力：front；置信度：medium；pending_verify：true
- 依据：公开:BM-21Grad(Ural6x6底盘,驾驶室发动机前置,后部火箭发射管束)
- 说明：按BM-21类近似
- `engine` c=[0.00, 1.32, -2.51] s=[1.06, 0.97, 1.57]
- `transmission` c=[0.00, 0.54, -2.43] s=[0.97, 0.52, 1.43]
- `track_l` c=[-0.92, 0.71, 0.00] s=[0.39, 1.03, 6.01]
- `track_r` c=[0.92, 0.71, 0.00] s=[0.39, 1.03, 6.01]
- `optics` c=[0.00, 2.52, -2.65] s=[0.73, 0.29, 0.72]
- `ammo_rack` c=[0.00, 1.77, 1.43] s=[1.40, 0.97, 2.72]
- `fuel_tank` c=[-0.92, 1.29, 0.14] s=[0.39, 0.97, 1.57]

## kind 4 · 武装皮卡 · technical_front_engine_rear_bed_gun
- 布局类型：technical_front_engine_rear_bed_gun；动力：front；置信度：medium；pending_verify：true
- 依据：公开:武装皮卡通用(驾驶室发动机前置,货斗后置,货斗机枪)
- 说明：未指模型号
- `engine` c=[0.00, 1.01, -2.15] s=[1.10, 0.78, 1.35]
- `transmission` c=[0.00, 0.41, -2.09] s=[1.01, 0.41, 1.11]
- `turret_drive` c=[0.00, 1.51, 0.74] s=[1.01, 0.46, 1.11]
- `barrel` c=[0.00, 1.65, -0.98] s=[0.24, 0.23, 2.34]
- `breech` c=[0.00, 1.56, 0.61] s=[0.77, 0.50, 0.98]
- `track_l` c=[-0.94, 0.55, 0.00] s=[0.38, 0.82, 5.17]
- `track_r` c=[0.94, 0.55, 0.00] s=[0.38, 0.82, 5.17]
- `optics` c=[0.00, 2.02, -2.03] s=[0.72, 0.23, 0.74]
- `ammo_rack` c=[0.00, 1.15, 1.84] s=[1.10, 0.59, 1.35]
- `fuel_tank` c=[-0.91, 1.01, 0.25] s=[0.38, 0.73, 1.35]

## kind 5 · 2S35 · spg_front_powertrain_rear_turret
- 布局类型：spg_front_powertrain_rear_turret；动力：front；置信度：low；pending_verify：true
- 依据：公开:2S35Koalitsiya-SV(T-90底盘改型,无人炮塔后置,动力前置)推断
- 说明：动力前置/炮塔偏后待拆解图核对
- `engine` c=[0.00, 1.29, -1.91] s=[1.26, 0.85, 1.39]
- `transmission` c=[0.00, 0.60, -1.97] s=[1.13, 0.60, 1.27]
- `turret_drive` c=[0.00, 1.64, 0.81] s=[1.08, 0.55, 1.04]
- `barrel` c=[0.00, 1.79, -0.81] s=[0.23, 0.25, 1.97]
- `breech` c=[0.00, 1.69, 0.29] s=[0.77, 0.55, 0.93]
- `track_l` c=[-0.88, 0.70, 0.00] s=[0.41, 1.29, 5.20]
- `track_r` c=[0.88, 0.70, 0.00] s=[0.41, 1.29, 5.20]
- `optics` c=[0.00, 2.32, -2.20] s=[0.68, 0.25, 0.58]
- `ammo_rack` c=[0.00, 0.87, 1.91] s=[1.03, 0.65, 1.16]
- `fuel_tank` c=[-0.83, 1.15, 1.16] s=[0.36, 0.80, 1.16]

## kind 7 · 2A7V(Leopard 2A7V) · mbt_rear_powertrain_ammo_front_left
- 布局类型：mbt_rear_powertrain_ammo_front_left；动力：rear；置信度：high；pending_verify：false
- 依据：公开:Leopard2布置(MTU动力包后置,炮塔中部,前左弹药架)；WT:Leopard_2A7V
- 说明：弹药架取前左主架,炮塔尾舱未单列
- `engine` c=[0.00, 1.62, 2.56] s=[2.09, 0.89, 2.02]
- `transmission` c=[0.00, 0.73, 2.63] s=[1.86, 0.68, 1.86]
- `turret_drive` c=[0.00, 1.78, 0.00] s=[2.09, 0.58, 1.40]
- `barrel` c=[0.00, 1.91, -2.79] s=[0.37, 0.26, 1.86]
- `breech` c=[0.00, 1.81, -1.01] s=[1.42, 0.63, 1.24]
- `track_l` c=[-1.46, 0.73, 0.00] s=[0.67, 1.36, 6.97]
- `track_r` c=[1.46, 0.73, 0.00] s=[0.67, 1.36, 6.97]
- `optics` c=[0.00, 2.44, -0.31] s=[1.12, 0.26, 1.08]
- `ammo_rack` c=[-0.97, 1.15, -2.56] s=[1.04, 0.89, 1.40]
- `fuel_tank` c=[1.42, 1.31, 2.09] s=[0.60, 0.94, 1.71]

## kind 8 · BMP-3 · ifv_rear_right_engine_turret_forward
- 布局类型：ifv_rear_right_engine_turret_forward；动力：rear；置信度：high；pending_verify：false
- 依据：公开:BMP-3(发动机后右,传动后左,炮塔前中,载员舱后)；WT:BMP-3
- 说明：轮盘/炮塔下弹药取居中低位
- `engine` c=[0.60, 1.50, 2.21] s=[1.14, 0.90, 2.00]
- `transmission` c=[-0.54, 0.68, 2.36] s=[1.07, 0.65, 1.71]
- `turret_drive` c=[0.00, 1.65, -0.21] s=[1.81, 0.55, 1.28]
- `barrel` c=[0.00, 1.80, -2.57] s=[0.34, 0.25, 1.71]
- `breech` c=[0.00, 1.70, -1.07] s=[1.21, 0.60, 1.14]
- `track_l` c=[-1.31, 0.70, 0.00] s=[0.60, 1.30, 6.43]
- `track_r` c=[1.31, 0.70, 0.00] s=[0.60, 1.30, 6.43]
- `optics` c=[0.00, 2.33, -0.36] s=[1.01, 0.25, 1.00]
- `ammo_rack` c=[0.00, 1.00, 0.14] s=[1.75, 0.60, 1.57]
- `fuel_tank` c=[-1.28, 1.25, 1.43] s=[0.54, 0.80, 1.71]

## kind 9 · M2A3(Bradley) · ifv_front_right_engine_front_transmission
- 布局类型：ifv_front_right_engine_front_transmission；动力：front；置信度：high；pending_verify：false
- 依据：公开:M2Bradley(发动机前右,传动前置中左,炮塔中部)；WT:M3A3_Bradley同族
- 说明：保留v2.4.6前右发动机
- `engine` c=[0.85, 1.52, -2.03] s=[1.02, 1.17, 1.83]
- `transmission` c=[-0.47, 0.70, -2.10] s=[1.22, 0.70, 1.57]
- `turret_drive` c=[0.00, 1.93, 0.00] s=[1.76, 0.64, 1.18]
- `barrel` c=[0.00, 2.10, -2.29] s=[0.34, 0.29, 1.57]
- `breech` c=[0.00, 1.99, -0.92] s=[1.22, 0.70, 1.05]
- `track_l` c=[-1.32, 0.82, 0.00] s=[0.61, 1.52, 5.89]
- `track_r` c=[1.32, 0.82, 0.00] s=[0.61, 1.52, 5.89]
- `optics` c=[0.00, 2.75, -0.26] s=[1.02, 0.29, 0.92]
- `ammo_rack` c=[0.00, 1.17, 1.77] s=[1.76, 0.76, 1.70]
- `fuel_tank` c=[-1.29, 1.46, 1.77] s=[0.54, 0.99, 1.44]

## kind 10 · 弹药车 · truck_front_engine_ammo_bed
- 布局类型：truck_front_engine_ammo_bed；动力：front；置信度：medium；pending_verify：true
- 依据：公开:军用弹药运输车(发动机驾驶室前置,后部弹药厢,油箱侧面)
- 说明：未指模型号
- `engine` c=[0.00, 0.92, -2.32] s=[1.37, 0.75, 1.42]
- `transmission` c=[0.00, 0.37, -2.19] s=[1.25, 0.35, 1.16]
- `track_l` c=[-1.19, 0.53, 0.00] s=[0.50, 0.79, 5.42]
- `track_r` c=[1.19, 0.53, 0.00] s=[0.50, 0.79, 5.42]
- `optics` c=[0.00, 1.91, -2.52] s=[0.94, 0.22, 0.65]
- `ammo_rack` c=[0.00, 1.32, 1.42] s=[1.93, 0.70, 2.71]
- `fuel_tank` c=[-1.19, 0.92, 0.13] s=[0.50, 0.75, 1.55]

## kind 11 · 雷达车 · truck_front_engine_equipment_rear
- 布局类型：truck_front_engine_equipment_rear；动力：front；置信度：low；pending_verify：true
- 依据：公开:车载雷达/电子设备车通用(发动机驾驶室前置,后部设备舱)
- 说明：未指模型号,设备位近似
- `engine` c=[0.00, 1.36, -2.47] s=[1.08, 1.09, 1.55]
- `transmission` c=[0.00, 0.54, -2.40] s=[0.98, 0.54, 1.27]
- `track_l` c=[-0.94, 0.82, 0.00] s=[0.39, 1.22, 5.92]
- `track_r` c=[0.94, 0.82, 0.00] s=[0.39, 1.22, 5.92]
- `optics` c=[0.00, 2.92, -2.61] s=[0.74, 0.34, 0.70]
- `ammo_rack` c=[0.00, 2.04, 1.55] s=[1.33, 1.16, 2.54]
- `fuel_tank` c=[-0.94, 1.53, 0.14] s=[0.39, 1.16, 1.55]

## kind 12 · T-90(T-90A) · mbt_rear_powertrain_carousel_ammo
- 布局类型：mbt_rear_powertrain_carousel_ammo；动力：rear；置信度：high；pending_verify：false
- 依据：公开:T-90/T-90A(动力后置,炮塔中部,炮塔下自动装填轮盘,侧舱油箱)；WT:T-90A
- 说明：轮盘取居中低位
- `engine` c=[0.00, 1.58, 2.27] s=[2.08, 0.87, 1.99]
- `transmission` c=[0.00, 0.71, 2.41] s=[1.87, 0.66, 1.70]
- `turret_drive` c=[0.00, 1.71, 0.14] s=[2.01, 0.56, 1.28]
- `barrel` c=[0.00, 1.84, -2.56] s=[0.36, 0.26, 1.70]
- `breech` c=[0.00, 1.73, -0.99] s=[1.36, 0.61, 1.14]
- `track_l` c=[-1.40, 0.71, 0.00] s=[0.65, 1.33, 6.39]
- `track_r` c=[1.40, 0.71, 0.00] s=[0.65, 1.33, 6.39]
- `optics` c=[0.00, 2.37, -0.43] s=[1.08, 0.26, 0.99]
- `ammo_rack` c=[0.00, 1.07, 0.21] s=[2.01, 0.61, 1.99]
- `fuel_tank` c=[-1.36, 1.33, 1.85] s=[0.57, 0.87, 1.70]

## kind 13 · 防空 · spaa_front_right_engine_turret_center
- 布局类型：spaa_front_right_engine_turret_center；动力：front；置信度：low；pending_verify：true
- 依据：公开:履带自行防空通用(驾驶/动力前置,炮塔弹药居中)；具体车型不明
- 说明：动力前置右侧为按类推断,待核对
- `engine` c=[0.70, 1.40, -2.17] s=[0.96, 1.03, 1.82]
- `transmission` c=[-0.51, 0.65, -2.24] s=[1.09, 0.65, 1.68]
- `turret_drive` c=[0.00, 1.78, 0.00] s=[1.60, 0.59, 1.26]
- `barrel` c=[0.00, 1.94, -2.45] s=[0.32, 0.27, 1.68]
- `breech` c=[0.00, 1.84, -0.98] s=[1.15, 0.65, 1.12]
- `track_l` c=[-1.25, 0.76, 0.00] s=[0.58, 1.40, 6.30]
- `track_r` c=[1.25, 0.76, 0.00] s=[0.58, 1.40, 6.30]
- `optics` c=[0.00, 2.54, -0.35] s=[0.96, 0.27, 0.98]
- `ammo_rack` c=[0.00, 1.03, 1.89] s=[1.54, 0.65, 1.68]
- `fuel_tank` c=[-1.18, 1.30, 1.82] s=[0.51, 0.86, 1.54]

## kind 14 · 架桥坦克 · avlb_rear_powertrain_bridge_roof
- 布局类型：avlb_rear_powertrain_bridge_roof；动力：rear；置信度：medium；pending_verify：true
- 依据：公开:履带架桥车(坦克底盘动力后置,车顶携桥,无炮塔)
- 说明：未指模型号
- `engine` c=[0.00, 2.30, 2.48] s=[2.02, 1.35, 2.08]
- `transmission` c=[0.00, 0.99, 2.64] s=[1.79, 0.95, 1.76]
- `track_l` c=[-1.46, 1.03, 0.00] s=[0.67, 1.91, 7.19]
- `track_r` c=[1.46, 1.03, 0.00] s=[0.67, 1.91, 7.19]
- `optics` c=[0.00, 3.69, -2.24] s=[1.12, 0.40, 1.12]
- `ammo_rack` c=[0.00, 1.43, -2.40] s=[1.65, 0.95, 1.60]
- `fuel_tank` c=[-1.38, 1.91, 0.96] s=[0.60, 1.35, 1.92]

## kind 17 · 多用途车(MT-LB) · apc_mid_left_engine_turret_center
- 布局类型：apc_mid_left_engine_turret_center；动力：mid；置信度：medium；pending_verify：false
- 依据：公开:MT-LB(发动机中左,变速箱前置,载员舱后部,车顶机枪)；基线v2.4.6已改中左
- 说明：保留中左发动机
- `engine` c=[-0.94, 0.84, -0.39] s=[0.81, 0.48, 1.94]
- `transmission` c=[0.19, 0.44, -2.06] s=[1.37, 0.44, 1.42]
- `turret_drive` c=[0.00, 1.24, -0.13] s=[1.37, 0.37, 1.03]
- `barrel` c=[0.00, 1.35, -2.26] s=[0.31, 0.18, 1.55]
- `breech` c=[0.00, 1.28, -0.90] s=[1.06, 0.40, 1.03]
- `track_l` c=[-1.22, 0.51, 0.00] s=[0.56, 0.95, 5.80]
- `track_r` c=[1.22, 0.51, 0.00] s=[0.56, 0.95, 5.80]
- `optics` c=[0.00, 1.72, -0.39] s=[0.94, 0.18, 0.90]
- `ammo_rack` c=[0.13, 0.66, 1.74] s=[1.25, 0.44, 1.55]
- `fuel_tank` c=[1.31, 0.88, 1.61] s=[0.37, 0.59, 1.42]

## kind 18 · TOS-1A · mlrs_tracked_rear_powertrain_launcher_center
- 布局类型：mlrs_tracked_rear_powertrain_launcher_center；动力：rear；置信度：high；pending_verify：false
- 依据：公开:TOS-1A(T-72底盘动力后置,炮塔环换装220mm发射装置)；WT:TOS-1
- 说明：无炮管炮闩,炮塔环代表发射回转机构
- `engine` c=[0.00, 1.86, 2.18] s=[2.01, 1.05, 1.90]
- `transmission` c=[0.00, 0.81, 2.24] s=[1.79, 0.74, 1.63]
- `turret_drive` c=[0.00, 2.05, 0.14] s=[1.86, 0.68, 1.22]
- `barrel` c=[0.00, 2.29, -1.22] s=[0.90, 0.37, 1.77]
- `breech` c=[0.00, 2.17, 0.27] s=[1.12, 0.50, 0.95]
- `track_l` c=[-1.46, 0.87, 0.00] s=[0.67, 1.61, 6.12]
- `track_r` c=[1.46, 0.87, 0.00] s=[0.67, 1.61, 6.12]
- `optics` c=[0.00, 2.88, -0.34] s=[1.12, 0.31, 0.95]
- `ammo_rack` c=[0.00, 1.30, 0.14] s=[1.94, 0.74, 1.90]
- `fuel_tank` c=[-1.38, 1.55, 1.70] s=[0.60, 1.05, 1.50]

## kind 19 · M1130(Stryker) · wheeled_ifv_front_right_engine
- 布局类型：wheeled_ifv_front_right_engine；动力：front；置信度：high；pending_verify：false
- 依据：公开:Stryker8x8(发动机前右,传动前置,炮塔/武器站居中,载员舱后)；基线v2.4.6已改前置
- 说明：保留v2.4.6前置发动机
- `engine` c=[0.75, 1.36, -2.33] s=[0.94, 1.00, 1.90]
- `transmission` c=[-0.50, 0.63, -2.41] s=[1.07, 0.63, 1.75]
- `turret_drive` c=[0.00, 1.73, 0.00] s=[1.63, 0.58, 1.31]
- `barrel` c=[0.00, 1.89, -2.55] s=[0.31, 0.26, 1.75]
- `breech` c=[0.00, 1.78, -1.02] s=[1.13, 0.63, 1.17]
- `track_l` c=[-1.19, 0.68, 0.00] s=[0.50, 1.05, 6.12]
- `track_r` c=[1.19, 0.68, 0.00] s=[0.50, 1.05, 6.12]
- `optics` c=[0.00, 2.46, -0.29] s=[0.94, 0.26, 1.02]
- `ammo_rack` c=[0.00, 1.05, 1.97] s=[1.57, 0.68, 1.90]
- `fuel_tank` c=[-1.19, 1.31, 1.97] s=[0.50, 0.89, 1.60]

## kind 20 · BTR-80 · wheeled_apc_rear_right_engine_turret_forward
- 布局类型：wheeled_apc_rear_right_engine_turret_forward；动力：rear；置信度：high；pending_verify：false
- 依据：公开:BTR-80(发动机后右,传动后左,炮塔前中,载员舱中部)；WT:BTR-80
- 说明：8x8行走机构左右对称
- `engine` c=[0.51, 1.35, 2.45] s=[0.98, 0.83, 2.14]
- `transmission` c=[-0.51, 0.60, 2.52] s=[0.95, 0.60, 1.84]
- `turret_drive` c=[0.00, 1.53, -0.46] s=[1.49, 0.51, 1.38]
- `barrel` c=[0.00, 1.67, -2.68] s=[0.30, 0.23, 1.84]
- `breech` c=[0.00, 1.58, -1.07] s=[1.07, 0.56, 1.22]
- `track_l` c=[-1.13, 0.60, 0.00] s=[0.48, 0.93, 6.43]
- `track_r` c=[1.13, 0.60, 0.00] s=[0.48, 0.93, 6.43]
- `optics` c=[0.00, 2.16, -0.61] s=[0.89, 0.23, 1.07]
- `ammo_rack` c=[0.00, 0.97, 0.61] s=[1.37, 0.56, 1.38]
- `fuel_tank` c=[-1.10, 1.11, 1.99] s=[0.48, 0.74, 1.68]

## kind 21 · MRAP · mrap_front_engine_rear_cabin_rws
- 布局类型：mrap_front_engine_rear_cabin_rws；动力：front；置信度：medium；pending_verify：true
- 依据：公开:4x4MRAP(Kozak/MaxxPro类:发动机前置,装甲驾驶舱,后部载员舱,车顶武器站)
- 说明：未指模型号
- `engine` c=[0.00, 1.01, -2.13] s=[1.06, 0.82, 1.34]
- `transmission` c=[0.00, 0.41, -2.07] s=[0.97, 0.38, 1.10]
- `turret_drive` c=[0.00, 1.63, -0.24] s=[0.97, 0.48, 0.98]
- `barrel` c=[0.00, 1.78, -1.22] s=[0.23, 0.24, 1.83]
- `breech` c=[0.00, 1.68, -0.37] s=[0.74, 0.53, 0.85]
- `track_l` c=[-0.87, 0.58, 0.00] s=[0.37, 0.86, 4.88]
- `track_r` c=[0.87, 0.58, 0.00] s=[0.37, 0.86, 4.88]
- `optics` c=[0.00, 2.16, -1.83] s=[0.69, 0.24, 0.61]
- `ammo_rack` c=[0.00, 1.08, 1.59] s=[1.01, 0.62, 1.34]
- `fuel_tank` c=[-0.74, 1.01, 0.85] s=[0.30, 0.77, 1.34]

## kind 22 · MRAP · mrap_front_engine_rear_cabin_rws
- 布局类型：mrap_front_engine_rear_cabin_rws；动力：front；置信度：medium；pending_verify：true
- 依据：公开:4x4MRAP(MaxxPro/Kozak类:发动机前置,V形底盘,后部载员舱,车顶武器站)
- 说明：未指模型号
- `engine` c=[0.00, 1.30, -2.21] s=[1.20, 1.04, 1.43]
- `transmission` c=[0.00, 0.52, -2.15] s=[1.09, 0.52, 1.17]
- `turret_drive` c=[0.00, 2.15, -0.26] s=[1.14, 0.65, 1.04]
- `barrel` c=[0.00, 2.34, -1.24] s=[0.27, 0.33, 1.95]
- `breech` c=[0.00, 2.21, -0.33] s=[0.87, 0.71, 0.91]
- `track_l` c=[-1.03, 0.78, 0.00] s=[0.43, 1.17, 5.20]
- `track_r` c=[1.03, 0.78, 0.00] s=[0.43, 1.17, 5.20]
- `optics` c=[0.00, 2.92, -1.95] s=[0.82, 0.33, 0.65]
- `ammo_rack` c=[0.00, 1.43, 1.69] s=[1.20, 0.84, 1.43]
- `fuel_tank` c=[-0.84, 1.36, 0.84] s=[0.38, 1.04, 1.43]

## kind 23 · 4X4 · light4x4_front_engine_roof_gun
- 布局类型：light4x4_front_engine_roof_gun；动力：front；置信度：medium；pending_verify：true
- 依据：公开:轻型4x4军用越野车(发动机前置,乘员舱中部,车顶机枪)
- 说明：未指模型号
- `engine` c=[0.00, 0.92, -1.51] s=[0.93, 0.75, 0.98]
- `transmission` c=[0.00, 0.37, -1.47] s=[0.85, 0.35, 0.80]
- `turret_drive` c=[0.00, 1.50, -0.18] s=[0.85, 0.44, 0.71]
- `barrel` c=[0.00, 1.63, -0.84] s=[0.20, 0.22, 1.33]
- `breech` c=[0.00, 1.54, -0.22] s=[0.65, 0.48, 0.62]
- `track_l` c=[-0.77, 0.53, 0.00] s=[0.33, 0.79, 3.56]
- `track_r` c=[0.77, 0.53, 0.00] s=[0.33, 0.79, 3.56]
- `optics` c=[0.00, 1.98, -1.33] s=[0.61, 0.22, 0.45]
- `ammo_rack` c=[0.00, 0.97, 1.16] s=[0.89, 0.57, 0.98]
- `fuel_tank` c=[-0.63, 0.92, 0.58] s=[0.28, 0.70, 0.98]

## kind 24 · 挖掘机 · engineering_tracked_rear_engine
- 布局类型：engineering_tracked_rear_engine；动力：rear；置信度：low；pending_verify：true
- 依据：公开:履带挖掘/工程车通用(动力后置或中后置,前部驾驶室工作臂,履带底盘)
- 说明：驾驶室与工作臂不建盒
- `engine` c=[0.00, 1.81, 1.29] s=[2.24, 1.19, 1.29]
- `transmission` c=[0.00, 0.79, 1.38] s=[1.98, 0.79, 1.01]
- `track_l` c=[-1.68, 0.86, 0.00] s=[0.77, 1.58, 4.14]
- `track_r` c=[1.68, 0.86, 0.00] s=[0.77, 1.58, 4.14]
- `optics` c=[0.00, 2.97, -1.29] s=[1.29, 0.33, 0.64]
- `ammo_rack` c=[0.00, 1.19, -1.29] s=[1.89, 0.79, 0.92]
- `fuel_tank` c=[-1.59, 1.58, 0.55] s=[0.69, 1.06, 1.01]

## kind 25 · 地面无人车 · ugv_small_tracked_rear_powertrain
- 布局类型：ugv_small_tracked_rear_powertrain；动力：rear；置信度：low；pending_verify：true
- 依据：公开:小型履带无人车通用(动力/电池后置,前部观瞄载荷,两侧履带)
- 说明：尺寸1.37x0.81x1.5m
- `engine` c=[0.00, 0.45, 0.33] s=[0.69, 0.32, 0.30]
- `transmission` c=[0.00, 0.20, -0.27] s=[0.63, 0.21, 0.33]
- `track_l` c=[-0.52, 0.23, 0.00] s=[0.27, 0.39, 1.32]
- `track_r` c=[0.52, 0.23, 0.00] s=[0.27, 0.39, 1.32]
- `optics` c=[0.00, 0.73, -0.03] s=[0.41, 0.10, 0.36]

## kind 26 · 飞毛腿(Scud) · tel_front_engine_front_cab_missile_rear
- 布局类型：tel_front_engine_front_cab_missile_rear；动力：front；置信度：high；pending_verify：false
- 依据：公开:MAZ-543/飞毛腿TEL(双前驾驶舱,发动机中前,后部导弹发射筒,8x8)；基线v2.4.6已改前置
- 说明：保留v2.4.6前置发动机
- `engine` c=[0.00, 1.99, -4.47] s=[1.54, 1.23, 2.98]
- `transmission` c=[0.00, 0.87, -4.61] s=[1.38, 0.87, 2.71]
- `track_l` c=[-1.04, 0.94, 0.00] s=[0.39, 1.45, 11.92]
- `track_r` c=[1.04, 0.94, 0.00] s=[0.39, 1.45, 11.92]
- `optics` c=[0.00, 3.19, -5.42] s=[0.82, 0.36, 1.08]
- `ammo_rack` c=[0.00, 2.03, 3.39] s=[1.24, 1.01, 2.98]
- `fuel_tank` c=[-1.02, 1.63, 1.35] s=[0.44, 1.23, 3.25]

## kind 27 · T-72 · mbt_rear_powertrain_carousel_ammo
- 布局类型：mbt_rear_powertrain_carousel_ammo；动力：rear；置信度：high；pending_verify：false
- 依据：公开:T-72(动力后置,炮塔中部,炮塔下自动装填轮盘,侧舱油箱)
- 说明：T-72家族同布局
- `engine` c=[0.00, 1.61, 2.22] s=[2.13, 0.88, 1.94]
- `transmission` c=[0.00, 0.72, 2.36] s=[1.91, 0.67, 1.67]
- `turret_drive` c=[0.00, 1.74, 0.14] s=[2.06, 0.57, 1.25]
- `barrel` c=[0.00, 1.86, -2.50] s=[0.37, 0.26, 1.67]
- `breech` c=[0.00, 1.76, -0.97] s=[1.40, 0.62, 1.11]
- `track_l` c=[-1.43, 0.72, 0.00] s=[0.66, 1.35, 6.25]
- `track_r` c=[1.43, 0.72, 0.00] s=[0.66, 1.35, 6.25]
- `optics` c=[0.00, 2.41, -0.42] s=[1.10, 0.26, 0.97]
- `ammo_rack` c=[0.00, 1.09, 0.21] s=[2.06, 0.62, 1.94]
- `fuel_tank` c=[-1.40, 1.35, 1.80] s=[0.59, 0.88, 1.67]

## kind 28 · 喀秋莎(BM-13) · truck_front_engine_rocket_launcher_rear
- 布局类型：truck_front_engine_rocket_launcher_rear；动力：front；置信度：medium；pending_verify：true
- 依据：公开:BM-13喀秋莎(ZIS-6底盘,驾驶室发动机前置,后部导轨发射架)
- 说明：按BM-13类近似
- `engine` c=[0.00, 1.24, -2.50] s=[0.99, 0.96, 1.62]
- `transmission` c=[0.00, 0.51, -2.43] s=[0.90, 0.45, 1.32]
- `track_l` c=[-0.82, 0.68, 0.00] s=[0.34, 1.01, 6.18]
- `track_r` c=[0.82, 0.68, 0.00] s=[0.34, 1.01, 6.18]
- `optics` c=[0.00, 2.48, -2.65] s=[0.65, 0.28, 0.74]
- `ammo_rack` c=[0.00, 1.75, 1.32] s=[1.20, 0.96, 2.80]
- `fuel_tank` c=[-0.82, 1.27, 0.15] s=[0.34, 0.96, 1.62]

## kind 29 · T-90M · mbt_rear_powertrain_carousel_ammo
- 布局类型：mbt_rear_powertrain_carousel_ammo；动力：rear；置信度：high；pending_verify：false
- 依据：公开:T-90M(动力后置,炮塔中部,自动装填轮盘,侧舱油箱)；WT:T-90M
- 说明：ERA保持无盒
- `engine` c=[0.00, 1.87, 2.31] s=[2.30, 1.02, 2.02]
- `transmission` c=[0.00, 0.84, 2.46] s=[2.06, 0.78, 1.74]
- `turret_drive` c=[0.00, 2.02, 0.14] s=[2.22, 0.66, 1.30]
- `barrel` c=[0.00, 2.17, -2.60] s=[0.40, 0.30, 1.74]
- `breech` c=[0.00, 2.05, -1.01] s=[1.50, 0.72, 1.16]
- `track_l` c=[-1.54, 0.84, 0.00] s=[0.71, 1.56, 6.51]
- `track_r` c=[1.54, 0.84, 0.00] s=[0.71, 1.56, 6.51]
- `optics` c=[0.00, 2.80, -0.43] s=[1.19, 0.30, 1.01]
- `ammo_rack` c=[0.00, 1.26, 0.22] s=[2.22, 0.72, 2.02]
- `fuel_tank` c=[-1.50, 1.56, 1.88] s=[0.63, 1.02, 1.74]

## kind 30 · M1A2 · mbt_rear_gas_turbine_bustle_ammo
- 布局类型：mbt_rear_gas_turbine_bustle_ammo；动力：rear；置信度：high；pending_verify：false
- 依据：公开:M1A2Abrams(AGT1500燃气轮机与传动后置,炮塔中部,尾舱弹药,后侧油箱)；WT:M1A2_Abrams
- 说明：弹药架取炮塔尾舱高位
- `engine` c=[0.00, 1.97, 2.48] s=[2.19, 1.22, 2.24]
- `transmission` c=[0.00, 0.88, 2.72] s=[2.02, 0.82, 1.92]
- `turret_drive` c=[0.00, 2.24, 0.00] s=[2.37, 0.75, 1.44]
- `barrel` c=[0.00, 2.45, -2.88] s=[0.44, 0.34, 1.92]
- `breech` c=[0.00, 2.31, -1.04] s=[1.67, 0.82, 1.28]
- `track_l` c=[-1.71, 0.95, 0.00] s=[0.79, 1.77, 7.21]
- `track_r` c=[1.71, 0.95, 0.00] s=[0.79, 1.77, 7.21]
- `optics` c=[0.00, 3.20, -0.32] s=[1.32, 0.34, 1.12]
- `ammo_rack` c=[0.00, 2.92, 1.44] s=[2.55, 0.54, 1.12]
- `fuel_tank` c=[-1.62, 1.56, 2.24] s=[0.70, 1.16, 1.76]

