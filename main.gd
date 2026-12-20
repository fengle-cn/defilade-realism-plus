extends Node
## 拟真强化 · Realism+  v2.10.2
## v2.10.2：面板滚动 + 界面字体粗细 + “其它设置”去重 + 弹种开关（协议保持 4，不改 net/ 与握手字段/哈希；保留 v2.10.1 全部功能与自测）——① “其它设置”子页去掉重复的顶部提示 Label：字号/粗细设置行各只显示一次标题，说明只放 tooltip 与底部说明。② 新增设置 ui_font_weight（float，默认 0.75，范围 -0.25–1.5，步长 0.05，标签“界面字体粗细（额外字重，0=原字重）”）与新增 ui/font_weight.gd 运行时控制器：扫描 Control/Label3D 字体资源（font/normal_font/bold_font/italics_font/bold_italics_font/mono_font、Label.label_settings.font、Label3D.font），记录原 fallbacks 与含中文 RID 的 embolden/MSDF，按 `原 embolden + ui_font_weight` 应用并给缺中文的拉丁字体补系统 CJK fallback（FontVariation.variation_embolden）；0 时完整恢复；弱引用队列 + node_added + theme_changed + 2 秒心跳；与 ui/font_size.gd 独立共存；“其它设置”子页加粗细行（-/数值 %.2f/+/恢复默认 0.75）；纯客户端视觉设置，不进 MP_SYNC_KEYS/MP_DEFAULTS/握手哈希，联机客户端可本地修改。③ Alt+F8 面板改为 frame 内唯一外层 ScrollContainer（RealismPanelScroll，横向 DISABLED/纵向 AUTO，frame 顶部 100、底部留 24、竖向锚到底并 clip_contents），去掉子页内层 ScrollContainer/固定 620 高度，主面板与全部子页统一外层滚动；面板打开时在面板矩形内处理鼠标滚轮（±48px，不抢游戏滚轮/缩放）；刷新重建尽量保留 scroll_vertical；窗口缩放由锚点自动适配。④ 主面板在“乘员细化/步兵补位”之后新增“载具分弹种（待平衡）”复选框（ammo_system），注册标签同步为“载具分弹种（待平衡）”，描述注明弹种/穿深换算/AI 选弹/装填时间仍属初步平衡、待后续实测调整，关闭回到 v2.8.0 原版整弹池/原版装填。
## v2.10.1：弹种平衡 + KOH1 双开隐藏多余行 + “其它设置”界面字体大小（协议保持 4，不改 net/ 协议与握手字段/哈希）——① 弹种穿深统一换算：ammo_table.json consts 新增唯一常量 pen_scale=0.315，保留 WT 原始 pen_mm/through，运行时 game_pen = through×pen_scale，壳弹 shell_armour_k = game_pen/150、火箭/ATGM rocket_armour = game_pen（HE/HEI/Canister 同路径，HE 爆炸仍靠 blast_k）；WT 10m 数据修正（3BM22 425 / 3BM42 457 / 3BM46 532 / 3OF26 42 / DM53A1=DM63A1 653 / DM11 37 / M829A3 633 / M830A1 350 / M1028 30 blast_k 1.60 / 3UOF19→3OF70 36 / TOW2A 800 新增 / TOW2B 100 顶攻未建模不进池 / 3BM42-2 544 新增）；池：TANK/T-90A 3BM46×4→3BM60×4、T-90M 3BM42×4→3BM42-2×4、BMP-3 默认 3OF70×12、M2A3 默认/池 TOW2A×4；AI 选弹：MBT/重甲→最高穿深 AP，轻甲/软皮→默认 AP 优先（用尽或无法有效击穿再回退高档），步兵→HE/HEI→HEAT→AP（不强迫 M1028），空中→仅实际目标为空中单位时套用（不再看 _mg_air），无匹配/无目标显式保持当前可用弹种；ammo_auto_player=true 时玩家手动选弹下一发优先（一发后清除覆盖）。② infantry_ui.gd：koh1 接管时不再追加“伤势/状态：由断肢接管”固定行，保留 KOH1 动态行与压力/老兵/士气，空则显示 KOH1：无伤情记录；ABSENT 保持原行。③ 新增设置 ui_font_scale（0.8–1.5，默认 1.0，纯客户端视觉、不进联机同步/哈希）与 Alt+F8 主面板“其它设置…”子页（显示当前值/±/恢复默认 1.0）；新增 ui/font_size.gd 运行时控制器（Control 字体大小主题项 + LabelSettings.font_size + RichTextLabel 五类字号，弱引用队列 + theme_changed，1.0 完全恢复原值，不动字重/Label3D/兵牌）。保留 v2.10.0 全部功能与自测。
## v2.10.0：逐车细化载具组件盒（只改组件布局数据与测试/文档，不改碰撞/穿深/伤害/HP/乘员/装甲/联机协议）——28 辆地面车全部由通用模板改为逐车 AABB 布局：按实车（或按类推断）区分动力前置/后置/中置（6 辆 MBT 与 BMP-3/BTR-80/TOS-1A/架桥/工程车/UGV 后置；M2A3/M1130/Scud/APC/卡车/皮卡/MRAP/4x4/SPG/SPAA 前置；MT-LB 中左）；炮塔旋转机构居中上半部（|x|≤0.25W、|z|≤0.25L）；炮管自炮塔前伸、炮闩在其后；弹药架区分 T 系列炮塔下轮盘低位 / Leopard 2A7V 前左 / M1A2 炮塔尾舱高位 / 卡车后部；油罐侧舱；履带与轮式行走机构左右对称分侧；关键组件重叠目标 ≤10%（实测最大 4.3%）。`component_table.json` 每车新增 `layout{type,powertrain,source,confidence,pending_verify,note}`，版本 1.1.0；新增 `NOTES-v2.10.0-组件盒布局.md` 逐车列出布局/每盒 c/s/依据/置信度/未验证项；ERA 保持无盒、直升机保持 zone map；联机协议仍为 4（仅版本号同步 2.10.0）。v2.9.0 全部功能保留。
## v2.9.0：载具分弹种 + 断肢 UI——将弹药模块并入模组（ammo/ammo_table.json、ammo_subsystem.gd、ammo_ui.gd）：8 辆车 9 个受支持槽位（TANK 0、LEOPARD 2A7V 7、BMP-3 8 主炮+导弹、M2A3 9 导弹、T-90/T-90A 12、T-72 27、T-90M 29、M1A2 30）按弹种分配弹药池（最大余数法，池和始终等于 hull_ammo）；AI 按目标类别自动选弹（装甲→最高穿深 APFSDS/AP、轻/软→HEAT 否则 HE、步兵→HE 否则 HEAT/AP、空中→专用/高爆，无目标保持）；玩家载具默认手动（Alt+V 循环 / 左下弹药条点击切换，跳过余量 0）；装填时间按 War Thunder Wiki 基础值（白板/未加乘员等级）写入每个槽位 reload_s，人工装填再乘原版 Veteran 倍率与 Realism+ 乘员倍率（自动装填只取 reload_s），倍率只乘一次、不二次乘旧 RELOAD；联机协议 3→4：新增 KIND_AMMO(255)/SUB_AMMO_FULL(7) 房主权威弹药快照（1Hz 心跳+变化即发）与 MSG_RP t=3 客户端切弹请求（房主校验队伍归属后 host_select），客户端只读快照；新增设置 ammo_system（默认开）/ammo_auto_ai（默认开）/ammo_auto_player（默认关），关闭 ammo_system 完全等价 v2.8.0；koh1 双开时步兵面板改为多行只读状态（断肢伤势全部行/行动失能/后送/分诊中文映射，ABSENT 不显示、UNSUPPORTED/未同步给出提示），保留 status_line 兼容。不新增破片系统，不改 koh1。保留 v2.8.0 全部功能与自测。
## v2.8.0：性能优化（不改玩法数值/规则/协议/同步字段）——步兵空间查询由 O(N²) 改为均匀网格（cell 8m，按队分桶，圆形桶裁剪，30m 一次查询累计 8/10/12/15/30 各档与班长 8/10；处决/搜刮/战友协助同一轮网格内完成；`_rp_buddy_near` 不再在 20Hz 热路径全量扫描）；保留 `_rp_spatial_reference` 暴力参考实现用于等价测试；新增轻量计数器（`_pf_*`，默认静默）与 `--rp-perftest` 无头性能入口；载具卡 vm 补丁按签名缓存（dossier 每帧重建 vm 时仅复用缓存结果，不重建 crew/plan/harm）；`_patch_marks` 在 `_process` 中降频到 10Hz（测试直接调用不受影响）；士气更新减少临时容器分配；疼痛/休克等计时器保持 20Hz。原版左下角载具卡新增绘制层 `ui/hull_seat_overlay.gd`（作为 HullCard 子节点只画第 3/4 席及以后的乘员点，不改游戏脚本/pck，随卡片动画/几何/状态刷新，颜色样式与原版 `_seat` 一致）。保留 v2.7.0 全部功能与自测。
## v2.7.0：步兵全量——独立物理伤情层（KOH1_ABSENT：近似命中区域、疼痛/休克/伤口负荷、骨折、挤压伤；inf_trauma）；真实创伤可选档（inf_trauma_real，默认关：97% 头部命中即死、第 4 次关键器官命中必死、本局内不可逆属性扣除、有限感染→脓毒症→死亡链）；急救链（inf_aidchain：战友协助 +25% 自救速度、分诊标签）；小队/全队士气与恐慌链（inf_morale：公式/滞回/压力倍率/投降门槛/最后抵抗/投降连锁/同队崩溃连锁）；指挥通信（inf_command：班长阵亡失联 15 秒 discipline/patience ×0.72 到期恢复、Squad.focus 轻量聚焦）；步兵面板新增伤情/小队士气/全队士气与状态提示；原版左下角载具卡 vm 补丁（3/4 席成员组、断履/爆胎与缺员提示，联机 puppet 同步）；联机协议 2→3，KIND_INF 扩展 pain/shock/wound_load/骨折/挤压伤/器官/感染/士气/通信/最后抵抗；koh1 复核至 v5.3.4（含 v250 native profile）。老兵隐藏 XP 系统不动（不写 record.xp/grade）。
## v2.6.0：断肢（koh1 v5.2.3）共存与只读联动——检测三态（ABSENT/COMPAT/UNSUPPORTED，≤0.25s 轮询，支持加载顺序与运行时切换）；koh1 启用时 Realism+ 让位重叠物理层（不写 aim_spread/hit_limp/hit_limp_leg/stagger_t，不做随机部位/躯干流血/清醒自救/倒地自稳/爬行限速，清状态不覆盖 koh1 值）；只读 koh1 API 做伤情→压力（evac_tier/断肢/分诊，医疗后送停止，老兵/领导/硬核倍率照旧）与步兵面板 KOH1 行；联机协议升级到 proto 2，设置/握手加入 koh1_present/koh1_active/koh1_version/koh1_api/koh1_net_full，双方 koh1 启用状态/版本/API 不一致时拒绝或回退关闭，客户端只显示房主同步的压力。koh1 为可选外部模组，不是依赖；单机/联机数值、载具/乘员/组件/装甲/心理/老兵/搜刮/惨叫不变。
## v2.5.1：修补——联机握手超时改为 catch-up 感知（等客户端 catch-up 完成后 6 秒宽限，catch-up 中受 120 秒上限，读不到 catch-up 状态 30 秒兜底，已 ACK 不再误拒）；重写免工坊安装包顶层 README；同步测试记录。单机/联机数值、NetPart 字段、UI 文案与版本门控不变。
## v2.5.0：联机适配——同版本同设置的好友/私服 PvE/PvP 启用 Realism+：房主权威模拟，客户端只接收并显示；版本+协议握手（不一致/未安装拒绝加入），房主设置快照广播（客户端 F8 只读）；新增 NetPart 同步载具血量/组件/乘员/步兵 RP 状态，支持晚加入完整状态；单机/原版/SoloSplit 行为不变。
## v2.4.10：适配 0.1.250 官方 Balance1218 原版上限：_vanilla_max 读取新版官方坦克 360 / 弹药车×1.2，仅用于原版上限与比例；Realism+ 目标血量不变（平衡/硬核分别约为官方 1.25×/1.50×）。新增 3 项版本数值自测。
## v2.4.9：修复原版 BLAST_SURVIVAL 把爆炸高伤步兵留在 11 HP“免死击飞/爬起”状态的问题：lethal_blast 开启时，blast_spared 且 HP<=11 的步兵补判死亡；保留原版受伤但不死的其他情况。
## v2.4.8：载具主炮/机枪按对自身威胁度排序瞄准目标——锁定本车 > ATGM > 火箭筒 > LMG/精确射手 > 步枪/支援 > 其他；同档按距离择优，保留原版索敌与开火条件。
## v2.4.7：普通击毁时搭载步兵（bay 的 inside/on_top）也随车全灭，不再 bail_out/throw_riders 跳车或甩出；已下车/车外独立步兵不受影响；门控关闭/原版/联机仍走原版 bay.on_hull_killed。
## v2.4.6：普通击毁改为车上乘员组全部死亡（与殉爆/全损同口径，不再弃车逃生；门控关闭/原版/联机回退原版）；修正 M2A3、MT-LB、M1130 Stryker、Scud 发动机位置盒（只改有依据的组件，不动装甲/HP/乘员表）。
## v2.4.5：修复合并兵牌血量在游戏原版值与模组值之间抖动；删除击毁/殉爆提示 toast；发动机损坏后可靠停机（组件/旧模块/注入 _drive 与速度倍率 0）；前哨驻军/挂起步兵跳过模组姿态指令并为装死加状态检查与最短保持。
## v2.4.4：版本门控放宽——游戏同一 major.minor（如 0.1.x）内免每次调门控，未完整自测的构建只记一次警告；引擎版本仍保持严格匹配。
## v2.4.3：新增选中单个步兵时的底部状态面板（压力/老兵/伤势/倒地与自稳计时）；适配正式版 v0.1.247（版本门控与三张数据表）。
## v2.4.2：界面整理——Alt+F8 的“步兵部位损伤”子面板改名“步兵设置”（F9 总开关名同步），全部步兵功能开关保留在该子面板；玩法与数值不变。
## v2.4.1：修复旧爆炸高伤规则提前吞掉流血倒地（现在仅流血归零的倒地进入 30/20 秒窗口，爆炸高伤仍立即死亡）；修复 inf_psych 关闭后残留压力瞄准惩罚；倒地自稳条件不满足时清零计时；搜刮改为从同阵营尸体实际库存扣除。
## v2.4.0：新增步兵完整状态链（流血 28/60 与硬核 22/48、倒地 30/20 秒死亡窗口、爬行 35%/40%、2.5 秒处决、清醒自救 8/10 秒、倒地自稳 15/18 秒）、压力/心理（50/75/90 阈值、投降/装死）、老兵成长（隐藏经验 新兵/老兵/精英）、冲击波掩体与 6 秒烟尘、搜刮尸体与惨叫警戒；载具故障彩字移除并合并到底部面板，mod_notify 默认 false；新增 inf_selfaid/inf_psych/inf_veteran/inf_scavenge/inf_scream 开关；适配 0.1.246（门控不变）。
## v2.3.4：合并 v2.3.3 性能专项并适配正式版 v0.1.246（更新版本门控与数据版本；crew 门控兜底恢复 0.5s）；其余行为同 v2.3.3。
## v2.3.3：性能专项（行为等价，不改玩法/数值/UI/网络门控）——UI 节点改 SceneTree 事件增量登记（去掉稳态整树 DFS）、_patch_marks 改缓存数组（去掉每帧 find_children）、_patch_hull_cards 载具字典缓存、高频设置读取缓存（setting_changed+5s 兜底）、单进程模式永久跳过 SoloSplit 空扫、_freeze_lay 计数早退、crew 门控事件化、底部面板状态签名去重、乘员空闲物理帧休眠（1s 心跳+事件唤醒）；新增默认关闭的性能诊断开关 REALISM_PERF_LOG=1。
## v2.3.1：面板改为点击选中单位显示 + 装甲表按 WT 基础厚度/专家评议统一换算；含 v2.3.0 的内置乘员细化子系统（crew/）+ 组件独立血量与位置盒（发动机/传动/炮塔旋转/炮管/炮闩/双履带/观瞄/弹药架/油罐/ERA）、统一单次穿深判定、真实穿透事件驱动；旧掉血推断仅 Crew 关闭兼容；原版难度硬关
## 加载器适配：所有宿主调用集中在 Host 适配层（DefiladeSE 直通；换别的加载器走回退实现）
## DefiladeSE 模组：规则对 AI 与玩家同等生效。
## 难度档位：原版 / 平衡 / 硬核 / 自定义（逐单位改数值，改完即时生效）
## Alt+F8 打开面板，Alt+F6 循环切换难度。

const TICK_DT := 0.05
const CUSTOM := "自定义"
const HOTKEY_FILE := "user://realism_plus_hotkeys.json"

# 同场景其它模组占用的快捷键（用于启动检测：裸键撞车会同时弹两个界面，弱机可能直接闪退）
const PEER_KEYS := {
	"ai_grace": { "keys": [KEY_F8], "label": "ai_grace（单人修改器）" },
	"china_armor_preview": { "keys": [KEY_F9], "label": "中国阵营预览" },
}

const PRESETS := {
	"原版": [false, false, true, true, 1.0, false, false],
	"平衡": [true, false, false, true, 1.5, true, true],
	"硬核": [true, true, false, false, 1.8, true, true],
}
const PRESET_KEYS := ["lethal_blast", "lethal_small", "trench_damage", "trench_aim", "armor_scale", "modules", "kind_balance"]

const DESCS := {
	"lethal_blast": "爆炸/炮击/破片把步兵打倒时直接判死，不等医疗兵。关闭则恢复原版“倒地可救”。",
	"lethal_small": "硬核档专用：步枪/机枪等小口径把步兵打倒时有 35% 概率直接死亡。",
	"trench_damage": "战壕内射手对可见目标的伤害 +34%（原版机制，开关可关）。",
	"trench_aim": "战壕内射手瞄准锥更窄、更准（原版机制，开关可关）。",
	"armor_scale": "全部载具的血量倍率（相对 300 基础值）。平衡档默认 1.5，硬核档 1.8。",
	"modules": "载具部位损伤总开关：发动机/方向机/观瞄/负重轮/起火/反应装甲都受它控制。",
	"mod_mbt": "只对主战坦克启用部位损伤。",
	"mod_ifv": "只对步战车/装甲运兵车启用部位损伤。",
	"mod_notify": "旧版兼容项（默认关）：已不再在车顶绘制故障彩字，载具故障合并到底部组件面板。",
	"inf_selfaid": "清醒自救止血、倒地自稳、爬行限速与 2.5 秒处决（需步兵总开关开启）。",
	"inf_psych": "压力/心理：压制、友军阵亡、孤立、流血累积压力；50/75 影响瞄准，≥90 崩溃投降或装死。",
	"inf_trauma": "独立物理伤情（仅无 koh1 时）：近似命中区域的疼痛/休克/伤口负荷、肢体骨折、爆炸挤压伤；koh1 启用时自动忽略。",
	"inf_trauma_real": "真实创伤可选档（默认关，仅无 koh1 时）：97% 头部命中即死、第 4 次关键器官命中必死、本局内不可逆属性扣除、45s 感染→60s 脓毒症→90s 死亡链；建议硬核难度使用。",
	"inf_aidchain": "急救链（仅无 koh1 时）：3.5m 内合格友军使清醒自救速度 ×1.25；面板显示紧急/优先/轻伤/稳定分诊标签。",
	"inf_morale": "小队/全队士气（0-100）：压力倍率、投降门槛、最后抵抗与投降/崩溃连锁；敌方同规则但不显示敌方数据。",
	"inf_command": "指挥通信：班长阵亡/失联后 15 秒内小队 brain.discipline/patience ×0.72（到期恢复原值）；可用时轻量设置 Squad.focus。",
	"inf_veteran": "老兵成长：击杀/击倒/自救/被救起积累隐藏经验；新兵/老兵/精英轻度修正，不写回原版军衔。",
	"inf_scavenge": "从同阵营尸体搜刮弹匣/手雷/烟雾，反坦克兵尸体可搜火箭弹；每具尸体一次。",
	"inf_scream": "士兵首次失能或死亡时惨叫，12 米内敌人向声源警戒搜索 3 秒。",
	"at_boost": "开启后火箭筒/反坦克导弹命中额外 +50% 伤害，用于抵消血量倍率；默认关。",
	"unstick": "AI 载具卡住 5 秒后自动倒车脱困，避免堵路。",
	"hp_display": "把悬停血条、属性卡、左下角单位页改成实际生效血量；关闭则显示游戏原版比例。",
	"veh_engine": "坦克/步战车后部被击穿时发动机报废，车辆停驶并冒烟。",
	"veh_lay": "炮塔正面被击穿时方向机损坏，炮塔锁死、主炮与同轴机枪无法开火，带倒计时。",
	"veh_optics": "炮塔中弹后短暂降低命中率（观瞄抖动），有冷却。",
	"veh_gear": "履带区被击穿时可能直接打断履带。",
	"veh_fire": "后部被击穿后起火，持续掉血 8 秒，可被修理扑灭。",
	"veh_era": "主战坦克侧面/炮塔前两次被击穿各减伤 50%（反应装甲）。",
	"heli_tail": "尾桨受损后 9 秒迫降/坠毁。",
	"heli_rotor": "主旋翼受损后爬升与机动受限。",
	"heli_fire": "发动机起火，15 秒后坠毁。",
	"heli_rack": "挂架失效：火箭弹无法补充，打空后无法再装填。",
	"inf_parts": "步兵按部位受伤：腿慢、手臂抖、头部重伤；可开关。",
	"inf_blast": "近失弹对步兵造成压制（移速/瞄准下降），并包含冲击波、掩体衰减与 6 秒烟尘；可开关。",
	"parts_heli": "直升机损伤总开关，独立于载具与步兵；关闭后清掉尾桨/起火/旋翼状态。",
	"parts_inf": "步兵设置总开关，独立于载具与直升机；关闭后立即清除全部步兵效果（部位损伤、爆炸压制及 v2.4.0 新增功能）。",
	"crash_fix": "坠机落地 2 秒仍未判死时强制判残骸，避免卡在“正在坠落”。",
	"crew_refinement": "内置乘员细化 + 组件独立血量：32 车 1-4 人四岗位、昏迷/受伤/死亡/换岗、入射角+分区装甲跳弹（统一单次判定）、发动机/传动/炮塔旋转/炮管/炮闩/双履带/观瞄/弹药架/油罐/ERA 独立 HP 与位置盒、殉爆延迟、底部合并面板。关闭后完全等同 v2.1.5；原版难度/联机/PvE 始终不启用。",
	"infantry_refill": "乘员细化开启时：是否允许附近步兵自动上车补位（原版行为）。默认关闭，只允许车内乘员互相换岗。",
	"ammo_system": "载具分弹种（待平衡）：8 辆车 9 个槽位按弹种分配弹药池、AI 按目标选弹、Alt+V / 左下弹药条切换；装填按 WT 基础值区分自动/人工装填。弹种、穿深换算（pen_scale）、AI 选弹与装填时间仍属初步平衡，待后续实测调整。关闭后回到 v2.8.0 的原版整弹池/原版装填行为；原版难度不启用，联机客户端只读/客机回退行为保持原样。",
	"ammo_auto_ai": "AI 载具自动选弹（默认开）：装甲目标用最高穿深 APFSDS/AP，轻/软目标用 HEAT（无则 HE），步兵用 HE（无则 HEAT/AP），空中目标用专用/高爆；无目标保持当前弹种。关闭后 AI 按当前所选弹种开火。",
	"ammo_auto_player": "玩家载具自动选弹（默认关）：默认由玩家用 Alt+V 或左下弹药条手动切换；开启后玩家载具也按目标自动选弹（仍可在开火前手动改选，下一发生效）。",
	"ui_font_scale": "界面字体大小倍率（0.8–1.5×）：默认 1.0（原版大小）；即时生效；仅影响界面文字大小（不改变字体粗细，粗细由“界面字体粗细”单独控制；不改 3D 标记与单位兵牌）；纯客户端视觉设置，不参与联机同步。恢复默认=1.0。",
	"ui_font_weight": "界面字体粗细（额外字重，0=原字重）：默认 0.75，推荐 0.5–1.0，0=原字重，负数变细，范围 -0.25–1.5；即时生效；纯客户端视觉设置，不参与联机同步；恢复默认 0.75。与独立“中文字体粗细”模组二选一，或把本模组粗细设为 0。",
}


func _desc(key: String) -> String:
	return String(DESCS.get(key, ""))

const BLAST_HP_MIN := 58.0     # 倒地前最后一帧血量 >= 该值视为爆炸/大口径致死
const BLAST_SPARED_HP_REF := 11.0  # 原版 Soldier.BLAST_SPARED_HP；仅用于识别原版“炸不死”分支
const SMALL_KILL_CHANCE := 0.35
const AT_BONUS := 0.5      # 反坦克补偿：识别到火箭筒/导弹命中时追加的伤害比例

# 载具类别（kind 索引取自 Vehicle.Kind）
const CLASS_MBT := [0, 7, 12, 27, 29, 30]          # TANK LEOPARD T90 T72 T90M M1A2
const CLASS_IFV := [1, 8, 9, 17, 19, 20]           # APC BMP BRADLEY MTLB STRYKER BTR
const CLASS_LIGHT := [2, 3, 4, 10, 21, 22, 23, 24, 25, 26, 28]  # 软皮/轻装甲
const CLASS_SUP := [5, 11, 13, 14, 18]             # 火炮 雷达 SAM 架桥 TOS
const CLASS_AIR := [6, 15, 16, 31]                 # HIND APACHE BLACKHAWK KA52

# 逐单位耐久系数（相对原版），用于修正原版“BMP 与 T-90 同血”的倒挂。
const KIND_SCALE := {
	0: 1.00, 1: 0.55, 2: 0.24, 3: 0.28, 4: 0.24, 5: 0.50,
	6: 1.20, 7: 1.00, 8: 0.60, 9: 0.62, 10: 0.35, 11: 0.30,
	12: 1.05, 13: 0.40, 14: 0.65, 15: 1.00, 16: 0.90, 17: 0.55,
	18: 0.65, 19: 0.58, 20: 0.58, 21: 0.40, 22: 0.45, 23: 0.20,
	24: 0.40, 25: 0.10, 26: 0.30, 27: 1.00, 28: 0.26,
	29: 1.05, 30: 1.05, 31: 1.15,
}

const VEH_NAMES := {
	0: "坦克", 1: "多用途车", 2: "卡车", 3: "冰雹",
	4: "武装皮卡", 5: "2S35", 6: "HIND", 7: "2A7V",
	8: "BMP-3", 9: "M2A3", 10: "弹药车", 11: "雷达车",
	12: "T-90", 13: "防空", 14: "架桥坦克", 15: "AH-64",
	16: "UH-60", 17: "多用途车", 18: "TOS-1A",
	19: "M1130", 20: "BTR-80", 21: "MRAP",
	22: "MRAP", 23: "4X4", 24: "挖掘机", 25: "地面无人车",
	26: "飞毛腿", 27: "T-72", 28: "喀秋莎",
	29: "T-90M", 30: "M1A2", 31: "KA-52",
}

# 步兵按兵种修正（SoldierClass.Kind 索引）
const INF_SCALE := {
	0: 1.00, 1: 1.05, 2: 0.95, 3: 0.95, 4: 1.00, 5: 0.90,
	6: 1.00, 7: 0.90, 8: 0.85, 9: 0.95, 10: 1.00, 11: 0.90,
	12: 0.85, 13: 0.90, 14: 0.90, 15: 0.85, 16: 0.85, 17: 0.90,
}
const INF_NAMES := {
	0: "步枪兵", 1: "机枪手", 2: "精确射手", 3: "医疗兵", 4: "支援兵",
	5: "火箭筒手", 6: "无人机操作员", 7: "迫击炮射手", 8: "迫击炮弹药手",
	9: "医疗后送兵", 10: "工兵", 11: "车组", 12: "搬运工", 13: "防空导弹兵",
	14: "反坦克导弹手", 15: "反坦克弹药手", 16: "狙击手", 17: "观察员",
}

# kind → CommandLayer.Tool（用于读取社区整合包写进 Engine meta 的替换单位名）
const VEH_TOOL := {
	0: 15, 1: 14, 2: 19, 3: 16, 4: 17, 5: 18, 6: 23, 7: 34,
	8: 35, 9: 36, 10: 30, 11: -1, 12: 47, 13: 48, 14: 51, 15: -1,
	16: 52, 17: -1, 18: 61, 19: 64, 20: 65, 21: 62, 22: 63, 23: 66,
	24: 75, 25: 78, 26: 81, 27: 79, 28: 80,
}
const INF_TOOL := {
	0: 9, 1: 10, 2: 12, 3: 11, 5: 27, 6: 13, 7: 21, 8: -1, 9: 29,
	10: 31, 11: -1, 12: -1, 13: 49, 14: 56, 15: -1, 16: 59, 17: -1,
}

const CUSTOM_FILE := "user://realism_plus_custom.json"
const NAMES_FILE := "user://realism_plus_names.json"
const VEH_STEP := 0.05
const VEH_MIN := 0.05
const VEH_MAX := 3.0
const INF_STEP := 0.05
const INF_MIN := 0.50
const INF_MAX := 2.00
const CUSTOM_MAX_PRESETS := 12

# ---------------- 宿主适配层 ----------------
# 所有对加载器的调用都经过 Host：有 DefiladeSE 时原样转发；
# 换到别的加载器（如统一框架 avrt）时走下面的回退实现，本文件其余代码不用改。
class Host extends RefCounted:
	var inner = null
	var _settings: Dictionary = {}
	var _specs: Dictionary = {}
	var _subs: Dictionary = {}
	var _nodes_cache: Dictionary = {}
	var _nodes_t: Dictionary = {}
	var _fallback_in_match := false

	func attach(p_inner) -> void:
		inner = p_inner
		if inner != null:
			# 把 SE 里已有的设置镜像到本地，回退实现也能读到
			for k in ["difficulty", "lethal_blast", "lethal_small", "trench_damage", "trench_aim",
					"armor_scale", "kind_balance", "modules", "mod_mbt", "mod_ifv",
					"mod_notify", "at_boost", "unstick", "hp_display", "inf_selfaid", "inf_psych",
					"inf_veteran", "inf_scavenge", "inf_scream", "inf_trauma", "inf_trauma_real",
					"inf_aidchain", "inf_morale", "inf_command"]:
				if inner.has_method("get_setting"):
					_settings[k] = inner.get_setting(k, _settings.get(k, null))

	func _has(m: String) -> bool:
		return inner != null and inner.has_method(m)

	# --- 日志 ---
	func log_info(msg: String) -> void:
		if _has("log_info"):
			inner.log_info(msg)
		else:
			print("[realism] ", msg)

	func log_warn(msg: String) -> void:
		if _has("log_warn"):
			inner.log_warn(msg)
		else:
			print("[realism][WARN] ", msg)

	func load_script(rel_or_abs_path: String) -> GDScript:
		if _has("load_script"):
			return inner.load_script(rel_or_abs_path)
		return null

	func get_se():
		if _has("get_se"):
			return inner.get_se()
		return null

	func is_online_mp() -> bool:
		if _has("is_online_mp"):
			return bool(inner.is_online_mp())
		return false

	func is_solo_split_active() -> bool:
		if _has("is_solo_split_active"):
			return bool(inner.is_solo_split_active())
		return false

	# --- 设置 ---
	func get_setting(key: String, def_value):
		if _has("get_setting"):
			return inner.get_setting(key, def_value)
		if _settings.has(key) and _settings[key] != null:
			return _settings[key]
		return def_value

	func set_setting(key: String, value) -> void:
		if _has("set_setting"):
			inner.set_setting(key, value)
			return
		_settings[key] = value
		var spec = _specs.get(key, null)
		if spec is Dictionary and spec.has("callback"):
			var cb = spec["callback"]
			if cb is Callable and cb.is_valid():
				cb.call(value)
		_emit("setting_changed", {"key": key, "value": value})

	func register_setting(key: String, spec: Dictionary) -> void:
		_specs[key] = spec
		if not _settings.has(key):
			_settings[key] = spec.get("default", null)
		if _has("register_setting"):
			inner.register_setting(key, spec)

	# --- 事件 ---
	func on(event: String, cb: Callable) -> void:
		if _has("on"):
			inner.on(event, cb)
			return
		if not _subs.has(event):
			_subs[event] = []
		(_subs[event] as Array).append(cb)

	func _emit(event: String, arg) -> void:
		for cb in (_subs.get(event, []) as Array):
			if cb is Callable and cb.is_valid():
				cb.call(arg)

	# 回退模式下的 tick/match 驱动：调用方每帧调一次
	func fallback_tick(dt: float) -> void:
		if _has("on"):
			return
		var g = get_game()
		var in_match: bool = g != null
		if in_match and g.has_method("is_in_match"):
			in_match = bool(g.is_in_match())
		if not _fallback_in_match and in_match:
			_fallback_in_match = true
			_emit("match_started", g)
		elif _fallback_in_match and not in_match:
			_fallback_in_match = false
			_emit("match_ended", g)
		_emit("tick", dt)

	# --- 场景 / 节点 ---
	func get_tree():
		if _has("get_tree"):
			return inner.get_tree()
		return Engine.get_main_loop() as SceneTree

	func get_game():
		if _has("get_game"):
			return inner.get_game()
		for n in find_nodes_by_script("game.gd"):
			if n != null and is_instance_valid(n):
				return n
		return null

	func find_nodes_by_script(script_name: String) -> Array:
		if _has("find_nodes_by_script"):
			return inner.find_nodes_by_script(script_name)
		var now := float(Time.get_ticks_msec()) / 1000.0
		var t := float(_nodes_t.get(script_name, -1e9))
		if now - t < 0.25:
			return (_nodes_cache.get(script_name, []) as Array).duplicate()
		var out: Array = []
		var tree = get_tree()
		if tree != null and tree.root != null:
			_walk(tree.root, script_name, out)
		_nodes_cache[script_name] = out
		_nodes_t[script_name] = now
		return out.duplicate()

	func _walk(n, script_name: String, out: Array) -> void:
		var sc = n.get_script()
		# 兼容 .gd / .gdc / .remap：按「去掉扩展名的文件名」比较，避免换加载器后匹配不到
		if sc != null and _stem(String(sc.resource_path)) == _stem(script_name):
			out.append(n)
		for c in n.get_children():
			_walk(c, script_name, out)

	func _stem(p: String) -> String:
		var b := p.get_file()
		for ext in [".gdc", ".gd", ".remap"]:
			if b.ends_with(ext):
				return b.substr(0, b.length() - ext.length())
		return b

	func get_vehicles() -> Array:
		if _has("get_vehicles"):
			return inner.get_vehicles()
		return find_nodes_by_script("vehicle.gd")

	func get_soldiers() -> Array:
		if _has("get_soldiers"):
			return inner.get_soldiers()
		return find_nodes_by_script("soldier.gd")

	func add_overlay(c: Control) -> void:
		if _has("add_overlay"):
			inner.add_overlay(c)
			return
		var tree = get_tree()
		if tree == null:
			return
		var cl := CanvasLayer.new()
		cl.layer = 200
		tree.root.add_child(cl)
		cl.add_child(c)

	# --- 文件 ---
	func load_json(path: String, def_value):
		if _has("load_json"):
			return inner.load_json(path, def_value)
		if not FileAccess.file_exists(path):
			return def_value
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		return d if d != null else def_value

	func save_json(path: String, data) -> void:
		if _has("save_json"):
			inner.save_json(path, data)
			return
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


## 仅单机 SoloSplit：官方 NetVehicles 只同步 hp / max_hp()，会把超出原版上限的血量夹回 195/300。
## 这里用独立 NetPart 追加绝对 hp；客户端先缓存，等到官方 part 的 client_physics 之后再写回，
## 避免收包时先写 216、随后官方又写回 195 的交错（会表现为血条来回跳）。
class SoloHpPart extends NetPart:
	const KIND := 250
	var _hp := {}

	func kinds() -> Array[int]:
		return [KIND]

	func host_pack(b: StreamPeerBuffer) -> int:
		var n := 0
		for v in game.vehicles:
			if v == null or not is_instance_valid(v):
				continue
			if bool(v.get("dead")):
				continue
			var id: int = ng.id_of(v)
			if id <= 0:
				continue
			b.put_u32(id)
			b.put_u8(KIND)
			b.put_float(float(v.get("hp")))
			n += 1
		return n

	func client_unpack(_kind: int, id: int, _t: int, b: StreamPeerBuffer) -> void:
		_hp[id] = b.get_float()

	func client_physics(_rt: int) -> void:
		if _hp.is_empty():
			return
		for id in _hp:
			var o = ng.obj(id)
			if o == null or not is_instance_valid(o):
				continue
			if bool(o.get("dead")):
				continue
			o.set("hp", float(_hp[id]))

	func reset_client() -> void:
		_hp.clear()


var api = null
var _hk_menu: int = KEY_F8
var _hk_cycle: int = KEY_F6
var _hk_menu_alt: bool = true
var _hk_cycle_alt: bool = true
var _hk_capture: String = ""
var _active := false
var _difficulty := "平衡"
var _acc := 0.0
var _trench: GDScript = null
var _label: Label = null
var _label_t := 0.0
var _menu: CanvasLayer = null
var _menu_box: VBoxContainer = null
var _menu_sc: ScrollContainer = null       # v2.10.2：Alt+F8 面板唯一外层滚动容器（RealismPanelScroll）
var _menu_frame: PanelContainer = null     # v2.10.2：面板外框（滚轮命中区/高度限制）
var _scroll_restore_v := -1                # v2.10.2：刷新重建后下一帧恢复的滚动位置
var _conflict: Control = null
var _hk_checked := false
var _solo_hp_part = null
var _solo_hp_scan_t := 0.0
var _solo_hp_off := false
# v2.3.3：SE 1.1.3 默认 single_process_sp=true（单进程单机，SoloSplit 被官方关闭），
# 此时永久跳过 Solo HP 同步，不再每 0.5s 扫 solo_split.gd。旧 SE/显式关闭单进程时保留原扫描路径。
var _solo_sp_mode := -1

# 自定义档的逐单位数值（kind → 系数），默认取自 KIND_SCALE / INF_SCALE
var _custom_veh: Dictionary = {}
var _custom_global := false
var _custom_inf: Dictionary = {}
var _presets: Dictionary = {}
var _sol_f: Dictionary = {}
var _names: Dictionary = {}          # 显示名覆盖：其他模组换皮/新增单位时填这里
var _names_fac: Dictionary = {}      # 阵营级名字覆盖：{"red": {12: "99A"}}
var _fac_veh: Dictionary = {}        # 阵营级载具系数：{"red": {12: 1.0}}
var _fac_inf: Dictionary = {}        # 阵营级兵种系数：{"red": {6: 1.0}}
var _edit_fac := ""                  # 数值页当前编辑的阵营："" = 全部

# 子面板
var _sub_menu: CanvasLayer = null
var _sub_box: VBoxContainer = null
var _sub_kind := ""
var _preset_edit: LineEdit = null

var _sheet_nodes: Array = []
var _sheet_t := 0.0
var _plate_nodes: Array = []
var _plate_t := 0.0
var _hull_nodes: Array = []
var _hull_log_t: int = 0
var _hull_t := 0.0
var _army_nodes: Array = []
var _dossier_nodes: Array = []
var _mark_nodes: Array = []
var _mark_t := 0.0
var _scan_t := 0.0
var _dbg := OS.get_environment("REALISM_DEBUG") == "1"

# ---------------- v2.3.3 性能缓存 ----------------
# 1) 设置缓存：hp_display / armor_scale / modules 等不再每帧/每单位走 api.get_setting；
#    SE 的 setting_changed 事件 + 每 5 秒低频兜底同步来刷新。
var _set_cache := {}
var _set_sync_t := 0.0
# 2) UI 节点注册表：SceneTree node_added/node_removed（经 SE 事件总线）增量登记，
#    替代每 0.5 秒的整树 DFS；开场/缓存全空/节点失效时才做一次兜底扫描。
var _ui_events_bound := false
# 3) 标记缓存：unit_marks 容器 → 其下 Mark(Node2D) 列表；子节点变化（node_added/node_removed）时维护，
#    每帧只遍历缓存数组，不再递归 find_children。
var _mark_cache := {}
# 4) 载具映射缓存：_patch_hull_cards 用的 id→载具字典，vehicles 数组变化或 0.5s 兜底时重建。
var _live_veh := {}
var _live_arr = null
var _live_n := -1
var _live_ms := 0
# 5) lay 锁定计数：_freeze_lay 无锁定时早退。
var _lay_n := 0
# v2.3.3 性能诊断（默认关闭）：设置环境变量 REALISM_PERF_LOG=1 后每 5 秒汇总一次；
# 关闭时不做任何字符串拼接/日志格式化，只剩每帧一次布尔判断。
var _perf_on := false
var _pf := {}          # name -> [调用数, 累计 us, 峰值 us]
var _pf_n := {}        # 计数器（整树扫描 / find_children 次数）
var _pf_t := 0.0       # 汇总计时
var _sol_hp := {}
var _veh := {}
var _balance_1218_on := -1
var _rj: Node = null
var _stats := {"blast": 0, "small": 0, "engine": 0, "lay": 0, "unstick": 0, "at": 0, "repaired": 0}
var _sol_p := {}

# v2.3.1 内置乘员子系统 + 真实命中事件驱动的模块联动
var _crew = null                      # crew/crew_subsystem.gd 实例（Node，in group cr_crew_subsystem）
var _inf_ui = null                    # infantry_ui.gd 实例（选中单个步兵时的状态面板）
# v2.9.0 载具分弹种弹药模块
var _ammo = null                      # ammo/ammo_subsystem.gd 实例（Node，in group rp_ammo_subsystem）
var _ammo_ui = null                   # ammo/ammo_ui.gd 实例（左下弹药条面板）
var _font_size = null                 # ui/font_size.gd 实例（v2.10.1 界面字体大小倍率控制器，纯客户端）
var _font_weight = null               # ui/font_weight.gd 实例（v2.10.2 界面字体粗细控制器，纯客户端）
var _crew_pending: Array = []         # 待处理的真实命中事件队列（_hit_at / take_blast → _on_crew_hit）
var _dbg_counts := {"crew_hits": 0, "crew_pen": 0, "crew_nonpen": 0, "module_event": 0,
	"module_fallback": 0, "dup_suppressed": 0, "heli_event": 0, "heli_fallback": 0, "glancing_suppressed": 0}
var _selftest_requested := false
var _selftest_started := false
var _selftest_t := 0.0
var _selftest_runner = null
# v2.5.0 联机适配：会话管理器（net/rp_net.gd）与房主设置镜像（客户端只读）
var _mp = null
var _mp_settings: Dictionary = {}
var _mp_settings_on := false
# v2.6.0 断肢（koh1）共存桥（koh1_bridge.gd）：只读检测与联动，不修改 koh1
var _koh = null
var _rp_net_test_requested := false
var _rp_net_test_started := false
var _rp_net_test_runner = null
# v2.8.0：无头性能测试入口（--rp-perftest）
var _rp_perf_test_requested := false
var _rp_perf_test_started := false
var _rp_perf_test_t := 0.0
var _rp_perf_test_runner = null


func _mod_init(p_api) -> void:
	if not (api is Host):
		api = Host.new()
	api.attach(p_api)


func _mod_ready(p_api) -> void:
	_perf_on = OS.get_environment("REALISM_PERF_LOG") == "1"
	if get_tree() != null:
		for n in get_tree().get_nodes_in_group("__realism_plus_core"):
			if n != self and is_instance_valid(n):
				push_warning("[realism] 检测到另一个实例已在运行，跳过重复加载")
				return
		add_to_group("__realism_plus_core")
	if not (api is Host):
		api = Host.new()
	api.attach(p_api)
	process_priority = 4000
	_load_custom()
	_load_names()
	_register_settings()
	_start_ammo_subsystem()
	_start_crew_subsystem()
	_start_mp_net()
	_start_koh_bridge()
	_start_inf_ui()
	_start_ammo_ui()
	_start_font_size()
	_start_font_weight()
	api.on("tick", _on_tick)
	api.on("match_started", _on_match_started)
	api.on("match_ended", _on_match_ended)
	# v2.3.3：事件驱动的 UI 节点登记 / 设置缓存刷新 / 载具表重建
	if not _ui_events_bound and api.has_method("on"):
		_ui_events_bound = true
		api.on("node_added", _on_se_node_added)
		api.on("node_removed", _on_se_node_removed)
		api.on("setting_changed", _on_setting_changed)
		api.on("vehicle_spawned", _on_vehicle_spawned)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_hotkeys()
	_difficulty = String(_cfg("difficulty", "平衡"))
	if _difficulty != CUSTOM and not PRESETS.has(_difficulty):
		_difficulty = "平衡"
	_make_overlay()
	_sync_preset()
	_apply_trench()
	if _difficulty == CUSTOM:
		_apply_custom_all()
	api.log_info("[realism] ready, difficulty=" + _difficulty)
	var uargs := OS.get_cmdline_user_args()
	_selftest_requested = ("--realism-selftest" in uargs) or ("--crew-selftest" in uargs) \
		or ("--realism-selftest" in OS.get_cmdline_args()) or ("--crew-selftest" in OS.get_cmdline_args())
	_rp_net_test_requested = ("--rp-netselftest" in uargs) or ("--rp-netselftest" in OS.get_cmdline_args())
	_rp_perf_test_requested = ("--rp-perftest" in uargs) or ("--rp-perftest" in OS.get_cmdline_args())
	if _dbg and OS.get_environment("REALISM_FAKE_PEER") != "":
		call_deferred("_check_hotkey_conflicts")


func _load_hotkeys() -> void:
	if not FileAccess.file_exists(HOTKEY_FILE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(HOTKEY_FILE))
	if not (data is Dictionary):
		return
	var d := data as Dictionary
	var changed := not (d.has("menu_alt") and d.has("cycle_alt"))
	_hk_menu = int(d.get("menu", KEY_F8))
	_hk_cycle = int(d.get("cycle", KEY_F6))
	_hk_menu_alt = bool(d.get("menu_alt", _hk_need_alt(_hk_menu)))
	_hk_cycle_alt = bool(d.get("cycle_alt", _hk_need_alt(_hk_cycle)))
	if _hk_bad_key(_hk_menu):
		_hk_menu = KEY_F8
		_hk_menu_alt = true
		changed = true
	if _hk_bad_key(_hk_cycle):
		_hk_cycle = KEY_F6
		_hk_cycle_alt = true
		changed = true
	if _hk_need_alt(_hk_menu) and not _hk_menu_alt:
		_hk_menu_alt = true
		changed = true
	if _hk_need_alt(_hk_cycle) and not _hk_cycle_alt:
		_hk_cycle_alt = true
		changed = true
	if _hk_menu == _hk_cycle and _hk_menu_alt == _hk_cycle_alt:
		_hk_cycle = KEY_F6 if _hk_menu != KEY_F6 else KEY_F8
		_hk_cycle_alt = true
		changed = true
	if changed:
		_save_hotkeys()


func _save_hotkeys() -> void:
	var f := FileAccess.open(HOTKEY_FILE, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"menu": _hk_menu, "menu_alt": _hk_menu_alt,
		"cycle": _hk_cycle, "cycle_alt": _hk_cycle_alt
	}))
	f.close()


func _hk_bad_key(code: int) -> bool:
	return code == 0 or code == KEY_ALT or code == KEY_SHIFT or code == KEY_CTRL or code == KEY_META


func _hk_need_alt(code: int) -> bool:
	# 正式版/模组框架占用的功能键，裸按会冲突，默认一律要求 Alt
	return code == KEY_F6 or code == KEY_F7 or code == KEY_F8 or code == KEY_F9


func _hk_mods_ok(event, need_alt: bool) -> bool:
	if event.shift_pressed or event.ctrl_pressed or event.meta_pressed:
		return false
	var alt_down: bool = event.alt_pressed or Input.is_key_pressed(KEY_ALT)
	return alt_down if need_alt else not alt_down


func _hk_text(code: int, alt: bool = false) -> String:
	if code == 0:
		return "未设置"
	var key := OS.get_keycode_string(code)
	return ("Alt+" + key) if alt else key


# ---------------- 热键冲突检测 ----------------

func _peer_map() -> Dictionary:
	# 返回 {basename: label}，只包含当前确实加载在同场景里的已知冲突模组
	var out := {}
	if _dbg:
		var fake := OS.get_environment("REALISM_FAKE_PEER")
		if fake != "" and PEER_KEYS.has(fake):
			out[fake] = String((PEER_KEYS[fake] as Dictionary).get("label", fake))
			return out
	var tree = api.get_tree()
	if tree == null:
		return out
	var root = tree.root
	if root == null:
		return out
	for n in root.find_children("*", "", true, false):
		var sc = n.get_script()
		if not (sc is Script):
			continue
		var rp := String((sc as Script).resource_path)
		var low := rp.to_lower()
		for base in PEER_KEYS.keys():
			if low.contains("/" + String(base) + "/") or rp.get_file().get_basename() == String(base):
				out[base] = String((PEER_KEYS[base] as Dictionary).get("label", base))
				break
	return out


func _peer_keys_loaded() -> Dictionary:
	var res := {}
	var peers := _peer_map()
	for base in peers.keys():
		for k in ((PEER_KEYS[base] as Dictionary).get("keys", []) as Array):
			res[int(k)] = String(peers[base])
	return res


func _conflict_lines() -> Array:
	var lines := []
	var peers := _peer_map()
	if peers.is_empty():
		return lines
	var mine := {}
	if not _hk_menu_alt:
		mine[_hk_menu] = "面板"
	if not _hk_cycle_alt:
		mine[_hk_cycle] = "难度切换"
	for base in peers.keys():
		for k in ((PEER_KEYS[base] as Dictionary).get("keys", []) as Array):
			var kk := int(k)
			if mine.has(kk):
				lines.append("「%s」：本模组用作%s，%s 也用它" % [_hk_text(kk), mine[kk], peers[base]])
	return lines


func _check_hotkey_conflicts() -> void:
	if not bool(_cfg("hk_warn", true)):
		return
	if _conflict != null and is_instance_valid(_conflict):
		return
	var lines := _conflict_lines()
	if lines.is_empty():
		return
	_show_conflict(lines)


func _show_conflict(lines: Array) -> void:
	api.log_info("[realism] hk conflict: " + ", ".join(lines))
	_conflict = Control.new()
	_conflict.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_conflict.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_conflict.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var t := Label.new()
	t.text = "检测到热键冲突"
	t.add_theme_font_size_override("font_size", 18)
	vb.add_child(t)
	for ln in lines:
		var l := Label.new()
		l.text = ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(430, 0)
		vb.add_child(l)
	var hint := Label.new()
	hint.text = "两边同时开界面时，弱机上可能直接闪退。建议换个键，或先关掉本模组。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(430, 0)
	hint.modulate = Color(1, 0.85, 0.5)
	vb.add_child(hint)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var b1 := Button.new()
	b1.text = "修改面板热键"
	b1.pressed.connect(func():
		_close_conflict()
		if _menu == null:
			_build_menu()
		_menu.visible = true
		_open_sub("hotkey")
		_hk_capture = "menu"
		_refresh_sub()
	)
	hb.add_child(b1)
	var b2 := Button.new()
	b2.text = "修改难度热键"
	b2.pressed.connect(func():
		_close_conflict()
		if _menu == null:
			_build_menu()
		_menu.visible = true
		_open_sub("hotkey")
		_hk_capture = "cycle"
		_refresh_sub()
	)
	hb.add_child(b2)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 8)
	vb.add_child(hb2)
	var b3 := Button.new()
	b3.text = "暂不更改"
	b3.pressed.connect(func(): _close_conflict())
	hb2.add_child(b3)
	var b4 := Button.new()
	b4.text = "不再提醒"
	b4.pressed.connect(func():
		_set_cfg("hk_warn", false)
		_close_conflict()
	)
	hb2.add_child(b4)
	api.add_overlay(_conflict)


func _close_conflict() -> void:
	if _conflict != null and is_instance_valid(_conflict):
		_conflict.queue_free()
	_conflict = null


func _input(event) -> void:
	# v2.10.2：Alt+F8 面板打开时，鼠标在面板矩形内滚轮 → 外层 ScrollContainer 滚动（不抢游戏内滚轮/缩放）
	if _menu != null and is_instance_valid(_menu) and _menu.visible \
	and _menu_sc != null and is_instance_valid(_menu_sc) and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if _panel_wheel_step(mb.button_index, mb.position):
				get_viewport().set_input_as_handled()
				return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var kc: int = event.keycode
	if _hk_capture != "":
		if kc == KEY_ESCAPE:
			_hk_capture = ""
			_refresh_sub()
			return
		if kc == 0 or kc == KEY_ALT or kc == KEY_SHIFT or kc == KEY_CTRL or kc == KEY_META:
			return
		if event.shift_pressed or event.ctrl_pressed or event.meta_pressed:
			_toast("热键只支持 Alt 组合键")
			return
		var alt_down: bool = event.alt_pressed or Input.is_key_pressed(KEY_ALT)
		var want_alt: bool = alt_down or _hk_need_alt(kc)
		# 已被其它模组占用的键不允许绑定，避免同时开两个界面
		var peers := _peer_keys_loaded()
		if peers.has(kc) and not want_alt:
			_toast("「%s」已被 %s 占用，请换一个键" % [_hk_text(kc, want_alt), peers[kc]])
			return
		if _hk_capture == "menu":
			if kc == _hk_cycle and want_alt == _hk_cycle_alt:
				_toast("「%s」已经用作难度切换键，请换一个" % _hk_text(kc, want_alt))
				return
			_hk_menu = kc
			_hk_menu_alt = want_alt
		else:
			if kc == _hk_menu and want_alt == _hk_menu_alt:
				_toast("「%s」已经用作面板键，请换一个" % _hk_text(kc, want_alt))
				return
			_hk_cycle = kc
			_hk_cycle_alt = want_alt
		_hk_capture = ""
		_save_hotkeys()
		_refresh_sub()
		get_viewport().set_input_as_handled()
		return
	# 正在输入文字时不抢键（预设名称输入框）
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if kc == _hk_menu and _hk_mods_ok(event, _hk_menu_alt):
		_toggle_menu()
		get_viewport().set_input_as_handled()
	elif kc == _hk_cycle and _hk_mods_ok(event, _hk_cycle_alt):
		_cycle_difficulty()
		get_viewport().set_input_as_handled()

func _sync_preset() -> void:
	if _difficulty == CUSTOM or not PRESETS.has(_difficulty):
		return
	var vals: Array = PRESETS[_difficulty]
	for i in PRESET_KEYS.size():
		_set_cfg(PRESET_KEYS[i], vals[i])


func _rescale_fleet() -> void:
	# 切难度时把场上载具按新口径折算，保证“原版=官方血量、平衡/硬核=新血量”
	if _veh.is_empty():
		return
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v) or bool(v.get("dead")):
			continue
		var st = _veh.get(int(v.get_instance_id()), null)
		if st == null:
			continue
		var kind := int(st["kind"])
		var old_cap: float = float(st["hp0"]) * float(st["scale"])
		if old_cap <= 0.01:
			continue
		var new_cap: float = _veh_cap(kind, _fac_of(v))
		var ratio: float = new_cap / old_cap
		var hp: float = maxf(float(v.get("hp")), 0.0) * ratio
		v.set("hp", minf(hp, new_cap))
		st["scale"] = new_cap / float(st["hp0"])
		st["last_hp"] = minf(hp, new_cap)


func _cb_none(_v) -> void:
	pass


func _cb_trench(_v) -> void:
	_apply_trench()


func _cb_armor(_v) -> void:
	_apply_armor_scale_now()
	# 步兵系数也受“按单位修正耐久”影响，一起重算
	_apply_inf_now()


func _cb_inf(_v) -> void:
	_apply_inf_now()
	var parts := bool(_cfg("inf_parts", true))
	var blast := bool(_cfg("inf_blast", true))
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		var p: Dictionary = _sol_p.get(id, {})
		if not blast and float(p.get("sup", 0.0)) > 0.0:
			s.set("suppression", maxf(0.0, float(s.get("suppression")) - 0.35))
			if p.get("aim0", null) != null and (not parts or float(p.get("arm", 0.0)) <= 0.0):
				s.set("aim_spread", float(p["aim0"]))
			p["sup"] = 0.0
		if not parts:
			_sol_restore(s)
			_sol_p.erase(id)
	if not parts:
		_rp_clear_all()
	elif not bool(_cfg("inf_psych", true)):
		# 关闭心理：清压力与装死/投降计时，恢复瞄准
		for sid in _rp.keys():
			var rr: Dictionary = _rp[sid]
			rr["stress"] = 0.0
			rr["faked"] = 0.0
			rr["brk_t"] = 0.0
			rr["aim_m"] = 1.0
		for s in api.get_soldiers():
			if s != null and is_instance_valid(s):
				_rp_refresh_aim(s, s.get_instance_id())


func _cb_module(_v) -> void:
	# 关掉总开关：全部清理
	if not bool(_cfg("modules", true)):
		_clear_faults()
		return
	# 单项开关：关掉哪项就清哪项的现存效果
	if not bool(_cfg("parts_heli", true)):
		for id in _veh.keys():
			var hst: Dictionary = _veh[id]
			var hv = instance_from_id(id)
			if hv == null or not is_instance_valid(hv):
				continue
			var hh = hv.get("heli")
			if hh == null or not is_instance_valid(hh):
				continue
			hst["tail"] = 0.0
			hst["fire"] = 0.0
			hst["rotor"] = false
			if bool(hst.get("rack", false)):
				if hst.has("rack_r"):
					hh.set("rockets", hst["rack_r"])
				if hst.has("rack_m"):
					hh.set("rockets_max", hst["rack_m"])
				hst["rack"] = false
	if not bool(_cfg("parts_inf", true)):
		for s in api.get_soldiers():
			if s == null or not is_instance_valid(s):
				continue
			_sol_restore(s)
			_sol_p.erase(s.get_instance_id())
		_rp_clear_all()
	var eng := bool(_cfg("veh_engine", true))
	var lay := bool(_cfg("veh_lay", true))
	var opt := bool(_cfg("veh_optics", true))
	var ger := bool(_cfg("veh_gear", true))
	var fir := bool(_cfg("veh_fire", true))
	var htail := bool(_cfg("heli_tail", true))
	var hfire := bool(_cfg("heli_fire", true))
	var hrot := bool(_cfg("heli_rotor", true))
	var hrack := bool(_cfg("heli_rack", true))
	for id in _veh.keys():
		var st: Dictionary = _veh[id]
		var v = instance_from_id(id)
		if v == null or not is_instance_valid(v):
			continue
		if not eng:
			st["engine"] = false
		if not lay:
			_set_lay(st, false)
			st["lay_yaw"] = 0.0
		if not (eng or lay):
			v.set("_engine_smoke", 0.0)
		if not opt:
			st["optics_t"] = 0.0
		if not ger:
			st["gear_cool"] = 0.0
		if not fir:
			st["fire_on"] = false
			st["fire_t"] = 0.0
		var h = v.get("heli")
		if h != null and is_instance_valid(h):
			if not htail:
				st["tail"] = 0.0
			if not hfire:
				st["fire"] = 0.0
			if not hrot:
				st["rotor"] = false
			if not hrack and bool(st.get("rack", false)):
				if st.has("rack_r"):
					h.set("rockets", st["rack_r"])
				if st.has("rack_m"):
					h.set("rockets_max", st["rack_m"])
				st["rack"] = false


func _cb_crew(_v) -> void:
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("force_check"):
		_crew.call("force_check")
	if not bool(_cfg("crew_refinement", true)):
		_crew_pending.clear()


## v2.9.0：弹药设置变化（ammo_system / ammo_auto_ai / ammo_auto_player）→ 立即重查门控并清理本地弹药状态
func _cb_ammo(_v) -> void:
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("force_check"):
		_crew.call("force_check")
	if _ammo != null and is_instance_valid(_ammo) and _ammo.has_method("reset_all"):
		_ammo.call("reset_all")


func _cb_diff(v) -> void:
	_on_difficulty_changed(String(v))


## v2.10.1：界面字体大小倍率变化（纯客户端视觉设置，不触发任何模拟/联机同步）
func _cb_font_scale(v) -> void:
	if _font_size != null and is_instance_valid(_font_size) and _font_size.has_method("set_scale"):
		_font_size.call("set_scale", float(v))


## v2.10.2：界面字体粗细变化（纯客户端视觉设置，不触发任何模拟/联机同步；与字号控制器互不影响）
func _cb_font_weight(v) -> void:
	if _font_weight != null and is_instance_valid(_font_weight) and _font_weight.has_method("set_weight"):
		_font_weight.call("set_weight", float(v))


func _register_settings() -> void:
	api.register_setting("difficulty", {
		"type": "choice", "label": "难度档位",
		"description": "原版=游戏原样；平衡=爆炸致死+装甲增强+部位损伤+AI脱困；硬核=更狠；自定义=按下面逐单位数值",
		"options": ["原版", "平衡", "硬核", CUSTOM], "default": "平衡",
		"callback": Callable(self, "_cb_diff"),
	})
	api.register_setting("lethal_blast", {
		"type": "bool", "label": "爆炸/炮击致死",
		"description": "被炮弹、火箭弹、破片、空袭击倒的人直接死亡，不能再被救起",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("lethal_small", {
		"type": "bool", "label": "小口径失能致死（硬核）",
		"description": "步枪/机枪把人打倒时有 35% 概率直接死亡",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("hk_warn", {
		"type": "bool", "label": "启动时检查热键冲突",
		"description": "开局扫描同场景其它模组（如 ai_grace 的 F8、中国阵营预览的 F9），撞键时弹窗提醒换键",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("trench_damage", {
		"type": "bool", "label": "战壕射手伤害+34%",
		"description": "关闭后战壕不再提供伤害加成",
		"default": false, "callback": Callable(self, "_cb_trench"),
	})
	api.register_setting("trench_aim", {
		"type": "bool", "label": "战壕瞄准加成",
		"description": "关闭后战壕不再让射击更准、瞄准更快",
		"default": true, "callback": Callable(self, "_cb_trench"),
	})
	api.register_setting("armor_scale", {
		"type": "float", "label": "载具装甲强度倍率",
		"description": "在逐单位系数之上再乘的全局倍率。1.0=原版硬度",
		"default": 1.6, "min": 1.0, "max": 2.0, "step": 0.1,
		"callback": Callable(self, "_cb_armor"),
	})
	api.register_setting("kind_balance", {
		"type": "bool", "label": "按单位修正耐久（载具+兵种）",
		"description": "平衡/硬核档使用默认系数表；自定义档始终使用你改的数值",
		"default": true, "callback": Callable(self, "_cb_armor"),
	})
	api.register_setting("modules", {
		"type": "bool", "label": "载具部位损伤",
		"description": "只有主战坦克/步战车/装甲车在“被打穿掉血”时才会出故障；卡车和软皮车不参与",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("crash_fix", {
		"type": "bool", "label": "坠机落地清场",
		"description": "直升机坠落落地 2 秒后仍未判死时强制判为残骸，避免卡在“正在坠落”状态",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("parts_heli", {
		"type": "bool", "label": "直升机损伤",
		"description": "直升机被击中的尾桨/旋翼/起火/挂架效果；与载具开关互相独立",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("parts_inf", {
		"type": "bool", "label": "步兵设置（总开关）",
		"description": "步兵总开关：部位损伤、爆炸压制、自救/失能、压力、老兵、搜刮、惨叫等；与载具、直升机开关互相独立",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("mod_mbt", {
		"type": "bool", "label": "模块：主战坦克",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("mod_ifv", {
		"type": "bool", "label": "模块：步兵战车/装甲车",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("mod_notify", {
		"type": "bool", "label": "故障提示（旧版车顶彩字）",
		"description": "旧版兼容项，默认关闭；v2.4.0 起不再在车顶绘制故障彩字，故障信息合并到底部组件面板",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("inf_selfaid", {
		"type": "bool", "label": "步兵：自救/失能/爬行/处决",
		"description": "清醒自救止血、倒地自稳、爬行限速、处决倒地敌人；受步兵总开关与单机门控约束",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_psych", {
		"type": "bool", "label": "步兵：压力/心理（投降/装死）",
		"description": "压力 0-100：50/75 影响瞄准散布，≥90 崩溃后投降或装死；受步兵总开关与单机门控约束",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_veteran", {
		"type": "bool", "label": "步兵：老兵成长",
		"description": "隐藏经验 0-29 新兵 / 30-79 老兵 / ≥80 精英；轻度修正压力、自救与自稳时间",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_scavenge", {
		"type": "bool", "label": "步兵：搜刮尸体",
		"description": "同阵营尸体 2 米内搜刮弹匣/手雷/烟雾；反坦克兵尸体可得火箭弹",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_scream", {
		"type": "bool", "label": "步兵：惨叫警戒",
		"description": "首次失能或死亡时惨叫，12 米内敌人向声源搜索 3 秒；同一士兵 10 秒冷却",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_trauma", {
		"type": "bool", "label": "步兵：独立物理伤情（疼痛/休克/骨折/挤压伤）",
		"description": "仅无 koh1 时生效：近似命中区域、疼痛/休克/伤口负荷、肢体骨折 60s、爆炸挤压伤 30s；koh1 启用时自动忽略",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_trauma_real", {
		"type": "bool", "label": "步兵：真实创伤（可选高致死档，默认关）",
		"description": "仅无 koh1 且 inf_trauma 开启时生效：97% 头部命中即死、第 4 次关键器官命中必死、本局内不可逆属性扣除、45s 感染→60s 脓毒症→90s 死亡链；默认关闭",
		"default": false, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_aidchain", {
		"type": "bool", "label": "步兵：急救链（战友协助/分诊）",
		"description": "仅无 koh1 时生效：3.5m 内未倒地/未压制/未移动开火的同阵营友军使清醒自救速度 ×1.25；面板显示分诊标签",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_morale", {
		"type": "bool", "label": "步兵：小队/全队士气与恐慌链",
		"description": "小队/全队士气 0-100：压力倍率、投降门槛 85/82、最后抵抗、投降/崩溃连锁；inf_psych 关闭时心理效果与显示关闭",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_command", {
		"type": "bool", "label": "步兵：指挥通信（失联/目标聚焦）",
		"description": "班长阵亡或失联后 15 秒内小队成员 brain.discipline/patience ×0.72，到期恢复原值；可用时轻量设置 Squad.focus",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("at_boost", {
		"type": "bool", "label": "反坦克补偿（默认关）",
		"description": "开启后识别到火箭筒/反坦克导弹命中会追加 50% 伤害",
		"default": false, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("unstick", {
		"type": "bool", "label": "AI 载具脱困倒车",
		"description": "AI 载具卡住 5 秒以上时自动倒车脱困",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("hp_display", {
		"type": "bool", "label": "血量显示按实际值（悬停板/属性卡）",
		"description": "把悬停板和属性卡里的百分比/数字改成实际生效血量，关闭则显示游戏原版比例",
		"default": true, "callback": Callable(self, "_cb_none"),
	})
	api.register_setting("veh_optics", {
		"type": "bool", "label": "观瞄受损（炮塔中弹）",
		"description": "炮塔正面被打穿后 6 秒内瞄具抖动、命中率下降；概率触发，有冷却",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("veh_gear", {
		"type": "bool", "label": "负重轮中弹",
		"description": "履带区被击穿时有机会直接打断履带；与原版断带阈值叠加，概率较低",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("veh_fire", {
		"type": "bool", "label": "尾部起火",
		"description": "尾部被击穿后几率起火，持续 8 秒掉血；同一辆车只触发一次",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("veh_engine", {
		"type": "bool", "label": "发动机受损",
		"description": "尾部被击穿时有机会打坏发动机：停机、冒烟；修理后恢复",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("veh_lay", {
		"type": "bool", "label": "方向机受损",
		"description": "炮塔正面被击穿时有机会打坏方向机：炮塔锁死；修理后恢复",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("veh_era", {
		"type": "bool", "label": "反应装甲/格栅减伤",
		"description": "主战坦克侧面/炮塔前两次被击穿时减伤 50%",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("heli_tail", {
		"type": "bool", "label": "直升机尾桨受损",
		"description": "尾桨被打坏后 9 秒内必须落地，否则坠毁；期间无法开火",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("heli_rotor", {
		"type": "bool", "label": "直升机主旋翼受损",
		"description": "爬升速度被压到 2.2 米/秒并持续抖动，难以脱离",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("heli_fire", {
		"type": "bool", "label": "直升机发动机起火",
		"description": "中弹后几秒内坠毁，落地也不会熄灭",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("heli_rack", {
		"type": "bool", "label": "直升机挂架失效",
		"description": "火箭弹打光后无法再补充（机炮保留）",
		"default": true, "callback": Callable(self, "_cb_module"),
	})
	api.register_setting("inf_parts", {
		"type": "bool", "label": "步兵部位损伤",
		"description": "中弹按部位产生腿伤（跑得慢）、臂伤（打不准）、头部震荡或躯干流血",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	api.register_setting("inf_blast", {
		"type": "bool", "label": "爆炸压制",
		"description": "近失弹会让步兵压制上升、短时间内打不准",
		"default": true, "callback": Callable(self, "_cb_inf"),
	})
	# v2.3.1：内置乘员细化（原 Crew Refinement v1.0.1 合并为 Realism+ 子系统，默认开启）
	api.register_setting("crew_refinement", {
		"type": "bool", "label": "乘员细化（内置 Crew）",
		"description": "内置乘员细化与组件独立血量（32 车四岗位/组件 HP 与位置盒/炮管炮闩油罐弹药架等效果/统一穿深/底部合并面板）；关闭后完全等同 v2.1.5。原版难度、联机/PvP/PvE 始终不启用。",
		"default": true, "callback": Callable(self, "_cb_crew"),
	})
	api.register_setting("infantry_refill", {
		"type": "bool", "label": "乘员：允许原版步兵补位",
		"description": "乘员死亡时是否允许附近步兵自动补位；默认关闭（只允许车内乘员换岗）",
		"default": false, "callback": Callable(self, "_cb_crew"),
	})
	# v2.9.0：载具分弹种（弹药模块并入模组；独立于乘员细化开关）；v2.10.2：主面板可见开关“待平衡”
	api.register_setting("ammo_system", {
		"type": "bool", "label": "载具分弹种（待平衡）",
		"description": "载具分弹种（待平衡）：8 辆车 9 个槽位按弹种分配弹药池、AI 按目标选弹、Alt+V/左下弹药条手动切弹、按 WT 基准区分自动/人工装填。弹种、穿深换算（pen_scale）、AI 选弹与装填时间仍属初步平衡，待后续实测调整。关闭后回到 v2.8.0 的原版整弹池/原版装填行为；原版难度/联机只读/客机回退行为保持原样。",
		"default": true, "callback": Callable(self, "_cb_ammo"),
	})
	api.register_setting("ammo_auto_ai", {
		"type": "bool", "label": "弹药：AI 按目标自动选弹",
		"description": "装甲目标→最高穿深 APFSDS/AP；轻/软目标→HEAT（无则 HE）；步兵→HE（无则 HEAT/AP）；空中→专用/高爆；无目标保持。关闭后 AI 用当前弹种。",
		"default": true, "callback": Callable(self, "_cb_ammo"),
	})
	api.register_setting("ammo_auto_player", {
		"type": "bool", "label": "弹药：玩家载具自动选弹（默认关）",
		"description": "默认玩家手动切弹（Alt+V / 左下弹药条）；开启后玩家载具也按目标自动选弹，仍可开火前手动改选（下一发生效）。",
		"default": false, "callback": Callable(self, "_cb_ammo"),
	})
	# v2.10.1：界面字体大小倍率（纯客户端视觉设置；不进入 MP_SYNC_KEYS/MP_DEFAULTS/握手哈希，不发给客户端）
	api.register_setting("ui_font_scale", {
		"type": "float", "label": "界面字体大小倍率（0.8–1.5×）",
		"description": "默认 1.0（原版大小）；即时生效；仅影响界面文字大小（不改变字体粗细，粗细由“界面字体粗细”单独控制；不改 3D 标记与单位兵牌）；纯客户端视觉设置，不参与联机同步；恢复默认=1.0。",
		"default": 1.0, "min": 0.8, "max": 1.5, "step": 0.05,
		"callback": Callable(self, "_cb_font_scale"),
	})
	# v2.10.2：界面字体粗细（纯客户端视觉设置；不进入 MP_SYNC_KEYS/MP_DEFAULTS/握手哈希，不发给客户端）
	api.register_setting("ui_font_weight", {
		"type": "float", "label": "界面字体粗细（额外字重，0=原字重）",
		"description": "界面字体粗细（额外字重，0=原字重）：默认 0.75；推荐 0.5–1.0，0=原字重，负数变细，范围 -0.25–1.5；即时生效；纯客户端视觉设置，不参与联机同步；恢复默认 0.75。与独立“中文字体粗细”模组二选一，或把本模组粗细设为 0。",
		"default": 0.75, "min": -0.25, "max": 1.5, "step": 0.05,
		"callback": Callable(self, "_cb_font_weight"),
	})


# ---------------- 难度 ----------------

func _on_difficulty_changed(d: String) -> void:
	if d == CUSTOM:
		_difficulty = d
		_clear_faults()
		_apply_trench()
		_apply_custom_all()
		_rescale_fleet()
		_apply_inf_now()
		_toast("拟真强度：" + CUSTOM)
		api.log_info("[realism] difficulty → " + CUSTOM)
		return
	if not PRESETS.has(d):
		return
	_difficulty = d
	var vals: Array = PRESETS[d]
	for i in PRESET_KEYS.size():
		_set_cfg(PRESET_KEYS[i], vals[i])
	_clear_faults()
	_apply_trench()
	_apply_armor_scale_now()
	_rescale_fleet()
	_apply_inf_now()
	_toast("拟真强度：" + d)
	api.log_info("[realism] difficulty → " + d)


func _cycle_difficulty() -> void:
	var order := ["原版", "平衡", "硬核", CUSTOM]
	_set_cfg("difficulty", order[(order.find(_difficulty) + 1) % order.size()])


func _force_custom() -> void:
	if String(_cfg("difficulty", "平衡")) != CUSTOM:
		_set_cfg("difficulty", CUSTOM)
	else:
		_difficulty = CUSTOM
		_apply_custom_all()


func _on_match_started(_g) -> void:
	_active = true
	_sol_hp.clear()
	_sol_f.clear()
	_veh.clear()
	_crew_pending.clear()
	_rp_clear_all()
	_sol_p.clear()
	_mp_settings.clear()
	_mp_settings_on = false
	if _mp != null:
		_mp.call("on_match_started")
	_lay_n = 0
	_live_veh.clear()
	_live_arr = null
	_live_n = -1
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("cr_pending_shot_clear"):
		_crew.call("cr_pending_shot_clear")
	if _ammo != null and is_instance_valid(_ammo) and _ammo.has_method("reset_all"):
		_ammo.call("reset_all")
	_stats = {"blast": 0, "small": 0, "engine": 0, "lay": 0, "unstick": 0, "at": 0, "repaired": 0}
	_apply_trench()
	if _difficulty == CUSTOM:
		_apply_custom_all()
	if not _hk_checked:
		_hk_checked = true
		call_deferred("_check_hotkey_conflicts")
	# v2.3.3：开场做一次全树 UI 登记（此后节点增删全部由 node_added/node_removed 维护）
	_scan_ui_nodes()
	api.log_info("[realism] match started, diff=" + _difficulty)


func _on_match_ended(_g) -> void:
	_active = false
	_crew_pending.clear()
	_rp_clear_all()
	if _ammo != null and is_instance_valid(_ammo) and _ammo.has_method("reset_all"):
		_ammo.call("reset_all")
	if _mp != null:
		_mp.call("on_match_ended")
	_mp_settings.clear()
	_mp_settings_on = false


# ---------------- 战壕 ----------------

func _apply_trench() -> void:
	if api == null:
		return
	var want_damage := bool(_cfg("trench_damage", false))
	var want_aim := bool(_cfg("trench_aim", true))
	if _trench == null:
		_trench = load("res://scripts/ai/trench_rest.gd")
	if _trench != null:
		_trench.set("damage_on", want_damage)
		_trench.set("rest_on", want_aim)
	var args: Array = UserArgs.args
	if want_damage:
		while args.has("--notrenchdamage"):
			args.erase("--notrenchdamage")
	elif not args.has("--notrenchdamage"):
		args.append("--notrenchdamage")
	if want_aim:
		while args.has("--notrenchrest"):
			args.erase("--notrenchrest")
	elif not args.has("--notrenchrest"):
		args.append("--notrenchrest")


# ---------------- 载具装甲 ----------------

func _class_of(kind: int) -> String:
	if kind in CLASS_MBT:
		return "mbt"
	if kind in CLASS_IFV:
		return "ifv"
	if kind in CLASS_SUP:
		return "sup"
	if kind in CLASS_LIGHT:
		return "light"
	if kind in CLASS_AIR:
		return "air"
	return ""


func _fac_of(o) -> String:
	# 阵营：blue / red / rebels；拿不到就返回空串
	if o == null:
		return ""
	var t := int(o.get("team"))
	var idx := t
	if t >= 0 and t < Game.factions.size():
		idx = int(Game.factions[t])
	var names := ["blue", "red", "rebels"]
	return names[clampi(idx, 0, 2)]


func _fac_label(f: String) -> String:
	match f:
		"blue":
			return "蓝方（西方）"
		"red":
			return "红方（东方）"
		"rebels":
			return "叛军"
	return "全部 AI / 双方"


func _armor_for(kind: int, global_scale: float, fac: String = "") -> float:
	if fac != "" and _fac_veh.has(fac) and (_fac_veh[fac] as Dictionary).has(kind):
		var fc := float((_fac_veh[fac] as Dictionary)[kind])
		if _difficulty == CUSTOM:
			return fc * global_scale if _custom_global else fc
		return fc * global_scale
	if _difficulty == CUSTOM:
		# 自定义档以用户填的逐单位系数为准；可选再乘全局倍率
		var c := float(_custom_veh.get(kind, KIND_SCALE.get(kind, 1.0)))
		return c * global_scale if _custom_global else c
	var base := 1.0
	if bool(_cfg("kind_balance", true)):
		base = float(KIND_SCALE.get(kind, 1.0))
	return base * global_scale


func _has_balance_1218() -> bool:
	# v2.4.10：0.1.250 起官方新增 Balance1218（坦克 360 HP、弹药车 HP×1.2）。
	# 只用于读取“原版上限/比例”，不改变 Realism+ 自己的目标血量。
	if _balance_1218_on >= 0:
		return _balance_1218_on == 1
	var ok := ResourceLoader.exists("res://scripts/modes/balance_1218.gd") \
		or ResourceLoader.exists("res://scripts/modes/balance_1218.gdc") \
		or FileAccess.file_exists("res://scripts/modes/balance_1218.gdc")
	_balance_1218_on = 1 if ok else 0
	return ok


func _vanilla_max(kind: int) -> float:
	# 原版上限：300 × 官方系数；0.1.250 起坦克/弹药车在原版上限上另有 1.2 倍。
	var k := clampi(kind, 0, Vehicle.HP_SCALE.size() - 1)
	var out := 300.0 * float(Vehicle.HP_SCALE[k])
	if _has_balance_1218() and (k in CLASS_MBT or k == 10):
		out *= 1.2
	return out


func _module_on(kind: int) -> bool:
	if not bool(_s("modules", true)):
		return false
	if kind in CLASS_MBT:
		return bool(_s("mod_mbt", true))
	if kind in CLASS_IFV:
		return bool(_s("mod_ifv", true))
	return false


func _apply_armor_scale_now() -> void:
	if api == null:
		return
	if _mp_is_client():
		return
	var g := float(_cfg("armor_scale", 1.5))
	var per_unit := _difficulty == CUSTOM or bool(_cfg("kind_balance", true))
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		var id: int = v.get_instance_id()
		var st: Dictionary = _veh.get(id, {})
		if st.is_empty():
			continue
		var want := _armor_for(int(v.get("kind")), g, _fac_of(v)) if per_unit else 1.0
		var old_f := float(st.get("scale", 1.0))
		var old_cap := 300.0 * old_f
		var new_cap := (300.0 * want) if per_unit else _vanilla_max(int(v.get("kind")))
		if is_equal_approx(old_cap, new_cap):
			continue
		var hp_new := clampf(float(v.get("hp")) / maxf(old_cap, 0.01) * new_cap, 0.0, new_cap)
		v.set("hp", hp_new)
		st["scale"] = new_cap / 300.0
		st["last_hp"] = hp_new
		_veh[id] = st


func _apply_inf_now() -> void:
	if api == null:
		return
	if _mp_is_client():
		return
	var per_unit := _difficulty == CUSTOM or bool(_cfg("kind_balance", true))
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		if bool(s.get("dead")) or bool(s.get("downed")):
			continue
		var id: int = s.get_instance_id()
		var f := _inf_factor(_soldier_class(s), _fac_of(s)) if per_unit else 1.0
		var old := float(_sol_f.get(id, 1.0))
		if is_equal_approx(old, f):
			_sol_f[id] = f
			continue
		var hp := float(s.get("hp"))
		if hp <= 0.0:
			continue
		s.set("hp", clampf(hp / maxf(old, 0.01) * f, 1.0, 300.0))
		_sol_f[id] = f
		_sol_hp[id] = float(s.get("hp"))


func _apply_custom_all() -> void:
	_apply_armor_scale_now()
	_apply_inf_now()


# ---------------- 自定义数据 ----------------

func _load_custom() -> void:
	_custom_veh.clear()
	_custom_inf.clear()
	_presets.clear()
	var data = api.load_json(CUSTOM_FILE, {})
	if data is Dictionary:
		var fvd: Dictionary = data.get("fac_veh", {})
		for f in fvd.keys():
			var inner: Dictionary = fvd[f]
			var t: Dictionary = {}
			for k in inner.keys():
				t[int(str(k))] = clampf(float(inner[k]), VEH_MIN, VEH_MAX)
			_fac_veh[str(f)] = t
		var fid: Dictionary = data.get("fac_inf", {})
		for f in fid.keys():
			var inner2: Dictionary = fid[f]
			var t2: Dictionary = {}
			for k in inner2.keys():
				t2[int(str(k))] = clampf(float(inner2[k]), INF_MIN, INF_MAX)
			_fac_inf[str(f)] = t2
		var vd: Dictionary = data.get("veh", {})
		for k in vd.keys():
			_custom_veh[int(str(k))] = clampf(float(vd[k]), VEH_MIN, VEH_MAX)
		var fd: Dictionary = data.get("inf", {})
		for k in fd.keys():
			_custom_inf[int(str(k))] = clampf(float(fd[k]), INF_MIN, INF_MAX)
		var pd: Dictionary = data.get("presets", {})
		if pd is Dictionary:
			_presets = pd
		_custom_global = bool(data.get("custom_global", false))
	for k in KIND_SCALE.keys():
		if not _custom_veh.has(k):
			_custom_veh[k] = float(KIND_SCALE[k])
	for k in INF_SCALE.keys():
		if not _custom_inf.has(k):
			_custom_inf[k] = float(INF_SCALE[k])


func _load_names() -> void:
	_names.clear()
	_names_fac.clear()
	var data = api.load_json(NAMES_FILE, {})
	if data is Dictionary:
		var vd: Dictionary = data.get("vehicles", {})
		for k in vd.keys():
			_names[int(str(k))] = str(vd[k])
		var fd: Dictionary = data.get("by_faction", {})
		for f in fd.keys():
			var inner: Dictionary = fd[f]
			var t: Dictionary = {}
			var vv: Dictionary = inner.get("vehicles", {})
			for k in vv.keys():
				t[int(str(k))] = str(vv[k])
			_names_fac[str(f)] = t


# ---------------- 动态单位表（适配其他模组换皮 / 新增单位） ----------------

func _veh_kinds() -> Array:
	var out: Array = []
	var dict = Vehicle.Kind
	if dict is Dictionary:
		for nm in dict.keys():
			out.append(int(dict[nm]))
	else:
		for k in KIND_SCALE.keys():
			out.append(int(k))
	out.sort()
	return out


func _inf_kinds() -> Array:
	var out: Array = []
	var dict = SoldierClass.Kind
	if dict is Dictionary:
		for nm in dict.keys():
			out.append(int(dict[nm]))
	else:
		for k in INF_SCALE.keys():
			out.append(int(k))
	out.sort()
	return out


func _veh_name(k: int, fac: String = "") -> String:
	if fac != "" and _names_fac.has(fac) and (_names_fac[fac] as Dictionary).has(k):
		return String((_names_fac[fac] as Dictionary)[k])
	if _names.has(k):
		return String(_names[k])
	var live := _live_veh_name(k)
	if live != "":
		return live
	var tl := _meta_name(int(VEH_TOOL.get(k, -1)))
	if tl != "":
		return tl
	var base: Array = Vehicle.KIND_NAME
	if k >= 0 and k < base.size():
		var raw := String(base[k])
		if raw != "":
			var t := tr(raw)
			return raw if (t == "" or t == raw) else t
	return String(VEH_NAMES.get(k, "载具%d" % k))


func _inf_name(k: int, fac: String = "") -> String:
	var tl := _meta_name(int(INF_TOOL.get(k, -1)))
	if tl != "":
		return tl
	var base: Array = SoldierClass.NAME
	if k >= 0 and k < base.size():
		var raw := String(base[k])
		if raw != "":
			var t := tr(raw)
			return raw if (t == "" or t == raw) else t
	return String(INF_NAMES.get(k, "兵种%d" % k))


func _live_veh_name(k: int) -> String:
	## 场上已有该型号时，直接读它当前的显示名（换皮模组会在 label() 里返回新名字）。
	if api == null:
		return ""
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		if int(v.get("kind")) != k:
			continue
		var s := ""
		if v.has_method("label"):
			s = String(v.call("label"))
		elif v.has_method("display_name"):
			s = String(v.call("display_name"))
		if s != "":
			return s
	return ""


func _meta_name(tool: int) -> String:
	## 社区整合包把替换/新增单位名写进 Engine meta（如 community_china_labels: {tool: 名字}）。
	if tool < 0:
		return ""
	for key in ["community_china_labels", "community_labels", "unit_labels"]:
		if Engine.has_meta(key):
			var d = Engine.get_meta(key)
			if d is Dictionary and (d as Dictionary).has(tool):
				var s := String((d as Dictionary)[tool])
				if s != "":
					return s
	return ""


func _save_custom() -> void:
	if api == null:
		return
	api.save_json(CUSTOM_FILE, {"veh": _custom_veh, "inf": _custom_inf, "presets": _presets,
		"custom_global": _custom_global,
		"fac_veh": _fac_veh, "fac_inf": _fac_inf})


func _reset_custom_values() -> void:
	if _edit_fac != "":
		_fac_veh.erase(_edit_fac)
		_fac_inf.erase(_edit_fac)
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
		return
	for k in KIND_SCALE.keys():
		_custom_veh[k] = float(KIND_SCALE[k])
	for k in INF_SCALE.keys():
		_custom_inf[k] = float(INF_SCALE[k])
	_save_custom()
	_apply_custom_all()
	_refresh_sub()


func _nudge_custom(table: String, key: int, d: float) -> void:
	if _edit_fac != "":
		if table == "veh":
			if not _fac_veh.has(_edit_fac):
				_fac_veh[_edit_fac] = {}
			var t: Dictionary = _fac_veh[_edit_fac]
			t[key] = snappedf(clampf(float(t.get(key, _custom_veh.get(key, KIND_SCALE.get(key, 1.0)))) + d, VEH_MIN, VEH_MAX), 0.01)
		else:
			if not _fac_inf.has(_edit_fac):
				_fac_inf[_edit_fac] = {}
			var t2: Dictionary = _fac_inf[_edit_fac]
			t2[key] = snappedf(clampf(float(t2.get(key, _custom_inf.get(key, INF_SCALE.get(key, 1.0)))) + d, INF_MIN, INF_MAX), 0.01)
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
		return
	if table == "veh":
		_custom_veh[key] = snappedf(clampf(float(_custom_veh.get(key, 1.0)) + d, VEH_MIN, VEH_MAX), 0.01)
	else:
		_custom_inf[key] = snappedf(clampf(float(_custom_inf.get(key, 1.0)) + d, INF_MIN, INF_MAX), 0.01)
	_force_custom()
	_save_custom()
	_refresh_sub()


func _save_preset(name: String) -> void:
	var n := name.strip_edges()
	if n == "":
		_toast("请先输入预设名称")
		return
	if not _presets.has(n) and _presets.size() >= CUSTOM_MAX_PRESETS:
		_toast("预设最多 %d 个，请先删除" % CUSTOM_MAX_PRESETS)
		return
	_presets[n] = {"veh": _custom_veh.duplicate(true), "inf": _custom_inf.duplicate(true),
		"fac_veh": _fac_veh.duplicate(true), "fac_inf": _fac_inf.duplicate(true),
		"global": _custom_global}
	_save_custom()
	_toast("已保存预设：" + n)
	_refresh_sub()


func _load_preset(name: String) -> void:
	if not _presets.has(name):
		return
	var pd: Dictionary = _presets[name]
	var vd: Dictionary = pd.get("veh", {})
	for k in vd.keys():
		_custom_veh[int(str(k))] = clampf(float(vd[k]), VEH_MIN, VEH_MAX)
	var fd: Dictionary = pd.get("inf", {})
	for k in fd.keys():
		_custom_inf[int(str(k))] = clampf(float(fd[k]), INF_MIN, INF_MAX)
	# 预设里带了阵营系数和“再乘全局”开关就整套替换；老预设没有这两项则保留当前值
	if pd.has("fac_veh"):
		_fac_veh.clear()
		var fv: Dictionary = pd.get("fac_veh", {})
		for f in fv.keys():
			var inner: Dictionary = fv[f]
			var t: Dictionary = {}
			for k2 in inner.keys():
				t[int(str(k2))] = clampf(float(inner[k2]), VEH_MIN, VEH_MAX)
			_fac_veh[str(f)] = t
	if pd.has("fac_inf"):
		_fac_inf.clear()
		var fi: Dictionary = pd.get("fac_inf", {})
		for f2 in fi.keys():
			var inner2: Dictionary = fi[f2]
			var t2: Dictionary = {}
			for k3 in inner2.keys():
				t2[int(str(k3))] = clampf(float(inner2[k3]), INF_MIN, INF_MAX)
			_fac_inf[str(f2)] = t2
	if pd.has("global"):
		_custom_global = bool(pd.get("global"))
	_save_custom()
	_force_custom()
	_toast("已载入预设：" + name)
	_refresh_sub()


func _delete_preset(name: String) -> void:
	_presets.erase(name)
	_save_custom()
	_refresh_sub()


# ---------------- 主循环 ----------------

func _on_tick(delta: float) -> void:
	if _label_t > 0.0:
		_label_t -= delta
		if _label_t <= 0.0 and _label != null:
			_label.visible = false
	if api == null or not _active:
		return
	_freeze_lay()
	_acc += delta
	if _acc < TICK_DT:
		return
	var dt: float = _acc
	_acc = 0.0
	if _perf_on:
		var t0 := Time.get_ticks_usec()
		_tick_soldiers()
		_pf_acc("tick_soldiers", t0)
		t0 = Time.get_ticks_usec()
		_tick_vehicles(dt)
		_pf_acc("tick_vehicles", t0)
	else:
		_tick_soldiers()
		_tick_vehicles(dt)


func _process(delta: float) -> void:
	# v2.10.2：面板刷新重建后下一帧（布局稳定后）夹紧并恢复滚动位置
	if _scroll_restore_v >= 0:
		var sv: int = _scroll_restore_v
		_scroll_restore_v = -1
		if _menu_sc != null and is_instance_valid(_menu_sc):
			_menu_sc.scroll_vertical = clampi(sv, 0, _menu_scroll_max())
	# 回退模式（非 SE 加载器）自己驱动 tick / match 事件
	if api is Host:
		api.fallback_tick(delta)
	if api != null:
		_ensure_solo_hp_sync(delta)
	if _mp != null:
		_mp.tick(delta)
	if _koh != null:
		_koh.tick(delta)
	if _selftest_requested:
		_run_selftest(delta)
	if _rp_net_test_requested:
		_run_rp_net_selftest(delta)
	if _rp_perf_test_requested:
		_run_rp_perftest(delta)
	if _perf_on:
		_pf_t += delta
		if _pf_t >= 5.0:
			_pf_t = 0.0
			_pf_report()
	if api != null:
		# v2.3.3：设置缓存低频兜底（正常由 setting_changed 事件刷新）
		_set_sync_t -= delta
		if _set_sync_t <= 0.0:
			_set_sync_t = 5.0
			_set_cache.clear()
	# 悬停板每帧由游戏重算百分比；这里在它之后把数值改回我们的实际血量
	if api == null or not _active:
		return
	if not bool(_s("hp_display", true)):
		return
	# v2.3.3：UI 节点由 node_added/node_removed 增量登记（_scan_ui_nodes 只在开场/缓存全空时兜底），
	# 不再每 0.5 秒从根做全树 DFS。
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 2.0
		if _plate_nodes.is_empty() and _hull_nodes.is_empty() and _army_nodes.is_empty()\
		and _dossier_nodes.is_empty() and _mark_nodes.is_empty():
			if _perf_on:
				var st := Time.get_ticks_usec()
				_scan_ui_nodes()
				_pf_acc("scan_ui", st)
				_pf_cnt("scan_ui")
			else:
				_scan_ui_nodes()
	var _pt := 0
	if _perf_on:
		_pt = Time.get_ticks_usec()
	_patch_plates()
	if _perf_on:
		_pf_acc("plates", _pt)
		_pt = Time.get_ticks_usec()
	_patch_hull_cards()
	if _perf_on:
		_pf_acc("hull_cards", _pt)
		_pt = Time.get_ticks_usec()
	_patch_army_cards()
	if _perf_on:
		_pf_acc("army_cards", _pt)
		_pt = Time.get_ticks_usec()
	_patch_roster_rows()
	if _perf_on:
		_pf_acc("roster_rows", _pt)
		_pt = Time.get_ticks_usec()
	# v2.8.0：兵牌补丁在 _process 中降频到 10Hz（100ms）；直接调用 _patch_marks() 的测试不受影响
	var now_ms := Time.get_ticks_msec()
	if now_ms - _mark_call_ms >= 100:
		_mark_call_ms = now_ms
		_patch_marks()
	if _perf_on:
		_pf_acc("marks", _pt)


func _pf_acc(name: String, t0: int) -> void:
	var dt: int = Time.get_ticks_usec() - t0
	var e: Array = _pf.get(name, [0, 0, 0])
	e[0] = int(e[0]) + 1
	e[1] = int(e[1]) + dt
	if dt > int(e[2]):
		e[2] = dt
	_pf[name] = e


func _pf_cnt(name: String, add: int = 1) -> void:
	_pf_n[name] = int(_pf_n.get(name, 0)) + add


func _pf_ms(name: String) -> String:
	var e: Array = _pf.get(name, [0, 0, 0])
	if int(e[0]) == 0:
		return "0/-/-"
	return "%d/%.2f/%.2f" % [int(e[0]), float(int(e[1])) / 1000.0 / int(e[0]), float(int(e[2])) / 1000.0]


func _pf_report() -> void:
	var veh_n := 0
	var sol_n := 0
	if api != null:
		var va = api.get_vehicles()
		if va is Array:
			veh_n = va.size()
		var sa = api.get_soldiers()
		if sa is Array:
			sol_n = sa.size()
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("cr_perf_drain"):
		var drained: Dictionary = _crew.call("cr_perf_drain")
		for k in drained.keys():
			_pf[k] = drained[k]
	api.log_info("[realism][perf] scans ui=%d solo=%d sheet=%d fc=%d | plates %s ms(n/avg/max) | hull %s | army %s | roster %s | marks %s | tickV %s | tickS %s | comps %s | tickUI %s | gate %s | veh=%d sol=%d marks=%d ui=%d sheets=%d rays=0" % [
		int(_pf_n.get("scan_ui", 0)), int(_pf_n.get("scan_solo", 0)), int(_pf_n.get("scan_sheet", 0)), int(_pf_n.get("find_children", 0)),
		_pf_ms("plates"), _pf_ms("hull_cards"), _pf_ms("army_cards"), _pf_ms("roster_rows"), _pf_ms("marks"),
		_pf_ms("tick_vehicles"), _pf_ms("tick_soldiers"), _pf_ms("comps"), _pf_ms("tick_ui"), _pf_ms("gate"),
		veh_n, sol_n, _mark_nodes.size(),
		_plate_nodes.size() + _hull_nodes.size() + _army_nodes.size() + _dossier_nodes.size(), _sheet_nodes.size()])
	_pf.clear()
	_pf_n.clear()


func _ensure_solo_hp_sync(delta: float) -> void:
	if _solo_hp_part != null or _solo_hp_off:
		return
	# v2.3.3：SE 1.1.3 起 single_process_sp=true 是单机默认（官方把 SoloSplit 关了），
	# 永久标记不需要 Solo HP 同步；只有旧配置/显式关掉单进程时才走下面的 0.5s 扫描兼容路径。
	if _solo_sp_mode < 0:
		_solo_sp_mode = 0
		var se_cfg = null
		if api != null and api.has_method("get_se"):
			var se = api.get_se()
			if se != null:
				se_cfg = se.get("config")
		# 只有 SE 明确提供 single_process_sp=true 才跳过；旧 SE 无此字段时保留原 SoloSplit 扫描路径
		if se_cfg is Dictionary and (se_cfg as Dictionary).has("single_process_sp")\
		and bool((se_cfg as Dictionary).get("single_process_sp", true)):
			_solo_sp_mode = 1
			_solo_hp_off = true
			api.log_info("[realism] solo hp sync skipped: single_process_sp=true")
			return
	_solo_hp_scan_t -= delta
	if _solo_hp_scan_t > 0.0:
		return
	_solo_hp_scan_t = 0.5
	var g = api.get_game()
	if g == null:
		return
	var ss = null
	var split_nodes = api.find_nodes_by_script("solo_split.gd")
	if _perf_on:
		_pf_cnt("scan_solo")
	if not split_nodes.is_empty():
		ss = split_nodes[0]
	if ss == null:
		return
	var is_child: bool = OS.get_environment("DEFILADE_BATTLE") != "" and DisplayServer.get_name() == "headless"
	if not is_child and int(ss.get("child_pid")) <= 0:
		return
	var ng = g.get("net_game")
	if ng == null:
		return
	var map = ng.get("_kind_part")
	if not (map is Dictionary):
		return
	if (map as Dictionary).has(SoloHpPart.KIND):
		_solo_hp_off = true
		api.log_info("[realism] solo hp sync skipped: kind %d already used" % SoloHpPart.KIND)
		return
	var p = SoloHpPart.new()
	p.setup(ng)
	ng.parts.append(p)
	(map as Dictionary)[SoloHpPart.KIND] = p
	_solo_hp_part = p
	api.log_info("[realism] solo hp sync enabled (kind %d, child=%s)" % [SoloHpPart.KIND, is_child])


func _scan_ui_nodes() -> void:
	_plate_nodes = []
	_hull_nodes = []
	_army_nodes = []
	_dossier_nodes = []
	_mark_nodes = []
	_sheet_nodes = []
	_mark_cache = {}
	if api == null:
		return
	var root: Node = api.get_tree().root
	if root == null:
		return
	var stack: Array = [root]
	while not stack.is_empty():
		var n = stack.pop_back()
		if not (n is Node):
			continue
		var sc = (n as Node).get_script()
		if sc != null:
			var f := String(sc.resource_path).get_file().get_basename()
			if f == "hover_plate":
				_plate_nodes.append(n)
			elif f == "hull_card":
				_hull_nodes.append(n)
			elif f == "army_bar":
				_army_nodes.append(n)
			elif f == "dossier":
				_dossier_nodes.append(n)
			elif f == "unit_marks":
				_mark_nodes.append(n)
			elif f == "stats_sheet":
				_sheet_nodes.append(n)
		for c in (n as Node).get_children():
			stack.append(c)


# ---------------- v2.3.3：事件驱动的 UI / 标记 / 设置 / 载具缓存 ----------------

func _s(key: String, def_value):
	# 设置读取缓存（setting_changed 事件 + 5 秒兜底同步刷新），避免每帧/每单位走 SE get_setting
	if _set_cache.has(key):
		return _set_cache[key]
	var v = _cfg(key, def_value)
	_set_cache[key] = v
	return v


func _on_setting_changed(arg) -> void:
	var d := {}
	if arg is Dictionary:
		d = arg
	var mid := String(d.get("mod_id", ""))
	if mid != "" and mid != "realism_plus":
		return
	var k := String(d.get("key", ""))
	if k == "":
		return
	if d.has("value") and d.get("value") != null:
		_set_cache[k] = d.get("value")
	else:
		_set_cache.erase(k)
	if k == "ui_font_scale":
		# v2.10.1：字体大小纯客户端视觉设置；SE 回调未触发时由 setting_changed 兜底同步
		_cb_font_scale(_cfg("ui_font_scale", 1.0))
	elif k == "ui_font_weight":
		# v2.10.2：字体粗细纯客户端视觉设置；SE 回调未触发时由 setting_changed 兜底同步
		_cb_font_weight(_cfg("ui_font_weight", 0.75))


func _on_vehicle_spawned(_v) -> void:
	# 新载具入列 → 下一帧重建 id→载具缓存
	_live_ms = 0


func _on_se_node_added(node) -> void:
	if node == null or not is_instance_valid(node):
		return
	_rp_hook_blast_node(node)
	var sc = node.get_script()
	if sc != null:
		var f := String(sc.resource_path).get_file().get_basename()
		match f:
			"hover_plate":
				if not _plate_nodes.has(node):
					_plate_nodes.append(node)
				return
			"hull_card":
				if not _hull_nodes.has(node):
					_hull_nodes.append(node)
				return
			"army_bar":
				if not _army_nodes.has(node):
					_army_nodes.append(node)
				return
			"dossier":
				if not _dossier_nodes.has(node):
					_dossier_nodes.append(node)
				return
			"unit_marks":
				if not _mark_nodes.has(node):
					_mark_nodes.append(node)
					_mark_cache[node] = _find_mark_children(node)
				return
			"stats_sheet":
				if not _sheet_nodes.has(node):
					_sheet_nodes.append(node)
				return
	# 新的 Mark(Node2D) 挂进某个 unit_marks 容器（任意深度）→ 追加进缓存
	if node is Node2D:
		var p = node.get_parent()
		var depth := 0
		while p != null and depth < 6:
			if _mark_cache.has(p):
				var arr: Array = _mark_cache[p]
				if not arr.has(node):
					arr.append(node)
				return
			depth += 1
			p = p.get_parent()


func _on_se_node_removed(node) -> void:
	if node == null:
		return
	_array_remove(_plate_nodes, node)
	_array_remove(_hull_nodes, node)
	if is_instance_valid(node) and _hull_cache.has(node.get_instance_id()):
		_hull_cache.erase(node.get_instance_id())
	_array_remove(_army_nodes, node)
	_array_remove(_dossier_nodes, node)
	_array_remove(_sheet_nodes, node)
	if _mark_cache.has(node):
		_mark_cache.erase(node)
	_array_remove(_mark_nodes, node)
	if node is Node2D:
		# 从所属容器的 Mark 缓存里摘掉（容器整树移除时每个后代都会走到这里）
		for mk in _mark_cache.keys():
			var arr: Array = _mark_cache[mk]
			var idx := arr.find(node)
			if idx >= 0:
				arr.remove_at(idx)


func _array_remove(arr: Array, node) -> void:
	var idx := arr.find(node)
	if idx >= 0:
		arr.remove_at(idx)


func _find_mark_children(mk) -> Array:
	if _perf_on:
		_pf_cnt("find_children")
	var out: Array = []
	for c in mk.find_children("*", "Node2D", true, false):
		out.append(c)
	return out


func _veh_cap(kind: int, fac: String = "") -> float:
	# 该单位在“我们口径”下的满血值：按单位修正开启时 = 300×系数×全局倍率；
	# 关掉修正（原版档）时退回官方上限，保证原版档满血仍是 100%。
	var g := float(_s("armor_scale", 1.5))
	if _difficulty == CUSTOM or bool(_s("kind_balance", true)):
		return maxf(300.0 * _armor_for(kind, g, fac), 1.0)
	return maxf(_vanilla_max(kind), 1.0)


func _patch_hull_cards() -> void:
	if _hull_nodes.is_empty():
		if not _hull_cache.is_empty():
			_hull_cache.clear()
		return
	# 档案卡 vm 里只有 id/kind 和比例，比例会被 clamp 掉超出原版上限的部分；
	# 所以按 id 找到载具本体，直接读真实 hp，再换算成我们的口径。
	# v2.3.3：id→载具字典不再每帧重建；vehicles 数组变化或 0.5s 兜底时刷新，新载具由
	# vehicle_spawned 事件立即触发重建。
	var va = api.get_vehicles()
	if va is Array and (va != _live_arr or (va as Array).size() != _live_n or Time.get_ticks_msec() - _live_ms >= 500):
		_live_arr = va
		_live_n = (va as Array).size()
		_live_ms = Time.get_ticks_msec()
		_live_veh.clear()
		for v in va:
			if v != null and is_instance_valid(v):
				_live_veh[int(v.get_instance_id())] = v
	var seen_cards := {}
	for c in _hull_nodes:
		if c == null or not is_instance_valid(c):
			continue
		var vm = c.get("vm")
		if not (vm is Dictionary) or not (vm as Dictionary).has("id"):
			continue
		var vv = _live_veh.get(int((vm as Dictionary).get("id", 0)))
		if vv == null or not is_instance_valid(vv):
			continue
		seen_cards[c.get_instance_id()] = true
		_hull_patch_card(c, vv)
	# 清理已释放/离场卡片的缓存
	if _hull_cache.size() > seen_cards.size():
		for k in _hull_cache.keys():
			if not seen_cards.has(k):
				_hull_cache.erase(k)


## v2.8.0：单张载具卡的 hp + vm 补丁（按签名缓存：dossier 每帧重建 vm 字典时复用缓存的 crew/plan/harm，
## 签名不变不重建；乘员/履带/爆胎/血量文本变化才重建并刷新绘制层 overlay）
func _hull_patch_card(c, vv) -> void:
	_pf_hull_patch_calls += 1
	var vm = c.get("vm")
	if not (vm is Dictionary) or not (vm as Dictionary).has("id"):
		return
	var kind := int(vv.get("kind"))
	var cap := _veh_cap(kind, _fac_of(vv))
	var actual := maxf(float(vv.get("hp")), 0.0)
	(vm as Dictionary)["hp"] = clampf(actual / cap, 0.0, 1.0)
	(vm as Dictionary)["hp_word"] = "%d/%d" % [int(round(actual)), int(round(cap))]
	var cid: int = c.get_instance_id()
	var sig := _hull_sig(vv, vm as Dictionary)
	var ent = _hull_cache.get(cid, null)
	if ent is Dictionary and str((ent as Dictionary).get("sig", "")) == sig:
		var e_crew = (ent as Dictionary)["crew"]
		if (vm as Dictionary).get("crew", null) != e_crew:
			(vm as Dictionary)["crew"] = e_crew
			(vm as Dictionary)["plan"] = (ent as Dictionary)["plan"]
			(vm as Dictionary)["harm"] = (ent as Dictionary)["harm"]
			_hull_overlay_refresh(c)
		else:
			_hull_ensure_overlay(c)
		return
	_pf_hull_patch_rebuilds += 1
	_hull_patch_vm(vv, vm as Dictionary)
	_hull_cache[cid] = {"sig": sig, "crew": (vm as Dictionary)["crew"],
		"plan": (vm as Dictionary)["plan"], "harm": (vm as Dictionary)["harm"]}
	_hull_overlay_refresh(c)
	if _dbg and Time.get_ticks_msec() > _hull_log_t:
		_hull_log_t = Time.get_ticks_msec() + 3000
		api.log_info("[realism] card kind=%d hp=%.1f cap=%.1f diff=%s" % [kind, actual, cap, _difficulty])


## v2.8.0：载具卡补丁签名（载具 id/kind/seats_n/puppet + 各席 alive/filler/records + 履带/爆胎（原生与组件）+ 血量文本 + 原生 harm 词）
func _hull_sig(v, vm: Dictionary) -> String:
	var vid: int = v.get_instance_id()
	var parts: Array = [str(vid), str(int(v.get("kind", 0))), str(bool(v.get("net_puppet")))]
	var crew = v.get("crew")
	var seats_n := 0
	if crew != null and is_instance_valid(crew) and crew.has_method("seats"):
		seats_n = int(crew.call("seats"))
	parts.append(str(seats_n))
	if crew != null and is_instance_valid(crew):
		var alive = crew.get("alive")
		var filler = crew.get("filler")
		var recs = crew.get("records")
		var sbits := ""
		for i in seats_n:
			var a := "1" if (alive is Array and i < alive.size() and bool(alive[i])) else "0"
			var f := "1" if (filler is Array and i < filler.size() and filler[i] != null and is_instance_valid(filler[i])) else "0"
			var rid := 0
			if recs is Array and i < recs.size() and recs[i] != null and is_instance_valid(recs[i]):
				rid = recs[i].get_instance_id()
			sbits += "%s%s%d;" % [a, f, rid]
		parts.append(sbits)
	var tg = v.get("track_gone")
	var tg0 := bool(tg[0]) if tg is Array and tg.size() > 0 else false
	var tg1 := bool(tg[1]) if tg is Array and tg.size() > 1 else false
	var sh := false
	if v.has_method("shedding"):
		sh = bool(v.call("shedding"))
	parts.append("tg=%s,%s;td=%s;sh=%s" % [str(tg0), str(tg1), str(bool(v.get("tracks_dead"))), str(sh)])
	var tyg = v.get("tyres_gone")
	parts.append("ty=%s,%s" % [str(tyg[0]) if tyg is Array and tyg.size() > 0 else "0",
		str(tyg[1]) if tyg is Array and tyg.size() > 1 else "0"])
	var vst = _veh.get(vid, null)
	if vst is Dictionary and (vst as Dictionary).get("comp", null) is Dictionary:
		var comps: Dictionary = (vst as Dictionary)["comp"]
		var tl = comps.get("track_l", null)
		var tr = comps.get("track_r", null)
		parts.append("c=%s,%s" % [str(tl is Dictionary and bool((tl as Dictionary).get("dead", false))),
			str(tr is Dictionary and bool((tr as Dictionary).get("dead", false)))])
	else:
		parts.append("c=0,0")
	parts.append("hp=%s|%s" % [str(vm.get("hp_word", "")), str(vm.get("hp", ""))])
	var nh = vm.get("harm", null)
	if nh is Array:
		var hs := ""
		for h in nh:
			if h is Array and (h as Array).size() > 0:
				hs += str((h as Array)[0]) + ","
		parts.append("nh=" + hs)
	return "|".join(parts)


## v2.8.0：为 HullCard 挂载第 3/4 席乘员点绘制层（子节点，随卡片释放自动清理；meta 去重）
func _hull_ensure_overlay(c):
	if c == null or not is_instance_valid(c) or not (c is Control):
		return null
	if c.has_meta(&"rp_hull_overlay"):
		var ov = c.get_meta(&"rp_hull_overlay", null)
		if ov != null and is_instance_valid(ov):
			return ov
	if _hull_overlay_scr == null and api != null:
		_hull_overlay_scr = api.load_script("ui/hull_seat_overlay.gd")
	if _hull_overlay_scr == null:
		return null
	var inst = _hull_overlay_scr.new()
	if not (inst is Control):
		return null
	var ov2 := inst as Control
	ov2.name = "RP_HullSeatOverlay"
	ov2.call("setup", c, self)
	var par = ov2.get("_parent")
	if par == null or not is_instance_valid(par):
		par = c
	(par as Node).add_child(ov2)
	(par as Node).move_child(ov2, (par as Node).get_child_count() - 1)
	c.set_meta(&"rp_hull_overlay", ov2)
	return ov2


func _hull_overlay_refresh(c) -> void:
	var ov = _hull_ensure_overlay(c)
	if ov != null and is_instance_valid(ov):
		ov.call("refresh")


# ---------------------------------------------------------------------------
# v2.7.0：原版左下角载具卡（Dossier → HullCard）vm 数据层补丁
# 只原地修改 vm 字典（crew / plan / harm），不改 hull_readout.gd / hull_card.gd；
# 由 _patch_hull_cards 在每帧 hp 补丁后调用，不新增扫描。
# ---------------------------------------------------------------------------

func _hull_readout_script():
	if _hull_scr == null:
		_hull_scr = load("res://scripts/ui/hull_readout.gd")
	return _hull_scr


func _hull_seat_word(v, role: int) -> String:
	# 原版 VehicleCrew.ROLE_NAME 只有 DRIVER/GUNNER 两项；Realism+ 3/4 席的第 3/4 岗位用 COMMANDER/LOADER
	if role >= 2:
		var extra := ["COMMANDER", "LOADER"]
		return extra[clampi(role - 2, 0, extra.size() - 1)]
	var scr = _hull_readout_script()
	if scr != null:
		var w = scr.call("seat_word", v, role)
		if w != null and str(w) != "":
			return str(w)
	var names := ["DRIVER", "GUNNER"]
	return names[clampi(role, 0, names.size() - 1)]


func _hull_fitter(v) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	if bool(v.get("net_puppet")):
		return false
	if v.has_meta(&"fitter") and v.get_meta(&"fitter") != null and is_instance_valid(v.get_meta(&"fitter")):
		return true
	return false


func _hull_patch_vm(v, vm: Dictionary) -> void:
	if v == null or not is_instance_valid(v) or not (vm is Dictionary):
		return
	var vid: int = v.get_instance_id()
	var crew = v.get("crew")
	var seats_n := 0
	if crew != null and is_instance_valid(crew) and crew.has_method("seats"):
		seats_n = int(crew.call("seats"))
	if seats_n <= 0:
		var op = vm.get("plan", null)
		if op is Dictionary and (op as Dictionary).get("seats", null) is Array:
			seats_n = ((op as Dictionary)["seats"] as Array).size()
	if seats_n <= 0:
		return
	var recs: Array = []
	var alive: Array = []
	var filler: Array = []
	if crew != null and is_instance_valid(crew):
		if crew.get("records") is Array:
			recs = crew.get("records")
		if crew.get("alive") is Array:
			alive = crew.get("alive")
		if crew.get("filler") is Array:
			filler = crew.get("filler")
	var is_puppet: bool = bool(v.get("net_puppet"))
	var old_crew: Array = vm.get("crew", []) if vm.get("crew", null) is Array else []
	var lead_idx := 1 if seats_n > 1 else 0
	for i in old_crew.size():
		if old_crew[i] is Dictionary and bool((old_crew[i] as Dictionary).get("lead", false)):
			lead_idx = i
			break
	var rows: Array = []
	for role in seats_n:
		var row: Dictionary = {}
		if role < old_crew.size() and old_crew[role] is Dictionary:
			row = (old_crew[role] as Dictionary).duplicate(true)
		if not row.has("seat") or str(row.get("seat", "")) == "":
			row["seat"] = _hull_seat_word(v, role)
		row["lead"] = role == lead_idx
		var rec = recs[role] if role < recs.size() else null
		if rec != null and is_instance_valid(rec):
			if str(row.get("name", "")) == "" and rec.has_method("call_name"):
				row["name"] = str(rec.call("call_name"))
			if rec.has_method("title"):
				row["rank"] = str(rec.call("title", true))
			var gv = rec.get("grade")
			if gv is int or gv is float:
				row["grade"] = int(gv)
			var fv = rec.get("faction")
			if fv is int or fv is float:
				row["faction"] = int(fv)
		elif not row.has("name"):
			row["name"] = ""
		if crew != null and is_instance_valid(crew) and role < alive.size():
			row["empty"] = not bool(alive[role])
		elif not row.has("empty"):
			row["empty"] = false
		rows.append(row)
	vm["crew"] = rows
	# ---- plan：座位按真实数量；断履/爆胎合并 Realism+ 组件状态 ----
	var psrc = vm.get("plan", null)
	var plan_d: Dictionary = (psrc as Dictionary).duplicate(true) if psrc is Dictionary else {}
	var old_seats: Array = plan_d.get("seats", []) if plan_d.get("seats", null) is Array else []
	var seats_arr: Array = []
	for role in seats_n:
		var st := 0
		if crew != null and is_instance_valid(crew) and role < alive.size():
			if bool(alive[role]):
				st = 1
			else:
				var coming: bool = not is_puppet and role < filler.size() and filler[role] != null and is_instance_valid(filler[role])
				st = 3 if coming else 2
		elif role < old_seats.size():
			st = int(old_seats[role])
		seats_arr.append(st)
	plan_d["seats"] = seats_arr
	var scr = _hull_readout_script()
	# 履带基线以原生 HullReadout.plan(v) 为准（vm 可能已被上一帧补丁过，不能沿用其中的旧值）
	var tr: Array = [0, 0]
	var native_plan = null
	if scr != null:
		native_plan = scr.call("plan", v)
	if native_plan is Dictionary and (native_plan as Dictionary).get("track", null) is Array:
		var ntr: Array = (native_plan as Dictionary)["track"]
		if ntr.size() > 0:
			tr[0] = int(ntr[0])
		if ntr.size() > 1:
			tr[1] = int(ntr[1])
	elif plan_d.get("track", null) is Array:
		var otr: Array = plan_d["track"]
		if otr.size() > 0:
			tr[0] = int(otr[0])
		if otr.size() > 1:
			tr[1] = int(otr[1])
	var comps: Dictionary = {}
	var vst = _veh.get(vid, null)
	if vst is Dictionary and (vst as Dictionary).get("comp", null) is Dictionary:
		comps = (vst as Dictionary)["comp"]
	var native_gone: Array = [false, false]
	if v.get("track_gone") is Array:
		var tg: Array = v.get("track_gone")
		for side in 2:
			if side < tg.size():
				native_gone[side] = bool(tg[side])
	var tracks_dead: bool = bool(v.get("tracks_dead"))
	var comp_dead := [false, false]
	if not is_puppet:
		for side in 2:
			if native_gone[side]:
				tr[side] = 2
		if tracks_dead and tr[0] == 0 and tr[1] == 0:
			tr = [2, 2]
	for side in 2:
		var key := "track_l" if side == 0 else "track_r"
		if comps.has(key) and (comps[key] as Dictionary).get("dead", false):
			comp_dead[side] = true
			tr[side] = 2
	if comp_dead[0] and comp_dead[1]:
		tr = [2, 2]
	plan_d["track"] = tr
	var kind := int(v.get("kind", int(vm.get("kind", 0))))
	var is_wheel := kind >= 0 and kind < Vehicle.TYRES.size() and int(Vehicle.TYRES[kind]) > 0
	if is_wheel:
		var blown: Array = [0, 0]
		if plan_d.get("blown", null) is Array:
			var ob: Array = plan_d["blown"]
			if ob.size() > 0:
				blown[0] = int(ob[0])
			if ob.size() > 1:
				blown[1] = int(ob[1])
		if not is_puppet and v.get("tyres_gone") is Array:
			var tyg: Array = v.get("tyres_gone")
			for side in 2:
				if side < tyg.size():
					blown[side] = maxi(blown[side], int(tyg[side]))
		for side in 2:
			if comp_dead[side] and int(blown[side]) <= 0:
				blown[side] = 1
		plan_d["blown"] = blown
	vm["plan"] = plan_d
	# ---- harm：保留原生无关提示（如直升机 DAMAGED），乘员/履带/爆胎条目按真实状态重建（不重复）----
	var harm: Array = []
	var native_harm = null
	if scr != null:
		native_harm = scr.call("harm", v)
	var base_harm: Array = []
	if native_harm is Array:
		base_harm = (native_harm as Array).duplicate(true)
	elif vm.get("harm", null) is Array:
		base_harm = (vm["harm"] as Array).duplicate(true)
	for h in base_harm:
		if not (h is Array) or (h as Array).size() <= 0:
			continue
		var w0 := str((h as Array)[0])
		if w0 == "NO DRIVER" or w0 == "GUN SILENT" or w0.begins_with("NO ") or w0 == "TRACK OFF" \
		or w0 == "IMMOBILISED" or w0 == "TRACK COMING OFF" or w0.contains("TYRE"):
			continue
		harm.append(h)
	var mend := "ENGINEER AT WORK" if _hull_fitter(v) else "NEEDS AN ENGINEER"
	var any_off: bool = comp_dead[0] or comp_dead[1] or tracks_dead or native_gone[0] or native_gone[1] or tr[0] == 2 or tr[1] == 2
	if any_off:
		var both: bool = (comp_dead[0] and comp_dead[1]) or tracks_dead or (tr[0] == 2 and tr[1] == 2)
		harm.append(["IMMOBILISED" if both else "TRACK OFF", 4, mend])
	elif not is_puppet and v.has_method("shedding") and bool(v.call("shedding")):
		harm.append(["TRACK COMING OFF", 3, ""])
	if is_wheel:
		var blown_n := 0
		if plan_d.get("blown", null) is Array:
			var pb: Array = plan_d["blown"]
			for side in 2:
				if side < pb.size():
					blown_n += int(pb[side])
		if blown_n > 0:
			harm.append(["%d TYRE%s BLOWN" % [blown_n, "S" if blown_n > 1 else ""], 3, mend])
	if crew != null and is_instance_valid(crew):
		for role in seats_n:
			if role < alive.size() and bool(alive[role]):
				continue
			var what := "NO DRIVER"
			if role == 1:
				var rk := -1
				if kind >= 0 and kind < Vehicle.ROLE.size():
					rk = int(Vehicle.ROLE[kind])
				var gun_kinds := [Vehicle.Kind.TANK, Vehicle.Kind.APC, Vehicle.Kind.SAM, Vehicle.Kind.ARTILLERY]
				if gun_kinds.has(rk) or (v.has_method("is_mrap") and bool(v.call("is_mrap"))):
					what = "GUN SILENT"
				else:
					what = "NO " + _hull_seat_word(v, role)
			elif role > 1:
				what = "NO " + _hull_seat_word(v, role)
			var coming2: bool = not is_puppet and role < filler.size() and filler[role] != null and is_instance_valid(filler[role])
			harm.append([what, 4, "A MAN IS COMING" if coming2 else ""])
	vm["harm"] = harm


const RP_MARK_EPS := 0.001


func _mark_str_for(fe: Dictionary) -> float:
	# 单个兵牌成员的“我方口径”血量比例：
	# 载具 = 实际 hp / _veh_cap（按击杀口径，敌我一致）；士兵/小队沿用原版 e["str"] 口径。
	var hull = fe.get("hull")
	if hull != null and is_instance_valid(hull) and not bool(hull.get("dead")):
		var kind := int(hull.get("kind"))
		var cap := _veh_cap(kind, _fac_of(hull))
		return clampf(float(hull.get("hp")) / maxf(cap, 1.0), 0.0, 1.0)
	return clampf(float(fe.get("str", 1.0)), 0.0, 1.0)


func _mark_merged_str(members: Array) -> float:
	# 与 MarkCrowd.entry 同口径：对所有参与合并的成员求平均；
	# 载具按我方 _veh_cap 折算，士兵/小队沿用原版 str（不强行改成载具口径）。
	var sum := 0.0
	var n := 0
	for fe in members:
		if fe is Dictionary:
			sum += _mark_str_for(fe)
			n += 1
	return clampf(sum / float(maxi(n, 1)), 0.0, 1.0)


func _patch_marks() -> void:
	if _mark_nodes.is_empty():
		return
	_pf_marks_patch_calls += 1
	# 世界里单位图标下方那条血线：游戏用 hp / 官方上限，满血也填不满。
	# v2.4.5 修复合并兵牌血量来回抖动：
	# 数据流是 unit_marks._refresh（每 0.2s 重建成员 m.e=原版值）→ MarkCrowd.step
	# （用 entry(m) 生成 show_e，合并牌绘制用 show_e）→ Mark._draw（单牌用 e / 合并牌用 show_e）。
	# 旧实现只改成员 e["str"]，合并牌实际绘制源 show_e 仍是游戏按原版值算好的副本，
	# 于是原版值与模组值在 show_e 上交替。这里同一帧内统一写最终值：
	#   - 成员 e["str"]：载具按 hp/_veh_cap（单牌与合并成员源）；
	#   - 合并牌 show_e["str"]：遍历 show_e.merged 重新求平均（唯一绘制来源）；
	# 只在值变化时 queue_redraw，沿用 v2.3.3 缓存数组，不新增扫描。
	for mk in _mark_nodes:
		if mk == null or not is_instance_valid(mk):
			continue
		if not _mark_cache.has(mk):
			_mark_cache[mk] = _find_mark_children(mk)
		var arr: Array = _mark_cache[mk]
		for c in arr:
			if c == null or not is_instance_valid(c):
				continue
			var e = c.get("e")
			if not (e is Dictionary):
				continue
			var ed: Dictionary = e
			var own_changed := false
			var hull = ed.get("hull")
			if hull != null and is_instance_valid(hull) and not bool(hull.get("dead")):
				var frac := _mark_str_for(ed)
				if absf(float(ed.get("str", 1.0)) - frac) > RP_MARK_EPS:
					ed["str"] = frac
					own_changed = true
			var show = c.get("show_e")
			if show is Dictionary and not (show as Dictionary).is_empty():
				var sd: Dictionary = show
				var members = sd.get("merged", null)
				if members is Array and not (members as Array).is_empty():
					var avg := _mark_merged_str(members)
					if absf(float(sd.get("str", 1.0)) - avg) > RP_MARK_EPS:
						sd["str"] = avg
						c.call("queue_redraw")
				else:
					# 兜底：带 show_e 但无 merged（结构变化）时也以自身成员口径覆盖绘制源
					var f2 := _mark_str_for(ed)
					if absf(float(sd.get("str", 1.0)) - f2) > RP_MARK_EPS:
						sd["str"] = f2
						c.call("queue_redraw")
			elif own_changed:
				c.call("queue_redraw")


func _patch_army_cards() -> void:
	if _army_nodes.is_empty():
		return
	# 军队栏（屏幕下方那排单位卡片）的血条也按我们的上限算
	for b in _army_nodes:
		if b == null or not is_instance_valid(b):
			continue
		var cards = b.get("_cards")
		if not (cards is Array):
			continue
		for c in cards:
			if c == null or not is_instance_valid(c):
				continue
			var hull = c.get("hull")
			if hull == null or not is_instance_valid(hull) or not (hull is Vehicle):
				continue
			var kind := int(hull.get("kind"))
			var cap := _veh_cap(kind, _fac_of(hull))
			var frac := clampf(float(hull.get("hp")) / cap, 0.0, 1.0)
			if absf(float(c.get("frac")) - frac) > 0.002:
				c.set("frac", frac)
				c.call("queue_redraw")


func _patch_roster_rows() -> void:
	if _dossier_nodes.is_empty():
		return
	# 左下角列表里载具行的血量比例
	for d in _dossier_nodes:
		if d == null or not is_instance_valid(d):
			continue
		var roster = d.get("_roster")
		if roster == null or not is_instance_valid(roster):
			continue
		var rows = roster.get("rows")
		if not (rows is Array):
			continue
		for r in rows:
			if not (r is Dictionary):
				continue
			var body = (r as Dictionary).get("body")
			if body == null or not is_instance_valid(body) or not (body is Vehicle):
				continue
			var kind := int(body.get("kind"))
			var cap := _veh_cap(kind, _fac_of(body))
			(r as Dictionary)["hp"] = clampf(float(body.get("hp")) / cap, 0.0, 1.0)


func _patch_plates() -> void:
	if _plate_nodes.is_empty():
		return
	for p in _plate_nodes:
		if p == null or not is_instance_valid(p):
			continue
		var t = p.get("_target")
		if t == null or not is_instance_valid(t) or not (t is Vehicle):
			continue
		if bool(t.get("dead")):
			continue
		var kind := int(t.get("kind"))
		var maxv := _veh_cap(kind, _fac_of(t))
		var frac := clampf(float(t.get("hp")) / maxf(maxv, 1.0), 0.0, 1.0)
		var tag := "" if frac >= 0.995 else "%d%%" % int(ceil(frac * 100.0))
		var meter := -1.0 if frac >= 0.995 else frac
		var ink: Color = Dossier.INK if frac > 0.6 else (Dossier.WARN if frac > 0.3 else Dossier.BAD)
		var changed := false
		if absf(float(p.get("meter")) - meter) > 0.002 or String(p.get("tag")) != tag:
			p.set("meter", meter)
			p.set("tag", tag)
			p.set("tag_ink", ink)
			p.set("meter_ink", ink)
			changed = true
		if _patch_plate_rows(p, frac, t, maxv):
			changed = true
		if changed:
			# 追加 HP 行/改百分比后要重算面板高度，否则最后一行会被裁掉
			if p.has_method("_layout"):
				p.call("_layout")
			var panel = p.get("_panel")
			if panel != null and is_instance_valid(panel):
				panel.call("queue_redraw")


func _patch_plate_rows(p, frac: float, t, maxv: float) -> bool:
	var rows = p.get("rows")
	if not (rows is Array):
		return false
	var pct := "%d%%" % int(ceil(frac * 100.0))
	var tone: int = Dossier.Tone.CALM if frac > 0.6 else (Dossier.Tone.WARN if frac > 0.3 else Dossier.Tone.BAD)
	var changed := false
	for r in rows:
		if r is Dictionary and String((r as Dictionary).get("l", "")) == "HEALTH":
			if String((r as Dictionary).get("v", "")) != pct:
				(r as Dictionary)["v"] = pct
				(r as Dictionary)["t"] = tone
				changed = true
	var want_hp := "%d / %d" % [int(round(float(t.get("hp")))), int(round(maxv))]
	var seen_hp := false
	for r in rows:
		if r is Dictionary and String((r as Dictionary).get("l", "")) == "HP":
			seen_hp = true
			if String((r as Dictionary).get("v", "")) != want_hp:
				(r as Dictionary)["v"] = want_hp
				changed = true
	if not seen_hp:
		rows.append({"l": "HP", "v": want_hp, "t": Dossier.Tone.CALM, "n": true, "note": ""})
		changed = true
	return changed


func _soldier_class(s) -> int:
	var klass = s.get("cls")
	if klass == null:
		return -1
	return int(klass.get("kind"))


func _inf_factor(k: int, fac: String = "") -> float:
	if fac != "" and _fac_inf.has(fac) and (_fac_inf[fac] as Dictionary).has(k):
		return float((_fac_inf[fac] as Dictionary)[k])
	if _difficulty == CUSTOM:
		return float(_custom_inf.get(k, INF_SCALE.get(k, 1.0)))
	return float(INF_SCALE.get(k, 1.0))


func _fault_on(kind: int) -> bool:
	# 部位损伤是否应当生效：原版档不生效；模块关闭时也不生效
	return _difficulty != "原版" and _module_on(kind)


func _clear_faults() -> void:
	# 切档/关模块时清掉发动机、方向机状态，避免切回原版后炮塔仍被锁、标签残留
	for id in _veh.keys():
		var st: Dictionary = _veh[id]
		st["engine"] = false
		_set_lay(st, false)
		st["lay_yaw"] = 0.0
		st["stuck"] = 0.0
		st["fire_t"] = 0.0
		st["fire_on"] = false
		st["optics_t"] = 0.0
		st["gear_cool"] = 0.0
		var v = instance_from_id(id)
		_reset_components(v, st)
		if v != null and is_instance_valid(v):
			v.set("_engine_smoke", 0.0)
		var lbl = st.get("label")
		if lbl != null and is_instance_valid(lbl):
			lbl.visible = false
	# 直升机状态存在 _veh 里：清计时/旋翼/挂架，恢复被清零的火箭
	for id in _veh.keys():
		var hs: Dictionary = _veh[id]
		var hv = instance_from_id(id)
		if hv == null or not is_instance_valid(hv):
			continue
		var h = hv.get("heli")
		if h == null or not is_instance_valid(h):
			continue
		hs["tail"] = 0.0
		hs["fire"] = 0.0
		hs["rotor"] = false
		if bool(hs.get("rack", false)):
			if hs.has("rack_r"):
				h.set("rockets", hs["rack_r"])
			if hs.has("rack_m"):
				h.set("rockets_max", hs["rack_m"])
			hs["rack"] = false
	# 恢复步兵被本模组改过的属性
	for s in api.get_soldiers():
		if s == null or not is_instance_valid(s):
			continue
		_sol_restore(s)
	_sol_p.clear()


func _freeze_lay() -> void:
	if _lay_n <= 0:
		return
	if _veh.is_empty():
		return
	for id in _veh.keys():
		var st = _veh[id]
		if not bool(st.get("lay", false)):
			continue
		if not _fault_on(int(st.get("kind", -1))):
			continue
		var v = instance_from_id(id)
		if v == null or not is_instance_valid(v):
			continue
		v.set("_turret_yaw", float(st.get("lay_yaw", 0.0)))
		v.set("_laid_t", 0.0)


func _set_lay(st: Dictionary, on: bool) -> void:
	# v2.3.3：维护 lay=true 的计数，让 _freeze_lay 在无锁定时 O(1) 早退
	if bool(st.get("lay", false)) == on:
		return
	st["lay"] = on
	if on:
		_lay_n += 1
	elif _lay_n > 0:
		_lay_n -= 1


func _tick_soldiers() -> void:
	_pf_tick_soldiers += 1
	if _difficulty == "原版" or not bool(_s("parts_inf", true)):
		_sol_hp.clear()
		_sol_f.clear()
		_rp_clear_all()
		return
	if _mp_is_client():
		_mp_client_soldiers()
		return
	var lethal_blast := bool(_s("lethal_blast", true))
	var lethal_small := bool(_s("lethal_small", false))
	var per_unit := _difficulty == CUSTOM or bool(_s("kind_balance", true))
	var soldiers: Array = api.get_soldiers() if _rp_soldier_override == null else _rp_soldier_override
	for s in soldiers:
		if s == null or not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		if bool(s.get("dead")):
			_sol_hp.erase(id)
			_sol_f.erase(id)
			_sol_p.erase(id)
			continue
		var hp := float(s.get("hp"))
		if per_unit and not _sol_hp.has(id) and hp >= 99.0:
			var f := _inf_factor(_soldier_class(s), _fac_of(s))
			if f != 1.0:
				hp = 100.0 * f
				s.set("hp", hp)
			_sol_f[id] = f
		var prev := float(_sol_hp.get(id, hp))
		_sol_hp[id] = hp
		var dmg_in := maxf(0.0, prev - hp)
		_sol_tick(s, id, TICK_DT)
		var bleed_down := false
		var sol_state: Dictionary = _sol_p.get(id, {})
		if not sol_state.is_empty():
			bleed_down = bool(sol_state.get("bleed_down", false))
			sol_state["bleed_down"] = false
		if dmg_in > 1.0 and not bool(s.get("dead")):
			_sol_effects(s, id, dmg_in)
		if not lethal_blast and not lethal_small:
			continue
		if prev <= 0.0:
			continue
		if bleed_down:
			continue
		# v2.4.9：原版 game.apply_blast 有 65% 的 BLAST_SURVIVAL 免死，会把致命爆炸伤害
		# 压到 11 HP 并走 knock_back(spared=true)，不进入 downed；lethal_blast 必须补判死。
		# 只处理带 blast_spared 标记且残血恰为 11 的原版 spared 路径，避免误杀普通低血/击飞。
		if lethal_blast and bool(s.get("blast_spared", false)) and not bool(s.get("downed")) \
		and hp <= BLAST_SPARED_HP_REF + 0.01 and prev > BLAST_SPARED_HP_REF:
			s.call("_die")
			_stats["blast"] += 1
			continue
		var downed := bool(s.get("downed"))
		if not downed and hp > 0.0:
			continue
		# _go_down() 会把 hp 归零，所以用“倒地前一帧的血量”判断死因：
		if lethal_blast and prev >= BLAST_HP_MIN:
			s.call("_die")
			_stats["blast"] += 1
			continue
		if lethal_small and downed:
			if randf() < SMALL_KILL_CHANCE:
				s.call("_die")
				_stats["small"] += 1
	# v2.4.0：步兵完整状态链（流血/失能/自救/处决/压力/老兵/搜刮/惨叫/烟尘）
	_rp_tick_all(soldiers, TICK_DT)


func _repair_jobs() -> Node:
	if _rj != null and is_instance_valid(_rj):
		return _rj
	var g = api.get_game()
	if g == null:
		return null
	_rj = g.get_node_or_null(^"RepairJobs")
	return _rj


func _ensure_veh_state(v, g: float) -> Dictionary:
	var id: int = v.get_instance_id()
	var st = _veh.get(id, null)
	if st != null:
		return st
	if bool(v.get("dead")):
		return {}
	var kind := int(v.get("kind"))
	var sc := _armor_for(kind, g, _fac_of(v))
	# 以 300 为统一基准：原版各车型血量差异很大（卡车仅 78），
	# 这里按“表里写多少就是多少”重设为 300×系数，避免二次缩放。
	var target := 300.0 * sc
	var van := _vanilla_max(kind)
	var cur_hp := float(v.get("hp"))
	var keep := clampf(cur_hp / maxf(van, 1.0), 0.0, 1.0)
	var now_hp := clampf(target * keep, 1.0, target)
	v.set("hp", now_hp)
	st = {"kind": kind, "scale": sc, "hp0": 300.0, "last_hp": now_hp,
		"engine": false, "lay": false, "lay_yaw": 0.0, "stuck": 0.0, "cool": 0.0,
		"label": null, "evt_credit": 0.0}
	_veh[id] = st
	_init_components(kind, st)
	return st


# ---------------------------------------------------------------------------
# v2.3.1 组件独立血量
# ---------------------------------------------------------------------------

func _init_components(kind: int, st: Dictionary) -> void:
	st["comp"] = {}
	st["comp_on"] = false
	st["ammo_fuse"] = -1.0
	st["ammo_blown"] = false
	st["fuel_on"] = false
	st["track_applied"] = {}
	if _crew == null or not is_instance_valid(_crew):
		return
	var entry = _crew.call("cr_comp_entry", kind)
	if not (entry is Dictionary):
		return
	var comps = entry.get("components", {})
	if not (comps is Dictionary) or comps.is_empty():
		return
	var stc := {}
	for cid in comps.keys():
		var c: Dictionary = comps[cid]
		var mx := float(c.get("max_hp", 0.0))
		var charges := int(c.get("charges", 0))
		stc[str(cid)] = {"hp": mx if bool(c.get("present", false)) else 0.0, "max": mx,
			"mult": float(c.get("mult", 0.0)), "present": bool(c.get("present", false)),
			"dead": false, "charges": charges, "max_charges": charges}
	st["comp"] = stc
	st["comp_on"] = true
	st["era"] = int((stc["era"] as Dictionary).get("max_charges", 0)) if stc.has("era") else 0


func _comp_system_active() -> bool:
	if _difficulty == "原版":
		return false
	return _crew != null and is_instance_valid(_crew) and bool(_crew.call("cr_is_active"))


func _comp_on_for(st: Dictionary) -> bool:
	if st == null or not bool(st.get("comp_on", false)):
		return false
	return _comp_system_active()


func _comp_dead(comps: Dictionary, cid: String) -> bool:
	var c = comps.get(cid, null)
	return c is Dictionary and bool(c.get("dead", false))


func _comp_rules_dict() -> Dictionary:
	if _crew != null and is_instance_valid(_crew):
		var r = _crew.call("cr_comp_rules")
		if r is Dictionary:
			return r
	return {}


func _reset_components(v, st: Dictionary) -> void:
	# 修理完成 / 切档 / 清故障：组件 HP、失效、殉爆倒计时、起火全部复位
	if st == null or st.is_empty():
		return
	st["ammo_fuse"] = -1.0
	st["ammo_blown"] = false
	st["fuel_on"] = false
	st["track_applied"] = {}
	var comps: Dictionary = st.get("comp", {})
	for cid in comps.keys():
		var c: Dictionary = comps[cid]
		if str(cid) == "era":
			continue
		c["hp"] = float(c.get("max", 0.0)) if bool(c.get("present", false)) else 0.0
		c["dead"] = false
	if comps.has("era"):
		var e: Dictionary = comps["era"]
		var ch := int(e.get("max_charges", 0))
		e["charges"] = ch
		st["era"] = ch
	st["engine"] = false
	_set_lay(st, false)
	st["lay_yaw"] = 0.0
	st["fire_on"] = false
	st["fire_t"] = 0.0
	st["optics_t"] = 0.0
	st["gear_cool"] = 0.0
	if v != null and is_instance_valid(v):
		v.set("_engine_smoke", 0.0)
	_release_engine_mobility(v, st)


func _engine_stopped_st(v, st: Dictionary) -> bool:
	# v2.4.5：只读判定地面载具发动机是否停机（新组件系统 或 旧模块兜底标志），不改任何状态。
	if st == null or st.is_empty():
		return false
	if v == null or not is_instance_valid(v):
		return false
	if bool(v.get("dead")):
		return false
	if v.get("heli") != null:
		return false
	if bool(st.get("engine", false)):
		return true
	if _comp_on_for(st):
		var comps: Dictionary = st.get("comp", {})
		if _comp_dead(comps, "engine"):
			return true
	return false


func realism_engine_stopped(v) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	if bool(v.get("dead")):
		return false
	if v.get("heli") != null:
		return false
	var st = _veh.get(v.get_instance_id(), null)
	if not (st is Dictionary):
		return false
	return _engine_stopped_st(v, st)


func _lock_engine_mobility(v, st: Dictionary) -> void:
	# 停机锁：把游戏每帧会重新计算的 mobility 压到 0（原版速度公式 want × mobility → 0），
	# 乘员关闭（无注入 _drive）时也能可靠停住，不再和游戏物理帧互相覆盖；只做刹车不瞬移。
	if st == null or st.is_empty() or v == null or not is_instance_valid(v):
		return
	if v.get("heli") != null:
		return
	if not bool(st.get("eng_lock", false)):
		st["eng_lock"] = true
		st["eng_mob_before"] = float(v.get("mobility"))
	if float(v.get("mobility")) != 0.0:
		v.set("mobility", 0.0)


func _release_engine_mobility(v, st: Dictionary) -> void:
	# 发动机修复/重置/新局：恢复 mobility（按原版履带/轮胎损伤状态还原，不覆盖其它故障）
	if st == null or st.is_empty():
		return
	if not bool(st.get("eng_lock", false)):
		return
	st["eng_lock"] = false
	if v == null or not is_instance_valid(v):
		return
	var m := 1.0
	var tg = v.get("track_gone")
	if tg is Array:
		for b in tg:
			if bool(b):
				m = minf(m, 0.55)   # Vehicle.SHED_MOBILITY
	var ty = v.get("tyres_gone")
	if ty is Array:
		for n in ty:
			for _i in range(maxi(int(n), 0)):
				m *= 0.8            # Vehicle.TYRE_MOBILITY
	v.set("mobility", m)


func _update_engine_lock(v, st: Dictionary) -> void:
	if _engine_stopped_st(v, st):
		_lock_engine_mobility(v, st)
	elif bool(st.get("eng_lock", false)):
		_release_engine_mobility(v, st)


func realism_comp_dead(v, cid: String) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	var st = _veh.get(v.get_instance_id(), null)
	if st == null:
		return false
	var comps: Dictionary = st.get("comp", {})
	return _comp_dead(comps, cid)


func realism_comp_speed_factor(v) -> float:
	if v == null or not is_instance_valid(v):
		return 1.0
	var st = _veh.get(v.get_instance_id(), null)
	if st == null:
		return 1.0
	# v2.4.5：发动机停机 → 速度倍率 0（注入 top_speed() 同样直接归零）
	if _engine_stopped_st(v, st):
		return 0.0
	if not _comp_on_for(st):
		return 1.0
	var comps: Dictionary = st.get("comp", {})
	var f := 1.0
	if _comp_dead(comps, "transmission"):
		f = minf(f, 0.5)
	if _comp_dead(comps, "fuel_tank") and bool(_cfg("veh_fire", true)):
		f = minf(f, 0.5)
	return f


func realism_get_component_states(v) -> Dictionary:
	if v == null or not is_instance_valid(v):
		return {}
	var st = _veh.get(v.get_instance_id(), null)
	if st == null:
		return {}
	return (st.get("comp", {}) as Dictionary).duplicate(true)


func _rp_fault_names(v, st: Dictionary) -> Array:
	# 底部面板合并显示的故障摘要（替代旧车顶彩字）
	var out: Array = []
	if v == null or st == null:
		return out
	var is_h: bool = v.get("heli") != null
	if is_h:
		if float(st.get("tail", 0.0)) > 0.0:
			out.append("尾桨")
		if float(st.get("fire", 0.0)) > 0.0:
			out.append("发动机起火")
		if bool(st.get("rotor", false)):
			out.append("主旋翼")
		if bool(st.get("rack", false)):
			out.append("挂架")
		if bool(st.get("laser", false)):
			out.append("导弹架")
		return out
	if bool(st.get("engine", false)):
		out.append("发动机")
	if bool(st.get("lay", false)):
		out.append("方向机")
	if bool(st.get("fire_on", false)):
		out.append("尾部起火")
	if float(st.get("optics_t", 0.0)) > 0.0:
		out.append("观瞄")
	if _comp_on_for(st):
		var comps: Dictionary = st.get("comp", {})
		if _comp_dead(comps, "transmission"):
			out.append("传动")
		if _comp_dead(comps, "barrel"):
			out.append("炮管")
		if _comp_dead(comps, "breech"):
			out.append("炮闩")
		if _comp_dead(comps, "track_l") or _comp_dead(comps, "track_r"):
			out.append("履带")
		if _comp_dead(comps, "optics"):
			out.append("观瞄")
		if float(st.get("ammo_fuse", -1.0)) >= 0.0:
			out.append("弹药架")
		if _comp_dead(comps, "fuel_tank"):
			out.append("油罐")
	return out


func realism_comp_rows_for_ui(v) -> Array:
	var out: Array = []
	if v == null or not is_instance_valid(v):
		return out
	var st = _veh.get(v.get_instance_id(), null)
	if st == null:
		return out
	var hp := float(v.get("hp"))
	var cap := maxf(1.0, float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0)))
	var hcol := Color(0.9, 0.94, 0.9)
	if hp <= cap * 0.35:
		hcol = Color(1.0, 0.38, 0.35)
	elif hp < cap * 0.7:
		hcol = Color(1.0, 0.62, 0.28)
	var hull_txt := "车体  %d/%d" % [int(round(hp)), int(round(cap))]
	var faults := _rp_fault_names(v, st)
	if not faults.is_empty():
		hull_txt += "  ｜ 故障：" + "/".join(faults)
	out.append({"id": "hull", "text": hull_txt, "color": hcol})
	if _crew == null or not is_instance_valid(_crew):
		return out
	var kind := int(st.get("kind", -1))
	var entry = _crew.call("cr_comp_entry", kind)
	if not (entry is Dictionary):
		return out
	var comps: Dictionary = st.get("comp", {})
	var order: Array = _crew.call("cr_comp_display")
	var is_heli: bool = v.get("heli") != null or bool(entry.get("heli", false))
	for cid_v in order:
		var cid := str(cid_v)
		var c = comps.get(cid, null)
		if not (c is Dictionary):
			continue
		var cname := str(_crew.call("cr_comp_display_name", kind, cid))
		if not bool(c.get("present", false)):
			out.append({"id": cid, "text": "%s　—" % cname, "color": Color(0.5, 0.54, 0.58)})
			continue
		if cid == "era":
			var cur := int(st.get("era", 0))
			var mx := int(c.get("max_charges", 0))
			var ecol := Color(0.82, 0.9, 1.0) if cur > 0 else Color(0.55, 0.58, 0.62)
			out.append({"id": cid, "text": "%s  %d/%d" % [cname, cur, mx], "color": ecol})
			continue
		var chp := float(c.get("hp", 0.0))
		var mxhp := float(c.get("max", 0.0))
		var dead := bool(c.get("dead", false))
		var col := Color(0.9, 0.94, 0.9)
		var state := "正常"
		if dead:
			col = Color(1.0, 0.38, 0.35)
			state = "已毁"
		elif chp < mxhp - 0.01:
			col = Color(1.0, 0.62, 0.28)
			state = "受损"
		var extra := ""
		if is_heli and entry.get("heli", false):
			pass
		if cid == "ammo_rack":
			var fuse := float(st.get("ammo_fuse", -1.0))
			if fuse >= 0.0:
				extra = "  · 殉爆倒计时 %.1fs" % fuse
				col = Color(1.0, 0.32, 0.28)
			elif bool(st.get("ammo_blown", false)):
				state = "已殉爆"
				col = Color(1.0, 0.32, 0.28)
		elif cid == "fuel_tank" and dead:
			state = "起火"
		out.append({"id": cid, "text": "%s  %d/%d  %s%s" % [cname, int(round(chp)), int(round(mxhp)), state, extra], "color": col})
	return out


func realism_comp_sig(v) -> String:
	# v2.3.3：组件面板状态签名（供 crew_subsystem._tick_ui 判断是否需要重建文本）
	var st = _veh.get(v.get_instance_id(), null)
	if st == null:
		return "n"
	var comps: Dictionary = st.get("comp", {})
	var s := "%d,%d,%d,%d,%d,%d" % [int(round(float(v.get("hp")))), int(st.get("era", 0)),
		int(round(float(st.get("ammo_fuse", -1.0)) * 10.0)), int(bool(st.get("ammo_blown", false))),
		int(bool(st.get("fuel_on", false))), int(bool(st.get("rack", false)))]
	for cid in comps.keys():
		var c: Dictionary = comps[cid]
		s += ",%d%d%d" % [int(round(float(c.get("hp", 0.0)))), int(bool(c.get("dead", false))), int(bool(c.get("present", false)))]
	return s


func _apply_component_hit(v, st: Dictionary, ev: Dictionary) -> bool:
	if not _comp_on_for(st):
		return false
	var comps: Dictionary = st.get("comp", {})
	if comps.is_empty():
		return false
	var kind := int(st.get("kind", -1))
	var zone := int(ev.get("zone", -1))
	var through := float(ev.get("through", 0.0))
	var is_heli: bool = v.get("heli") != null
	# ERA：主战坦克侧面/炮塔前两次被击穿各减伤 50%（与原规则一致，独立次数不计 HP）
	if bool(_cfg("veh_era", true)) and through > 0.0 and kind in CLASS_MBT and (zone == 0 or zone == 2 or zone == 3 or zone == 4):
		var era := int(st.get("era", 2))
		if era > 0:
			st["era"] = era - 1
			var cap := float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0))
			v.set("hp", minf(cap, float(v.get("hp")) + through * 0.5))
			_stats["era"] = int(_stats.get("era", 0)) + 1
	# 弹药车：任何穿透命中即进入殉爆倒计时
	if kind == 10:
		_ignite_ammo(st)
	var comp := str(ev.get("comp", ""))
	if comp != "" and comps.has(comp):
		var c: Dictionary = comps[comp]
		if bool(c.get("present", false)) and not bool(c.get("dead", false)):
			var dmg := through * float(c.get("mult", 0.0))
			c["hp"] = maxf(0.0, float(c.get("hp", 0.0)) - dmg)
			if float(c["hp"]) <= 0.0:
				c["dead"] = true
				_on_component_broken(v, st, comp, is_heli)
			# 弹药架：被穿透命中即进入殉爆倒计时（不等待 HP 归零）
			if comp == "ammo_rack" and through > 0.0:
				_ignite_ammo(st)
	return true


func _on_component_broken(v, st: Dictionary, comp: String, is_heli: bool) -> void:
	_stats["comp_" + comp] = int(_stats.get("comp_" + comp, 0)) + 1
	match comp:
		"engine":
			if bool(_cfg("veh_engine", true)):
				if is_heli:
					st["fire"] = maxf(float(st.get("fire", 0.0)), 15.0)
				else:
					st["engine"] = true
					_lock_engine_mobility(v, st)
		"transmission":
			if is_heli:
				st["tail"] = 9.0
				st["rotor"] = true
		"turret_drive":
			if bool(_cfg("veh_lay", true)) and not is_heli:
				if not bool(st.get("lay", false)):
					_set_lay(st, true)
					st["lay_yaw"] = float(v.get("_turret_yaw"))
		"barrel", "breech":
			pass
		"fuel_tank":
			if bool(_cfg("veh_fire", true)):
				if is_heli:
					st["fire"] = maxf(float(st.get("fire", 0.0)), 12.0)
				else:
					st["fuel_on"] = true
		"optics":
			if is_heli:
				_heli_rack_effect(v, st)
			elif bool(_cfg("veh_optics", true)):
				st["optics_t"] = maxf(float(st.get("optics_t", 0.0)), 6.0)
		"ammo_rack":
			_ignite_ammo(st)
		"track_l":
			if bool(_cfg("veh_gear", true)):
				_apply_track_break(v, st, 0)
		"track_r":
			if bool(_cfg("veh_gear", true)):
				_apply_track_break(v, st, 1)


func _ignite_ammo(st: Dictionary) -> void:
	if bool(st.get("ammo_blown", false)):
		return
	if float(st.get("ammo_fuse", -1.0)) >= 0.0:
		return
	var delay := float(_comp_rules_dict().get("ammo_fuse_delay", 0.6))
	st["ammo_fuse"] = delay
	_stats["ammo_fuse"] = int(_stats.get("ammo_fuse", 0)) + 1


func _detonate_ammo(v, st: Dictionary) -> void:
	if v == null or not is_instance_valid(v):
		return
	if bool(v.get("dead")):
		return
	st["ammo_blown"] = true
	st["lost_whole"] = true
	var crew = v.get("crew")
	if crew != null and is_instance_valid(crew) and crew.has_method("lost_with_hull"):
		crew.call("lost_with_hull")
	_stats["ammo_detonated"] = int(_stats.get("ammo_detonated", 0)) + 1
	if not bool(v.get("dead")):
		if v.has_method("_knocked_out"):
			v.call("_knocked_out", v.global_position)
		else:
			v.set("dead", true)


func _apply_track_break(v, st: Dictionary, side: int) -> void:
	if v == null or not is_instance_valid(v):
		return
	var key := "track_l" if side == 0 else "track_r"
	var applied: Dictionary = st.get("track_applied", {})
	if bool(applied.get(key, false)):
		return
	applied[key] = true
	st["track_applied"] = applied
	if bool(v.get("dead")):
		return
	var kind := int(st.get("kind", -1))
	if kind >= 0 and kind < Vehicle.TYRES.size() and int(Vehicle.TYRES[kind]) > 0:
		if v.has_method("blow_tyre"):
			v.call("blow_tyre", side, v.global_position)
		elif v.has_method("shed_track"):
			v.call("shed_track", side, v.global_position)
	else:
		if v.has_method("shed_track"):
			v.call("shed_track", side, v.global_position)
	_stats["track_break"] = int(_stats.get("track_break", 0)) + 1


func _heli_rack_effect(v, st: Dictionary) -> void:
	var heli = v.get("heli")
	if heli == null or not is_instance_valid(heli):
		return
	if bool(st.get("rack", false)):
		return
	st["rack"] = true
	st["rack_r"] = heli.get("rockets")
	st["rack_m"] = heli.get("rockets_max")
	heli.set("rockets", 0)
	heli.set("rockets_max", 0)
	_stats["rack"] = int(_stats.get("rack", 0)) + 1


func _tick_components(v, st: Dictionary, dt: float) -> void:
	if not _comp_on_for(st):
		return
	var comps: Dictionary = st.get("comp", {})
	if comps.is_empty():
		return
	var is_heli: bool = v.get("heli") != null
	# 弹药架殉爆倒计时（延迟 0.6s；车辆先被击毁则不再结算）
	var fuse := float(st.get("ammo_fuse", -1.0))
	if fuse >= 0.0:
		fuse -= dt
		st["ammo_fuse"] = fuse
		if fuse <= 0.0:
			st["ammo_fuse"] = -1.0
			_detonate_ammo(v, st)
			return
	# 发动机停机（组件发动机归零：复用 engine 标志 + 立即锁 mobility）
	if _comp_dead(comps, "engine") and not is_heli:
		st["engine"] = true
		_lock_engine_mobility(v, st)
	# 炮塔旋转机构锁死（复用 lay/lay_yaw + _freeze_lay）
	if _comp_dead(comps, "turret_drive") and not bool(st.get("lay", false)):
		_set_lay(st, true)
		st["lay_yaw"] = float(v.get("_turret_yaw"))
	# 油罐起火：地面载具持续掉血 + 减速（减速由 cr_speed_factor 处理），直到修复
	if _comp_dead(comps, "fuel_tank") and not is_heli:
		st["fuel_on"] = true
		if bool(_cfg("veh_fire", true)):
			var hcap := float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0))
			var burn_rate := float(_comp_rules_dict().get("fuel_fire_burn_per_s", 0.012))
			var hp := float(v.get("hp")) - hcap * burn_rate * dt
			v.set("hp", maxf(0.0, hp))
			if randf() < 0.15:
				_engine_smoke(v)
			if hp <= 0.0 and not bool(v.get("dead")) and v.has_method("_knocked_out"):
				v.call("_knocked_out", v.global_position)
	# 履带/行走机构断裂（一次性）
	if _comp_dead(comps, "track_l"):
		_apply_track_break(v, st, 0)
	if _comp_dead(comps, "track_r"):
		_apply_track_break(v, st, 1)
	# 观瞄损坏：持续瞄准抖动
	if _comp_dead(comps, "optics") and not is_heli and bool(_cfg("veh_optics", true)):
		var jitter := float(_comp_rules_dict().get("optics_jitter_rad", 0.025))
		v.set("_turret_yaw", float(v.get("_turret_yaw")) + randf_range(- jitter, jitter))


func _repair_components(v, st: Dictionary) -> void:
	var comps: Dictionary = st.get("comp", {})
	if comps.is_empty():
		return
	if not _comp_system_active():
		return
	var any := false
	for cid in comps.keys():
		var c: Dictionary = comps[cid]
		if str(cid) == "era":
			continue
		if bool(c.get("dead", false)) or float(c.get("hp", 0.0)) < float(c.get("max", 0.0)) - 0.01:
			any = true
			break
	if not any and float(st.get("ammo_fuse", -1.0)) < 0.0 and not bool(st.get("fuel_on", false)):
		return
	_reset_components(v, st)
	_stats["comp_repaired"] = int(_stats.get("comp_repaired", 0)) + 1


func _on_crew_hit(ev: Dictionary) -> void:
	# 仅内置乘员子系统在本局生效时接收真实命中事件（联机/关闭/旧模组占位时直接丢弃）
	if ev.is_empty():
		return
	if _difficulty == "原版" or not _active:
		return
	if _crew == null or not is_instance_valid(_crew) or not bool(_crew.call("cr_is_active")):
		return
	if _crew_pending.size() < 64:
		_crew_pending.append(ev)


func _drain_crew_hits(g: float) -> void:
	if _crew_pending.is_empty():
		return
	var q: Array = _crew_pending
	_crew_pending = []
	var crew_ok: bool = _crew != null and is_instance_valid(_crew) and bool(_crew.call("cr_is_active"))
	for ev_v in q:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		var v = ev.get("vehicle", null)
		if v == null or not is_instance_valid(v):
			continue
		if bool(v.get("dead")):
			continue
		if not crew_ok:
			continue
		if bool(ev.get("glancing", false)):
			_dbg_counts["glancing_suppressed"] = int(_dbg_counts.get("glancing_suppressed", 0)) + 1
		var st = _ensure_veh_state(v, g)
		if st == null or (st as Dictionary).is_empty():
			continue
		var is_heli: bool = v.get("heli") != null
		var through := float(ev.get("through", 0.0))
		var dmg := float(ev.get("damage", through))
		var pen := bool(ev.get("penetrated", false))
		_dbg_counts["crew_hits"] = int(_dbg_counts.get("crew_hits", 0)) + 1
		# 抵扣掉血推断：无论击穿与否，这一击已解释的 hp 掉血不再交给旧推断（同一击只判定一次）
		st["evt_credit"] = float(st.get("evt_credit", 0.0)) + maxf(0.0, through)
		if not pen:
			_dbg_counts["crew_nonpen"] = int(_dbg_counts.get("crew_nonpen", 0)) + 1
			continue
		_dbg_counts["crew_pen"] = int(_dbg_counts.get("crew_pen", 0)) + 1
		var hp_pre_mod := float(v.get("hp"))
		var comp_used: bool = _comp_on_for(st)
		if is_heli:
			if bool(_cfg("parts_heli", true)):
				if comp_used:
					_apply_component_hit(v, st, ev)
				else:
					_heli_on_hit(v, st, dmg)
				_dbg_counts["heli_event"] = int(_dbg_counts.get("heli_event", 0)) + 1
		else:
			# 组件系统覆盖全部 32 车（含无旧“模块”资格轻/软目标）；旧随机模块只在 Crew 关闭时兼容
			if comp_used:
				_apply_component_hit(v, st, ev)
				_dbg_counts["module_event"] = int(_dbg_counts.get("module_event", 0)) + 1
			elif _module_on(int(st.get("kind", -1))):
				_zone_hit(v, st, int(ev.get("zone", -1)), dmg)
				_dbg_counts["module_event"] = int(_dbg_counts.get("module_event", 0)) + 1
		# 反应装甲等会即时回血：把回血量计入基线，避免主循环误判为“修理回血”
		var hp_gain := float(v.get("hp")) - hp_pre_mod
		if hp_gain > 0.01:
			st["last_hp"] = float(st.get("last_hp", 0.0)) + hp_gain


func _apply_hp_drop(v, st: Dictionary, is_heli: bool, dmg_in: float) -> void:
	var kind := int(st.get("kind", -1))
	var credit := float(st.get("evt_credit", 0.0))
	var residual := maxf(0.0, dmg_in - credit)
	if credit > 0.0 and residual <= 0.5:
		_dbg_counts["dup_suppressed"] = int(_dbg_counts.get("dup_suppressed", 0)) + 1
	# v2.3.1：组件/乘员系统启用时，旧掉血推断只保留 AT 补偿；随机模块仅作为关闭 Crew 时的 v2.1.5 兼容
	var comp_active := _comp_system_active()
	if is_heli:
		if bool(_cfg("parts_heli", true)) and residual > 0.5 and not comp_active:
			_heli_on_hit(v, st, residual)
			_dbg_counts["heli_fallback"] = int(_dbg_counts.get("heli_fallback", 0)) + 1
		_maybe_at_bonus(v, st, dmg_in, -1)
	elif _module_on(kind):
		if residual > 0.5 and not comp_active:
			_zone_hit(v, st, int(v.get("last_zone")), residual)
			_dbg_counts["module_fallback"] = int(_dbg_counts.get("module_fallback", 0)) + 1
		_maybe_at_bonus(v, st, dmg_in, int(v.get("last_zone")))


func _tick_vehicles(dt: float) -> void:
	if _difficulty == "原版":
		_crew_pending.clear()
		return
	if _mp_is_client():
		_mp_client_vehicles(dt)
		return
	var g := float(_s("armor_scale", 1.5))
	var unstick := bool(_s("unstick", true))
	# v2.3.1：优先消费真实穿透/分区命中事件（乘员子系统生效时）；旧掉血推断仅作兜底
	_drain_crew_hits(g)
	for v in api.get_vehicles():
		if v == null or not is_instance_valid(v):
			continue
		if bool(v.get("dead")):
			# v2.4.5：击毁/殉爆不弹提示；击毁/全灭判定、弃车逃生、统计与其他 toast 保持原样
			continue
		var id: int = v.get_instance_id()
		var st = _ensure_veh_state(v, g)
		if st == null:
			continue
		var kind := int(st["kind"])
		var hp_now := float(v.get("hp"))
		var hp_cap := float(st["hp0"]) * float(st["scale"])
		var van := _vanilla_max(kind)
		# v9.17.2：不再用血量数值猜“修理夹断”（会误判掉血而回血 = 无敌）。
		# 改为听原版修理任务：进行中记一笔；任务结束时原版只修到原版上限，
		# 由我们把血补到改装上限（修满，且不依赖任何概率判断）。
		var rj := _repair_jobs()
		var repairing := false
		if rj != null and rj.has_method("active"):
			repairing = bool(rj.call("active", v))
		var was_repair := bool(st.get("repairing", false))
		st["repairing"] = repairing
		if not repairing and was_repair:
			# 修理完成：恢复组件 HP/失效/起火/殉爆倒计时
			_repair_components(v, st)
		if not repairing and was_repair and hp_cap > van + 1.0\
		and hp_now >= van - 2.0 and hp_now < hp_cap - 1.0:
			v.set("hp", hp_cap)
			hp_now = hp_cap
			_stats["repaired"] = int(_stats.get("repaired", 0)) + 1
		if not repairing and hp_now > float(st["last_hp"]) + 0.5:
			var healed := hp_now - float(st["last_hp"])
			if hp_cap > 300.0:
				v.set("hp", minf(hp_cap, float(st["last_hp"]) + healed * float(st["scale"])))
				hp_now = float(v.get("hp"))
			if bool(st.get("engine", false)) or bool(st.get("lay", false))			or bool(st.get("fire_on", false)) or float(st.get("optics_t", 0.0)) > 0.0:
				st["engine"] = false
				_set_lay(st, false)
				st["lay_yaw"] = 0.0
				st["fire_on"] = false
				st["fire_t"] = 0.0
				st["optics_t"] = 0.0
				st["gear_cool"] = 0.0
				v.set("_engine_smoke", 0.0)
				_stats["repaired"] = int(_stats.get("repaired", 0)) + 1
		var is_heli: bool = v.get("heli") != null
		if hp_now < float(st["last_hp"]) - 0.5:
			var dmg_in := float(st["last_hp"]) - hp_now
			_apply_hp_drop(v, st, is_heli, dmg_in)
		st["evt_credit"] = 0.0
		if _perf_on:
			var ct := Time.get_ticks_usec()
			_tick_components(v, st, dt)
			_pf_acc("comps", ct)
		else:
			_tick_components(v, st, dt)
		_update_engine_lock(v, st)
		if _engine_stopped_st(v, st) and (_module_on(kind) or _comp_on_for(st)):
			_engine_smoke(v)
		_tick_damage_fx(v, st, dt)
		if is_heli and bool(_cfg("parts_heli", true)):
			_tick_heli(v, st, dt)
			if bool(_cfg("crash_fix", true)):
				_crash_watch(v, st, dt)
		st["last_hp"] = float(v.get("hp"))
		_update_fail_label(v, st)
		if unstick:
			_tick_unstick(v, st, dt)
	# v2.3.3：_sheet_nodes 改由 node_added/node_removed 事件 + 开场/兜底扫描维护，
	# 不再每 0.5s 全树 find_nodes_by_script
	_tick_sheets(g)


func _tick_sheets(g: float) -> void:
	# 游戏内的单位属性卡按 300×官方系数 显示血量；这里把它改成我们实际生效的数值
	var sheets: Array = _sheet_nodes
	for n in sheets:
		if n == null or not is_instance_valid(n):
			continue
		if not bool(n.get("visible")):
			continue
		var vm = n.get("vm")
		if not (vm is Dictionary) or vm.is_empty():
			continue
		if not bool(vm.get("hull", false)):
			continue
		var kind := int(vm.get("kind", -1))
		if kind < 0:
			continue
		# 属性卡 vm 里带阵营 id（Faction.Kind），按阵营取满血上限
		var fid := int(vm.get("faction", -1))
		var fac := ""
		if fid >= 0 and fid < 3:
			fac = ["blue", "red", "rebels"][fid]
		var target := _veh_cap(kind, fac)
		# 首次接管时记下游戏原本的数字；之后每次切档都从原值重算，避免重复缩放
		if not vm.has("_rp_orig"):
			vm["_rp_orig"] = float(vm.get("hp", 300.0))
			var t0 = vm.get("takes", [])
			vm["_rp_takes0"] = (t0 as Array).duplicate(true) if t0 is Array else []
		var orig := float(vm["_rp_orig"])
		if absf(float(vm.get("_rp_applied", -1.0)) - target) < 0.01:
			continue
		var ratio := target / maxf(orig, 0.01)
		var takes0 = vm.get("_rp_takes0", [])
		if takes0 is Array and not takes0.is_empty():
			var nt: Array = []
			for row in takes0:
				var r: Array = (row as Array).duplicate()
				for i in range(1, r.size()):
					r[i] = int(round(float(r[i]) * ratio))
				nt.append(r)
			vm["takes"] = nt
		vm["hp"] = target
		vm["_rp_applied"] = target
		n.call("queue_redraw")


func _maybe_at_bonus(v, st: Dictionary, drop: float, zone: int) -> void:
	if not bool(_cfg("at_boost", false)):
		return
	if drop <= 4.0:
		return
	var m := 1.0
	if int(st["kind"]) in CLASS_LIGHT:
		m = 4.2
	elif zone == 5:
		m = 3.0
	elif zone in [3, 4, 0]:
		m = 1.5
	for base: float in [100.0, 200.0]:
		var want := base * m
		if absf(drop - want) <= 3.0:
			var extra := drop * AT_BONUS
			v.set("hp", float(v.get("hp")) - extra)
			_stats["at"] = int(_stats.get("at", 0)) + 1
			return


func _update_fail_label(v, st: Dictionary) -> void:
	# v2.4.0：不再在车顶/单位头顶绘制模块故障彩字；故障信息合并到底部组件面板（realism_comp_rows_for_ui）。
	# 旧 mod_notify 设置键保留读写兼容，但不再驱动任何头顶文字。
	var lbl = st.get("label")
	if lbl != null and is_instance_valid(lbl):
		lbl.visible = false


func _zone_hit(v, st: Dictionary, zone: int, dmg: float) -> void:
	var hard := (_difficulty == "硬核")
	var kind := int(st.get("kind", -1))
	# 反应装甲：主战坦克侧面/炮塔前两次被击穿各减伤 50%
	if bool(_cfg("veh_era", true)) and dmg > 0.0\
	and kind in CLASS_MBT and (zone == 0 or zone == 2 or zone == 3 or zone == 4):
		var era := int(st.get("era", 2))
		if era < 0:
			era = 2
		if era > 0:
			st["era"] = era - 1
			v.set("hp", minf(float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0)),
				float(v.get("hp")) + dmg * 0.5))
			_stats["era"] = int(_stats.get("era", 0)) + 1
	match zone:
		5:
			if bool(_cfg("veh_engine", true)) and not bool(st["engine"])\
			and randf() < (0.7 if hard else 0.45):
				st["engine"] = true
				_lock_engine_mobility(v, st)
				v.set("_engine_smoke", 12.0)
				_stats["engine"] += 1
			if bool(_cfg("veh_fire", true)) and not bool(st.get("fire_on", false))\
			and randf() < (0.35 if hard else 0.25):
				st["fire_on"] = true
				st["fire_t"] = 8.0
				_stats["fire"] = int(_stats.get("fire", 0)) + 1

		2:
			if bool(_cfg("veh_lay", true)) and not bool(st.get("lay", false))\
			and randf() < (0.6 if hard else 0.4):
				_set_lay(st, true)
				st["lay_yaw"] = float(v.get("_turret_yaw"))
				_stats["lay"] = int(_stats.get("lay", 0)) + 1
			if bool(_cfg("veh_optics", true)) and float(st.get("optics_t", 0.0)) <= 0.0\
			and randf() < (0.55 if hard else 0.4):
				st["optics_t"] = 6.0
				_stats["optics"] = int(_stats.get("optics", 0)) + 1

		3, 4:
			if bool(_cfg("veh_gear", true)) and float(st.get("gear_cool", 0.0)) <= 0.0\
			and not bool(v.get("tracks_dead")) and randf() < 0.15:
				var side := 0 if zone == 3 else 1
				if not bool((v.get("track_gone") as Array)[side] if v.get("track_gone") is Array else false):
					st["gear_cool"] = 8.0
					if v.has_method("shed_track"):
						v.call("shed_track", side, v.global_position)
						_stats["gear"] = int(_stats.get("gear", 0)) + 1

		_:
			pass


func _tick_damage_fx(v, st: Dictionary, dt: float) -> void:
	# 计时器类效果：只在命中时写入状态，这里按 tick 推进
	if float(st.get("gear_cool", 0.0)) > 0.0:
		st["gear_cool"] = maxf(0.0, float(st["gear_cool"]) - dt)
	if float(st.get("optics_t", 0.0)) > 0.0:
		st["optics_t"] = float(st["optics_t"]) - dt
		# 瞄具抖动：炮塔方向小幅乱摆，让后续射击偏靶
		if randf() < 0.5:
			v.set("_turret_yaw", float(v.get("_turret_yaw")) + randf_range(-0.02, 0.02))
	if bool(st.get("fire_on", false)):
		st["fire_t"] = float(st.get("fire_t", 0.0)) - dt
		# 按满血百分比掉血（2.4%/秒），各档位占比一致
		var burn := float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0)) * 0.024 * dt
		var hp := float(v.get("hp")) - burn
		v.set("hp", maxf(0.0, hp))
		if randf() < 0.3:
			_engine_smoke(v)
		if float(st["fire_t"]) <= 0.0:
			st["fire_on"] = false
		if hp <= 0.0 and v.has_method("_knocked_out"):
			v.call("_knocked_out", v.global_position)


func _heli_on_hit(v, st: Dictionary, dmg: float) -> void:
	if dmg <= 0.0:
		return
	var heli = v.get("heli")
	if heli == null or not is_instance_valid(heli):
		return
	if float(st.get("heli_cool", 0.0)) > 0.0:
		return
	st["heli_cool"] = 3.0
	var roll := randf()
	if bool(_cfg("heli_rack", true)) and not bool(st.get("rack", false)) and roll < 0.18:
		st["rack"] = true
		st["rack_r"] = heli.get("rockets")
		st["rack_m"] = heli.get("rockets_max")
		heli.set("rockets", 0)
		heli.set("rockets_max", 0)
		_stats["rack"] = int(_stats.get("rack", 0)) + 1
	elif bool(_cfg("heli_tail", true)) and float(st.get("tail", 0.0)) <= 0.0 and roll < 0.40:
		st["tail"] = 9.0
		heli.set("rockets", 0)
		_stats["tail"] = int(_stats.get("tail", 0)) + 1
	elif bool(_cfg("heli_fire", true)) and float(st.get("fire", 0.0)) <= 0.0 and roll < 0.66:
		st["fire"] = 15.0
		_stats["heli_fire"] = int(_stats.get("heli_fire", 0)) + 1
	elif bool(_cfg("heli_rotor", true)) and not bool(st.get("rotor", false)) and roll < 0.82:
		st["rotor"] = true
		_stats["rotor"] = int(_stats.get("rotor", 0)) + 1


func _crash_watch(h, st: Dictionary, dt: float) -> void:
	var hs = h.get("heli")
	if hs == null or not is_instance_valid(hs):
		return
	if int(hs.get("state")) != 6:
		st["crash_t"] = 0.0
		return
	var hv = hs.get("veh")
	if hv == null or not is_instance_valid(hv) or bool(hv.get("dead")):
		st["crash_t"] = 0.0
		return
	if bool(hs.call("airborne")):
		st["crash_t"] = 0.0
		return
	var t := float(st.get("crash_t", 0.0)) + dt
	st["crash_t"] = t
	if t >= 2.0:
		st["crash_t"] = 0.0
		hv.call("_knocked_out", hv.get("global_position"))
		hs.set("state", 0)


func _tick_heli(v, st: Dictionary, dt: float) -> void:
	var heli = v.get("heli")
	if heli == null or not is_instance_valid(heli):
		return
	if float(st.get("heli_cool", 0.0)) > 0.0:
		st["heli_cool"] = maxf(0.0, float(st["heli_cool"]) - dt)
	if bool(st.get("rotor", false)):
		var vel: Vector3 = heli.get("_vel")
		if vel.y > 2.2:
			vel.y = 2.2
			heli.set("_vel", vel)
	if float(st.get("fire", 0.0)) > 0.0:
		st["fire"] = float(st["fire"]) - dt
		var hcap := float(st.get("hp0", 300.0)) * float(st.get("scale", 1.0))
		v.set("hp", maxf(0.0, float(v.get("hp")) - hcap * 0.017 * dt))
		if randf() < 0.25:
			_engine_smoke(v)
		if float(st["fire"]) <= 0.0 or float(v.get("hp")) <= 0.0:
			st["fire"] = 0.0
			if heli.has_method("begin_crash"):
				heli.call("begin_crash", v.global_position)
	if float(st.get("tail", 0.0)) > 0.0:
		st["tail"] = float(st["tail"]) - dt
		if float(st["tail"]) <= 0.0:
			if heli.has_method("begin_crash"):
				heli.call("begin_crash", v.global_position)


func _sol_restore(s) -> void:
	var id: int = s.get_instance_id()
	var p: Dictionary = _sol_p.get(id, {})
	# v2.6.0：koh1 激活时不恢复/覆盖 koh1 拥有的 aim_spread/hit_limp，只清 Realism+ 自己的状态
	if not p.is_empty() and not _koh_overlap():
		if p.get("limp0", null) != null:
			s.set("hit_limp", float(p["limp0"]))
		if p.get("aim0", null) != null:
			s.set("aim_spread", float(p["aim0"]))
	_sol_p.erase(id)
	_rp.erase(id)
	_rp_prev.erase(id)


# ===========================================================================
# v2.4.0 步兵完整状态链：流血/失能/自救/处决/压力/老兵/搜刮/惨叫/烟尘
# 所有状态集中在 _rp（按 instance_id）；只读原版 soldier 的公开字段与接口。
# ===========================================================================

const RP_BLEED_ADD_BAL := 28.0
const RP_BLEED_ADD_HARD := 22.0
const RP_BLEED_CAP_BAL := 60.0
const RP_BLEED_CAP_HARD := 48.0
const RP_DOWN_DEATH_BAL := 30.0
const RP_DOWN_DEATH_HARD := 20.0
const RP_SELFAID_BAL := 8.0
const RP_SELFAID_HARD := 10.0
const RP_STAB_BAL := 15.0
const RP_STAB_HARD := 18.0
const RP_EXEC_RANGE := 1.5
const RP_EXEC_TIME := 2.5
const RP_CRAWL_BAL := 0.35
const RP_CRAWL_ELITE := 0.40
const RP_WALK_SPEED := 4.0
const RP_DUST_R := 4.5
const RP_DUST_T := 6.0
const RP_SCAV_RANGE := 2.0
const RP_SCAV_TIME := 1.5

var _rp := {}
var _rp_prev := {}
var _rp_looted := {}
var _rp_dust: Array = []
var _rp_last_blast: Dictionary = {}
var _rp_stress_acc := 0.0
var _rp_soldier_override = null


func _rp_pos(s) -> Vector3:
	if s is Node3D:
		return (s as Node3D).global_position
	var v = s.get("global_position")
	if v is Vector3:
		return v
	return Vector3.ZERO


func _rp_enabled() -> bool:
	if not _active or api == null:
		return false
	if _difficulty == "原版":
		return false
	if not bool(_cfg("parts_inf", true)):
		return false
	# v2.5.0：联机——客户端只有握手成功后才显示/启用（且只显示房主同步结果）；房主照常模拟。
	if _mp_is_client():
		return _mp_client_on()
	if api.has_method("is_online_mp") and bool(api.is_online_mp()):
		# 不认识的联机形态（非房主/非客户端角色）：保持旧的关闭策略
		if not _mp_is_host():
			return false
	return true


## 是否允许在本端执行 Realism+ 步兵结算/随机（房主与单机允许；联机客户端一律不结算，只显示房主结果）
func _rp_sim_enabled() -> bool:
	if not _rp_enabled():
		return false
	return not _mp_is_client()


func _rp_clear_all() -> void:
	# 关闭/切原版/离场时恢复被本模组改过的士兵瞄准与腿伤属性
	# v2.6.0：koh1 激活时不得恢复/写入 koh1 拥有的 aim_spread/hit_limp/hit_limp_leg/stagger_t，只清自己的 _rp/_sol_p
	if not _koh_overlap():
		for id in _sol_p.keys():
			var s = instance_from_id(int(id))
			if s == null or not is_instance_valid(s):
				continue
			var p: Dictionary = _sol_p[id]
			if p.get("limp0", null) != null:
				s.set("hit_limp", float(p["limp0"]))
			if p.get("aim0", null) != null:
				s.set("aim_spread", float(p["aim0"]))
	_sol_p.clear()
	_rp.clear()
	_rp_prev.clear()
	_rp_looted.clear()
	_rp_dust.clear()
	_rp_last_blast.clear()
	_rp_stress_acc = 0.0
	_rp_reset_extra()


func _rp_ensure(id: int, s) -> Dictionary:
	var r = _rp.get(id, null)
	if r is Dictionary:
		return r
	r = {"stress": 0.0, "xp": 0.0, "downed": false, "stabilized": false, "selfstab_used": false,
		"aid_t": 0.0, "stab_t": 0.0, "no_dmg_t": 0.0, "calm_t": 0.0, "death_t": 99.0, "death_cd": 0.0,
		"scream_cd": 0.0, "exec_target": 0, "exec_t": 0.0, "exec_cd": 0.0, "exec_by_t": 0.0,
		"scav_target": 0, "scav_t": 0.0, "faked": 0.0, "faked_used": false, "faked_prone": false,
		"brk_t": 0.0, "aim_m": 1.0, "dust_t": 0.0, "last_hp": 100.0, "last_pos": Vector3.ZERO,
		"death_done": false, "last_attacker": 0, "death_cause": "", "team": 0, "cls": -1,
		"leader": false, "leader10": 0, "leader8": 0, "friend10": 0, "enemy8": 0, "enemy12": 0,
		"enemy15": 0, "enemy30": 0, "exec_cand": 0, "scav_cand": 0, "search_t": 0.0, "surrendered": false,
		"rank_init": false, "exec_by": 0, "squad": 0, "grief_t": 0.0, "panic_hi": false, "moved": false, "aiming": false}
	_rp[id] = r
	if s != null:
		r["last_hp"] = float(s.get("hp"))
		r["last_pos"] = _rp_pos(s)
		r["team"] = int(s.get("team"))
	return r


func _rp_tier(r: Dictionary) -> int:
	if api != null and not bool(_cfg("inf_veteran", true)):
		return 0
	var xp := float(r.get("xp", 0.0))
	if xp >= 80.0:
		return 2
	if xp >= 30.0:
		return 1
	return 0


func _rp_add_xp(r: Dictionary, amt: float) -> void:
	if api != null and not bool(_cfg("inf_veteran", true)):
		return
	r["xp"] = float(r.get("xp", 0.0)) + amt


func _rp_selfaid_time(r: Dictionary, hard: bool, p = null) -> float:
	var t := RP_SELFAID_HARD if hard else RP_SELFAID_BAL
	var tier := _rp_tier(r)
	if tier == 2:
		t *= 0.8
	elif tier == 1:
		t *= 0.9
	# v2.7.0：疼痛/挤压伤/器官命中永久扣减/战友协助（仅无 koh1 物理层开启时）
	if p is Dictionary and not (p as Dictionary).is_empty() and _trauma_on():
		var pd: Dictionary = p
		t *= 1.0 + float(pd.get("pain", 0.0)) / TR_PAIN_AID_DIV
		if float(pd.get("crush_t", 0.0)) > 0.0:
			t /= TR_CRUSH_AID_MUL
		t /= maxf(float(pd.get("perf_body", 1.0)), 0.01)
		if bool(pd.get("buddy", false)) and bool(_cfg("inf_aidchain", true)):
			t /= AID_BUDDY_SPEED
	return maxf(2.0, round(t * 10.0) / 10.0)


func _rp_stab_time(r: Dictionary, hard: bool) -> float:
	var t := RP_STAB_HARD if hard else RP_STAB_BAL
	var tier := _rp_tier(r)
	if tier == 2:
		t *= 0.8
	elif tier == 1:
		t *= 0.9
	return maxf(2.0, round(t * 10.0) / 10.0)


func _rp_stress_mult(r: Dictionary, hard: bool, leader_near: bool) -> float:
	var m := 1.0
	if hard:
		m *= 1.2
	if leader_near:
		m *= 0.75
	var tier := _rp_tier(r)
	if tier == 2:
		m *= 0.75
	elif tier == 1:
		m *= 0.85
	# v2.7.0：小队/全队士气倍率（叠乘后上限 1.5）与最后抵抗 ×0.5
	m *= _morale_stress_mult(r)
	return m


func _rp_aim_mult(r: Dictionary) -> float:
	var m := 1.0
	var st := 0.0
	if bool(_cfg("inf_psych", true)):
		st = float(r.get("stress", 0.0))
	if st >= 75.0:
		m *= 1.35
	elif st >= 50.0:
		m *= 1.15
	if float(r.get("dust_t", 0.0)) > 0.0:
		m *= 1.2
	return m


func _rp_ensure_p(s, id: int) -> Dictionary:
	var p: Dictionary = _sol_p.get(id, {})
	if p.is_empty():
		var ov := _koh_overlap()
		p = {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6,
			"aim0": null if ov else float(s.get("aim_spread")),
			"limp0": null if ov else float(s.get("hit_limp"))}
		_sol_p[id] = p
	return p


func _rp_refresh_aim(s, id: int) -> void:
	# v2.6.0：koh1 激活时绝不写 aim_spread（含 inf_psych 压力瞄准修正与 inf_blast 修正）
	if _koh_overlap():
		return
	var p: Dictionary = _sol_p.get(id, {})
	if p.is_empty():
		return
	if p.get("aim0", null) == null:
		return
	var aim0 := float(p.get("aim0", 1.0))
	var m := 1.0
	if float(p.get("arm", 0.0)) > 0.0:
		m *= 1.5
	if float(p.get("sup", 0.0)) > 0.0:
		m *= float(p.get("sup_k", 1.6))
	var r = _rp.get(id, null)
	if r is Dictionary:
		m *= _rp_aim_mult(r)
	m *= _trauma_aim_factor(p)
	var want := aim0 * m
	if absf(float(s.get("aim_spread")) - want) > 0.0001:
		s.set("aim_spread", want)


func _rp_add_bleed(s, id: int, p: Dictionary) -> void:
	# v2.6.0：koh1 激活时不写 bleed（出血由 koh1 负责）
	if _koh_overlap():
		return
	var hard := _difficulty == "硬核"
	var add := RP_BLEED_ADD_HARD if hard else RP_BLEED_ADD_BAL
	var cap := RP_BLEED_CAP_HARD if hard else RP_BLEED_CAP_BAL
	p["bleed"] = minf(cap, float(p.get("bleed", 0.0)) + add)
	_sol_p[id] = p


# ===========================================================================
# v2.7.0 步兵全量：独立物理伤情（KOH1_ABSENT）、真实创伤可选档、急救链、士气/指挥
# 物理伤情仅在无 koh1（KOH1_ABSENT）+ parts_inf + inf_trauma 开启时结算；koh1 启用时整体让位。
# 士气/指挥层始终可用（koh1 启用时也工作，只读 koh1 伤情/压力）。全部只在房主/单机计算。
# ===========================================================================

const TR_PAIN_AIM_DIV := 300.0
const TR_PAIN_AID_DIV := 250.0
const TR_SHOCK_LOCK_HI := 60.0
const TR_SHOCK_LOCK_LO := 30.0
const TR_SHOCK_AIM_MUL := 1.15
const TR_FRACTURE_S := 60.0
const TR_FRACTURE_CHANCE := 0.15
const TR_FRACTURE_MIN_DMG := 15.0
const TR_LEG_FRACTURE_LIMP := 0.28
const TR_ARM_FRACTURE_AIM := 1.35
const TR_CRUSH_S := 30.0
const TR_CRUSH_PAIN := 15.0
const TR_CRUSH_AID_MUL := 0.8
const TR_PAIN_ADD_PER_DMG := 0.4
const TR_PAIN_ADD_MIN := 3.0
const TR_PAIN_ADD_MAX := 25.0
const TR_SHOCK_ADD_PER_DMG := 0.5
const TR_SHOCK_ADD_MAX := 35.0
const TR_SHOCK_MIN_DMG := 20.0
const TR_PAIN_BLEED_RATE := 0.8
const TR_PAIN_DECAY_RATE := 0.5
const TR_PAIN_DECAY_DELAY := 0.5
const TR_PAIN_SELFAID_RELIEF := 25.0
const TR_SHOCK_DECAY_RATE := 1.5
const RR_HEAD_KILL_CHANCE := 0.97
const RR_ORGAN_KILL_HITS := 4
const RR_ORGAN_AIM_MUL := 0.94
const RR_ORGAN_BODY_MUL := 0.96
const RR_INFECT_S := 45.0
const RR_SEPSIS_S := 60.0
const RR_DEATH_S := 90.0
const AID_BUDDY_R := 3.5
const AID_BUDDY_SPEED := 1.25
const MORALE_INIT := 70.0
const MORALE_CRIT := 25.0
const MORALE_RECOVER := 35.0
const MORALE_TICK_S := 1.0
const MORALE_PANIC_STRESS := 90.0
const MORALE_SURR_SQUAD := 85.0
const MORALE_SURR_TEAM := 82.0
const MORALE_LAST_STAND_S := 20.0
const MORALE_LAST_STAND_CD := 30.0
const MORALE_LAST_STAND_ENEMY_R := 30.0
const MORALE_COMMS_S := 15.0
const MORALE_COMMS_K := 0.72
const MORALE_SURR_CHAIN_R := 30.0
const MORALE_SURR_CHAIN_ADD := 8.0
const MORALE_SURR_CHAIN_CD := 10.0
const MORALE_PANIC_R := 20.0
const MORALE_PANIC_RATE := 1.5
const MORALE_PANIC_S := 15.0
const MORALE_PANIC_CD := 30.0
const MORALE_GRIEF_S := 20.0
const MORALE_FOCUS_R := 40.0

var _rp_clock := 0.0
var _morale_acc := 0.0
var _morale_squad := {}
var _morale_team := {}
var _panic_src_cd := {}
var _panic_group := {}
var _panic_group_cd := {}
var _comms_warned := false
var _panic_prune_t := 0.0
var _hull_scr = null
# ---- v2.8.0 性能统计（默认静默：只累计计数，不打印）----
const RP_GRID_CELL := 8.0
var _pf_spatial_passes := 0
var _pf_spatial_pair_checks := 0
var _pf_buddy_pair_checks := 0
var _pf_tick_soldiers := 0
var _pf_hull_patch_calls := 0
var _pf_hull_patch_rebuilds := 0
var _pf_marks_patch_calls := 0
var _pf_morale_calls := 0
var _pf_grid_cells := 0
var _pf_last_spatial_usec := 0
# 载具卡补丁缓存（card instance id -> {"sig", "crew", "plan", "harm"}）与 10Hz 兵牌补丁节流
var _hull_cache := {}
var _hull_overlay_scr = null
var _mark_call_ms := 0


func _trauma_on() -> bool:
	if api == null or _difficulty == "原版" or not bool(_cfg("parts_inf", true)):
		return false
	if not bool(_cfg("inf_trauma", true)):
		return false
	if _koh_overlap():
		return false
	return true


func _trauma_real_on() -> bool:
	return _trauma_on() and bool(_cfg("inf_trauma_real", false))


func _trauma_ensure_p(p: Dictionary) -> void:
	for k in ["pain", "shock", "fracture_t", "crush_t", "untreated_t", "infection_t", "sepsis_t", "hurt_t", "wound_load"]:
		if not p.has(k):
			p[k] = 0.0
	if not p.has("shock_lock"):
		p["shock_lock"] = false
	if not p.has("fracture_part"):
		p["fracture_part"] = ""
	if not p.has("organ_hits"):
		p["organ_hits"] = 0
	if not p.has("perf_aim"):
		p["perf_aim"] = 1.0
	if not p.has("perf_body"):
		p["perf_body"] = 1.0
	if not p.has("infected"):
		p["infected"] = false
	if not p.has("sepsis"):
		p["sepsis"] = false
	if not p.has("buddy"):
		p["buddy"] = false
	if not p.has("triage"):
		p["triage"] = ""


## 近似命中区域（游戏没有真实弹着点）：趴姿偏腿/躯干，站姿按概率表估算；仅作近似，不声称逐发真实命中
func _trauma_pick_part(s) -> String:
	var r := randf()
	if _rp_is_prone(s):
		if r < 0.45:
			return "leg"
		if r < 0.80:
			return "torso"
		if r < 0.95:
			return "arm"
		return "head"
	if r < 0.30:
		return "leg"
	if r < 0.60:
		return "arm"
	if r < 0.75:
		return "head"
	return "torso"


func _trauma_blast_near(s) -> bool:
	if _rp_last_blast.is_empty():
		return false
	var age := Time.get_ticks_msec() - int(_rp_last_blast.get("ms", 0))
	if age < 0 or age > 900:
		return false
	var at = _rp_last_blast.get("at", null)
	if not (at is Vector3):
		return false
	return _rp_pos(s).distance_to(at as Vector3) <= 8.0


func _real_head_kills(roll: float) -> bool:
	return roll < RR_HEAD_KILL_CHANCE


func _trauma_kill(s, id: int, p: Dictionary, cause: String) -> void:
	var r = _rp.get(id, null)
	if not (r is Dictionary) and s != null and is_instance_valid(s):
		r = _rp_ensure(id, s)
	if r is Dictionary:
		(r as Dictionary)["death_cause"] = cause
		(r as Dictionary)["last_attacker"] = 0
	if s != null and is_instance_valid(s) and not bool(s.get("dead")):
		s.call("_die")


func _trauma_apply_damage(s, id: int, p: Dictionary, dmg: float) -> void:
	_trauma_ensure_p(p)
	p["hurt_t"] = 0.0
	p["pain"] = clampf(float(p.get("pain", 0.0)) + clampf(dmg * TR_PAIN_ADD_PER_DMG, TR_PAIN_ADD_MIN, TR_PAIN_ADD_MAX), 0.0, 100.0)
	if dmg >= TR_SHOCK_MIN_DMG or _trauma_blast_near(s):
		p["shock"] = clampf(float(p.get("shock", 0.0)) + clampf(dmg * TR_SHOCK_ADD_PER_DMG, 0.0, TR_SHOCK_ADD_MAX), 0.0, 100.0)


func _trauma_limb_hit(s, id: int, p: Dictionary, part: String, dmg: float) -> void:
	if dmg < TR_FRACTURE_MIN_DMG:
		return
	if float(p.get("fracture_t", 0.0)) > 0.0:
		return
	if randf() >= TR_FRACTURE_CHANCE:
		return
	p["fracture_t"] = TR_FRACTURE_S
	p["fracture_part"] = part
	p["pain"] = clampf(float(p.get("pain", 0.0)) + 15.0, 0.0, 100.0)
	if part == "leg":
		# 腿骨折：跛行强度至少 0.28 档（原腿伤 0.38 保留更重值）
		s.set("hit_limp", maxf(float(s.get("hit_limp")), TR_LEG_FRACTURE_LIMP))


func _trauma_organ_hit(s, id: int, p: Dictionary) -> void:
	p["organ_hits"] = int(p.get("organ_hits", 0)) + 1
	if int(p["organ_hits"]) >= RR_ORGAN_KILL_HITS:
		_trauma_kill(s, id, p, "其他")
		return
	p["perf_aim"] = float(p.get("perf_aim", 1.0)) * RR_ORGAN_AIM_MUL
	p["perf_body"] = float(p.get("perf_body", 1.0)) * RR_ORGAN_BODY_MUL
	_stats["organ_hit"] = int(_stats.get("organ_hit", 0)) + 1


func _trauma_after_part(s, id: int, p: Dictionary, part: String, dmg: float) -> void:
	var blast := _trauma_blast_near(s)
	if (blast and (part == "leg" or part == "torso")) or dmg >= 30.0:
		if float(p.get("crush_t", 0.0)) <= 0.0:
			p["pain"] = clampf(float(p.get("pain", 0.0)) + TR_CRUSH_PAIN, 0.0, 100.0)
		p["crush_t"] = TR_CRUSH_S
	if _trauma_real_on() and part == "torso":
		_trauma_organ_hit(s, id, p)


func _trauma_end_fracture(s, id: int, p: Dictionary) -> void:
	var part := str(p.get("fracture_part", ""))
	p["fracture_t"] = 0.0
	p["fracture_part"] = ""
	if part == "leg" and s != null and is_instance_valid(s):
		var base := float(p.get("limp0", 0.0)) if p.get("limp0", null) != null else 0.0
		var leg_on := float(p.get("leg", 0.0)) > 0.0
		s.set("hit_limp", maxf(base, 0.38 if leg_on else 0.0))
	_rp_refresh_aim(s, id)


func _trauma_real_tick(s, id: int, p: Dictionary, r, dt: float, being: bool) -> void:
	var open := float(p.get("bleed", 0.0)) > 0.0 or float(p.get("leg", 0.0)) > 0.0 \
		or float(p.get("arm", 0.0)) > 0.0 or float(p.get("head", 0.0)) > 0.0
	if being:
		# 医疗可治：中断未处理计时并清除感染/脓毒症
		p["untreated_t"] = maxf(0.0, float(p.get("untreated_t", 0.0)) - dt * 2.0)
		if bool(p.get("infected", false)) or bool(p.get("sepsis", false)):
			p["infected"] = false
			p["sepsis"] = false
			p["infection_t"] = 0.0
			p["sepsis_t"] = 0.0
		return
	if open:
		p["untreated_t"] = float(p.get("untreated_t", 0.0)) + dt
		if not bool(p.get("infected", false)) and float(p["untreated_t"]) >= RR_INFECT_S:
			p["infected"] = true
			p["infection_t"] = 0.0
			_stats["infected"] = int(_stats.get("infected", 0)) + 1
	if bool(p.get("infected", false)):
		var psych_on := bool(_cfg("inf_psych", true))
		p["pain"] = clampf(float(p.get("pain", 0.0)) + 0.3 * dt, 0.0, 100.0)
		if r is Dictionary and psych_on:
			(r as Dictionary)["stress"] = clampf(float((r as Dictionary).get("stress", 0.0)) + 0.3 * dt, 0.0, 100.0)
		if not bool(p.get("sepsis", false)):
			p["infection_t"] = float(p.get("infection_t", 0.0)) + dt
			if float(p["infection_t"]) >= RR_SEPSIS_S:
				p["sepsis"] = true
				p["sepsis_t"] = 0.0
				_stats["sepsis"] = int(_stats.get("sepsis", 0)) + 1
		else:
			p["pain"] = clampf(float(p.get("pain", 0.0)) + 0.5 * dt, 0.0, 100.0)
			p["shock"] = clampf(float(p.get("shock", 0.0)) + 0.6 * dt, 0.0, 100.0)
			if r is Dictionary and psych_on:
				(r as Dictionary)["stress"] = clampf(float((r as Dictionary).get("stress", 0.0)) + 0.5 * dt, 0.0, 100.0)
			p["sepsis_t"] = float(p.get("sepsis_t", 0.0)) + dt
			if float(p["sepsis_t"]) >= RR_DEATH_S:
				_trauma_kill(s, id, p, "感染")
				return


func _trauma_tick_soldier(s, id: int, p: Dictionary, r, dt: float) -> void:
	_trauma_ensure_p(p)
	var being := bool(s.get("being_healed"))
	p["hurt_t"] = float(p.get("hurt_t", 0.0)) + dt
	var bleeding := float(p.get("bleed", 0.0)) > 0.0
	if bleeding and not being:
		p["pain"] = clampf(float(p.get("pain", 0.0)) + TR_PAIN_BLEED_RATE * dt, 0.0, 100.0)
	elif float(p.get("hurt_t", 0.0)) > TR_PAIN_DECAY_DELAY and not bleeding:
		p["pain"] = maxf(0.0, float(p.get("pain", 0.0)) - TR_PAIN_DECAY_RATE * dt)
	p["shock"] = maxf(0.0, float(p.get("shock", 0.0)) - TR_SHOCK_DECAY_RATE * dt)
	if float(p.get("shock", 0.0)) >= TR_SHOCK_LOCK_HI:
		p["shock_lock"] = true
	elif float(p.get("shock", 0.0)) < TR_SHOCK_LOCK_LO:
		p["shock_lock"] = false
	if float(p.get("fracture_t", 0.0)) > 0.0:
		if being:
			_trauma_end_fracture(s, id, p)
		else:
			p["fracture_t"] = maxf(0.0, float(p["fracture_t"]) - dt)
			if float(p["fracture_t"]) <= 0.0:
				_trauma_end_fracture(s, id, p)
			elif str(p.get("fracture_part", "")) == "leg":
				s.set("hit_limp", maxf(float(s.get("hit_limp")), TR_LEG_FRACTURE_LIMP))
	if float(p.get("crush_t", 0.0)) > 0.0:
		if being:
			p["crush_t"] = 0.0
		else:
			p["crush_t"] = maxf(0.0, float(p["crush_t"]) - dt)
	if _trauma_real_on():
		_trauma_real_tick(s, id, p, r, dt, being)
	var wl := 0.0
	wl += minf(float(p.get("bleed", 0.0)), 60.0) * 1.2
	wl += minf(float(p.get("leg", 0.0)), 30.0) * 0.4
	wl += minf(float(p.get("arm", 0.0)), 30.0) * 0.4
	wl += minf(float(p.get("head", 0.0)), 30.0) * 0.4
	if float(p.get("fracture_t", 0.0)) > 0.0:
		wl += 30.0
	if float(p.get("crush_t", 0.0)) > 0.0:
		wl += 25.0
	wl += float(p.get("shock", 0.0)) * 0.4
	if bool(p.get("infected", false)):
		wl += 15.0
	if bool(p.get("sepsis", false)):
		wl += 25.0
	p["wound_load"] = clampf(wl, 0.0, 100.0)


func _trauma_aim_factor(p: Dictionary) -> float:
	if p.is_empty() or not _trauma_on():
		return 1.0
	var m := 1.0 + float(p.get("pain", 0.0)) / TR_PAIN_AIM_DIV
	if bool(p.get("shock_lock", false)) or float(p.get("shock", 0.0)) >= TR_SHOCK_LOCK_HI:
		m *= TR_SHOCK_AIM_MUL
	if float(p.get("fracture_t", 0.0)) > 0.0 and str(p.get("fracture_part", "")) == "arm":
		m *= TR_ARM_FRACTURE_AIM
	m *= float(p.get("perf_aim", 1.0))
	return m


## v2.8.0：保留为测试/兼容包装（生产热路径已改由 _rp_spatial 的网格同轮计算 buddy）
func _rp_buddy_near(s, id: int, living: Array) -> bool:
	if not bool(_cfg("inf_aidchain", true)):
		return false
	var pos := _rp_pos(s)
	var team := int(s.get("team"))
	for o in living:
		if o == null or o == s or not is_instance_valid(o):
			continue
		if int(o.get("team")) != team:
			continue
		_pf_buddy_pair_checks += 1
		if bool(o.get("dead")) or bool(o.get("downed")) or bool(o.get("surrendered")):
			continue
		if float(o.get("suppression")) >= 0.25:
			continue
		var orr = _rp.get(o.get_instance_id(), null)
		if orr is Dictionary:
			if bool((orr as Dictionary).get("aiming", false)) or bool((orr as Dictionary).get("moved", false)):
				continue
		if _rp_pos(o).distance_to(pos) <= AID_BUDDY_R:
			return true
	return false


func _rp_triage_label(s, id: int, r: Dictionary, p: Dictionary) -> String:
	if _koh_overlap() or s == null or not is_instance_valid(s) or bool(s.get("dead")):
		return ""
	if bool(s.get("being_healed")):
		return "稳定"
	var downed := bool(s.get("downed"))
	var bleed := float(p.get("bleed", 0.0))
	var shock := float(p.get("shock", 0.0))
	var frac := float(p.get("fracture_t", 0.0)) > 0.0
	var hard := _difficulty == "硬核"
	var cap := RP_DOWN_DEATH_HARD if hard else RP_DOWN_DEATH_BAL
	if downed:
		var rem := maxf(0.0, cap - float(s.get("downed_t")))
		if rem <= 10.0:
			return "紧急"
		if bleed > 0.0 or shock >= 60.0:
			return "紧急"
		return "优先"
	if bleed >= 10.0 or shock >= 60.0 or frac:
		return "优先"
	if bleed > 0.0 or float(p.get("pain", 0.0)) >= 30.0 or float(p.get("crush_t", 0.0)) > 0.0 \
	or float(p.get("leg", 0.0)) > 0.0 or float(p.get("arm", 0.0)) > 0.0 or float(p.get("head", 0.0)) > 0.0:
		return "轻伤"
	return "稳定"


# ---------------- 士气 / 指挥 ----------------

func _obj_has_prop(o, prop: String) -> bool:
	if o == null or not (o is Object) or not is_instance_valid(o):
		return false
	for pd in (o as Object).get_property_list():
		if str((pd as Dictionary).get("name", "")) == prop:
			return true
	return false


func _morale_on() -> bool:
	if api == null or not bool(_cfg("parts_inf", true)):
		return false
	return bool(_cfg("inf_morale", true)) and bool(_cfg("inf_psych", true))


func _morale_squad_of(s):
	if s == null or not is_instance_valid(s):
		return null
	var b = s.get("brain")
	var sq = null
	if b != null and is_instance_valid(b):
		sq = b.get("squad")
	if sq == null:
		sq = s.get("squad")
	if sq != null and is_instance_valid(sq):
		return sq
	return null


func _morale_team_of(s) -> int:
	if s == null or not is_instance_valid(s):
		return -1
	var sq = _morale_squad_of(s)
	if sq != null:
		var t = sq.get("team")
		if t is int or t is float:
			return int(t)
	var t2 = s.get("team")
	return int(t2) if t2 is int or t2 is float else -1


func _morale_squad_entry(sq) -> Dictionary:
	var k: int = sq.get_instance_id()
	if not _morale_squad.has(k):
		_morale_squad[k] = {"value": MORALE_INIT, "broken": false, "last_stand_t": 0.0, "comms_t": 0.0,
			"leader_alive": true, "comms_list": []}
	return _morale_squad[k]


func _morale_team_entry(team: int) -> Dictionary:
	if not _morale_team.has(team):
		_morale_team[team] = {"value": MORALE_INIT, "broken": false, "last_stand_t": 0.0,
			"last_stand_cd": 0.0, "init_n": 0}
	return _morale_team[team]


func _morale_centroid(ms: Array) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for s in ms:
		if s != null and is_instance_valid(s) and not bool(s.get("dead")):
			c += _rp_pos(s)
			n += 1
	return c / float(maxi(n, 1))


func _morale_calc(members: Array, is_squad: bool, leader_alive: int, leader_near: bool, cohesion: float) -> float:
	var total := 0
	var alive_n := 0
	var dead_n := 0
	var downed_n := 0
	var surr_n := 0
	var stress_sum := 0.0
	var panic_n := 0
	for s in members:
		if s == null or not is_instance_valid(s):
			continue
		total += 1
		if bool(s.get("dead")):
			dead_n += 1
			continue
		alive_n += 1
		if bool(s.get("downed")):
			downed_n += 1
		if bool(s.get("surrendered")):
			surr_n += 1
		var id: int = s.get_instance_id()
		var r = _rp.get(id, null)
		var stress := 0.0
		var brk := 0.0
		if r is Dictionary:
			stress = float((r as Dictionary).get("stress", 0.0))
			brk = float((r as Dictionary).get("brk_t", 0.0))
		stress_sum += stress
		if stress >= MORALE_PANIC_STRESS or brk > 0.0:
			panic_n += 1
	if total <= 0:
		return MORALE_INIT
	var avg := stress_sum / float(maxi(alive_n, 1))
	var panic_ratio := float(panic_n) / float(maxi(alive_n, 1))
	var loss_ratio := float(dead_n + downed_n + surr_n) / float(total)
	var v := 100.0 - 0.40 * avg - 35.0 * panic_ratio - 100.0 * loss_ratio
	if is_squad:
		if leader_alive != 0:
			v += 8.0
		if leader_near:
			v += 4.0
		v += cohesion * 2.0
	return clampf(v, 0.0, 100.0)


func _morale_enemy_within(ts: Array, radius: float) -> bool:
	for s in ts:
		if s == null or not is_instance_valid(s):
			continue
		var r = _rp.get(s.get_instance_id(), null)
		if r is Dictionary:
			if radius <= 15.0 and int((r as Dictionary).get("enemy15", 0)) > 0:
				return true
			if int((r as Dictionary).get("enemy30", 0)) > 0:
				return true
	return false


func _morale_comms_start(ms: Array, stq: Dictionary) -> void:
	if float(stq.get("comms_t", 0.0)) > 0.0:
		return
	stq["comms_t"] = MORALE_COMMS_S
	var lst: Array = []
	for s in ms:
		if s == null or not is_instance_valid(s) or bool(s.get("dead")):
			continue
		var b = s.get("brain")
		if b == null or not is_instance_valid(b):
			continue
		if not _obj_has_prop(b, "discipline") or not _obj_has_prop(b, "patience"):
			if not _comms_warned:
				_comms_warned = true
				if api != null:
					api.log_warn("[realism][command] brain 缺少 discipline/patience 字段，通信中断只记录不修改")
			continue
		var d0 = b.get("discipline")
		var p0 = b.get("patience")
		if not (d0 is float or d0 is int) or not (p0 is float or p0 is int):
			continue
		lst.append({"brain": b, "d": float(d0), "p": float(p0)})
		b.set("discipline", float(d0) * MORALE_COMMS_K)
		b.set("patience", float(p0) * MORALE_COMMS_K)
	stq["comms_list"] = lst
	_stats["comms"] = int(_stats.get("comms", 0)) + 1


func _morale_comms_end(stq: Dictionary) -> void:
	var lst = stq.get("comms_list", [])
	if lst is Array:
		for e in lst:
			if not (e is Dictionary):
				continue
			var b = (e as Dictionary).get("brain", null)
			if b != null and is_instance_valid(b):
				b.set("discipline", float((e as Dictionary).get("d", 0.0)))
				b.set("patience", float((e as Dictionary).get("p", 1.0)))
	stq["comms_list"] = []


func _morale_restore_comms() -> void:
	for k in _morale_squad.keys():
		var st = _morale_squad[k]
		if st is Dictionary and not ((st as Dictionary).get("comms_list", []) as Array).is_empty():
			_morale_comms_end(st as Dictionary)


func _morale_focus(sq, ms: Array, all: Array) -> void:
	if not _obj_has_prop(sq, "focus"):
		return
	var cur = sq.get("focus")
	if cur != null and is_instance_valid(cur) and not bool(cur.get("dead")):
		return
	var team := -1
	var tv = sq.get("team")
	if tv is int or tv is float:
		team = int(tv)
	var c := _morale_centroid(ms)
	var best = null
	var best_d := MORALE_FOCUS_R
	for e in all:
		if e == null or not is_instance_valid(e) or bool(e.get("dead")):
			continue
		if int(e.get("team")) == team:
			continue
		var d: float = _rp_pos(e).distance_to(c)
		if d <= best_d:
			best_d = d
			best = e
	if best != null:
		sq.set("focus", best)


func _morale_update(soldiers: Array) -> void:
	_pf_morale_calls += 1
	var squads := {}
	var teams := {}
	for s in soldiers:
		if s == null or not is_instance_valid(s):
			continue
		var t := _morale_team_of(s)
		if t >= 0:
			var tl = teams.get(t, null)
			if tl == null:
				teams[t] = [s]
			else:
				(tl as Array).append(s)
		var sq = _morale_squad_of(s)
		if sq != null:
			var sk: int = sq.get_instance_id()
			var ent0 = squads.get(sk, null)
			if ent0 == null:
				squads[sk] = {"sq": sq, "list": [s]}
			else:
				(ent0["list"] as Array).append(s)
	for t in teams:
		var ts: Array = teams[t]
		var st := _morale_team_entry(int(t))
		var raw := _morale_calc(ts, false, 0, false, 0.0)
		st["value"] = raw
		if bool(st.get("broken", false)):
			if raw > MORALE_RECOVER:
				st["broken"] = false
		elif raw < MORALE_CRIT:
			st["broken"] = true
		var init_n := int(st.get("init_n", 0))
		if ts.size() > init_n:
			st["init_n"] = ts.size()
			init_n = ts.size()
		var alive_n := 0
		for s in ts:
			if not bool(s.get("dead")):
				alive_n += 1
		if float(st.get("last_stand_t", 0.0)) > 0.0:
			st["last_stand_t"] = maxf(0.0, float(st["last_stand_t"]) - MORALE_TICK_S)
		if float(st.get("last_stand_cd", 0.0)) > 0.0:
			st["last_stand_cd"] = maxf(0.0, float(st["last_stand_cd"]) - MORALE_TICK_S)
		if bool(st.get("broken", false)) and float(st.get("last_stand_t", 0.0)) <= 0.0 and float(st.get("last_stand_cd", 0.0)) <= 0.0:
			var limit := maxi(3, int(ceil(float(init_n) * 0.35)))
			if alive_n <= limit and _morale_enemy_within(ts, MORALE_LAST_STAND_ENEMY_R):
				st["last_stand_t"] = MORALE_LAST_STAND_S
				st["last_stand_cd"] = MORALE_LAST_STAND_S + MORALE_LAST_STAND_CD
				_stats["last_stand"] = int(_stats.get("last_stand", 0)) + 1
	for sk in squads:
		var ent: Dictionary = squads[sk]
		var sq = ent["sq"]
		var ms: Array = ent["list"]
		var stq := _morale_squad_entry(sq)
		var leader = sq.get("leader")
		if leader == null or not is_instance_valid(leader):
			leader = sq.get("chosen_leader")
		var leader_alive := leader != null and is_instance_valid(leader)
		if leader_alive:
			var lb = leader.get("body")
			if lb != null and is_instance_valid(lb) and bool(lb.get("dead")):
				leader_alive = false
		var leader_near := false
		if leader_alive:
			var lb2 = leader.get("body")
			if lb2 != null and is_instance_valid(lb2):
				leader_near = _rp_pos(lb2).distance_to(_morale_centroid(ms)) <= 20.0
		var coh := 0
		if sq.has_method("cohesion_level"):
			var cv = sq.call("cohesion_level")
			if cv is int or cv is float:
				coh = int(cv)
		var rawq := _morale_calc(ms, true, 1 if leader_alive else 0, leader_near, float(coh))
		stq["value"] = rawq
		if bool(stq.get("broken", false)):
			if rawq > MORALE_RECOVER:
				stq["broken"] = false
		elif rawq < MORALE_CRIT:
			stq["broken"] = true
		var was_alive := bool(stq.get("leader_alive", true))
		if was_alive and not leader_alive and bool(_cfg("inf_command", true)):
			_morale_comms_start(ms, stq)
		stq["leader_alive"] = leader_alive
		if float(stq.get("comms_t", 0.0)) > 0.0:
			stq["comms_t"] = maxf(0.0, float(stq["comms_t"]) - MORALE_TICK_S)
			if float(stq["comms_t"]) <= 0.0:
				_morale_comms_end(stq)
		if bool(_cfg("inf_command", true)):
			_morale_focus(sq, ms, soldiers)


func _morale_tier_mult(v: float) -> float:
	if v >= 75.0:
		return 0.95
	if v >= 50.0:
		return 1.0
	if v >= 25.0:
		return 1.1
	return 1.2


func _morale_value_for_soldier(r: Dictionary, squad: bool) -> float:
	if squad:
		var sk := int(r.get("squad", 0))
		if sk != 0 and _morale_squad.has(sk):
			return float((_morale_squad[sk] as Dictionary).get("value", MORALE_INIT))
		return MORALE_INIT
	var t := int(r.get("team", -1))
	if _morale_team.has(t):
		return float((_morale_team[t] as Dictionary).get("value", MORALE_INIT))
	return MORALE_INIT


func _morale_last_stand(r: Dictionary) -> bool:
	if not _morale_on():
		return false
	var t := int(r.get("team", -1))
	if _morale_team.has(t):
		return float((_morale_team[t] as Dictionary).get("last_stand_t", 0.0)) > 0.0
	return false


func _morale_stress_mult(r: Dictionary) -> float:
	if not _morale_on():
		return 1.0
	var m := 1.0
	m *= _morale_tier_mult(_morale_value_for_soldier(r, true))
	m *= _morale_tier_mult(_morale_value_for_soldier(r, false))
	m = minf(m, 1.5)
	if _morale_last_stand(r):
		m *= 0.5
	return m


func _rp_surrender_threshold(r: Dictionary) -> float:
	var thr := 90.0
	if not _morale_on():
		return thr
	var t := int(r.get("team", -1))
	if _morale_team.has(t) and bool((_morale_team[t] as Dictionary).get("broken", false)):
		thr = MORALE_SURR_TEAM
	var sk := int(r.get("squad", 0))
	if sk != 0 and _morale_squad.has(sk) and bool((_morale_squad[sk] as Dictionary).get("broken", false)):
		thr = minf(thr, MORALE_SURR_SQUAD)
	return thr


func _rp_on_surrender(s, id: int, r: Dictionary, living: Array, hard: bool) -> void:
	if not _morale_on():
		return
	var pos := _rp_pos(s)
	var team := int(r.get("team", 0))
	for o in living:
		if o == null or o == s or not is_instance_valid(o):
			continue
		if int(o.get("team")) != team:
			continue
		if bool(o.get("dead")) or bool(o.get("surrendered")):
			continue
		if _rp_pos(o).distance_to(pos) > MORALE_SURR_CHAIN_R:
			continue
		var oid: int = o.get_instance_id()
		var key := "%d:%d" % [oid, id]
		if float(_panic_src_cd.get(key, -1.0)) > _rp_clock:
			continue
		_panic_src_cd[key] = _rp_clock + MORALE_SURR_CHAIN_CD
		var orr: Dictionary = _rp_ensure(oid, o)
		orr["stress"] = clampf(float(orr.get("stress", 0.0)) + MORALE_SURR_CHAIN_ADD * _rp_stress_mult(orr, hard, int(orr.get("leader10", 0)) > 0), 0.0, 100.0)
		orr["calm_t"] = 0.0
		orr["death_t"] = 0.0


func _rp_trigger_panic_group(s, id: int, r: Dictionary, living: Array) -> void:
	if not _morale_on():
		return
	var sq = _morale_squad_of(s)
	if sq == null:
		return
	var sk: int = sq.get_instance_id()
	if float(_panic_group_cd.get(sk, -1.0)) > _rp_clock:
		return
	var pos := _rp_pos(s)
	var team := int(r.get("team", 0))
	var ids: Array = []
	for o in living:
		if o == s or o == null or not is_instance_valid(o):
			continue
		if int(o.get("team")) != team:
			continue
		if _morale_squad_of(o) != sq:
			continue
		if _rp_pos(o).distance_to(pos) > MORALE_PANIC_R:
			continue
		ids.append(o.get_instance_id())
	if ids.is_empty():
		return
	_panic_group[sk] = {"until": _rp_clock + MORALE_PANIC_S, "ids": ids}
	_panic_group_cd[sk] = _rp_clock + MORALE_PANIC_S + MORALE_PANIC_CD
	_stats["panic_chain"] = int(_stats.get("panic_chain", 0)) + 1


func _morale_state_for_r(r: Dictionary) -> Dictionary:
	var out := {"squad": 0.0, "team": 0.0, "squad_broken": false, "team_broken": false, "last_stand": 0.0, "comms": 0.0}
	var sk := int(r.get("squad", 0))
	if sk != 0 and _morale_squad.has(sk):
		var st: Dictionary = _morale_squad[sk]
		out["squad"] = float(st.get("value", MORALE_INIT))
		out["squad_broken"] = bool(st.get("broken", false))
		out["comms"] = float(st.get("comms_t", 0.0))
	var t := int(r.get("team", -1))
	if _morale_team.has(t):
		var tt: Dictionary = _morale_team[t]
		out["team"] = float(tt.get("value", MORALE_INIT))
		out["team_broken"] = bool(tt.get("broken", false))
		out["last_stand"] = float(tt.get("last_stand_t", 0.0))
	return out


## 面板/联机用：返回士兵的士气与指挥显示状态（客户端读房主同步镜像）
func realism_morale_for_soldier(s) -> Dictionary:
	if s == null or not is_instance_valid(s):
		return {}
	var id: int = s.get_instance_id()
	var r = _rp.get(id, null)
	if not (r is Dictionary):
		return {}
	if _mp_is_client():
		var rd: Dictionary = r
		return {"squad": float(rd.get("squad_morale", 0.0)), "team": float(rd.get("team_morale", 0.0)),
			"squad_broken": bool(rd.get("squad_broken", false)), "team_broken": bool(rd.get("team_broken", false)),
			"last_stand": float(rd.get("last_stand_t", 0.0)), "comms": float(rd.get("comms_t", 0.0)),
			"buddy": bool(rd.get("buddy", false)), "grief": float(rd.get("grief_t", 0.0))}
	var out := _morale_state_for_r(r as Dictionary)
	var pp = _sol_p.get(id, null)
	out["buddy"] = bool((pp as Dictionary).get("buddy", false)) if pp is Dictionary else false
	out["grief"] = float((r as Dictionary).get("grief_t", 0.0))
	return out


func _rp_reset_extra() -> void:
	_morale_restore_comms()
	_morale_squad.clear()
	_morale_team.clear()
	_panic_src_cd.clear()
	_panic_group.clear()
	_panic_group_cd.clear()
	_morale_acc = 0.0
	_rp_clock = 0.0
	_panic_prune_t = 0.0


func _rp_cover_factor(s) -> float:
	# 原版战壕/掩体/遮挡判定：game.trench.blast_shelter(burst, feet) → 0..1
	if api == null:
		return 1.0
	var g = api.get_game()
	if g == null:
		return 1.0
	var tr = g.get("trench")
	if tr == null or not is_instance_valid(tr) or not tr.has_method("blast_shelter"):
		return 1.0
	var feet: Vector3 = _rp_pos(s)
	var burst: Vector3 = feet
	if not _rp_last_blast.is_empty():
		var age_ms := Time.get_ticks_msec() - int(_rp_last_blast.get("ms", 0))
		if age_ms >= 0 and age_ms <= 800:
			var bv = _rp_last_blast.get("at", null)
			if bv is Vector3:
				burst = bv
	var v = tr.call("blast_shelter", burst, feet)
	if v is float or v is int:
		return clampf(float(v), 0.0, 1.0)
	return 1.0


func _rp_hook_blast_node(node) -> void:
	if not (node is Node):
		return
	if node.has_meta("_rp_hooked"):
		return
	var sc = node.get_script()
	if sc == null:
		return
	var path := String(sc.resource_path)
	if path.find("smoke_grenade") >= 0 or path.find("smoke_cloud") >= 0:
		return
	if node.has_signal("detonated") and not node.is_connected("detonated", Callable(self, "_rp_on_detonated")):
		node.set_meta("_rp_hooked", true)
		node.connect("detonated", Callable(self, "_rp_on_detonated").bind(node))
	elif node.has_signal("exploded") and not node.is_connected("exploded", Callable(self, "_rp_on_exploded")):
		node.set_meta("_rp_hooked", true)
		node.connect("exploded", Callable(self, "_rp_on_exploded").bind(node))


func _rp_on_detonated(where: Vector3, _normal, node = null) -> void:
	_rp_register_blast(where, node)


func _rp_on_exploded(where: Vector3, node = null) -> void:
	_rp_register_blast(where, node)


func _rp_register_blast(where: Vector3, _node = null) -> void:
	if not _rp_enabled():
		return
	if not bool(_cfg("inf_blast", true)):
		return
	_rp_last_blast = {"at": where, "ms": Time.get_ticks_msec()}
	_rp_dust.append({"at": where, "r": RP_DUST_R, "t": RP_DUST_T})
	_stats["dust"] = int(_stats.get("dust", 0)) + 1


func _rp_scream(s, id: int, r: Dictionary, pos: Vector3, soldiers: Array) -> void:
	if api != null and not bool(_cfg("inf_scream", true)):
		return
	if float(r.get("scream_cd", 0.0)) > 0.0:
		return
	r["scream_cd"] = 10.0
	_stats["scream"] = int(_stats.get("scream", 0)) + 1
	var g = api.get_game() if api != null else null
	if g != null and g.has_method("on_sound"):
		g.call("on_sound", s, pos, 0, true, 12.0, 0, 0.0, false)
	var team := int(r.get("team", 0))
	for e in soldiers:
		if e == null or not is_instance_valid(e) or bool(e.get("dead")):
			continue
		if int(e.get("team")) == team:
			continue
		if _rp_pos(e).distance_to(pos) <= 12.0:
			var er: Dictionary = _rp_ensure(e.get_instance_id(), e)
			er["search_t"] = 3.0


func _rp_credit_down(s, r: Dictionary, soldiers: Array) -> void:
	# 击倒归属：按原版 downed_from / hit_from（攻击者位置）找最近敌方射手；找不到不记
	var at = s.get("downed_from")
	if not (at is Vector3) or (at as Vector3).length() < 0.01:
		at = s.get("hit_from")
	if not (at is Vector3) or (at as Vector3).length() < 0.01:
		return
	var best = null
	var best_d := 4.0
	for o in soldiers:
		if o == null or not is_instance_valid(o) or bool(o.get("dead")) or bool(o.get("downed")):
			continue
		if int(o.get("team")) == int(r.get("team", 0)):
			continue
		var d: float = _rp_pos(o).distance_to(at as Vector3)
		if d <= best_d:
			best_d = d
			best = o
	if best != null:
		var bid: int = best.get_instance_id()
		r["last_attacker"] = bid
		_rp_add_xp(_rp_ensure(bid, best), 5.0)


func _rp_do_loot(s, r: Dictionary, cid: int) -> void:
	_rp_looted[cid] = true
	var c = instance_from_id(cid)
	if c == null or not is_instance_valid(c):
		return
	var got := false
	var csm = c.get("spare_mags")
	var sm = s.get("spare_mags")
	if csm != null and sm != null and int(csm) > 0 and int(sm) < 12:
		c.set("spare_mags", int(csm) - 1)
		s.set("spare_mags", mini(12, int(sm) + 1))
		got = true
	var cgr = c.get("grenades")
	var gr = s.get("grenades")
	if cgr != null and gr != null and int(cgr) > 0 and int(gr) < 4:
		c.set("grenades", int(cgr) - 1)
		s.set("grenades", mini(4, int(gr) + 1))
		got = true
	var csk = c.get("smokes")
	var sk = s.get("smokes")
	if csk != null and sk != null and int(csk) > 0 and int(sk) < 4:
		c.set("smokes", int(csk) - 1)
		s.set("smokes", mini(4, int(sk) + 1))
		got = true
	var cr = _rp.get(cid, {})
	var ccls := int((cr as Dictionary).get("cls", -1)) if cr is Dictionary else -1
	if ccls in [5, 14, 15]:
		var crk = c.get("rockets")
		var rk = s.get("rockets")
		if crk != null and rk != null and int(crk) > 0 and int(rk) < 4:
			c.set("rockets", int(crk) - 1)
			s.set("rockets", mini(4, int(rk) + 1))
			got = true
	if got:
		_stats["scavenged"] = int(_stats.get("scavenged", 0)) + 1


# ---------------------------------------------------------------------------
# v2.8.0：步兵空间查询（均匀网格；cell 8m；按队分桶 + 圆形桶裁剪；精确 distance_to 阈值不变）
# 旧 O(N²) 实现保留为 _rp_spatial_reference 供等价测试/性能对比。
# ---------------------------------------------------------------------------

func _rp_cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / RP_GRID_CELL)), int(floor(pos.z / RP_GRID_CELL)))


func _rp_grid_add(grid: Dictionary, pos: Vector3, e: Dictionary) -> void:
	var c := _rp_cell_of(pos)
	if grid.has(c):
		(grid[c] as Array).append(e)
	else:
		grid[c] = [e]


## 建一次网格：{Vector2i: [entry...]}；entry 需含 "pos"（Vector3）
func _rp_grid_build(entries: Array) -> Dictionary:
	var grid := {}
	for e in entries:
		_rp_grid_add(grid, e["pos"], e)
	return grid


## 查询 pos 周围 radius 内的候选条目：只遍历 ceil(radius/cell) 范围内的桶，
## 并按“桶中心到 pos 距离 > radius + 半桶对角线”整桶跳过；返回候选仍需调用方用真实 distance_to 精确判定。
func _rp_grid_near(grid: Dictionary, pos: Vector3, radius: float) -> Array:
	var out: Array = []
	if grid.is_empty():
		return out
	var c := _rp_cell_of(pos)
	var span := int(ceil(radius / RP_GRID_CELL))
	var pad := radius + RP_GRID_CELL * 0.7072
	var r2 := pad * pad
	var px := pos.x
	var pz := pos.z
	for dz in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var key := Vector2i(c.x + dx, c.y + dz)
			if not grid.has(key):
				continue
			var cx := (float(key.x) + 0.5) * RP_GRID_CELL
			var cz := (float(key.y) + 0.5) * RP_GRID_CELL
			var ddx := cx - px
			var ddz := cz - pz
			if ddx * ddx + ddz * ddz > r2:
				continue
			out.append_array(grid[key])
	return out


func _rp_spatial(living: Array, corpses: Array, step: float, hard: bool) -> void:
	var t0 := Time.get_ticks_usec()
	_pf_spatial_passes += 1
	var entries: Array = []
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		entries.append({"id": id, "team": int(r.get("team", 0)), "pos": r.get("pos", Vector3.ZERO),
			"leader": bool(r.get("leader", false)), "downed": bool(s.get("downed")),
			"surrendered": bool(s.get("surrendered")), "supp": float(s.get("suppression")),
			"aiming": bool(r.get("aiming", false)), "moved": bool(r.get("moved", false))})
	# 按队分桶：同队只查 10m（班长 8/10m），敌队查 30m；尸体单独建网格（2m）
	var grid_team := {}
	for e in entries:
		var t := int(e["team"])
		if not grid_team.has(t):
			grid_team[t] = {}
		_rp_grid_add(grid_team[t], e["pos"], e)
	var grid_all := _rp_grid_build(entries)
	_pf_grid_cells = grid_all.size()
	var c_entries: Array = []
	for c in corpses:
		if c is Dictionary:
			c_entries.append(c)
	var grid_corpses := _rp_grid_build(c_entries)
	var aid_on := bool(_cfg("inf_aidchain", true))
	var team_keys: Array = grid_team.keys()
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		var pos: Vector3 = r.get("pos", Vector3.ZERO)
		var team := int(r.get("team", 0))
		var g_team: Dictionary = grid_team.get(team, {})
		var leader10 := 0
		var leader8 := 0
		var friend10 := 0
		var buddy := false
		if not g_team.is_empty():
			var fc := _rp_grid_near(g_team, pos, 10.0)
			for e in fc:
				if int(e["id"]) == id:
					continue
				_pf_spatial_pair_checks += 1
				var d: float = pos.distance_to(e["pos"])
				if d <= 10.0:
					friend10 += 1
					if bool(e["leader"]):
						leader10 += 1
						if d <= 8.0:
							leader8 += 1
			if aid_on:
				var bc := _rp_grid_near(g_team, pos, AID_BUDDY_R)
				for e in bc:
					if int(e["id"]) == id:
						continue
					_pf_buddy_pair_checks += 1
					if bool(e["downed"]) or bool(e["surrendered"]) or float(e["supp"]) >= 0.25:
						continue
					if bool(e["aiming"]) or bool(e["moved"]):
						continue
					if pos.distance_to(e["pos"]) <= AID_BUDDY_R:
						buddy = true
						break
		var enemy8 := 0
		var enemy12 := 0
		var enemy15 := 0
		var enemy30 := 0
		var exec_cand := 0
		var exec_best := RP_EXEC_RANGE
		for ot in team_keys:
			if int(ot) == team:
				continue
			var og: Dictionary = grid_team[ot]
			var ec := _rp_grid_near(og, pos, 30.0)
			for e in ec:
				_pf_spatial_pair_checks += 1
				var d2: float = pos.distance_to(e["pos"])
				if d2 <= 8.0:
					enemy8 += 1
				if d2 <= 12.0:
					enemy12 += 1
				if d2 <= 15.0:
					enemy15 += 1
				if d2 <= 30.0:
					enemy30 += 1
				if bool(e["downed"]) and d2 <= RP_EXEC_RANGE:
					if d2 < exec_best - 0.000001 or (absf(d2 - exec_best) <= 0.000001 and (exec_cand == 0 or int(e["id"]) < exec_cand)):
						exec_best = d2
						exec_cand = int(e["id"])
		r["leader10"] = leader10
		r["leader8"] = leader8
		r["friend10"] = friend10
		r["enemy8"] = enemy8
		r["enemy12"] = enemy12
		r["enemy15"] = enemy15
		r["enemy30"] = enemy30
		r["exec_cand"] = exec_cand
		r["buddy"] = buddy
		if _sol_p.has(id):
			var pb = _sol_p[id]
			if pb is Dictionary:
				(pb as Dictionary)["buddy"] = buddy
		var scav_cand := 0
		var scav_best := RP_SCAV_RANGE
		if not grid_corpses.is_empty():
			var cc := _rp_grid_near(grid_corpses, pos, RP_SCAV_RANGE)
			for c in cc:
				if int(c["team"]) != team or _rp_looted.has(int(c["id"])):
					continue
				_pf_spatial_pair_checks += 1
				var dc: float = pos.distance_to(c["pos"])
				if dc <= RP_SCAV_RANGE:
					if dc < scav_best - 0.000001 or (absf(dc - scav_best) <= 0.000001 and (scav_cand == 0 or int(c["id"]) < scav_cand)):
						scav_best = dc
						scav_cand = int(c["id"])
		r["scav_cand"] = scav_cand
	_rp_spatial_stress(living, step, hard)
	_pf_last_spatial_usec = Time.get_ticks_usec() - t0


## 压力来源结算（与旧版逐行一致；网格实现与参考实现共用，保证行为不变）
func _rp_spatial_stress(living: Array, step: float, hard: bool) -> void:
	# v2.8.0：设置读取提到循环外（每次 spatial 只读一次，避免 160 次 SE get_setting 调用）
	var psych_on := true
	if api != null:
		psych_on = bool(_cfg("inf_psych", true))
	var koh_link := false
	if psych_on and _koh != null:
		koh_link = bool(_koh.call("injury_link_enabled"))
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		var friend10 := int(r.get("friend10", 0))
		var leader10 := int(r.get("leader10", 0))
		# 压力来源（0.25s 节流）
		if not psych_on:
			continue
		var p: Dictionary = _sol_p.get(id, {})
		var suppressed := float(s.get("suppression")) >= 0.25
		var bleeding := float(p.get("bleed", 0.0)) > 0.0
		var gain := 0.0
		if suppressed:
			gain += 5.0 if hard else 4.0
		if bleeding:
			gain += 2.0
		if (suppressed or bool(s.get("aiming"))) and friend10 == 0:
			gain += 3.0
		# v2.6.0：koh1 伤情→压力（每秒速率；仅 COMPAT 且未在医疗/后送；房主/单机）
		var koh_rate := 0.0
		if koh_link:
			koh_rate = float(_koh.call("injury_stress_rate", s, id))
		if koh_rate > 0.0:
			gain += koh_rate
		if suppressed or bleeding or koh_rate > 0.0:
			r["calm_t"] = 0.0
		else:
			r["calm_t"] = float(r.get("calm_t", 0.0)) + step
		r["death_t"] = float(r.get("death_t", 99.0)) + step
		if gain > 0.0:
			var m := _rp_stress_mult(r, hard, leader10 > 0)
			r["stress"] = clampf(float(r.get("stress", 0.0)) + gain * m * step, 0.0, 100.0)
		elif float(r.get("calm_t", 0.0)) >= 5.0 and float(r.get("death_t", 99.0)) >= 5.0:
			r["stress"] = maxf(0.0, float(r.get("stress", 0.0)) - 5.0 * step)
		if float(r.get("stress", 0.0)) < 50.0:
			r["faked_used"] = false


## v2.8.0：旧 O(N²) 暴力实现（测试参考 + 性能对比基线；生产热路径不调用）。
## 字段语义与旧版一致；处决/搜刮候选并列时同样取更小 id（见变更说明）。
func _rp_spatial_reference(living: Array, corpses: Array, step: float, hard: bool) -> void:
	var entries: Array = []
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		entries.append({"id": id, "team": int(r.get("team", 0)), "pos": r.get("pos", Vector3.ZERO),
			"leader": bool(r.get("leader", false)), "downed": bool(s.get("downed")),
			"surrendered": bool(s.get("surrendered")), "supp": float(s.get("suppression")),
			"aiming": bool(r.get("aiming", false)), "moved": bool(r.get("moved", false))})
	var aid_on := bool(_cfg("inf_aidchain", true))
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		var pos: Vector3 = r.get("pos", Vector3.ZERO)
		var team := int(r.get("team", 0))
		var leader10 := 0
		var leader8 := 0
		var friend10 := 0
		var enemy8 := 0
		var enemy12 := 0
		var enemy15 := 0
		var enemy30 := 0
		var exec_cand := 0
		var exec_best := RP_EXEC_RANGE
		var buddy := false
		for e in entries:
			if int(e["id"]) == id:
				continue
			_pf_spatial_pair_checks += 1
			var d: float = pos.distance_to(e["pos"])
			if int(e["team"]) == team:
				if d <= 10.0:
					friend10 += 1
					if bool(e["leader"]):
						leader10 += 1
				if d <= 8.0 and bool(e["leader"]):
					leader8 += 1
				if aid_on and not buddy:
					_pf_buddy_pair_checks += 1
					if d <= AID_BUDDY_R and not bool(e["downed"]) and not bool(e["surrendered"]) \
					and float(e["supp"]) < 0.25 and not bool(e["aiming"]) and not bool(e["moved"]):
						buddy = true
			else:
				if d <= 8.0:
					enemy8 += 1
				if d <= 12.0:
					enemy12 += 1
				if d <= 15.0:
					enemy15 += 1
				if d <= 30.0:
					enemy30 += 1
				if bool(e["downed"]) and d <= RP_EXEC_RANGE:
					if d < exec_best - 0.000001 or (absf(d - exec_best) <= 0.000001 and (exec_cand == 0 or int(e["id"]) < exec_cand)):
						exec_best = d
						exec_cand = int(e["id"])
		r["leader10"] = leader10
		r["leader8"] = leader8
		r["friend10"] = friend10
		r["enemy8"] = enemy8
		r["enemy12"] = enemy12
		r["enemy15"] = enemy15
		r["enemy30"] = enemy30
		r["exec_cand"] = exec_cand
		r["buddy"] = buddy
		if _sol_p.has(id):
			var pb = _sol_p[id]
			if pb is Dictionary:
				(pb as Dictionary)["buddy"] = buddy
		var scav_cand := 0
		var scav_best := RP_SCAV_RANGE
		for c in corpses:
			if int(c["team"]) != team or _rp_looted.has(int(c["id"])):
				continue
			_pf_spatial_pair_checks += 1
			var dc: float = pos.distance_to(c["pos"])
			if dc <= RP_SCAV_RANGE:
				if dc < scav_best - 0.000001 or (absf(dc - scav_best) <= 0.000001 and (scav_cand == 0 or int(c["id"]) < scav_cand)):
					scav_best = dc
					scav_cand = int(c["id"])
		r["scav_cand"] = scav_cand
	_rp_spatial_stress(living, step, hard)

func _rp_tick_all(soldiers: Array, dt: float) -> void:
	if not _rp_sim_enabled():
		if not _rp.is_empty() and not _mp_is_client():
			_rp_clear_all()
		return
	var hard := _difficulty == "硬核"
	_rp_clock += dt
	var living: Array = []
	var corpses: Array = []
	var new_deaths: Array = []
	var seen := {}
	for s in soldiers:
		if s == null or not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		seen[id] = true
		var r: Dictionary = _rp_ensure(id, s)
		var pos := _rp_pos(s)
		var dead := bool(s.get("dead"))
		var was := bool(_rp_prev.get(id, false))
		if dead:
			if was and not bool(r.get("death_done", false)):
				r["death_done"] = true
				new_deaths.append({"s": s, "id": id, "pos": pos, "team": int(r.get("team", 0)),
					"leader": bool(r.get("leader", false))})
			_rp_prev[id] = false
			r["team"] = int(s.get("team"))
			r["cls"] = _soldier_class(s)
			corpses.append({"id": id, "pos": pos, "team": int(s.get("team")), "cls": int(r["cls"])})
			continue
		_rp_prev[id] = true
		r["team"] = int(s.get("team"))
		r["cls"] = _soldier_class(s)
		r["leader"] = bool(s.get("is_leader"))
		r["pos"] = pos
		var sq0 = _morale_squad_of(s)
		r["squad"] = sq0.get_instance_id() if sq0 != null else 0
		if not bool(r.get("rank_init", false)):
			r["rank_init"] = true
			var rg = s.get("_rifle_grade")
			if rg is int or rg is float:
				var gi := int(rg)
				if gi >= 2:
					r["xp"] = maxf(float(r.get("xp", 0.0)), 80.0)
				elif gi == 1:
					r["xp"] = maxf(float(r.get("xp", 0.0)), 30.0)
		var dn := bool(s.get("downed"))
		if dn and not bool(r.get("downed", false)):
			r["downed"] = true
			r["stabilized"] = false
			r["selfstab_used"] = false
			r["stab_t"] = 0.0
			r["no_dmg_t"] = 0.0
			r["calm_t"] = 0.0
			if bool(_cfg("inf_psych", true)):
				r["stress"] = clampf(float(r.get("stress", 0.0)) + 15.0 * _rp_stress_mult(r, hard, int(r.get("leader10", 0)) > 0), 0.0, 100.0)
			_rp_scream(s, id, r, pos, soldiers)
			_rp_credit_down(s, r, soldiers)
		elif not dn and bool(r.get("downed", false)):
			# 被救起：原版/医疗兵把 downed 清掉
			r["downed"] = false
			r["stabilized"] = false
			r["aid_t"] = 0.0
			r["stab_t"] = 0.0
			_rp_add_xp(r, 5.0)
			_stats["revived"] = int(_stats.get("revived", 0)) + 1
		elif not dn:
			r["downed"] = false
		living.append(s)
	# 清理已离场士兵的状态，避免字典随对局无限增长
	for rid in _rp.keys():
		if not seen.has(rid):
			_rp.erase(rid)
			_rp_prev.erase(rid)
	# 阵亡事件：惨叫 + 附近友军/班长阵亡压力
	for d in new_deaths:
		var ds = d["s"]
		var dr: Dictionary = _rp[d["id"]]
		_rp_scream(ds, int(d["id"]), dr, d["pos"], soldiers)
		var attacker := int(dr.get("last_attacker", 0))
		if attacker != 0 and str(dr.get("death_cause", "")) != "处决":
			var ar = _rp.get(attacker, null)
			if ar is Dictionary:
				_rp_add_xp(ar, 10.0)
		var dteam := int(d["team"])
		var dpos: Vector3 = d["pos"]
		if not bool(_cfg("inf_psych", true)):
			continue
		for f in living:
			if int(f.get("team")) != dteam:
				continue
			var fr: Dictionary = _rp[f.get_instance_id()]
			if float(fr.get("death_cd", 0.0)) > 0.0:
				continue
			var dist: float = _rp_pos(f).distance_to(dpos)
			var add := 0.0
			if dist <= 8.0:
				add += 18.0
			if bool(d["leader"]) and dist <= 12.0:
				add += 25.0
			if add > 0.0:
				fr["stress"] = clampf(float(fr.get("stress", 0.0)) + add * _rp_stress_mult(fr, hard, int(fr.get("leader10", 0)) > 0), 0.0, 100.0)
				fr["death_cd"] = 3.0
				fr["death_t"] = 0.0
				fr["calm_t"] = 0.0
				# v2.7.0：同小队阵亡后 20 秒低落（仅记录状态，供面板提示，不额外刷屏）
				if dist <= 8.0:
					fr["grief_t"] = maxf(float(fr.get("grief_t", 0.0)), MORALE_GRIEF_S)
	# 压力/空间扫描：0.25s 节流
	_rp_stress_acc += dt
	var spatial_step := 0.0
	if _rp_stress_acc >= 0.25:
		spatial_step = _rp_stress_acc
		_rp_stress_acc = 0.0
		_rp_spatial(living, corpses, spatial_step, hard)
	# v2.7.0：小队/全队士气 1 秒更新（含恐慌链/指挥通信/最后抵抗/轻量 focus）
	if bool(_cfg("inf_morale", true)) and bool(_cfg("inf_psych", true)):
		_morale_acc += dt
		if _morale_acc >= MORALE_TICK_S:
			_morale_acc = 0.0
			_morale_update(soldiers)
	_panic_prune_t -= dt
	if _panic_prune_t <= 0.0:
		_panic_prune_t = 5.0
		for pk in _panic_src_cd.keys():
			if float(_panic_src_cd[pk]) <= _rp_clock:
				_panic_src_cd.erase(pk)
		for gk in _panic_group.keys():
			if float((_panic_group[gk] as Dictionary).get("until", 0.0)) <= _rp_clock:
				_panic_group.erase(gk)
		for ck in _panic_group_cd.keys():
			if float(_panic_group_cd[ck]) <= _rp_clock:
				_panic_group_cd.erase(ck)
	# 烟尘区：6 秒；区内士兵瞄准散布 ×1.2、每秒 suppression +0.1
	for i in range(_rp_dust.size() - 1, -1, -1):
		var dz: Dictionary = _rp_dust[i]
		dz["t"] = float(dz.get("t", 0.0)) - dt
		if float(dz["t"]) <= 0.0:
			_rp_dust.remove_at(i)
	for s in living:
		var id: int = s.get_instance_id()
		var r: Dictionary = _rp[id]
		var pos: Vector3 = r.get("pos", Vector3.ZERO)
		var in_dust := false
		for dz in _rp_dust:
			if pos.distance_to(dz["at"]) <= float(dz.get("r", RP_DUST_R)):
				in_dust = true
				break
		if in_dust:
			r["dust_t"] = 0.2
			s.set("suppression", minf(1.0, float(s.get("suppression")) + 0.1 * dt))
		else:
			r["dust_t"] = maxf(0.0, float(r.get("dust_t", 0.0)) - dt)
	# 逐兵状态
	for s in living:
		_rp_tick_one(s, living, soldiers, hard, dt)
	# 瞄准散布统一刷新（压力/烟尘/臂伤/压制/疼痛/休克/骨折/器官）
	for s in living:
		var id2: int = s.get_instance_id()
		var r2: Dictionary = _rp[id2]
		var mult := _rp_aim_mult(r2)
		var p2 = _sol_p.get(id2, null)
		var dirty := absf(mult - float(r2.get("aim_m", 1.0))) > 0.0001
		if dirty:
			r2["aim_m"] = mult
			if mult != 1.0:
				_rp_ensure_p(s, id2)
		if dirty or (p2 is Dictionary and not (p2 as Dictionary).is_empty()):
			_rp_refresh_aim(s, id2)


const RP_FAKE_MIN_HOLD := 1.5     # v2.4.5：装死最短保持时间，避免 90 阈值附近刚趴下就被拉起


func _rp_is_prone(s) -> bool:
	if s == null or not is_instance_valid(s):
		return false
	if s.has_method("is_prone"):
		return bool(s.call("is_prone"))
	var pr = s.get("prone")
	if pr == null:
		return false
	if pr is bool:
		return bool(pr)
	return true


func _rp_posture_locked(s) -> bool:
	# v2.4.5：前哨驻军 / 被原版挂起（brain.suspended）的步兵由原版前哨调度控制姿态与瞄准，
	# 模组的 go_prone / get_up_from_prone / stop_aiming 一律跳过，避免与驻军/玻璃/炮位动作互相拉扯。
	if s == null or not is_instance_valid(s):
		return true
	if bool(s.get("glassing")):
		return true
	var b = s.get("brain")
	if b != null and is_instance_valid(b):
		if bool(b.get("suspended", false)):
			return true
		if b.has_method("garrisoned") and bool(b.call("garrisoned")):
			return true
		var sq = b.get("squad")
		if sq != null and is_instance_valid(sq):
			if sq.has_meta("op_garrison") or sq.has_meta("op_unit"):
				return true
	var sq2 = s.get("squad")
	if sq2 != null and is_instance_valid(sq2):
		if sq2.has_meta("op_garrison") or sq2.has_meta("op_unit"):
			return true
	return false


func _rp_tick_one(s, living: Array, soldiers: Array, hard: bool, dt: float) -> void:
	var id: int = s.get_instance_id()
	var r: Dictionary = _rp[id]
	var p: Dictionary = _sol_p.get(id, {})
	var pos: Vector3 = r.get("pos", _rp_pos(s))
	r["death_cd"] = maxf(0.0, float(r.get("death_cd", 0.0)) - dt)
	r["scream_cd"] = maxf(0.0, float(r.get("scream_cd", 0.0)) - dt)
	r["exec_cd"] = maxf(0.0, float(r.get("exec_cd", 0.0)) - dt)
	r["exec_by_t"] = maxf(0.0, float(r.get("exec_by_t", 0.0)) - dt)
	if float(r.get("search_t", 0.0)) > 0.0:
		r["search_t"] = maxf(0.0, float(r["search_t"]) - dt)
	var hp := float(s.get("hp"))
	var last_hp := float(r.get("last_hp", hp))
	var hurt := hp < last_hp - 0.5
	r["last_hp"] = hp
	if hurt:
		r["no_dmg_t"] = 0.0
		r["aid_t"] = 0.0
		r["stab_t"] = 0.0
		r["exec_target"] = 0
		r["exec_t"] = 0.0
	else:
		r["no_dmg_t"] = float(r.get("no_dmg_t", 0.0)) + dt
	var prev_pos: Vector3 = r.get("last_pos", pos)
	var moved := pos.distance_to(prev_pos) > 0.06
	var vel = s.get("_planar_velocity")
	if vel is Vector3 and (vel as Vector3).length() > 0.15:
		moved = true
	r["last_pos"] = pos
	var aiming := bool(s.get("aiming"))
	r["moved"] = moved
	r["aiming"] = aiming
	var downed := bool(s.get("downed"))
	var suppressed := float(s.get("suppression")) >= 0.25
	var being_healed := bool(s.get("being_healed"))
	var executing := int(r.get("exec_target", 0)) != 0
	var being_executed := float(r.get("exec_by_t", 0.0)) > 0.0
	var selfaid_on := bool(_cfg("inf_selfaid", true))
	var psych_on := bool(_cfg("inf_psych", true))
	# v2.6.0：koh1 激活时让位清醒自救/倒地自稳/流血死亡窗口/爬行限速（不写 bleed/downed_t）
	var koh_ov := _koh_overlap()
	var trauma_on := _trauma_on()
	var morale_on := _morale_on()
	# v2.7.0：低落计时衰减；同小队崩溃连锁（20m 内进入 ≥90 的队友，每秒 +1.5 压力，15 秒）
	r["grief_t"] = maxf(0.0, float(r.get("grief_t", 0.0)) - dt)
	if morale_on:
		var sqp = _morale_squad_of(s)
		if sqp != null:
			var g = _panic_group.get(sqp.get_instance_id(), null)
			if g is Dictionary and float((g as Dictionary).get("until", 0.0)) > _rp_clock \
			and ((g as Dictionary).get("ids", []) as Array).has(id):
				r["stress"] = clampf(float(r.get("stress", 0.0)) + MORALE_PANIC_RATE * dt * _rp_stress_mult(r, hard, int(r.get("leader10", 0)) > 0), 0.0, 100.0)
				r["calm_t"] = 0.0
	# ---- 处决：1.5m 内倒地敌人，2.5s；处决者受击/目标被救起/离开范围中断 ----
	# v2.6.0：koh1 显示目标已在医疗/后送流程（被治疗/搬运/收治）时不抢杀，交给 koh1 处理
	if selfaid_on and not downed and not bool(s.get("surrendered")) and float(r.get("exec_cd", 0.0)) <= 0.0:
		var cand := int(r.get("exec_cand", 0))
		var keep := false
		if cand != 0 and not hurt:
			var tgt = instance_from_id(cand)
			if tgt != null and is_instance_valid(tgt) and not bool(tgt.get("dead")) and bool(tgt.get("downed")) \
			and int(tgt.get("team")) != int(r.get("team", 0)) and _rp_pos(tgt).distance_to(pos) <= RP_EXEC_RANGE \
			and not _koh_med_flow(tgt, cand):
				keep = true
				if int(r.get("exec_target", 0)) != cand:
					r["exec_target"] = cand
					r["exec_t"] = 0.0
				r["exec_t"] = float(r.get("exec_t", 0.0)) + dt
				var tr: Dictionary = _rp_ensure(cand, tgt)
				tr["exec_by"] = id
				tr["exec_by_t"] = 0.25
				if float(r["exec_t"]) >= RP_EXEC_TIME - 0.0001:
					r["exec_target"] = 0
					r["exec_t"] = 0.0
					r["exec_cd"] = 1.0
					tr["death_cause"] = "处决"
					tr["last_attacker"] = id
					_rp_add_xp(r, 10.0)
					_stats["executed"] = int(_stats.get("executed", 0)) + 1
					if not bool(tgt.get("dead")):
						tgt.call("_die")
					being_executed = false
		if not keep:
			r["exec_target"] = 0
			r["exec_t"] = 0.0
	executing = int(r.get("exec_target", 0)) != 0
	# ---- 清醒自救：止血 8/10s，移动/开火暂停，被击中清零；v2.7.0：疼痛/休克/挤压伤/战友协助 ----
	# v2.8.0：战友协助由 _rp_spatial 网格同轮写入 p["buddy"]（0.25s 粒度），热路径不再全量扫描
	var bleeding := float(p.get("bleed", 0.0)) > 0.0
	if selfaid_on and not koh_ov and not downed and bleeding and not being_healed and not suppressed and not executing \
	and not (trauma_on and bool(p.get("shock_lock", false))):
		if not moved and not aiming:
			r["aid_t"] = float(r.get("aid_t", 0.0)) + dt
			if float(r["aid_t"]) >= _rp_selfaid_time(r, hard, p) - 0.0001:
				p["bleed"] = 0.0
				if trauma_on:
					p["pain"] = maxf(0.0, float(p.get("pain", 0.0)) - TR_PAIN_SELFAID_RELIEF)
					if _trauma_real_on():
						p["untreated_t"] = 0.0
				_sol_p[id] = p
				r["aid_t"] = 0.0
				_rp_add_xp(r, 3.0)
				_stats["selfaid"] = int(_stats.get("selfaid", 0)) + 1
		# moved/aiming：暂停，保留进度
	elif not downed:
		r["aid_t"] = 0.0
	# ---- 倒地自稳：15/18s；不移动、5s 未受伤、12m 无敌人；被击中清零；每次失能最多一次 ----
	if downed and not bool(s.get("dead")) and selfaid_on and not koh_ov:
		if not bool(r.get("stabilized", false)) and not bool(r.get("selfstab_used", false)) and not being_healed \
		and not being_executed and not moved and float(r.get("no_dmg_t", 0.0)) >= 5.0 and int(r.get("enemy12", 0)) == 0:
			r["stab_t"] = float(r.get("stab_t", 0.0)) + dt
			if float(r["stab_t"]) >= _rp_stab_time(r, hard) - 0.0001:
				r["stabilized"] = true
				r["selfstab_used"] = true
				r["stab_t"] = 0.0
				if p.is_empty():
					p = _rp_ensure_p(s, id)
				p["bleed"] = 0.0
				_sol_p[id] = p
				s.set("downed_t", 0.0)
				_stats["stabilized"] = int(_stats.get("stabilized", 0)) + 1
		else:
			r["stab_t"] = 0.0
		if bool(r.get("stabilized", false)):
			# 已自稳：阻止原版 104s 倒地死亡计时继续走（单一计时仍为原版 downed_t）
			s.set("downed_t", 0.0)
		elif not being_healed:
			var cap := RP_DOWN_DEATH_HARD if hard else RP_DOWN_DEATH_BAL
			if float(s.get("downed_t")) >= cap:
				r["death_cause"] = "失血"
				_stats["bledout"] = int(_stats.get("bledout", 0)) + 1
				s.call("_die")
		# 爬行限速：正常步行 35%（精英 40%）；禁止开火
		if bool(s.get("crawling")):
			var crawl_cap := RP_WALK_SPEED * (RP_CRAWL_ELITE if _rp_tier(r) >= 2 else RP_CRAWL_BAL)
			if trauma_on and not p.is_empty():
				crawl_cap *= float(p.get("perf_body", 1.0))
			var allowed := crawl_cap * dt
			var prev: Vector3 = prev_pos
			var dv := pos - prev
			dv.y = 0.0
			if dv.length() > allowed and allowed > 0.0:
				var np := prev + dv.normalized() * allowed
				np.y = pos.y
				if s is Node3D:
					(s as Node3D).global_position = np
				r["pos"] = np
				r["last_pos"] = np
			if bool(s.get("aiming")) and not _rp_posture_locked(s):
				s.call("stop_aiming")
	# ---- 压力阈值行为：50/75 瞄准散布；≥90 崩溃 3 秒 ----
	# v2.6.0：koh1 已接管（倒地/失能/医疗后送）的单位不再由 Realism+ 投降/装死抢控制
	var stress := float(r.get("stress", 0.0))
	var thr := _rp_surrender_threshold(r) if morale_on else 90.0
	var ls_hold := _morale_last_stand(r)
	if psych_on and stress >= thr and not bool(s.get("surrendered")) and float(r.get("faked", 0.0)) <= 0.0 \
	and not _koh_taken(s, id):
		r["brk_t"] = float(r.get("brk_t", 0.0)) + dt
		if float(r["brk_t"]) >= 3.0 - 0.0001:
			r["brk_t"] = 0.0
			if int(r.get("enemy8", 0)) > 0 and int(r.get("leader8", 0)) == 0 and not ls_hold:
				if not bool(s.get("surrendered")):
					s.call("surrender_now")
					r["surrendered"] = true
					_stats["surrendered"] = int(_stats.get("surrendered", 0)) + 1
					_rp_on_surrender(s, id, r, living, hard)
			elif int(r.get("enemy8", 0)) == 0:
				if not bool(r.get("faked_used", false)):
					r["faked_used"] = true
					if _rp_posture_locked(s):
						# 前哨驻军/suspended：不施加任何姿态指令，也不计入装死统计
						pass
					else:
						var ok := false
						var forced_prone := false
						if _rp_is_prone(s):
							# 已倒地/趴着：不重复 go_prone，也不在计时结束时抢占起立
							ok = true
						elif s.has_method("go_prone"):
							var res = s.call("go_prone", 1.0, Vector3.ZERO)
							ok = bool(res) if res is bool else true
							forced_prone = ok and _rp_is_prone(s)
						if ok:
							r["faked"] = 6.0
							r["faked_prone"] = forced_prone
							r["fake_hold"] = 0.0
						else:
							if s.has_method("stop_aiming"):
								s.call("stop_aiming")
							r["faked"] = 4.0
							r["faked_prone"] = false
							r["fake_hold"] = 0.0
						_stats["faked"] = int(_stats.get("faked", 0)) + 1
	else:
		r["brk_t"] = 0.0
	if not psych_on:
		r["faked"] = 0.0
	if float(r.get("faked", 0.0)) > 0.0:
		r["faked"] = float(r["faked"]) - dt
		r["fake_hold"] = float(r.get("fake_hold", 0.0)) + dt
		if bool(s.get("aiming")):
			if not _rp_posture_locked(s) and s.has_method("stop_aiming"):
				s.call("stop_aiming")
		if float(r["faked"]) <= 0.0:
			if bool(r.get("faked_prone", false)):
				# 状态检查 + 最短保持：只有仍处于我们施加的趴下状态、且保持足够久才拉起；
				# 中途被前哨/原版改姿态（suspended/garrisoned）时只清标志不抢姿态。
				if float(r.get("fake_hold", 0.0)) >= RP_FAKE_MIN_HOLD - 0.0001:
					if not _rp_posture_locked(s) and _rp_is_prone(s) and s.has_method("get_up_from_prone"):
						s.call("get_up_from_prone", 1.0, false)
					r["faked_prone"] = false
					r["fake_hold"] = 0.0
				else:
					r["faked"] = maxf(0.05, RP_FAKE_MIN_HOLD - float(r.get("fake_hold", 0.0)))
			else:
				r["fake_hold"] = 0.0
	# v2.7.0：压力 ≥90 跳变触发同小队崩溃连锁（20m 内队友 15 秒 +1.5/s，冷却 30 秒）
	if morale_on:
		var st_now := float(r.get("stress", 0.0))
		if st_now >= MORALE_PANIC_STRESS and not bool(r.get("panic_hi", false)):
			r["panic_hi"] = true
			_rp_trigger_panic_group(s, id, r, living)
		elif st_now < 75.0:
			r["panic_hi"] = false
	# ---- 搜刮：同阵营尸体 2m、15m 内无敌人、未被压制、未移动/开火，1.5s ----
	if bool(_cfg("inf_scavenge", true)) and not downed and not suppressed and not moved and not aiming and not being_healed and not executing \
	and int(r.get("enemy15", 0)) == 0 and float(r.get("faked", 0.0)) <= 0.0:
		var cand2 := int(r.get("scav_cand", 0))
		if cand2 != 0 and not _rp_looted.has(cand2):
			if int(r.get("scav_target", 0)) != cand2:
				r["scav_target"] = cand2
				r["scav_t"] = 0.0
			r["scav_t"] = float(r.get("scav_t", 0.0)) + dt
			if float(r["scav_t"]) >= RP_SCAV_TIME - 0.0001:
				_rp_do_loot(s, r, cand2)
				r["scav_t"] = 0.0
				r["scav_target"] = 0
		else:
			r["scav_target"] = 0
			r["scav_t"] = 0.0


func _sol_effects(s, id: int, dmg: float) -> void:
	if dmg <= 0.0 or _difficulty == "原版" or not bool(_cfg("parts_inf", true)):
		return
	var ov := _koh_overlap()
	var p: Dictionary = _sol_p.get(id, {})
	if p.is_empty():
		p = {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6,
			"aim0": null if ov else float(s.get("aim_spread")),
			"limp0": null if ov else float(s.get("hit_limp"))}
	# 爆炸压制：高单发伤害视为近失弹；掩体系数取原版 blast_shelter（战壕/挖掘/遮挡，层叠取更有利）
	if bool(_cfg("inf_blast", true)) and dmg >= 40.0:
		var cf := _rp_cover_factor(s)
		if cf > 0.0:
			p["sup"] = maxf(float(p.get("sup", 0.0)), 3.0 * cf)
			p["sup_k"] = 1.0 + 0.6 * cf
			s.set("suppression", minf(1.0, float(s.get("suppression")) + 0.35 * cf))
	if ov:
		# v2.6.0：koh1 激活时禁用 55% 随机部位判定与躯干流血，不写 hit_limp/stagger_t/aim_spread；
		# 只保留纯 suppression（原版属性，不与 koh1 冲突）
		_sol_p[id] = p
		return
	if not _trauma_on():
		# 无 koh1 且 inf_trauma 关闭：保持旧 55% 概率表行为不变（v2.5.1 基线）
		if bool(_cfg("inf_parts", true)) and randf() < 0.55:
			var r := randf()
			if r < 0.30:
				p["leg"] = 25.0
				s.set("hit_limp", 0.38)
			elif r < 0.60:
				p["arm"] = 25.0
				_rp_refresh_aim(s, id)
			elif r < 0.75:
				s.set("stagger", maxf(float(s.get("stagger")), 1.5))
			else:
				_rp_add_bleed(s, id, p)
		_sol_p[id] = p
		_rp_refresh_aim(s, id)
		return
	# ---- v2.7.0 独立物理伤情层（仅 KOH1_ABSENT + inf_trauma）：疼痛/休克/骨折/挤压伤 ----
	_trauma_apply_damage(s, id, p, dmg)
	if bool(_cfg("inf_parts", true)):
		var part := _trauma_pick_part(s)   # 近似命中区域（非真实弹着点）
		match part:
			"leg":
				p["leg"] = 25.0
				s.set("hit_limp", 0.38)
				_trauma_limb_hit(s, id, p, "leg", dmg)
			"arm":
				p["arm"] = 25.0
				_trauma_limb_hit(s, id, p, "arm", dmg)
			"head":
				if _trauma_real_on() and _real_head_kills(randf()):
					_stats["trauma_head"] = int(_stats.get("trauma_head", 0)) + 1
					_trauma_kill(s, id, p, "其他")
					_sol_p[id] = p
					return
				p["head"] = 25.0
				s.set("stagger", maxf(float(s.get("stagger")), 1.5))
			_:
				_rp_add_bleed(s, id, p)
		_trauma_after_part(s, id, p, part, dmg)
	_sol_p[id] = p
	_rp_refresh_aim(s, id)


func _sol_tick(s, id: int, dt: float) -> void:
	var p: Dictionary = _sol_p.get(id, {})
	if p.is_empty():
		return
	if _koh_overlap():
		# v2.6.0：koh1 激活时不推进流血/部位计时，不写 hit_limp/aim_spread，不触发 _go_down
		p["bleed"] = 0.0
		p["leg"] = 0.0
		p["arm"] = 0.0
		p["head"] = 0.0
		p["sup"] = 0.0
		p["bleed_down"] = false
		return
	if _trauma_on():
		var r0 = _rp.get(id, null)
		_trauma_tick_soldier(s, id, p, r0, dt)
		if bool(s.get("dead")):
			return
	if float(p.get("leg", 0.0)) > 0.0:
		p["leg"] = float(p["leg"]) - dt
		if float(p["leg"]) <= 0.0 and p.get("limp0", null) != null:
			s.set("hit_limp", float(p["limp0"]))
	if float(p.get("arm", 0.0)) > 0.0:
		p["arm"] = float(p["arm"]) - dt
		if float(p["arm"]) <= 0.0 and float(p.get("sup", 0.0)) <= 0.0:
			_rp_refresh_aim(s, id)
	if float(p.get("sup", 0.0)) > 0.0:
		p["sup"] = float(p["sup"]) - dt
		if float(p["sup"]) <= 0.0 and float(p.get("arm", 0.0)) <= 0.0:
			p["sup_k"] = 1.6
			_rp_refresh_aim(s, id)
	if float(p.get("bleed", 0.0)) > 0.0:
		if bool(s.get("being_healed")):
			pass
		else:
			p["bleed"] = float(p["bleed"]) - dt
			if float(p["bleed"]) <= 0.0 and not bool(s.get("downed")) and not bool(s.get("dead")):
				s.call("_go_down", null)
				p["bleed_down"] = true
				_stats["bleed"] = int(_stats.get("bleed", 0)) + 1


func _engine_smoke(v) -> void:
	var game = api.get_game()
	if game == null or not game.has_method("spawn_engine_smoke"):
		return
	if randf() < 0.25:
		game.call("spawn_engine_smoke", v.global_position + Vector3(0, 1.2, 0))


func _tick_unstick(v, st: Dictionary, dt: float) -> void:
	if float(st["cool"]) > 0.0:
		st["cool"] = float(st["cool"]) - dt
	if _engine_stopped_st(v, st):
		st["stuck"] = 0.0
		return
	var dest: Vector3 = v.get("dest")
	if bool(v.get("tracks_dead")) or dest == Vector3.INF:
		st["stuck"] = 0.0
		return
	if absf(float(v.get("_speed"))) > 0.12:
		st["stuck"] = 0.0
		return
	st["stuck"] = float(st["stuck"]) + dt
	if float(st["stuck"]) < 5.0 or float(st["cool"]) > 0.0:
		return
	if v.has_method("attacking") and bool(v.call("attacking")):
		st["stuck"] = 0.0
		return
	var fwd: Vector3 = -v.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return
	fwd = fwd.normalized()
	v.call("order_to", v.global_position - fwd * 7.0)
	st["stuck"] = 0.0
	st["cool"] = 15.0
	_stats["unstick"] += 1


# ---------------- 提示 ----------------

func _make_overlay() -> void:
	_label = Label.new()
	_label.visible = false
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-160, 96)
	_label.custom_minimum_size = Vector2(320, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	api.add_overlay(_label)


func _toast(text: String) -> void:
	if _label == null:
		return
	_label.text = text
	_label.visible = true
	_label_t = 2.2


# ---------------- 面板 ----------------

func _toggle_menu() -> void:
	if _menu == null:
		_build_menu()
	_menu.visible = not _menu.visible
	if not _menu.visible:
		_hk_capture = ""
		return
	_refresh_menu()


func _build_menu() -> void:
	_menu = CanvasLayer.new()
	_menu.name = "RealismPanel"
	_menu.layer = 120
	add_child(_menu)
	var root := Control.new()
	root.name = "RealismPanelRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(root)
	# v2.10.2：外框顶部 100、底部留 24、竖向锚到底（限制最大高度，字体放大后不超出屏幕）
	var frame := PanelContainer.new()
	frame.name = "RealismPanelFrame"
	frame.anchor_left = 1.0
	frame.anchor_right = 1.0
	frame.anchor_top = 0.0
	frame.anchor_bottom = 1.0
	frame.offset_left = -560.0
	frame.offset_right = -24.0
	frame.offset_top = 100.0
	frame.offset_bottom = -24.0
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(frame)
	_menu_frame = frame
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	frame.add_child(margin)
	# v2.10.2：唯一外层 ScrollContainer（主面板 + 全部子页共用；横向禁用、纵向自动；不再有内层滚动套滚动）
	var sc := ScrollContainer.new()
	sc.name = "RealismPanelScroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	margin.add_child(sc)
	_menu_sc = sc
	_menu_box = VBoxContainer.new()
	_menu_box.name = "RealismPanelBox"
	_menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_box.add_theme_constant_override("separation", 6)
	sc.add_child(_menu_box)
	_menu.visible = false


func _menu_scroll_max() -> int:
	if _menu_sc == null or not is_instance_valid(_menu_sc):
		return 0
	var vs: VScrollBar = _menu_sc.get_v_scroll_bar()
	if vs == null:
		return 0
	return maxi(0, int(ceil(vs.max_value - vs.page)))


## v2.10.2：面板滚轮步进（面板可见且鼠标在面板矩形内才处理；返回是否已处理）
func _panel_wheel_step(button_index: int, pos: Vector2) -> bool:
	if _menu == null or not is_instance_valid(_menu) or not _menu.visible:
		return false
	if _menu_sc == null or not is_instance_valid(_menu_sc):
		return false
	if button_index != MOUSE_BUTTON_WHEEL_UP and button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return false
	var rect := Rect2()
	if _menu_frame != null and is_instance_valid(_menu_frame):
		rect = _menu_frame.get_global_rect()
	if not rect.has_point(pos):
		return false
	var max_s: int = _menu_scroll_max()
	if max_s > 0:
		var d: int = -1 if button_index == MOUSE_BUTTON_WHEEL_UP else 1
		_menu_sc.scroll_vertical = clampi(_menu_sc.scroll_vertical + d * 48, 0, max_s)
	return true


func _refresh_menu() -> void:
	if _menu_box == null:
		return
	var keep_scroll: int = 0
	if _menu_sc != null and is_instance_valid(_menu_sc):
		keep_scroll = _menu_sc.scroll_vertical
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	if _sub_kind != "":
		_build_sub_view()
	else:
		_build_main_view()
	# v2.10.2：面板重建出的新控件立即套用当前字号/粗细（避免 1.5× 下逐帧放大造成高度跳动）
	if _font_size != null and is_instance_valid(_font_size) and _font_size.has_method("flush_pending"):
		_font_size.call("flush_pending")
	if _font_weight != null and is_instance_valid(_font_weight) and _font_weight.has_method("flush_pending"):
		_font_weight.call("flush_pending")
	if _menu_sc != null and is_instance_valid(_menu_sc):
		# v2.10.2：重建后尽量保留当前滚动位置；布局下一帧稳定后由 _process 再夹紧恢复一次
		_scroll_restore_v = keep_scroll
		_menu_sc.scroll_vertical = keep_scroll


func _build_sub_view() -> void:
	var head := HBoxContainer.new()
	_menu_box.add_child(head)
	var back := Button.new()
	back.text = "‹ 返回"
	back.pressed.connect(func():
		if _sub_kind.begins_with("fac:"):
			_open_sub("custom")
		else:
			_back_to_main()
	)
	head.add_child(back)
	var tl := Label.new()
	tl.text = "自定义数值"
	tl.add_theme_font_size_override("font_size", 18)
	head.add_child(tl)
	# v2.10.2：不再创建内层 ScrollContainer / 固定高度；子页内容直接放进外层滚动容器的 _menu_box（保留 VBox 作为 _sub_box 兼容现有 _build_*）
	var col := VBoxContainer.new()
	col.name = "SubBox"
	col.custom_minimum_size = Vector2(0, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	_menu_box.add_child(col)
	_sub_box = col
	if _sub_kind.begins_with("fac:"):
		_edit_fac = _sub_kind.substr(4)
		tl.text = "自定义数值 · %s" % _fac_label(_edit_fac)
		_build_fac_lists(_edit_fac)
		return
	match _sub_kind:
		"custom":
			tl.text = "自定义数值"
			_edit_fac = ""
			_build_custom_hub()
		"veh":
			tl.text = "载具数值"
			_build_veh_list()
		"inf":
			tl.text = "步兵数值"
			_build_inf_list()
		"preset":
			tl.text = "数值预设"
			_build_preset_list()
		"hotkey":
			tl.text = "热键设置"
			_build_hotkey_list()
		"veh_parts":
			tl.text = "载具部位损伤"
			_build_parts_veh()
		"heli_parts":
			tl.text = "直升机损伤"
			_build_parts_heli()
		"inf_parts":
			tl.text = "步兵设置"
			_build_parts_inf()
		"other":
			tl.text = "其它设置"
			_build_other_settings()


func _back_to_main() -> void:
	_sub_kind = ""
	_edit_fac = ""
	# v2.10.2：主/子页切换回到顶部（同一页面内刷新仍由 _refresh_menu 保留滚动）
	if _menu_sc != null and is_instance_valid(_menu_sc):
		_menu_sc.scroll_vertical = 0
	_scroll_restore_v = 0
	_refresh_menu()


func _build_main_view() -> void:
	var title := Label.new()
	title.text = "拟真强化 · Realism+ v2.10.2"
	title.add_theme_font_size_override("font_size", 20)
	_menu_box.add_child(title)
	var sub := Label.new()
	sub.text = "%s 开关本面板 · %s 切换难度" % [_hk_text(_hk_menu, _hk_menu_alt), _hk_text(_hk_cycle, _hk_cycle_alt)]
	sub.modulate = Color(1, 1, 1, 0.6)
	_menu_box.add_child(sub)
	_menu_box.add_child(HSeparator.new())
	_add_choice_row("难度档位", "difficulty", ["原版", "平衡", "硬核", CUSTOM])
	_add_float_row("载具装甲强度倍率", "armor_scale", 0.1, 1.0, 2.0)
	_add_bool_row("爆炸/炮击致死", "lethal_blast")
	_add_bool_row("小口径失能致死", "lethal_small", true)
	_add_bool_row("战壕射手伤害+34%", "trench_damage")
	_add_bool_row("战壕瞄准加成", "trench_aim")
	_add_bool_row("按单位修正耐久（载具+兵种）", "kind_balance")
	_add_bool_row("乘员细化（内置 Crew）", "crew_refinement")
	_add_bool_row("乘员：允许原版步兵补位", "infantry_refill")
	# v2.10.2：弹种单独开关（备注待平衡）；不改 ammo_auto_ai/ammo_auto_player 行与选弹数据
	_add_bool_row("载具分弹种（待平衡）", "ammo_system")
	_menu_box.add_child(HSeparator.new())
	var b_parts := Button.new()
	b_parts.text = "载具部位损伤…"
	b_parts.pressed.connect(func(): _open_sub("veh_parts"))
	_menu_box.add_child(b_parts)
	var b_heli := Button.new()
	b_heli.text = "直升机损伤…"
	b_heli.pressed.connect(func(): _open_sub("heli_parts"))
	_menu_box.add_child(b_heli)
	var b_infp := Button.new()
	b_infp.text = "步兵设置…"
	b_infp.pressed.connect(func(): _open_sub("inf_parts"))
	_menu_box.add_child(b_infp)
	var b_other := Button.new()
	b_other.text = "其它设置…"
	b_other.pressed.connect(func(): _open_sub("other"))
	_menu_box.add_child(b_other)
	_add_bool_row("反坦克补偿", "at_boost")
	_add_bool_row("AI 载具脱困倒车", "unstick")
	_menu_box.add_child(HSeparator.new())
	var hint := Label.new()
	hint.text = "自定义：按阵营分别改载具/步兵耐久，改完即时生效"
	hint.modulate = Color(1, 1, 1, 0.55)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(380, 0)
	_menu_box.add_child(hint)
	var b_custom := Button.new()
	b_custom.text = "自定义数值（按阵营）…"
	b_custom.pressed.connect(func(): _open_sub("custom"))
	_menu_box.add_child(b_custom)
	var b_pre := Button.new()
	b_pre.text = "数值预设（保存 / 载入）…"
	b_pre.pressed.connect(func(): _open_sub("preset"))
	_menu_box.add_child(b_pre)
	var b_hk := Button.new()
	b_hk.text = "热键设置（%s / %s）…" % [_hk_text(_hk_menu, _hk_menu_alt), _hk_text(_hk_cycle, _hk_cycle_alt)]
	b_hk.pressed.connect(func(): _open_sub("hotkey"))
	_menu_box.add_child(b_hk)
	_menu_box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = "关闭面板"
	close.pressed.connect(func(): _menu.visible = false)
	_menu_box.add_child(close)


func _add_bool_row(text: String, key: String, hard_only: bool = false, host: Node = null) -> void:
	var cb := CheckBox.new()
	var hard := _difficulty == "硬核"
	cb.text = text + ("（仅硬核）" if hard_only and not hard else "")
	cb.tooltip_text = _desc(key)
	cb.button_pressed = bool(_cfg(key, false))
	if hard_only and not hard:
		# 低档位下这项不生效：禁用并说明，避免被当成“UI 坏了”
		cb.disabled = true
		cb.tooltip_text = _desc(key) + "（仅在硬核档生效）"
	cb.toggled.connect(func(on: bool): _set_cfg(key, on))
	var box: Node = host if host != null else _menu_box
	box.add_child(cb)


func _add_choice_row(text: String, key: String, options: Array) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(200, 0)
	row.add_child(lb)
	row.tooltip_text = _desc(key)
	lb.tooltip_text = _desc(key)
	var prev := Button.new()
	prev.text = "◀"
	prev.pressed.connect(func(): _cycle_choice(key, options, -1))
	row.add_child(prev)
	var val := Label.new()
	val.text = str(_cfg(key, options[0]))
	val.custom_minimum_size = Vector2(76, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var nxt := Button.new()
	nxt.text = "▶"
	nxt.pressed.connect(func(): _cycle_choice(key, options, 1))
	row.add_child(nxt)
	_menu_box.add_child(row)


func _cycle_choice(key: String, options: Array, d: int) -> void:
	var cur := str(_cfg(key, options[0]))
	var i := options.find(cur)
	i = (i + d + options.size()) % options.size()
	_set_cfg(key, options[i])
	_refresh_menu()


func _add_float_row(text: String, key: String, step: float, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(200, 0)
	row.add_child(lb)
	row.tooltip_text = _desc(key)
	lb.tooltip_text = _desc(key)
	var minus := Button.new()
	minus.text = "-"
	minus.pressed.connect(func(): _nudge_float(key, -step, lo, hi))
	row.add_child(minus)
	var val := Label.new()
	val.text = "%.1f" % float(_cfg(key, 1.0))
	val.custom_minimum_size = Vector2(60, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var plus := Button.new()
	plus.text = "+"
	plus.pressed.connect(func(): _nudge_float(key, step, lo, hi))
	row.add_child(plus)
	_menu_box.add_child(row)


func _nudge_float(key: String, d: float, lo: float, hi: float) -> void:
	var v := clampf(float(_cfg(key, 1.0)) + d, lo, hi)
	_set_cfg(key, snappedf(v, 0.1))
	_refresh_menu()


# ---------------- 子面板（逐单位数值 / 预设） ----------------

func _open_sub(kind: String) -> void:
	_sub_kind = kind
	# v2.10.2：进入子页回到顶部（同一页面内刷新仍由 _refresh_menu 保留滚动）
	if _menu_sc != null and is_instance_valid(_menu_sc):
		_menu_sc.scroll_vertical = 0
	_scroll_restore_v = 0
	_refresh_menu()


func _refresh_sub() -> void:
	_refresh_menu()


func _build_parts_veh() -> void:
	_add_bool_row("载具部位损伤（总开关）", "modules", false, _sub_box)
	for pair in [["发动机受损", "veh_engine"], ["方向机受损", "veh_lay"],
			["观瞄受损", "veh_optics"], ["负重轮中弹", "veh_gear"],
			["尾部起火", "veh_fire"], ["反应装甲减伤", "veh_era"],
			["故障提示（旧版兼容，已不显示车顶字）", "mod_notify"]]:
		_add_bool_row(String(pair[0]), String(pair[1]), false, _sub_box)
	var tip := Label.new()
	tip.text = "总开关关闭后所有载具部位效果停止；单项关闭会立即清掉该项已触发的状态。"
	tip.modulate = Color(1, 1, 1, 0.55)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_box.add_child(tip)


func _build_parts_heli() -> void:
	_add_bool_row("直升机损伤（总开关）", "parts_heli", false, _sub_box)
	for pair in [["尾桨受损（9 秒迫降）", "heli_tail"], ["主旋翼受损（爬升被压）", "heli_rotor"],
			["发动机起火（15 秒坠毁）", "heli_fire"], ["挂架失效（火箭无法补充）", "heli_rack"]]:
		_add_bool_row(String(pair[0]), String(pair[1]), false, _sub_box)
	var tip := Label.new()
	tip.text = "独立总开关；关闭后不再触发，并清掉已存在的尾桨/起火/旋翼状态。"
	tip.modulate = Color(1, 1, 1, 0.55)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_box.add_child(tip)


func _build_parts_inf() -> void:
	_add_bool_row("步兵设置（总开关）", "parts_inf", false, _sub_box)
	for pair in [["部位损伤（腿/臂/头/躯干）", "inf_parts"], ["冲击波 / 掩体 / 烟尘（近失弹）", "inf_blast"],
			["自救 / 失能 / 爬行 / 处决", "inf_selfaid"], ["压力 / 心理（投降 / 装死）", "inf_psych"],
			["独立物理伤情（疼痛/休克/骨折/挤压伤）", "inf_trauma"], ["真实创伤（可选高致死档，默认关）", "inf_trauma_real"],
			["急救链（战友协助 / 分诊）", "inf_aidchain"], ["小队 / 全队士气与恐慌链", "inf_morale"],
			["指挥通信（失联 / 目标聚焦）", "inf_command"],
			["老兵成长", "inf_veteran"], ["搜刮尸体", "inf_scavenge"], ["惨叫警戒", "inf_scream"]]:
		_add_bool_row(String(pair[0]), String(pair[1]), false, _sub_box)
	var tip := Label.new()
	tip.text = "独立总开关；关闭后立即清除全部已触发的步兵效果；原版难度下整套不生效。"
	tip.modulate = Color(1, 1, 1, 0.55)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_box.add_child(tip)


## v2.10.1：“其它设置”子页——界面字体大小倍率（0.8–1.5×，默认 1.0，纯客户端视觉设置）
func _build_other_settings() -> void:
	# v2.10.2：每个设置行只显示一次标题（去掉 v2.10.1 顶部重复的同名提示 Label）；说明只放 tooltip 与底部说明
	var row := HBoxContainer.new()
	row.tooltip_text = _desc("ui_font_scale")
	var lb := Label.new()
	lb.text = "界面字体大小倍率（0.8–1.5×）"
	lb.custom_minimum_size = Vector2(260, 0)
	lb.tooltip_text = _desc("ui_font_scale")
	row.add_child(lb)
	var minus := Button.new()
	minus.text = "-"
	minus.tooltip_text = "减小 0.05×（最小 0.8×）"
	minus.pressed.connect(func(): _nudge_font_scale(-0.05))
	row.add_child(minus)
	var val := Label.new()
	val.name = "FontScaleValue"
	val.text = "%.2f×" % float(_cfg("ui_font_scale", 1.0))
	val.custom_minimum_size = Vector2(72, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var plus := Button.new()
	plus.text = "+"
	plus.tooltip_text = "增大 0.05×（最大 1.5×）"
	plus.pressed.connect(func(): _nudge_font_scale(0.05))
	row.add_child(plus)
	_sub_box.add_child(row)
	var reset := Button.new()
	reset.name = "FontScaleReset"
	reset.text = "恢复默认（1.0）"
	reset.tooltip_text = _desc("ui_font_scale")
	reset.pressed.connect(func(): _set_font_scale_value(1.0))
	_sub_box.add_child(reset)
	# v2.10.2：界面字体粗细行（标题只显示一次；说明放 tooltip/底部说明）
	var row2 := HBoxContainer.new()
	row2.tooltip_text = _desc("ui_font_weight")
	var lb2 := Label.new()
	lb2.text = "界面字体粗细（额外字重，0=原字重）"
	lb2.custom_minimum_size = Vector2(260, 0)
	lb2.tooltip_text = _desc("ui_font_weight")
	row2.add_child(lb2)
	var minus2 := Button.new()
	minus2.text = "-"
	minus2.tooltip_text = "减小 0.05（最小 -0.25）"
	minus2.pressed.connect(func(): _nudge_font_weight(-0.05))
	row2.add_child(minus2)
	var val2 := Label.new()
	val2.name = "FontWeightValue"
	val2.text = "%.2f" % float(_cfg("ui_font_weight", 0.75))
	val2.custom_minimum_size = Vector2(72, 0)
	val2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row2.add_child(val2)
	var plus2 := Button.new()
	plus2.text = "+"
	plus2.tooltip_text = "增大 0.05（最大 1.5）"
	plus2.pressed.connect(func(): _nudge_font_weight(0.05))
	row2.add_child(plus2)
	_sub_box.add_child(row2)
	var reset2 := Button.new()
	reset2.name = "FontWeightReset"
	reset2.text = "恢复默认（0.75）"
	reset2.tooltip_text = _desc("ui_font_weight")
	reset2.pressed.connect(func(): _set_font_weight_value(0.75))
	_sub_box.add_child(reset2)
	var note := Label.new()
	note.text = "默认：字号 1.0、粗细 0.75；调整后立即生效；仅影响界面文字（不改 3D 标记与单位兵牌）；纯客户端视觉设置，不参与联机同步（各客户端可不同）。粗细 0=原字重、负数变细；与独立“中文字体粗细”模组二选一，或把本模组粗细设为 0。"
	note.modulate = Color(1, 1, 1, 0.55)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	_sub_box.add_child(note)


func _font_scale_clamped(v: float) -> float:
	return snappedf(clampf(v, 0.8, 1.5), 0.05)


func _nudge_font_scale(d: float) -> void:
	_set_font_scale_value(float(_cfg("ui_font_scale", 1.0)) + d)


func _set_font_scale_value(v: float) -> void:
	var nv: float = _font_scale_clamped(v)
	_set_cfg("ui_font_scale", nv)
	_cb_font_scale(nv)
	_refresh_sub()


func _font_weight_clamped(v: float) -> float:
	return snappedf(clampf(v, -0.25, 1.5), 0.05)


func _nudge_font_weight(d: float) -> void:
	_set_font_weight_value(float(_cfg("ui_font_weight", 0.75)) + d)


func _set_font_weight_value(v: float) -> void:
	var nv: float = _font_weight_clamped(v)
	_set_cfg("ui_font_weight", nv)
	_cb_font_weight(nv)
	_refresh_sub()


func _fac_selector(table: String) -> Control:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = "阵营："
	lb.custom_minimum_size = Vector2(60, 0)
	row.add_child(lb)
	var opts := [["", "全部"], ["blue", "蓝方"], ["red", "红方"], ["rebels", "叛军"]]
	for o in opts:
		var b := Button.new()
		b.text = String(o[1])
		b.disabled = _edit_fac == String(o[0])
		b.pressed.connect(func():
			_edit_fac = String(o[0])
			_refresh_sub()
		)
		row.add_child(b)
	var hint := Label.new()
	hint.text = "（选中某阵营后，这里改的系数只对该阵营生效）"
	hint.modulate = Color(1, 1, 1, 0.5)
	row.add_child(hint)
	return row


func _build_veh_list() -> void:
	_sub_box.add_child(_fac_selector("veh"))
	var tip := Label.new()
	tip.text = "载具耐久系数（×原版血量）｜当前档位：%s｜%s" % [_difficulty, _fac_label(_edit_fac)]
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	for k in _veh_kinds():
		_add_value_row(int(k), "veh", VEH_STEP)
	var bar := HBoxContainer.new()
	var reset := Button.new()
	reset.text = "恢复本阵营默认" if _edit_fac != "" else "全部恢复默认"
	reset.pressed.connect(_reset_custom_values)
	bar.add_child(reset)
	_sub_box.add_child(bar)


func _build_inf_list() -> void:
	_sub_box.add_child(_fac_selector("inf"))
	var tip := Label.new()
	tip.text = "步兵血量系数（100 血 × 系数）｜当前档位：%s｜%s" % [_difficulty, _fac_label(_edit_fac)]
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	for k in _inf_kinds():
		_add_value_row(int(k), "inf", INF_STEP)
	var bar := HBoxContainer.new()
	var reset := Button.new()
	reset.text = "全部恢复默认"
	reset.pressed.connect(_reset_custom_values)
	bar.add_child(reset)
	_sub_box.add_child(bar)


func _build_custom_hub() -> void:
	var tip := Label.new()
	tip.text = "选择阵营，分别编辑该阵营的载具耐久与步兵血量系数。未改动的项沿用基础默认值。"
	tip.modulate = Color(1, 1, 1, 0.65)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(380, 0)
	_sub_box.add_child(tip)
	for fac_id in ["blue", "red", "rebels"]:
		var b := Button.new()
		b.text = _fac_label(fac_id) + " …"
		b.pressed.connect(_open_sub.bind("fac:" + fac_id))
		_sub_box.add_child(b)
	var note := Label.new()
	note.text = "每个阵营窗口包含载具与步兵两组系数；修改只对该阵营生效。"
	note.modulate = Color(1, 1, 1, 0.5)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	_sub_box.add_child(note)


func _build_fac_lists(fac: String) -> void:
	var info := Label.new()
	info.text = "阵营：%s｜当前档位：%s" % [_fac_label(fac), _difficulty]
	info.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(info)
	var note := Label.new()
	note.text = "未改动的项沿用基础默认值；这里改的系数只对本阵营生效。"
	note.modulate = Color(1, 1, 1, 0.5)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	_sub_box.add_child(note)
	var vh := Label.new()
	vh.text = "载具耐久系数（×原版血量）"
	vh.add_theme_font_size_override("font_size", 16)
	_sub_box.add_child(vh)
	for k in _veh_kinds():
		_add_value_row(int(k), "veh", VEH_STEP)
	_sub_box.add_child(HSeparator.new())
	var ih := Label.new()
	ih.text = "步兵血量系数（100 血 × 系数）"
	ih.add_theme_font_size_override("font_size", 16)
	_sub_box.add_child(ih)
	for k in _inf_kinds():
		_add_value_row(int(k), "inf", INF_STEP)
	var bar := HBoxContainer.new()
	var reset := Button.new()
	reset.text = "恢复本阵营默认"
	reset.pressed.connect(func():
		_edit_fac = fac
		_reset_custom_values()
	)
	bar.add_child(reset)
	_sub_box.add_child(bar)


func _build_hotkey_list() -> void:
	var tip := Label.new()
	tip.text = "点「修改」后按下想用的键（Esc 取消）。关闭后立即生效，并写入 user://realism_plus_hotkeys.json"
	tip.modulate = Color(1, 1, 1, 0.65)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(400, 0)
	_sub_box.add_child(tip)
	_sub_box.add_child(HSeparator.new())
	_sub_box.add_child(_hotkey_row("打开 / 关闭面板", "menu"))
	_sub_box.add_child(_hotkey_row("切换难度", "cycle"))
	_sub_box.add_child(HSeparator.new())
	var reset := Button.new()
	reset.text = "恢复默认热键（Alt+F8 面板 / Alt+F6 难度）"
	reset.pressed.connect(func():
		_hk_menu = KEY_F8
		_hk_cycle = KEY_F6
		_hk_menu_alt = true
		_hk_cycle_alt = true
		_hk_capture = ""
		_save_hotkeys()
		_refresh_sub()
	)
	_sub_box.add_child(reset)


func _hotkey_row(text: String, which: String) -> Control:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(180, 0)
	row.add_child(lb)
	var val := Label.new()
	var code := _hk_menu if which == "menu" else _hk_cycle
	var alt_flag := _hk_menu_alt if which == "menu" else _hk_cycle_alt
	var editing := _hk_capture == which
	val.text = "按下新按键…" if editing else _hk_text(code, alt_flag)
	val.custom_minimum_size = Vector2(120, 0)
	val.modulate = Color(1, 0.8, 0.3) if editing else Color(1, 1, 1, 0.9)
	row.add_child(val)
	var btn := Button.new()
	btn.text = "取消" if editing else "修改"
	btn.pressed.connect(func():
		_hk_capture = "" if editing else which
		_refresh_sub()
	)
	row.add_child(btn)
	return row

func _add_value_row(key: int, table: String, step: float) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	if table == "veh":
		lb.text = "%d. %s" % [key, _veh_name(key, _edit_fac)]
	else:
		lb.text = "%d. %s" % [key, _inf_name(key, _edit_fac)]
	lb.custom_minimum_size = Vector2(240, 0)
	lb.clip_text = true
	row.add_child(lb)
	var cur := 1.0
	if _edit_fac != "":
		if table == "veh":
			cur = float((_fac_veh.get(_edit_fac, {}) as Dictionary).get(key, _custom_veh.get(key, KIND_SCALE.get(key, 1.0))))
		else:
			cur = float((_fac_inf.get(_edit_fac, {}) as Dictionary).get(key, _custom_inf.get(key, INF_SCALE.get(key, 1.0))))
	else:
		cur = float(_custom_veh.get(key, 1.0)) if table == "veh" else float(_custom_inf.get(key, 1.0))
	var minus := Button.new()
	minus.text = "-"
	minus.pressed.connect(func(): _nudge_custom(table, key, -step))
	row.add_child(minus)
	var val := Label.new()
	val.text = "×%.2f" % cur
	val.custom_minimum_size = Vector2(76, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var plus := Button.new()
	plus.text = "+"
	plus.pressed.connect(func(): _nudge_custom(table, key, step))
	row.add_child(plus)
	var hp := Label.new()
	if table == "veh":
		var gmul := float(_cfg("armor_scale", 1.5)) if _custom_global else 1.0
		hp.text = "%d" % roundi(300.0 * cur * gmul)
	else:
		hp.text = "%d" % roundi(100.0 * cur)
	hp.modulate = Color(1, 1, 1, 0.55)
	row.add_child(hp)
	_sub_box.add_child(row)


func _build_preset_list() -> void:
	var g := float(_cfg("armor_scale", 1.5))
	var tbar := HBoxContainer.new()
	var tg := Button.new()
	tg.text = "自定义档再乘全局倍率（×%.2f）：%s" % [g, "开" if _custom_global else "关"]
	tg.pressed.connect(func():
		_custom_global = not _custom_global
		_save_custom()
		_apply_custom_all()
		_refresh_sub()
	)
	tbar.add_child(tg)
	var tinfo := Label.new()
	tinfo.text = "开启后：自定义血量 = 300 × 逐单位系数 × 全局倍率"
	tinfo.modulate = Color(1, 1, 1, 0.55)
	tbar.add_child(tinfo)
	_sub_box.add_child(tbar)
	_sub_box.add_child(HSeparator.new())
	var tip := Label.new()
	tip.text = "把当前逐单位数值存成预设，随时切换（最多 %d 个）" % CUSTOM_MAX_PRESETS
	tip.modulate = Color(1, 1, 1, 0.65)
	_sub_box.add_child(tip)
	var bar := HBoxContainer.new()
	_preset_edit = LineEdit.new()
	_preset_edit.placeholder_text = "预设名称"
	_preset_edit.custom_minimum_size = Vector2(300, 0)
	bar.add_child(_preset_edit)
	var save := Button.new()
	save.text = "保存当前数值"
	save.pressed.connect(func(): _save_preset(_preset_edit.text))
	bar.add_child(save)
	_sub_box.add_child(bar)
	_sub_box.add_child(HSeparator.new())
	if _presets.is_empty():
		var empty := Label.new()
		empty.text = "（还没有预设）"
		empty.modulate = Color(1, 1, 1, 0.5)
		_sub_box.add_child(empty)
	var names := _presets.keys()
	names.sort()
	for n in names:
		var row := HBoxContainer.new()
		var lb := Label.new()
		lb.text = String(n)
		lb.custom_minimum_size = Vector2(240, 0)
		row.add_child(lb)
		var load_b := Button.new()
		load_b.text = "载入"
		var nm := String(n)
		load_b.pressed.connect(func(): _load_preset(nm))
		row.add_child(load_b)
		var over := Button.new()
		over.text = "覆盖"
		over.pressed.connect(func(): _save_preset(nm))
		row.add_child(over)
		var del := Button.new()
		del.text = "删除"
		del.pressed.connect(func(): _delete_preset(nm))
		row.add_child(del)
		_sub_box.add_child(row)
	_sub_box.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	var cur_lbl := Label.new()
	cur_lbl.text = "当前档位：%s" % _difficulty
	cur_lbl.modulate = Color(1, 1, 1, 0.6)
	foot.add_child(cur_lbl)
	var to_custom := Button.new()
	to_custom.text = "切到自定义档"
	to_custom.pressed.connect(func():
		_set_cfg("difficulty", CUSTOM)
		_refresh_sub())
	foot.add_child(to_custom)
	_sub_box.add_child(foot)


# ---------------- v2.3.1 内置乘员子系统 & 自测 ----------------

func _start_crew_subsystem() -> void:
	if _crew != null and is_instance_valid(_crew):
		return
	if api == null or not api.has_method("load_script"):
		api.log_info("[crew] 当前加载器不支持 load_script，跳过内置乘员子系统")
		return
	var scr = api.load_script("crew/crew_subsystem.gd")
	if scr == null:
		api.log_warn("[crew] 无法编译 crew/crew_subsystem.gd，跳过内置乘员子系统（保持 v2.1.5 行为）")
		return
	_crew = scr.new()
	if _crew == null:
		api.log_warn("[crew] 无法实例化 crew/crew_subsystem.gd")
		return
	_crew.name = "CrewSubsystem"
	add_child(_crew)
	if _crew.has_method("setup"):
		_crew.call("setup", self, api)


func _start_inf_ui() -> void:
	if _inf_ui != null and is_instance_valid(_inf_ui):
		return
	if api == null or not api.has_method("load_script"):
		return
	var scr = api.load_script("infantry_ui.gd")
	if scr == null:
		api.log_warn("[realism] 无法编译 infantry_ui.gd，跳过步兵状态面板")
		return
	_inf_ui = scr.new()
	if _inf_ui == null:
		return
	_inf_ui.name = "InfantryStatusUI"
	add_child(_inf_ui)
	if _inf_ui.has_method("setup"):
		_inf_ui.call("setup", self, api)


# ---------------- v2.9.0 载具分弹种弹药模块 ----------------

func _start_ammo_subsystem() -> void:
	if _ammo != null and is_instance_valid(_ammo):
		return
	if api == null or not api.has_method("load_script"):
		api.log_info("[ammo] 当前加载器不支持 load_script，跳过弹药模块")
		return
	var scr = api.load_script("ammo/ammo_subsystem.gd")
	if scr == null:
		api.log_warn("[ammo] 无法编译 ammo/ammo_subsystem.gd，弹药模块停用（保持 v2.8.0 行为）")
		return
	_ammo = scr.new()
	if _ammo == null:
		api.log_warn("[ammo] 无法实例化 ammo/ammo_subsystem.gd")
		return
	_ammo.name = "AmmoSubsystem"
	add_child(_ammo)
	if _ammo.has_method("setup"):
		_ammo.call("setup", self, api)


func _start_ammo_ui() -> void:
	if _ammo_ui != null and is_instance_valid(_ammo_ui):
		return
	if _ammo == null or api == null or not api.has_method("load_script"):
		return
	var scr = api.load_script("ammo/ammo_ui.gd")
	if scr == null:
		api.log_warn("[ammo] 无法编译 ammo/ammo_ui.gd，左下弹药条不可用（弹种逻辑不受影响）")
		return
	_ammo_ui = scr.new()
	if _ammo_ui == null:
		return
	_ammo_ui.name = "AmmoUI"
	add_child(_ammo_ui)
	if _ammo_ui.has_method("setup"):
		_ammo_ui.call("setup", self, api, _ammo)


# ---------------- v2.10.1 界面字体大小（纯客户端视觉设置，不参与联机同步） ----------------

func _start_font_size() -> void:
	if _font_size != null and is_instance_valid(_font_size):
		return
	if api == null or not api.has_method("load_script"):
		return
	var scr = api.load_script("ui/font_size.gd")
	if scr == null:
		api.log_warn("[realism] 无法编译 ui/font_size.gd，界面字体大小倍率不可用（其余功能不受影响）")
		return
	_font_size = scr.new()
	if _font_size == null:
		return
	_font_size.name = "FontSizeController"
	add_child(_font_size)
	if _font_size.has_method("setup"):
		_font_size.call("setup", self, api)
	# 启动时按当前设置应用（默认 1.0 → 不写任何覆盖）
	if _font_size.has_method("set_scale"):
		_font_size.call("set_scale", float(_cfg("ui_font_scale", 1.0)))


func realism_font_size_controller():
	return _font_size


# ---------------- v2.10.2 界面字体粗细（纯客户端视觉设置，不参与联机同步） ----------------

func _start_font_weight() -> void:
	if _font_weight != null and is_instance_valid(_font_weight):
		return
	if api == null or not api.has_method("load_script"):
		return
	var scr = api.load_script("ui/font_weight.gd")
	if scr == null:
		api.log_warn("[realism] 无法编译 ui/font_weight.gd，界面字体粗细不可用（其余功能不受影响）")
		return
	_font_weight = scr.new()
	if _font_weight == null:
		return
	_font_weight.name = "FontWeightController"
	add_child(_font_weight)
	if _font_weight.has_method("setup"):
		_font_weight.call("setup", self, api)
	# 启动时按当前设置应用（默认 0.75；设为 0 时不写任何字重/fallback）
	if _font_weight.has_method("set_weight"):
		_font_weight.call("set_weight", float(_cfg("ui_font_weight", 0.75)))


func realism_font_weight_controller():
	return _font_weight


func realism_ammo_subsystem():
	return _ammo


func realism_inf_status_lines(s) -> Array:
	if _inf_ui != null and is_instance_valid(_inf_ui) and _inf_ui.has_method("status_lines"):
		var d = _inf_ui.call("status_lines", s)
		if d is Dictionary:
			return (d as Dictionary).get("rows", [])
	return []


func _run_selftest(delta: float) -> void:
	if _selftest_started:
		return
	_selftest_t += delta
	if _selftest_t < 1.5:
		return
	_selftest_started = true
	var scr = api.load_script("crew/test/crew_selftest.gd")
	if scr == null:
		api.log_error("[selftest] failed to load crew/test/crew_selftest.gd")
		get_tree().quit(1)
		return
	_selftest_runner = scr.new()
	if _selftest_runner == null:
		api.log_error("[selftest] failed to instantiate crew/test/crew_selftest.gd")
		get_tree().quit(1)
		return
	add_child(_selftest_runner)
	_selftest_runner.call("run", self)


func realism_dbg_counts() -> Dictionary:
	return _dbg_counts.duplicate(true)


func realism_crew_subsystem():
	return _crew


func realism_clear_crew_pending() -> void:
	_crew_pending.clear()


func realism_get_pending_hits() -> Array:
	return _crew_pending.duplicate()


# ===========================================================================
# v2.5.0 联机适配（房主权威；客户端只显示房主同步结果）
# ===========================================================================

const MP_SYNC_KEYS := [
	"lethal_blast", "lethal_small", "trench_damage", "trench_aim", "armor_scale",
	"kind_balance", "modules", "mod_mbt", "mod_ifv", "at_boost", "unstick",
	"hp_display", "veh_engine", "veh_lay", "veh_optics", "veh_gear", "veh_fire",
	"veh_era", "heli_tail", "heli_rotor", "heli_fire", "heli_rack", "inf_parts",
	"inf_blast", "parts_heli", "parts_inf", "crash_fix", "crew_refinement",
	"infantry_refill", "inf_selfaid", "inf_psych", "inf_veteran", "inf_scavenge",
	"inf_scream", "inf_trauma", "inf_trauma_real", "inf_aidchain", "inf_morale", "inf_command",
	"ammo_system", "ammo_auto_ai", "ammo_auto_player",
]
const MP_DEFAULTS := {
	"lethal_blast": true, "lethal_small": false, "trench_damage": false, "trench_aim": true,
	"armor_scale": 1.6, "kind_balance": true, "modules": true, "mod_mbt": true, "mod_ifv": true,
	"at_boost": false, "unstick": true, "hp_display": true, "veh_engine": true, "veh_lay": true,
	"veh_optics": true, "veh_gear": true, "veh_fire": true, "veh_era": true, "heli_tail": true,
	"heli_rotor": true, "heli_fire": true, "heli_rack": true, "inf_parts": true, "inf_blast": true,
	"parts_heli": true, "parts_inf": true, "crash_fix": true, "crew_refinement": true,
	"infantry_refill": false, "inf_selfaid": true, "inf_psych": true, "inf_veteran": true,
	"inf_scavenge": true, "inf_scream": true, "inf_trauma": true, "inf_trauma_real": false,
	"inf_aidchain": true, "inf_morale": true, "inf_command": true,
	"ammo_system": true, "ammo_auto_ai": true, "ammo_auto_player": false,
}


# ===========================================================================
# v2.6.0 断肢（koh1）共存与只读联动
# koh1 启用时（COMPAT/UNSUPPORTED）Realism+ 让位重叠物理层：不写 aim_spread/hit_limp/
# hit_limp_leg/stagger_t，不做随机部位/躯干流血/清醒自救/倒地自稳/爬行限速；
# 只读 koh1 公开 API 做伤情→压力与面板显示。koh1 关闭/退出后恢复完整物理层并重新采样基线。
# ===========================================================================

func _start_koh_bridge() -> void:
	if _koh != null:
		return
	var scr = api.load_script("koh1_bridge.gd")
	if scr == null:
		api.log_warn("[realism][koh1] koh1_bridge.gd 加载失败，断肢联动不可用（Realism+ 照常全功能）")
		return
	_koh = scr.new()
	_koh.call("setup", self, api)
	_koh.call("refresh")


func _koh_overlap() -> bool:
	if _koh == null:
		return false
	return bool(_koh.call("overlap_off"))


func realism_koh_state() -> Dictionary:
	if _koh == null:
		return {"state": 0, "name": "KOH1_ABSENT", "present": false, "active": false, "version": "", "api": 0, "net_full": false, "profile": "none"}
	return {"state": int(_koh.get("state")), "name": str(_koh.call("state_name")),
		"present": bool(_koh.get("present")), "active": bool(_koh.call("active")),
		"version": str(_koh.get("version")), "api": int(_koh.get("api_ver")),
		"net_full": bool(_koh.get("net_full")), "profile": str(_koh.get("profile")),
		"overlap_off": bool(_koh.call("overlap_off")), "reason": str(_koh.get("last_reason"))}


func realism_koh_handshake_info() -> Dictionary:
	if _koh == null:
		return {"koh1_present": false, "koh1_active": false, "koh1_version": "", "koh1_api": 0, "koh1_net_full": false}
	return _koh.call("handshake_info")


## koh1 状态切换钩子：进入让位模式只清 Realism+ 自己的状态（不写 koh1 属性）；
## 离开让位模式后重新采样 aim_spread/hit_limp 基线。
func _koh_on_state_changed(prev: int, now: int) -> void:
	if now != 0:
		_koh_drop_physical_state()
		_mp_force_gate()
		return
	if prev != 0:
		_koh_resample_baseline()
		_mp_force_gate()


func _koh_drop_physical_state() -> void:
	# 不写 aim_spread/hit_limp/hit_limp_leg/stagger_t；只清 Realism+ 自己的 _sol_p 物理字段
	for id in _sol_p.keys():
		var p = _sol_p[id]
		if not (p is Dictionary):
			continue
		(p as Dictionary)["bleed"] = 0.0
		(p as Dictionary)["leg"] = 0.0
		(p as Dictionary)["arm"] = 0.0
		(p as Dictionary)["head"] = 0.0
		(p as Dictionary)["sup"] = 0.0
		(p as Dictionary)["sup_k"] = 1.6
		(p as Dictionary)["aim0"] = null
		(p as Dictionary)["limp0"] = null
		(p as Dictionary)["bleed_down"] = false
	for id in _rp.keys():
		var r = _rp[id]
		if not (r is Dictionary):
			continue
		(r as Dictionary)["aid_t"] = 0.0
		(r as Dictionary)["stab_t"] = 0.0
		(r as Dictionary)["stabilized"] = false
		(r as Dictionary)["exec_target"] = 0
		(r as Dictionary)["exec_t"] = 0.0
		(r as Dictionary)["exec_cand"] = 0
		(r as Dictionary)["faked"] = 0.0
		(r as Dictionary)["faked_prone"] = false
		(r as Dictionary)["aim_m"] = 1.0


func _koh_resample_baseline() -> void:
	# 切回正常模式：用士兵当前（koh1 已写入的）aim_spread/hit_limp 作为新基线
	for id in _sol_p.keys():
		var s = instance_from_id(int(id))
		if s == null or not is_instance_valid(s):
			continue
		var p = _sol_p[id]
		if not (p is Dictionary):
			continue
		(p as Dictionary)["aim0"] = float(s.get("aim_spread"))
		(p as Dictionary)["limp0"] = float(s.get("hit_limp"))
		(p as Dictionary)["bleed"] = 0.0
		(p as Dictionary)["leg"] = 0.0
		(p as Dictionary)["arm"] = 0.0
		(p as Dictionary)["head"] = 0.0
		(p as Dictionary)["sup"] = 0.0
		(p as Dictionary)["sup_k"] = 1.6
	for id in _rp.keys():
		var r = _rp[id]
		if not (r is Dictionary):
			continue
		(r as Dictionary)["aid_t"] = 0.0
		(r as Dictionary)["stab_t"] = 0.0


## koh1 伤情→压力（每秒速率；仅 COMPAT、inf_psych 开启、房主/单机；客户端返回 0）
func _koh_injury_rate(s, id: int) -> float:
	if _koh == null or api == null:
		return 0.0
	if not bool(_cfg("inf_psych", true)):
		return 0.0
	return float(_koh.call("injury_stress_rate", s, id))


## 处决/投降/装死：koh1 正在医疗/后送/已收治的目标让 koh1 处理（Realism+ 不抢）
func _koh_med_flow(s, id: int) -> bool:
	if _koh == null:
		return false
	return bool(_koh.call("in_med_flow", s, id))


## 投降/装死：koh1 已接管的单位（倒地/失能/医疗后送）不由 Realism+ 抢控制
func _koh_taken(s, id: int) -> bool:
	if _koh == null:
		return false
	return bool(_koh.call("taken_over", s, id))


func _koh_status_line(s) -> String:
	if _koh == null:
		return ""
	return str(_koh.call("status_line", s))


## v2.9.0：koh1 多行只读状态（[{text, color?}]）；ABSENT 返回 []；兼容旧版 koh1_bridge 回退单行
func _koh_status_rows(s) -> Array:
	if _koh == null:
		return []
	var r = _koh.call("status_block", s)
	if r is Array:
		return r
	if r is Dictionary:
		var rows = (r as Dictionary).get("rows", [])
		if rows is Array:
			return rows
	return []


func _start_mp_net() -> void:
	if _mp != null:
		return
	var scr = api.load_script("net/rp_net.gd")
	if scr == null:
		api.log_warn("[realism][mp] net/rp_net.gd 加载失败，联机适配不可用（单机不受影响）")
		return
	_mp = scr.new()
	_mp.call("setup", self, api)


## 设置读取：联机客户端返回房主快照，其余（单机/房主）返回本端 SE 设置
func _cfg(key: String, def_value):
	if _mp_settings_on and _mp_settings.has(key):
		return _mp_settings[key]
	return api.get_setting(key, def_value)


## 设置写入：联机客户端只读（F8 面板显示房主值，改动被忽略并提示）
## v2.10.1/2.10.2：ui_font_scale / ui_font_weight 是纯客户端视觉设置（不参与同步/哈希），联机客户端也可本地修改。
func _set_cfg(key: String, value) -> void:
	if _mp_is_client() and not (key in ["ui_font_scale", "ui_font_weight"]):
		_toast("联机中 Realism+ 设置由房主决定（客户端只读）")
		return
	api.set_setting(key, value)


func _mp_role() -> int:
	if _mp != null:
		return int(_mp.call("role"))
	return 0


func _mp_is_host() -> bool:
	return _mp_role() == 1


func _mp_is_client() -> bool:
	return _mp_role() == 2


func _mp_client_on() -> bool:
	if _mp == null:
		return false
	var g = _mp.call("gate_info")
	return g is Dictionary and bool((g as Dictionary).get("client_on", false))


func realism_mp_gate() -> Dictionary:
	if _mp == null:
		return {"role": 0, "host_on": false, "client_on": false, "client_pending": false, "client_state": 0}
	var g = _mp.call("gate_info")
	return g if g is Dictionary else {"role": 0, "host_on": false, "client_on": false, "client_pending": false, "client_state": 0}


func realism_mp_is_client() -> bool:
	return _mp_is_client()


func realism_mp_status() -> Dictionary:
	var g := realism_mp_gate()
	if _mp != null:
		g["stats"] = (_mp.get("stats") as Dictionary).duplicate() if _mp.get("stats") is Dictionary else {}
		g["attached"] = _mp.get("part") != null
	return g


## 供 crew_subsystem / infantry_ui 读取生效设置（客户端为房主快照）
func realism_setting(key: String, def_value):
	return _cfg(key, def_value)


func _mp_force_gate() -> void:
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("force_check"):
		_crew.call("force_check")


func _mp_toast(text: String) -> void:
	_toast(text)


## 离开联机（断开/退回菜单）：清掉房主设置镜像，恢复本端 F8 设置可写与单机行为
func _mp_clear_mirror() -> void:
	if _mp_settings_on or not _mp_settings.is_empty():
		_mp_settings.clear()
		_mp_settings_on = false
		_set_cache.clear()
		_difficulty = String(api.get_setting("difficulty", "平衡"))
		if _difficulty != CUSTOM and not PRESETS.has(_difficulty):
			_difficulty = "平衡"
		_apply_trench()
	if _ammo != null and is_instance_valid(_ammo) and _ammo.has_method("reset_all"):
		_ammo.call("reset_all")
	_mp_force_gate()


func _mp_net_game():
	if api == null:
		return null
	var g = api.get_game()
	if g == null or not is_instance_valid(g):
		return null
	var n = g.get("net_game")
	if n == null or not is_instance_valid(n):
		return null
	return n


func _mp_build_settings(use_local: bool) -> Dictionary:
	var d := {}
	for k in MP_SYNC_KEYS:
		var dv = MP_DEFAULTS.get(k, null)
		var v = api.get_setting(k, dv) if use_local else _cfg(k, dv)
		if v is int and not (v is bool):
			v = float(v)
		d[k] = v
	d["difficulty"] = String(api.get_setting("difficulty", "平衡")) if use_local else _difficulty
	if str(d["difficulty"]) == CUSTOM:
		d["custom"] = {"veh": _custom_veh.duplicate(true), "inf": _custom_inf.duplicate(true),
			"fac_veh": _fac_veh.duplicate(true), "fac_inf": _fac_inf.duplicate(true),
			"global": _custom_global}
	# v2.6.0：koh1（断肢）握手字段进入设置快照（参与规范化哈希；房主权威）
	var kh: Dictionary = realism_koh_handshake_info()
	for kk in ["koh1_present", "koh1_active", "koh1_version", "koh1_api", "koh1_net_full"]:
		d[kk] = kh.get(kk, false)
	return d


## 房主：当前生效设置快照（发给客户端）
func realism_mp_settings_dict() -> Dictionary:
	return _mp_build_settings(false)


## 本端 SE 设置（忽略房主镜像）的哈希：用于握手时判断双方设置是否一致
func realism_mp_local_hash() -> int:
	if _mp == null:
		return 0
	var p = _mp.get("proto")
	if p == null:
		return 0
	return int(p.call("settings_hash", _mp_build_settings(true)))


## 客户端：接受/停用房主设置镜像
func _mp_apply_host_settings(d: Dictionary, rp_on: bool) -> void:
	_mp_settings.clear()
	_mp_settings_on = false
	if not d.is_empty() and d.has("difficulty"):
		var diff := str(d.get("difficulty", "平衡"))
		if diff != CUSTOM and diff != "原版" and not PRESETS.has(diff):
			diff = "平衡"
		_difficulty = diff
	if rp_on and not d.is_empty():
		_mp_settings = d.duplicate(true)
		_mp_settings_on = true
		if _difficulty == CUSTOM:
			var cu = d.get("custom", {})
			if cu is Dictionary:
				_custom_veh = (cu as Dictionary).get("veh", {}) if (cu as Dictionary).get("veh", {}) is Dictionary else {}
				_custom_inf = (cu as Dictionary).get("inf", {}) if (cu as Dictionary).get("inf", {}) is Dictionary else {}
				_fac_veh = (cu as Dictionary).get("fac_veh", {}) if (cu as Dictionary).get("fac_veh", {}) is Dictionary else {}
				_fac_inf = (cu as Dictionary).get("fac_inf", {}) if (cu as Dictionary).get("fac_inf", {}) is Dictionary else {}
				_custom_global = bool((cu as Dictionary).get("global", false))
	_set_cache.clear()
	_apply_trench()
	_mp_force_gate()
	api.log_info("[realism][mp] host settings applied: rp_on=%s difficulty=%s" % [str(rp_on), _difficulty])


func _mp_cause_name(c: int) -> String:
	match c:
		1:
			return "处决"
		2:
			return "失血"
		3:
			return "爆炸"
		4:
			return "其他"
	return ""


## 联机客户端：不跑 Realism+ 步兵结算，只维护显示缓存并清理失效条目
func _mp_client_soldiers() -> void:
	_sol_hp.clear()
	_sol_f.clear()
	var alive := {}
	var soldiers: Array = api.get_soldiers() if api != null else []
	for s in soldiers:
		if s != null and is_instance_valid(s):
			alive[s.get_instance_id()] = true
	for id in _rp.keys():
		if not alive.has(id):
			_rp.erase(id)
			_rp_prev.erase(id)
	for id in _sol_p.keys():
		if not alive.has(id):
			_sol_p.erase(id)


## 联机客户端：不跑 Realism+ 载具结算，只刷新属性卡显示并清理失效条目
func _mp_client_vehicles(_dt: float) -> void:
	var alive := {}
	var g = api.get_game() if api != null else null
	var vehs = g.get("vehicles") if g != null else null
	if vehs is Array:
		for v in vehs:
			if v != null and is_instance_valid(v):
				alive[v.get_instance_id()] = true
	for id in _veh.keys():
		if not alive.has(id):
			_veh.erase(id)
	_tick_sheets(0.0)


## 联机客户端：应用房主同步的载具/组件状态（在官方 NetVehicles 写回之后调用）
func _mp_apply_veh(net_id: int, d: Dictionary) -> void:
	var ng = _mp_net_game()
	if ng == null or d.is_empty():
		return
	var o = ng.obj(net_id)
	if o == null or not is_instance_valid(o) or not (o is Vehicle):
		return
	_mp_apply_veh_obj(o, d)


## 联机客户端：把同步的载具/组件字典写进指定载具的显示状态（拆出便于无头单测直接驱动）
func _mp_apply_veh_obj(v, d: Dictionary) -> void:
	if v == null or not is_instance_valid(v) or d.is_empty():
		return
	var vid: int = v.get_instance_id()
	var kind := int(d.get("kind", int(v.get("kind"))))
	var st = _veh.get(vid, null)
	if not (st is Dictionary):
		st = {"kind": kind, "scale": 1.0, "hp0": 300.0, "last_hp": float(v.get("hp")),
			"engine": false, "lay": false, "lay_yaw": 0.0, "stuck": 0.0, "cool": 0.0,
			"label": null, "evt_credit": 0.0}
		_init_components(kind, st)
		_veh[vid] = st
	st["kind"] = kind
	st["hp0"] = 300.0
	st["scale"] = maxf(float(d.get("cap", 300.0)), 1.0) / 300.0
	var fl := int(d.get("flags", 0))
	st["engine"] = (fl & 1) != 0
	st["lay"] = (fl & 2) != 0
	st["fire_on"] = (fl & 4) != 0
	st["ammo_blown"] = (fl & 8) != 0
	st["fuel_on"] = (fl & 16) != 0
	st["comp_on"] = (fl & 32) != 0
	st["eng_lock"] = false
	st["fire_t"] = float(d.get("fire_t", 0.0))
	st["optics_t"] = float(d.get("optics_t", 0.0))
	st["lay_yaw"] = float(d.get("lay_yaw", 0.0))
	st["era"] = int(d.get("era", 0))
	st["ammo_fuse"] = float(d.get("ammo_fuse", -1.0))
	var hf := int(d.get("heli_flags", 0))
	st["tail"] = float(d.get("tail", 0.0))
	st["fire"] = float(d.get("fire", 0.0))
	st["rotor"] = (hf & 1) != 0
	st["rack"] = (hf & 2) != 0
	st["laser"] = (hf & 4) != 0
	var comps = st.get("comp", {})
	if not (comps is Dictionary):
		comps = {}
	var order: Array = []
	if _crew != null and is_instance_valid(_crew) and _crew.has_method("cr_comp_display"):
		order = _crew.call("cr_comp_display")
	for c in d.get("comps", []):
		if not (c is Dictionary):
			continue
		var i := int((c as Dictionary).get("i", -1))
		if i < 0 or i >= order.size():
			continue
		var cid := str(order[i])
		if not (comps as Dictionary).has(cid):
			continue
		var cc: Dictionary = (comps as Dictionary)[cid]
		cc["hp"] = float((c as Dictionary).get("hp", 0.0))
		cc["dead"] = bool((c as Dictionary).get("dead", false))
		cc["present"] = bool((c as Dictionary).get("present", false))
		cc["charges"] = int((c as Dictionary).get("charges", 0))
		cc["max_charges"] = int((c as Dictionary).get("max_charges", 0))
	if not bool(v.get("dead")):
		var cap := maxf(float(d.get("cap", 300.0)), 1.0)
		var hp := clampf(float(d.get("hp", 0.0)), 0.0, cap)
		v.set("hp", hp)
		st["last_hp"] = hp
		if _engine_stopped_st(v, st):
			v.set("_engine_smoke", maxf(float(v.get("_engine_smoke")), 0.6))


## 联机客户端：应用房主同步的乘员状态（注入的乘员脚本为 puppet 模式）
func _mp_apply_crew(net_id: int, d: Dictionary) -> void:
	var ng = _mp_net_game()
	if ng == null or d.is_empty():
		return
	var o = ng.obj(net_id)
	if o == null or not is_instance_valid(o) or not (o is Vehicle):
		return
	_mp_apply_crew_obj(o, d)


func _mp_apply_crew_obj(v, d: Dictionary) -> void:
	if v == null or not is_instance_valid(v) or d.is_empty():
		return
	var c = v.get("crew")
	if c != null and is_instance_valid(c) and c.has_method("cr_net_apply"):
		c.call("cr_net_apply", d)


## v2.9.0：联机客户端应用房主弹药快照（只读显示/写回剩余装填时间；不本地扣弹、不本地自动选弹）
func _mp_apply_ammo(net_id: int, d: Dictionary, full: bool = false) -> void:
	if _ammo == null or not is_instance_valid(_ammo) or d.is_empty():
		return
	var ng = _mp_net_game()
	if ng == null:
		return
	var o = ng.obj(net_id)
	if o == null or not is_instance_valid(o):
		return
	_ammo.call("net_apply_vehicle", o, d, full)


## v2.9.0：联机客户端向房主发送切弹请求（MSG_RP t=3：u32 net_id, u16 slot, u16 ammo_index）
func _mp_ammo_request(v, slot_name: String, idx: int) -> bool:
	if not _mp_is_client() or v == null or not is_instance_valid(v):
		return false
	var nid: int = 0
	var ng = _mp_net_game()
	if ng != null:
		nid = int(ng.id_of(v))
	if nid <= 0:
		return false
	var s = Net.session
	if s == null:
		return false
	var slot_id := 0 if slot_name == "shell" else 1
	var b = Net.packet(29)
	b.put_u8(3)
	b.put_u32(nid & 0xFFFFFFFF)
	b.put_u16(slot_id & 0xFFFF)
	b.put_u16(maxi(idx, 0) & 0xFFFF)
	s.send(b, 1)
	if api != null and api.has_method("log_info"):
		api.log_info("[ammo][mp] 客户端请求切弹 net_id=%d slot=%d idx=%d（等待房主快照）" % [nid, slot_id, idx])
	return true


## 联机客户端：应用房主同步的步兵 RP 状态（写入 _rp/_sol_p，供步兵状态面板显示）
func _mp_apply_inf(net_id: int, d: Dictionary) -> void:
	var ng = _mp_net_game()
	if ng == null or d.is_empty():
		return
	var o = ng.obj(net_id)
	if o == null or not is_instance_valid(o) or not (o is Soldier):
		return
	_mp_apply_inf_obj(o, d)


## 联机客户端：把同步的步兵 RP 状态写进 _rp/_sol_p（拆出便于无头单测直接驱动）
func _mp_apply_inf_obj(s, d: Dictionary) -> void:
	if s == null or not is_instance_valid(s) or d.is_empty():
		return
	var id: int = s.get_instance_id()
	var r: Dictionary = _rp_ensure(id, s)
	var w = d.get("wound", [])
	var p = _sol_p.get(id, null)
	if not (p is Dictionary):
		p = {"bleed": 0.0, "leg": 0.0, "arm": 0.0, "head": 0.0, "sup": 0.0, "sup_k": 1.6,
			"aim0": float(s.get("aim_spread")), "limp0": float(s.get("hit_limp"))}
		_sol_p[id] = p
	if w is Array and (w as Array).size() >= 4:
		(p as Dictionary)["bleed"] = float(w[0])
		(p as Dictionary)["leg"] = float(w[1])
		(p as Dictionary)["arm"] = float(w[2])
		(p as Dictionary)["head"] = float(w[3])
	r["stress"] = float(d.get("stress", 0.0))
	r["xp"] = float(d.get("xp", 0.0))
	r["aid_t"] = float(d.get("aid_t", 0.0))
	r["stab_t"] = float(d.get("stab_t", 0.0))
	r["faked"] = float(d.get("faked", 0.0))
	r["exec_t"] = float(d.get("exec_t", 0.0))
	r["scav_t"] = float(d.get("scav_t", 0.0))
	var fl := int(d.get("flags", 0))
	r["downed"] = (fl & 1) != 0
	r["stabilized"] = (fl & 2) != 0
	r["selfstab_used"] = (fl & 4) != 0
	r["faked_prone"] = (fl & 8) != 0
	r["surrendered"] = (fl & 16) != 0
	r["death_done"] = (fl & 32) != 0
	r["team"] = int(s.get("team"))
	r["cls"] = _soldier_class(s)
	r["last_hp"] = float(s.get("hp"))
	r["death_cause"] = _mp_cause_name(int(d.get("cause", 0)))
	# v2.7.0：房主同步的创伤/士气/通信/最后抵抗（仅显示镜像，客户端不结算）
	var fl2 := int(d.get("flags2", 0))
	if p is Dictionary:
		var pd: Dictionary = p
		pd["pain"] = float(d.get("pain", 0.0))
		pd["shock"] = float(d.get("shock", 0.0))
		pd["wound_load"] = float(d.get("wound_load", 0.0))
		pd["fracture_t"] = float(d.get("fracture_t", 0.0))
		var fp := int(d.get("fracture_part", 0))
		pd["fracture_part"] = "leg" if fp == 1 else ("arm" if fp == 2 else "")
		pd["crush_t"] = float(d.get("crush_t", 0.0))
		pd["organ_hits"] = int(d.get("organ_hits", 0))
		pd["infected"] = (fl2 & 1) != 0
		pd["sepsis"] = (fl2 & 2) != 0
		pd["shock_lock"] = (fl2 & 4) != 0
		pd["buddy"] = (fl2 & 8) != 0
		pd["perf_aim"] = pow(0.94, float(int(d.get("organ_hits", 0))))
		pd["perf_body"] = pow(0.96, float(int(d.get("organ_hits", 0))))
		_sol_p[id] = pd
	r["squad_morale"] = float(d.get("squad_morale", 0.0))
	r["team_morale"] = float(d.get("team_morale", 0.0))
	r["squad_broken"] = (fl2 & 16) != 0
	r["team_broken"] = (fl2 & 32) != 0
	r["last_stand_t"] = 5.0 if (fl2 & 64) != 0 else 0.0
	r["comms_t"] = float(d.get("comms_t", 0.0))
	r["grief_t"] = 5.0 if (fl2 & 128) != 0 else 0.0


## 房主：组装 KIND_INF 扩展字段（v2.7.0 / 协议 3）
func realism_mp_inf_extra(s, r: Dictionary, p: Dictionary) -> Dictionary:
	var fl2 := 0
	if bool(p.get("infected", false)):
		fl2 |= 1
	if bool(p.get("sepsis", false)):
		fl2 |= 2
	if bool(p.get("shock_lock", false)):
		fl2 |= 4
	if bool(p.get("buddy", false)):
		fl2 |= 8
	var ms := _morale_state_for_r(r)
	if bool(ms.get("squad_broken", false)):
		fl2 |= 16
	if bool(ms.get("team_broken", false)):
		fl2 |= 32
	if float(ms.get("last_stand", 0.0)) > 0.0:
		fl2 |= 64
	if float(r.get("grief_t", 0.0)) > 0.0:
		fl2 |= 128
	var fpart := 0
	if float(p.get("fracture_t", 0.0)) > 0.0:
		fpart = 1 if str(p.get("fracture_part", "")) == "leg" else 2
	return {"pain": float(p.get("pain", 0.0)), "shock": float(p.get("shock", 0.0)),
		"wound_load": float(p.get("wound_load", 0.0)), "fracture_t": float(p.get("fracture_t", 0.0)),
		"fracture_part": fpart, "crush_t": float(p.get("crush_t", 0.0)),
		"organ_hits": int(p.get("organ_hits", 0)), "flags2": fl2,
		"squad_morale": float(ms.get("squad", 0.0)), "team_morale": float(ms.get("team", 0.0)),
		"comms_t": float(ms.get("comms", 0.0))}


var _rp_net_test_t := 0.0


func _run_rp_net_selftest(delta: float) -> void:
	if _rp_net_test_started:
		return
	_rp_net_test_t += delta
	if _rp_net_test_t < 1.2:
		return
	_rp_net_test_started = true
	var scr = api.load_script("net/rp_net_selftest.gd")
	if scr == null:
		api.log_error("[rpnettest] 无法加载 net/rp_net_selftest.gd")
		get_tree().quit(1)
		return
	_rp_net_test_runner = scr.new()
	if _rp_net_test_runner == null:
		api.log_error("[rpnettest] 无法实例化 net/rp_net_selftest.gd")
		get_tree().quit(1)
		return
	add_child(_rp_net_test_runner)
	_rp_net_test_runner.call("run", self)


# ---------------------------------------------------------------------------
# v2.8.0：无头性能测试入口（--rp-perftest）：加载 net/rp_perftest.gd
# ---------------------------------------------------------------------------

func _run_rp_perftest(delta: float) -> void:
	if _rp_perf_test_started:
		return
	_rp_perf_test_t += delta
	if _rp_perf_test_t < 1.2:
		return
	_rp_perf_test_started = true
	var scr = api.load_script("net/rp_perftest.gd")
	if scr == null:
		api.log_error("[rpperf] 无法加载 net/rp_perftest.gd")
		get_tree().quit(1)
		return
	_rp_perf_test_runner = scr.new()
	if _rp_perf_test_runner == null:
		api.log_error("[rpperf] 无法实例化 net/rp_perftest.gd")
		get_tree().quit(1)
		return
	add_child(_rp_perf_test_runner)
	_rp_perf_test_runner.call("run", self)


## v2.8.0：性能计数快照（测试/诊断用）
func rp_perf_stats() -> Dictionary:
	return {"spatial_passes": _pf_spatial_passes, "spatial_pair_checks": _pf_spatial_pair_checks,
		"buddy_pair_checks": _pf_buddy_pair_checks, "tick_soldiers": _pf_tick_soldiers,
		"hull_patch_calls": _pf_hull_patch_calls, "hull_patch_rebuilds": _pf_hull_patch_rebuilds,
		"marks_patch_calls": _pf_marks_patch_calls, "morale_calls": _pf_morale_calls,
		"grid_cells": _pf_grid_cells, "last_spatial_usec": _pf_last_spatial_usec}


func rp_perf_reset() -> void:
	_pf_spatial_passes = 0
	_pf_spatial_pair_checks = 0
	_pf_buddy_pair_checks = 0
	_pf_tick_soldiers = 0
	_pf_hull_patch_calls = 0
	_pf_hull_patch_rebuilds = 0
	_pf_marks_patch_calls = 0
	_pf_morale_calls = 0
	_pf_grid_cells = 0
	_pf_last_spatial_usec = 0
