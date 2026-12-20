拟真强化 · Realism+ v2.10.2（DefiladeSE 模组）

v2.10.2 面板滚动 + 界面字体粗细 + “其它设置”去重 + 弹种开关（协议保持 4；不改 `net/` 与握手字段/哈希；不改真实游戏、DefiladeSE、koh1；保留 v2.10.1 全部功能与自测）：
一、“其它设置”字体大小行去重
- 删除 v2.10.1 顶部重复的提示 Label；字号/粗细设置行各只显示一次标题（“界面字体大小倍率（0.8–1.5×）”“界面字体粗细（额外字重，0=原字重）”），说明只放在 tooltip 与底部说明中，底部说明不重复标题文字。
二、界面字体粗细（新增 `ui/font_weight.gd`；`main.gd`）
- 设置 `ui_font_weight`：float，默认 **0.75**，范围 **-0.25–1.5**，步长 **0.05**，标签“界面字体粗细（额外字重，0=原字重）”；说明含“推荐 0.5–1.0，0=原字重，负数变细，恢复默认 0.75；纯客户端视觉，不参与联机同步”；即时生效并持久化。
- “其它设置”子页新增粗细行：标题 + `-` / 数值（`%.2f`）/ `+` + “恢复默认（0.75）”按钮，步长/范围与设置一致；即时刷新（与字号行同样式，不重复顶部提示）。
- 控制器 `ui/font_weight.gd`（与外部“中文字体粗细”模组同类能力的内置实现，不依赖/不修改/不打包该外部模组）：扫描场景树中的 `Control` 与 `Label3D` 字体资源（`font/normal_font/bold_font/italics_font/bold_italics_font/mono_font`、`Label.label_settings.font`、`Label3D.font`）；记录每份字体的原始 `fallbacks` 与含中文字符 RID 的 `embolden`/MSDF 状态；通过 `TextServer` 对含中文 RID 应用 `原 embolden + ui_font_weight`（不改字号）；字体缺中文时补系统 CJK fallback（Microsoft YaHei / Microsoft JhengHei / Noto Sans CJK SC / SimHei）并使用 `FontVariation.variation_embolden`；`ui_font_weight == 0` 或控制器关闭/退出时完整恢复原 `fallbacks`、`embolden`、MSDF 并丢弃 FontVariation（不残留 CJK fallback 或双重加粗）；动态新增节点走弱引用队列（每帧预算 96）、`theme_changed` 重新入队、2 秒心跳重排已登记节点并清理失效弱引用；快速连续改值按“原值+当前值”重算不叠加。
- 与 `ui/font_size.gd` 独立共存：一个只改字号，一个只改字重；两者恢复默认（1.0 / 0）互不干扰。
- 联机：`ui_font_weight` 与 `ui_font_scale` 均为纯客户端本地视觉设置，**不进入 `MP_SYNC_KEYS`/`MP_DEFAULTS`/房主设置快照/握手哈希，不发给客户端**；`_set_cfg` 的联机客户端例外同时包含两者（联机客户端可本地修改）。
- 与独立“中文字体粗细”模组同时启用时会叠加加粗：**二选一，或把 Realism+ 的粗细设为 0**；本模组不会自动修改外部模组设置。
三、Alt+F8 面板整体滚轮滚动（`main.gd`）
- `_build_menu()`：`frame`（顶部 100、底部留 24、左右 -560..-24，竖向锚到底并 `clip_contents=true`）内建立**唯一外层 `ScrollContainer`**（`RealismPanelScroll`，`horizontal_scroll_mode=DISABLED`、`vertical_scroll_mode=AUTO`），`_menu_box` 放入其中；主面板与全部子页（自定义/部位/其它设置等）统一走该外层滚动。
- `_build_sub_view()`：去掉内层 `ScrollContainer` 与固定 `clampf(vh*0.62,320,620)` 高度，子页内容直接放进外层滚动容器（保留 VBox `_sub_box` 兼容现有 `_build_*`），不再滚动套滚动。
- 滚轮：面板可见且鼠标在面板矩形内时，`_panel_wheel_step()` 按 `±48px` 调整 `scroll_vertical` 并 `set_input_as_handled()`（hover 在标签/按钮/空白处均有效）；面板外滚轮不处理，不抢游戏内滚轮/缩放。
- 刷新重建 `_refresh_menu()` 保留当前 `scroll_vertical`（下一帧布局稳定后夹紧恢复）；主/子页切换回到顶部；重建出的新控件立即套用当前字号/粗细避免高度跳动；窗口缩放由锚点自动适配（不固定 620 高度）。
- 1.5× 字号 + 0.75 粗细同时使用：面板不超出屏幕，最底部按钮（关闭/返回/恢复默认等）可经滚轮到达，长 Label 自动换行不横向撑出（横向滚动条隐藏）。
四、弹种单独开关（待平衡）
- 主面板在“乘员细化（内置 Crew）/乘员：允许原版步兵补位”之后、分隔线之前新增复选框 **“载具分弹种（待平衡）”**（`ammo_system`）；注册设置 `label` 同步为“载具分弹种（待平衡）”。
- 说明：**弹种、穿深换算（pen_scale）、AI 选弹、装填时间仍属初步平衡，待后续实测调整**；关闭 `ammo_system` 后回到 v2.8.0 的原版整弹池/原版装填行为；原版难度/联机只读/客机回退行为保持原样；即时生效/持久化；本轮不增加 `ammo_auto_ai`/`ammo_auto_player` 行、不改选弹规则或数据。
五、测试（0.1.250 无 koh1 隔离副本，headless；结果见发布包 `test-result-v2.10.2.txt`）
- `--ammo-selftest` 230/0（与 v2.10.1 相同，未改弹药数据/规则）；`--crew-selftest` 670/0（基线 633，新增 `V102.*` 37 项：字体粗细设置/默认 0.75/动态节点/不叠加/重建不加粗/夹紧/0 精确恢复/字号 1.5+粗细 0.75 共存与各自恢复/联机不同步且客户端本地可改/“其它设置”去重与恢复 0.75/弹种复选框可见与 off→on 清理恢复/唯一外层 ScrollContainer/滚轮上下与面板外忽略/底部关闭按钮可达/刷新保留滚动/子页单容器/1.5× 不超屏/长子页 32 行滚到底不横向撑出）；`--rp-netselftest` 252/0（未改 net/）。stderr 无 SCRIPT ERROR / Parse Error（引擎 headless 噪声同基线；crew-selftest 因测试临时创建 UI 节点，`Parameter "texture"/"t" is null` 各 3 次）。
- 未实机项：图形界面目视/截图、真实鼠标滚轮与字体粗细视觉效果（本机 Steam 未运行，窗口模式被 SteamGate 关闭；面板滚动/滚轮/字体粗细均以节点级/无头自测验证，**未实机 GUI**）、真实双实例联机。

v2.10.1 弹种平衡 + KOH1 双开隐藏多余行 + “其它设置”界面字体大小（协议保持 4；不改 `net/` 协议/握手字段/哈希；不改真实游戏、不改 DefiladeSE、不改 koh1；保留 v2.10.0 全部功能与自测）：
一、弹种平衡（`ammo/ammo_table.json`、`ammo/ammo_subsystem.gd`、`ammo/ammo_selftest.gd`）
- 穿深口径（统一换算到现有“基础名义装甲表”量纲）：`pen_mm` 是 War Thunder Wiki 10m 档穿深原始数据；`through = pen_mm × through_per_mm(1.1)` 仍是 WT 原始换算数据，二者都不改写为游戏值。`consts.pen_scale = 0.315` 是唯一换算常量；运行时 `game_pen = through × pen_scale`：壳弹 `shell_armour_k = game_pen / Vehicle.SHELL_ARMOUR(150)`、火箭/ATGM `rocket_armour = game_pen`，由 `ammo_subsystem._make_spec()` 写入/返回（表内不再保存派生 `shell_armour_k/rocket_armour`）。APFSDS/APDS/AP/HEAT/ATGM/HE/HEI/Canister 一律走同一换算；HE 的爆炸定位主要靠 `blast_k`（本轮不改 HE 的 `blast_k`，对步兵的爆炸半径/致死不变）。
  * `game_pen` 是适配当前“基础名义装甲表”（`armor_table.json` 的 22–258.5 游戏单位）的**平衡换算**，不是声称游戏内穿深与 WT 数值完全相同；若未来重做复合/ERA 有效装甲表，再评估 `pen_scale`。本轮未改 `armor_table.json` 的 32 条装甲数值、`armor_k`、`through_per_mm`。Leopard 2A7V 的复合装甲被低估属于既有装甲表限制，本轮不重做。
  * 0° 校准验收（`cr_shoot_geometry` 实际函数，`armor_k=1.0`，不把 `armor_scale` 当装甲厚度）：T-90M 车体正面 193.6——3BM60（≈201）击穿，3BM42（≈158）/3BM46（≈184）/3BK18M（≈191）不击穿；T-90A 炮塔 198.0——3BM60（≈201）击穿，3BM42/3BK18M 不击穿；T-90M 炮塔 258.5——本轮允许顶级 APFSDS（≈201）不击穿（限制），TOW-2A（≈277）/9M117M1（≈260）可击穿（ATGM 穿深不再调高）。以上阈值已写入 `ammo/ammo_selftest.gd`（`v101.calib_*`）。
- WT 10m 数据修正表（`pen_mm` 旧 → 新；`pen_source` 记录来源页；`approx:true` 为近似）：
  | 弹种 | 旧 → 新 (mm) | 备注 |
  | 3BM22 | 380 → 425 | T-72A |
  | 3BM42 | 479 → 457 | T-72B |
  | 3BM46 | 528 → 532 | T-90A（已不在任何池） |
  | 3OF26 | 43 → 42 | HE，blast_k 1.80 不变 |
  | 3BK18M | 550 保留 | — |
  | 3BM60 | 580 保留 | — |
  | DM53A1 | 652 → 653 | Leopard 2A7V |
  | DM63A1 | 652 → 653（approx） | WT 无独立条目，与 DM53A1 同级统一 653 |
  | DM12A1 | 480 保留 | — |
  | DM11 | 60 → 37 | HE，blast_k 2.00 不变 |
  | M829A2 | 629 保留 | — |
  | M829A3 | 650 → 633（approx） | WT 为 M1A2 SEPv3 等页，基础 M1A2 搭载关系近似 |
  | M830A1 | 480 → 350 | — |
  | M1028 | 30 保留（approx）；blast_k 2.20 → 1.60 | 无霰丸模拟，仅玩家手动近似弹，不强迫 AI 使用 |
  | 3OF70 | 新增 36（替换 3UOF19） | 100mm HE-Frag；WT BMP-3 页无 3UOF19 |
  | 9M117M1 | 750 保留；reload_s 4.0 保留 | WT 未单列，沿用主炮装填机（不确定） |
  | TOW2A | 新增 800 | WT 10m 直射；M2A3 tow 槽默认与池 |
  | TOW2B | 900 → 100（approx） | 顶攻 EFP 约 100mm；顶攻未建模，不进入受支持槽位池 |
  | 3BM42-2 | 新增 544 | T-90M 池替代 3BM42 |
- 弹种池（受支持 8 车 9 槽位；库存总数不变，池和=基准）：
  * TANK(0) shell：3BM42×10 / 3BM60×4 / 3BK18M×4 / 3OF26×6（默认 3BM42；3BM46×4 → 3BM60×4）
  * LEOPARD 2A7V(7) shell：DM53A1×10 / DM63A1×4 / DM12A1×4 / DM11×6（默认 DM53A1）
  * BMP-3(8) shell：3OF70×12（默认 3OF70）；tow：9M117M1×4（默认 9M117M1）
  * M2A3 Bradley(9) tow：TOW2A×4（默认 TOW2A；TOW2B 不在池）
  * T-90/T-90A(12) shell：3BM42×10 / 3BM60×4 / 3BK18M×4 / 3OF26×6（默认 3BM42；3BM46×4 → 3BM60×4）
  * T-72(27) shell：3BM22×8 / 3BM42×6 / 3BK18M×4 / 3OF26×6（默认 3BM22；T-72A/T-72B 折中池，游戏未细分型号）
  * T-90M(29) shell：3BM60×10 / 3BM42-2×4 / 3BK18M×4 / 3OF26×6（默认 3BM60；3BM42×4 → 3BM42-2×4）
  * M1A2(30) shell：M829A2×12 / M829A3×4 / M830A1×6 / M1028×2（默认 M829A2）
  * 装填时间（9 槽位）经 WT 核对全部正确、未改（TANK/T-90A/T-72/T-90M 7.0 auto；Leopard 7.8 manual（ace 6.0）；BMP-3 主炮+导弹 4.0 auto；M2A3 TOW 13.0 manual（ace 10.0）；M1A2 6.5 manual（ace 5.0））。M2A3 TOW `reload_note` 写清口径：2 发待发（ready rack）/ 4 发总数（2×2），WT 的 13s/10s 对应 2 发待发再装填。自动装填仍不吃老兵/乘员倍率；人工装填倍率只乘一次。
- AI 选弹（`ammo_auto_ai` 默认开；仅单机/房主）：MBT/重甲（0/7/12/27/29/30）→ 最高穿深 APFSDS/AP（按 `game_pen` 比较）；轻甲（IFV/APC/Stryker 等 1/8/9/17/19/20）与软皮/支援车辆 → 优先该槽默认 AP（不遇轻甲就消耗顶级弹），默认 AP 用尽或无法有效击穿（`game_pen < 目标车体正面基础名义装甲`）时再回退高档 AP；步兵（无载具目标时）→ HE → HEI → HEAT/ATGM → AP（M1028 Canister 不主动选，仅最后可用弹）；空中 → **仅实际载具目标（attack_hull/_ifv_hull/_auto_hull）kind ∈ 空中单位**时套用对空规则（SAM/AA/HEI/HE），不再用 `_mg_air != null` 强行切对空弹，无匹配弹种显式保持当前可用弹种；无目标显式保持当前可用弹种；`_auto_choice` 不再返回空串导致沿用旧弹。
- 手动覆盖：即使 `ammo_auto_player=true`，玩家用 Alt+V / 左下弹药条点击 / `request_select` 手动选弹后，**下一发必须以手动选择为准**（发射一次后清除覆盖恢复自动），不会被 AI 规则立即改回；`ammo_auto_player=false` 时全程手动。
- 已知限制：Leopard 2A7V 复合装甲被基础名义装甲表低估（既有，不重做）；TOW2B 顶攻未建模、仅保留 100mm 近似数据且不进池；HE 直接命中载具时 `apply_blast` 的装甲/伤害参数同样使用 `game_pen`（经 `armour_k`），故 HE 对载具的直接爆炸伤害随换算下降（HE 对步兵的爆炸半径/致死由 `blast_k` 决定，未削弱；软皮车辆仍可被 HE 直接击穿引爆）；不做破片/霰弹物理、不为 M1028 做逐颗霰丸、不实现 TOW2B 顶攻弹道。
二、KOH1 双开时隐藏多余固定行（`infantry_ui.gd::status_lines`）
- 当 `koh_ov` 为真（koh1 已接管物理层）时，不再追加“伤势：由断肢接管”行，也不再追加“状态：由断肢接管（倒地/治疗中）”固定行；保留 KOH1 动态行（断肢伤势/行动失能/后送/分诊）、压力、老兵、小队/全队士气行。KOH1 行为空时显示“KOH1：无伤情记录”，不出现空白面板。ABSENT 时保持原 v2.10.0 的 伤势/压力/老兵/状态 四行；UNSUPPORTED/联机客户端未同步的 KOH1 兼容提示行不变（同样不追加两个“由断肢接管”固定行）。不改 koh1 读取逻辑/文件/API。
三、“其它设置”里的界面字体大小（`ui/font_size.gd` 新增、`main.gd`）
- Alt+F8 主面板新增按钮“其它设置…”→ `_open_sub("other")`，子页标题“其它设置”，显示当前倍率（如 `1.00×`）、`-`/`+`（步长 0.05×）与“恢复默认（1.0）”按钮。
- 设置 `ui_font_scale`：float，默认 1.0，范围 0.8–1.5，步长 0.05，标签“界面字体大小倍率（0.8–1.5×）”；默认 1.0、即时生效、仅影响界面、恢复默认=1.0。**不加入 `MP_SYNC_KEYS`/`MP_DEFAULTS`/设置快照/握手哈希，不发给客户端**；纯客户端视觉设置，联机客户端也可本地修改（`_set_cfg` 对 `ui_font_scale` 放行），各客户端可不同。
- 运行时控制器 `ui/font_size.gd`：只扫描场景树中的 `Control`（2D UI），跳过 Node2D 下的单位兵牌/标记与 `Label3D`；对实际存在的标准字体大小主题项（`font_size` / `normal_font_size` / `bold_font_size` / `italics_font_size` / `bold_italics_font_size` / `mono_font_size`）记录原值与是否覆盖，再 `add_theme_font_size_override(key, max(1, round(原值 × scale)))`；`Label.label_settings.font_size` 记录原值后按同一比例缩放（共享 LabelSettings 只记一次）；`RichTextLabel` 五类字号覆盖；未知主题键不猜（`has_theme_font_size` 为假则跳过）。`ui_font_scale==1.0` 时恢复所有原值（原本有覆盖的恢复原值、原本无覆盖的移除覆盖、LabelSettings 恢复）并停止处理；动态新增节点走 `node_added` 弱引用队列（每帧预算 64，不每帧整树扫描）；`theme_changed`/外部改覆盖值时重新按比例应用；2 秒心跳只重排已登记控件并清理失效弱引用；与 `chinese_font_weight` 并存（只改字号，不用 TextServer embolden，不覆盖字重）。
- 不支持/未处理项：`PopupMenu` 等 Window 派生菜单不是 Control，不在扫描范围；`Label3D`、3D 世界文字与 Node2D 兵牌不缩放；只处理上述 6 个标准字号主题键 + `LabelSettings.font_size`，其它自定义主题项不猜。不修改全局游戏设置、不打包字体、不改 `chinese_font_weight`。
四、测试（0.1.250 无 koh1 隔离副本，headless；结果见发布包 `test-result-v2.10.1.txt`）
- `--ammo-selftest` 230/0（基线 165，新增 65：`v101.*` 数据/换算/池/AI/手动覆盖/校准）；`--crew-selftest` 633/0（基线 544；AMMO 子测 230、新增 `FONT.*` 24 项、`KOHUI.*` 更新/新增）；`--rp-netselftest` 252/0（基线 251；更新 `KOH1.ui_rows`、新增 `SETTINGS.ui_font_scale_client_local`）。stderr 错误种类与 v2.10.0 1A 基线逐项一致（仅引擎 headless 噪声：Steam 扩展/根证书/纹理为空/退出资源等），无 SCRIPT ERROR / Parse Error。
- 未实机项：图形界面目视/截图（Steam 未运行，窗口模式被 SteamGate 关闭）、真实双实例联机（同基线）；字体大小与“其它设置”子页只做节点级/无头自测（默认 1.0 无覆盖、1.25 缩放、1.0 精确恢复、动态节点、theme_changed、联机哈希不含、菜单打开/关闭/恢复）。

v2.10.0 逐车细化载具组件盒（只改布局数据/测试/文档；不改碰撞/穿深/伤害/HP/乘员/装甲/联机协议字段；联机协议仍为 4）：
- 28 辆地面车全部由通用模板改为逐车 AABB 布局（`crew/data/component_table.json`，version 1.1.0）：每车新增 `layout{type,powertrain,source[],confidence,pending_verify,note}`，逐车依据与置信度见模组内 `NOTES-v2.10.0-组件盒布局.md`。
- 动力布置：MBT（坦克/TANK、Leopard 2A7V、T-90/T-90A、T-72、T-90M、M1A2）与 BMP-3、BTR-80、TOS-1A、架桥坦克、挖掘机、地面无人车 后置；M2A3、M1130、飞毛腿、多用途 APC、卡车、冰雹、武装皮卡、2S35、弹药车、雷达车、防空、MRAP、4X4、喀秋莎 前置；MT-LB 保持中左。变速箱紧邻发动机（前置车型右前发动机 + 左/中前变速箱错开，其余上下分层或左右错开）。
- 武器/弹药/油罐/行走机构：炮塔旋转机构居中上半部（|x|≤0.25W、|z|≤0.25L），炮管前伸/炮闩居后（均在 hull 内）；T-90/T-90M/T-72/TANK/BMP-3/TOS-1A 弹药架在炮塔下方低位（轮盘），Leopard 2A7V 前左主弹药架，M1A2 炮塔尾舱高位，卡车/皮卡/火箭炮/MRAP 等在后部或货斗；油罐在侧舱（|x|≥0.25W）且不与动力舱完全重叠；履带/轮式 track_l/track_r 左右对称分侧。关键组件（engine/transmission/turret_drive/ammo_rack/fuel_tank）重叠上限收紧到 ≤10%（实测最大 4.3%）。
- 不新增组件类型、不改组件 HP/倍率/规则、不改 `cr_comp_pick` 优先级/判定；ERA 保持无盒（6 辆主战坦克 era 不建盒），直升机保持 `heli_zone_map`（不建盒）。
- 数据性质：high 仅用于有公开明确布置依据的 11 辆车（Leopard 2A7V、BMP-3、M2A3、T-90/T-90A、M1130、BTR-80、TOS-1A、Scud、T-72、T-90M、M1A2）；其余为公开车型/通用类别近似（medium）或具体车型不明（low，如 TANK、2S35、防空、雷达车、挖掘机、地面无人车），均标 `pending_verify=true`（MT-LB(17) 沿用 v2.4.6 为 medium/pending=false）。未逐车核对拆解图/实车测量，不宣称实车精确。
- 测试（无头）：`POS.bounds_all_ground`、`POS.key_overlap_budget`、`POS.fix_m2a3_engine_front_right`、`POS.fix_mtlb_engine_mid_left`、`POS.fix_m1130_engine_front`、`POS.fix_scud_engine_front`、`POS.unchanged_meta`、`COMP.box_present_ground`、`COMP.box_hit_all_31` 全部通过；新增 `POS.layout_meta`、`POS.engine_layout`、`POS.turret_ring_center`、`POS.tracks_sides`、`POS.ammo_and_fuel`、`POS.key_overlap_target10`；`COMP.shot_pen_transmission` 的测试夹具改为 M2A3(9)（T-90 传动随实车后置，断言语义不变）。详见 `test-result-v2.10.0.txt`。
- 版本同步 2.10.0：`mod.json`、`main.gd` 头部/标题、`crew_subsystem.gd::MOD_VERSION`、`rp_protocol.gd`/`rp_net.gd::MOD_VERSION`、`README.txt`、`CHANGELOG.md`；协议 4 与 v2.9.0 设置键/字段/哈希不变。

v2.10.0 增补（1A，版本号保持 2.10.0、协议保持 4）：
- 弹药悬停显示弹种种类（`ammo/ammo_ui.gd`）：鼠标移到弹药按钮（含余量 0 的 disabled 按钮，由外层包装节点接悬停）显示「ID · 弹种名 · 弹种：英文代号（中文类别名）」，例 `3BM42 · 3BM42 Mango · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）`；中文映射覆盖 APFSDS/APDS/AP/HEAT/HE/HEI/API/HEIAP/Canister/ATGM/Rocket/Smoke/SAM/Artillery/MLRS/Missile，未知 class 原样显示不猜。
- 装填时间显示最终值（`ammo/ammo_subsystem.gd::get_rows()` 新增 `reload_eff`）：与实际开火同一公式 `reload_time(spec, Realism+老兵系数, _cr_reload_mult())`，自动装填只取 `reload_s`，人工装填乘老兵与乘员倍率各一次；`ammo_ui.gd` 槽位标题改显示当前选中弹种最终值（如 `主炮弹种(5.0s)`），`_sig_of()` 纳入最终值，老兵晋级/乘员受伤/缺装填手时面板自动重建。联机客户端只显示房主权威值：`KIND_AMMO`/`SUB_AMMO_FULL` 槽记录尾部追加 `n × reload_eff u16`（0.01s），协议 4 与既有字段不变。
- 老兵装填平衡：人工装填改用 Realism+ 专用系数 `VET_RELOAD_MUL=[1.0,0.945,0.89,0.83,0.76923]`（不改游戏本体 `Veterancy.GUN_RELOAD_MUL`）；最高档 10/13≈0.76923 对应 War Thunder 王牌车组比例（Leopard 2A7V 7.8→6.0、M1A2 6.5→5.0、M2A3 TOW 13→10 均≈0.769），表内新增 `reload_ace_s` 并写入 `reload_note`；满员最高老兵≈0.769×基础（不叠到 0.75 以下），缺装填手 ×2.0；自动装填各档不变。`ammo_table.json` 版本 2.1.0。
- 增补后无头自测（0.1.250 隔离副本）：`--ammo-selftest` 165/0、`--crew-selftest` 544/0、`--rp-netselftest` 251/0（基线 122/489/250；新增 1A 用例见 CHANGELOG 与 `test-result-v2.10.0-1A.txt`）。

v2.9.0 载具分弹种与断肢 UI（联机协议 3→4，不兼容 v2.8.0 及更早客户端；不新增破片系统，不改 koh1）：
一、载具分弹种（`ammo/` 并入模组；设置 `ammo_system` 默认开，原版难度/客户端未握手回退；关闭 `ammo_system` 完全等同 v2.8.0）
- 受支持 8 辆车共 9 个槽位（其余 24 辆车不启用分弹种/不改进弹链、直升机、火炮/MLRS/SAM/SCUD 装填）：TANK(0) 主炮；LEOPARD 2A7V(7) 主炮；BMP-3(8) 主炮+导弹；M2A3 Bradley(9) 导弹；T-90/T-90A(12) 主炮；T-72(27) 主炮；T-90M(29) 主炮；M1A2(30) 主炮。
- 弹种与弹药池（表内权重，最大余数法分配；池和始终等于 hull_ammo.shells/tows；打空按表顺序回退；全空不发射空弹）：
  * TANK(0) shell：3BM42×10 / 3BM46×4 / 3BK18M×4 / 3OF26×6（基准 24，默认 3BM42）
  * LEOPARD 2A7V(7) shell：DM53A1×10 / DM63A1×4 / DM12A1×4 / DM11×6（基准 24，默认 DM53A1）
  * BMP-3(8) shell：3UOF19×12；tow：9M117M1×4（基准 12 / 4）
  * M2A3 Bradley(9) tow：TOW2B×4（基准 4）
  * T-90 (T-90A)(12) shell：3BM42×10 / 3BM46×4 / 3BK18M×4 / 3OF26×6（基准 24，默认 3BM42）
  * T-72(27) shell：3BM22×8 / 3BM42×6 / 3BK18M×4 / 3OF26×6（基准 24，默认 3BM22）
  * T-90M(29) shell：3BM60×10 / 3BM42×4 / 3BK18M×4 / 3OF26×6（基准 24，默认 3BM60）
  * M1A2(30) shell：M829A2×12 / M829A3×4 / M830A1×6 / M1028×2（基准 24，默认 M829A2）
- 装填时间（取 War Thunder Wiki 对应载具 Reload 的“白板/基础/未加乘员等级”值，不取满级/王牌；WT 无对应页时取公开同族数据并在表内标注不确定性）：
  | 载具(槽位) | reload_s | 模式 | WT 来源/说明 |
  | TANK(0) shell | 7.0 | auto | https://wiki.warthunder.com/T-90A （WT 无通用 TANK；游戏 Kind.TANK 默认映射 T-90 系列，取 T-90A 125mm 2A46M-5 自动装填 7s；型号不确定性） |
  | LEOPARD 2A7V(7) shell | 7.8 | manual | https://wiki.warthunder.com/Leopard_2A7V （120mm Rh120 L/55 A1 basic 7.8s；aces 6.0s；取 7.8s） |
  | BMP-3(8) shell | 4.0 | auto | https://wiki.warthunder.com/BMP-3 （100mm 2A70 Autoloader 4s，48 发/待发 22） |
  | BMP-3(8) tow | 4.0 | auto | 同上（WT 未单列 9M117M1 炮射导弹装填；同炮自动装填按 4s 计，存在不确定性） |
  | M2A3 Bradley(9) tow | 13.0 | manual | https://wiki.warthunder.com/M3A3_Bradley （M2A3 页面 404；取同族 M3A3 BGM-71 TOW basic 13s；aces 10s；2 发待发；同族不确定性） |
  | T-90/T-90A(12) shell | 7.0 | auto | https://wiki.warthunder.com/T-90A （125mm 2A46M-5 Autoloader 7s） |
  | T-72(27) shell | 7.0 | auto | https://wiki.warthunder.com/T-72A （游戏未细分型号；T-72A 125mm 2A46 7s；不确定性） |
  | T-90M(29) shell | 7.0 | auto | https://wiki.warthunder.com/T-90M （125mm 2A46M-5 Autoloader 7s） |
  | M1A2(30) shell | 6.5 | manual | https://wiki.warthunder.com/M1A2_Abrams （120mm M256 basic 6.5s；aces 5.0s；取 6.5s） |
  - 公式：auto（自动装填机）只取 `reload_s`（乘员等级/装填手不影响机械装填）；manual（人工装填）为 `reload_s × Realism+ 老兵系数 VET_RELOAD_MUL[crew_grade] × Realism+ 乘员倍率(_cr_reload_mult)`（v2.10.0 1A 起改用 Realism+ 专用系数，不再用原版 `Veterancy.GUN_RELOAD_MUL`；最高档 0.76923）。`vehicle_refined._fire`/`_fire_tow` 直接覆盖 `_reload_t`/`_tow_t`，倍率只算一次，不二次乘旧 `RELOAD=13.5`/`TOW_RELOAD=45.0`；无 `reload_s` 时回退旧常量。`ammo` 条目可单独覆盖槽位 `reload_s/reload_mode/reload_source`。主炮弹壳与 TOW 各用对应弹种装填，互不串用。`crew_refinement` 关闭时弹药仍可单独工作（只不启用乘员/装甲/跳弹逻辑）。
- AI 自动选弹（`ammo_auto_ai` 默认开；仅单机/房主）：装甲目标→最高穿深 APFSDS/AP（无则 HEAT/ATGM/HE）；轻/软目标→HEAT（无则 HE）；步兵目标且无载具目标→HE（无则 HEAT/ATGM/APFSDS/AP）；空中目标→SAM/AA/HEI/HE（无合适弹种保持）；无目标保持当前弹种不随机切换；一次射击只结算一次。玩家载具默认手动（`ammo_auto_player=false`），AI 自动选弹不会覆盖玩家手动选择；开启后玩家车也自动选弹（手动改选仍生效于下一发）。
- 手动切弹：选中单辆受支持载具后左下角弹药条（每槽一行，▶ 高亮当前弹种，显示余量与该弹种装填秒数，可点击切换；自动避让原版左下角载具卡与 Realism+ 乘员/步兵底部面板；多选/未选中/原版难度/客户端未同步时隐藏并回退原版）；`Alt+V` 循环切换（跳过余量 0 的弹种；多选同类载具一起切；只影响下一发，不重置进行中的装填，无额外费用）。
二、联机（协议 4；与 v2.8.0 客户端不兼容）
- `PROTO=4`、`MOD_VERSION=2.9.0`；`SYNC_KEYS` 新增 `ammo_system/ammo_auto_ai/ammo_auto_player`；协议 3 的 HELLO/ACK 直接拒绝。
- 新增 `KIND_AMMO=255`（0.1.250 原生 NetPart 未占用）与 `SUB_AMMO_FULL=7`：房主每 1 秒心跳 + 状态变化时发送受支持载具弹药快照（槽位、当前所选索引/对应表内弹种、各弹种余量/上限、主炮与 TOW 剩余装填、已开火次数、版本序号、玩家标志），晚加入客户端随 `SUB_AMMO_FULL` 收全量；客户端 UI 只读快照，不本地扣弹、不本地自动选弹。
- 客户端切弹发 `MSG_RP t=3`（u32 载具 net_id、u16 槽位、u16 弹种索引）；房主用 `Net.session` 的 peer→team 映射（team_of Callable 或 clients[id].team，读不到按 host_versus 默认）校验该客户端队伍拥有/可指挥该载具后调用 `host_select`；他队/未知/已毁/非法槽位/非法索引/截断载荷均拒绝并记录，保持旧状态；客户端等待房主新快照。房主权威结算；断开/重置/对局结束清空状态。设置同步三项，客户端 Alt+F8 只读。
三、koh1 双开时步兵面板（只读 koh1 公开 API，不修改/不打包 koh1；保留旧 `status_line` 兼容）
- 选中单个步兵后，`infantry_ui.gd` 显示完整只读块（行容量 16，520 宽自动换行，空行隐藏，不压下方按钮）：
  * 保留“伤势：由断肢接管”（不再显示 Realism+ 自己的流血/腿伤明细，不重复两套“伤势”）
  * 断肢：`get_medical_status(id).lines` 全部行原样（最多 3 行；疾病/感染等行同样原样，如“左腿已断 · 右腿贯穿伤2 · 出血1.5”“留院治疗中 12s”“肢体质量 0.75”）
  * 行动：倒地/失能（incapacitated|incap）/无法移动（mobile=false）/需担架/断臂 N/断腿 N/阵亡（alive=false）
  * 后送：`evac_tier` 0 自救、1 战地急救、2 担架→帐篷、3 危重后送，附 `evac_state` 与“受阻”（blocked）
  * 分诊：`get_triage().need`：basic→战地急救/基础、surgery→外科/医院、rehab→康复/义肢，新值按原样显示，并附 `policy`/`tier`
  * 压力、老兵、状态提示、小队/全队士气照旧。
- 状态：无 koh1（ABSENT）完全不显示 koh1 行；KOH1 UNSUPPORTED 显示“KOH1：已启用但接口不可识别（Realism+ 已让位物理层）”；联机客户端 koh1 未同步显示“KOH1：未同步（以房主为准）”；koh1 启用/禁用/切换后面板即时更新不残留旧行；UI 行变化写 `[realism][koh1] UI ...` 日志。
四、测试与限制
- 0.1.250 隔离副本 headless：`--ammo-selftest` 122/0、`--crew-selftest` 483/0、`--rp-netselftest` 250/0（无 koh1 与真实 koh1 v5.3.4 两套副本）、`--rp-perftest` 10/0（详见 `test-result-v2.9.0.txt`）。
- 未实机项：真实双实例联机、图形界面目视左下弹药条与步兵面板换行/避让（以无头单测与数据/节点级测试为准）。

联机使用须知（v2.5.0 起）：
- 仅限同版本、同协议、同设置的好友/私服联机（PvE/PvP）：房主权威，客户端只显示房主结果；所有玩家必须安装相同版本 Realism+（当前 v2.10.2 / 协议 4；不兼容 v2.8.0 及更早客户端；`net/` 握手版本字段保持 2.10.0 未改）与相同版本的断肢模组（koh1，若启用；已核对 v5.2.3 与 v5.3.4）。
- 不同版本、未安装 Realism+、或设置不同：按 Realism+ 握手拒绝或回退关闭（设置不同时以房主设置为准，客户端只读），绝不带着不一致的规则继续。koh1 启用状态/版本/API 不一致同样拒绝或回退关闭。
- 不做公开服务器反作弊、主机迁移或新联机架构；联机版仍属实验性，需真实双机复测。

v2.8.0 性能优化与原版载具卡绘制层（只改实现，不改玩法数值/规则/设置默认值/协议 3/同步字段；老兵隐藏 XP 不动）：
- 步兵空间查询：`_rp_spatial` 由 O(N²) 全量两两比较改为均匀网格（cell 8m，按队分桶 + 圆形桶裁剪；同队 10m、敌队 30m 一次查询累计 enemy8/12/15/30 与班长 8/10m；处决候选 1.5m、搜刮尸体 2m、战友协助 3.5m 在同一轮网格内完成；每个候选仍用真实 `distance_to` 精确判定，字段名与含义不变；最近候选并列时取更小 instance_id）。
- 战友协助不再在 20Hz 的 `_rp_tick_one` 里全量扫描 `living`，改由 `_rp_spatial`（0.25s 粒度）同轮写入 `_rp` 与 `_sol_p["buddy"]`，自救速度 ×1.25 与 UI 读取方式不变；`_rp_buddy_near` 保留为测试/兼容包装。
- 载具卡 vm 补丁按签名缓存（载具 id/kind/seats/各席 alive/filler/records/履带与爆胎（原生+组件）/血量文本/原生 harm 词）：签名不变时 dossier 每帧重建 vm 只复用缓存的 crew/plan/harm 三个字段，不重建；乘员/履带/爆胎变化立即重建并刷新绘制层。
- 兵牌血量补丁在 `_process` 中降频到 10Hz（每 100ms 一次；直接调用 `_patch_marks()` 的测试不受影响）；士气更新（1 秒一次）减少临时数组/字典创建，公式与滞回不变；疼痛/休克/骨折/挤压伤/感染等计时器保持 20Hz（保证数值与时长不变）。
- 轻量性能统计（`_pf_spatial_passes/spatial_pair_checks/buddy_pair_checks/tick_soldiers/hull_patch_calls/hull_patch_rebuilds/marks_patch_calls/morale_calls/grid_cells`）默认静默只累计；`--rp-perftest` 无头入口用 160 个合成士兵（密集城区/稀疏，固定种子）对比旧暴力参考实现与新网格的字段等价、pair checks 与耗时（详见发布包 `性能对比-v2.8.0.md`）。
- 原版左下角载具卡绘制层：新增 `ui/hull_seat_overlay.gd`（Control 子节点，挂在原版 HullCard 的绘制子节点上，随卡片释放自动清理），只绘制 `vm.plan.seats` 中索引 ≥2 的第 3/4 席额外乘员点（seats[0]/seats[1] 仍由原版绘制，不重画）；地面车第 3 席车长位(body 30%,38%)、第 4 席装填手位(body 30%,72%)，直升机在机身椭圆内 a0+(-0.06L, ∓0.10H)；样式与原版 `_seat` 一致（1 存活小点 / 2 阵亡大淡红圈+红点 / 3 待补位橙点 / 0 不画）；随卡片几何、入场 lift 动画与断履/乘员变化刷新；不改游戏 `hull_card.gd`/`hull_readout.gd`/`dossier.gd` 文件与 pck。
- 测试：`--crew-selftest` 315/0；`--rp-netselftest` 202 项全部保持通过并新增空间索引等价/缓存/绘制层测试；`--rp-perftest` 输出等价与性能对比；真实 koh1 v5.3.4 隔离副本继续 COMPAT 无 SCRIPT ERROR。

v2.7.0 步兵全量（老兵隐藏 XP 系统不动：不接 record.xp/grade、不写回原版军衔/经验；新增 5 个设置默认开启，inf_trauma_real 默认关闭；均受 parts_inf、原版难度、联机握手门控约束；联机客户端只读）：
- koh1 复核至 v5.3.4（API_VER=1、VERSION_STR=5.3.4、NET_SNAPSHOT_VERSION=5.2.0）：三态判定、让位清单、只读联动（evac_tier/断肢/分诊/医疗停止）与联机握手字段（koh1_present/active/version/api/net_full）沿用 v2.6.0；v5.3.4 新增 0.1.250 native profile（v250，18 parts），0.1.250 上 koh1 联机通道 net_koh1 是否可用取决于其原生 overlay 是否挂载；koh1_net_full 为真时客户端面板用本地 koh1 状态，为假时继续显示「KOH1：未同步（以房主为准）」；压力仍由房主同步、客户端不计算。
- 独立物理伤情层（仅 KOH1_ABSENT 且 inf_trauma 开启；koh1 启用时整体让位）：命中区域为**近似估算**（无真实弹着点：趴姿偏腿/躯干、站姿按概率表，不声称逐发真实命中）；每次有效伤害 pain += clamp(dmg×0.4, 3, 25)，dmg≥20 或近失弹时 shock += clamp(dmg×0.5, 0, 35)；流血中 pain +0.8/s，无新伤/流血时 pain −0.5/s，shock −1.5/s；清醒自救完成 pain −25（不回 HP）；pain 使瞄准 ×(1+pain/300)、自救时间 ×(1+pain/250)；shock≥60 暂停清醒自救并额外瞄准 ×1.15，降到 30 以下恢复；肢体命中且 dmg≥15 时 15% 概率骨折 60s（腿骨折跛行强度至少 0.28 档，臂骨折瞄准 ×1.35，疼痛 +15，being_healed 提前结束）；爆炸命中腿/躯干或 dmg≥30 时挤压伤 30s（pain +15、自救速度 ×0.8）；wound_load 0–100 汇总流血/肢体伤/骨折/挤压伤/休克/感染供 UI 与修正；inf_blast 的纯 suppression 保留。inf_trauma 关闭时保持旧 55% 概率表基线不变。
- 真实创伤可选档 inf_trauma_real（默认关；仅 KOH1_ABSENT + inf_trauma 开启时生效，koh1 启用时强制忽略）：近似命中区域为头部时 97% 直接死亡（3% 进入重度头部伤）；躯干/关键器官命中累计 organ_hits，第 4 次必死，第 1–3 次每次本局内不可逆属性扣除（瞄准 ×0.94、自救/移动 ×0.96 叠加，仅本局，不写 record/存档）；有限感染链：未处理伤口/流血连续 45s → 感染（pain +0.3/s、stress +0.3/s），再 60s → 脓毒症（pain +0.5/s、shock +0.6/s、stress +0.5/s），再 90s → 死亡；being_healed 可中断/治疗，清醒自救完成会中断未处理计时。
- 急救链 inf_aidchain（仅无 koh1）：清醒自救 8/10s 规则保留并受疼痛/休克/挤压伤影响；3.5m 内 1 名未倒地、未压制、未移动/开火的同阵营友军使自救速度 ×1.25（只叠一次）；面板显示分诊标签 紧急/优先/轻伤/稳定；不新增消耗品/动画/命令。
- 小队/全队士气 inf_morale（0–100，房主/单机计算，客户端只显示；敌方同规则但不显示敌方数据）：以 Squad（members/leader/chosen_leader/team/cohesion_level）与 _rp.stress 为输入，1 秒更新；team_morale = clamp(100 − 0.40×avg_stress − 35×panic_ratio − 100×loss_ratio, 0, 100)；squad_morale 同式另加 班长存活 +8、20m 内班长 +4、cohesion_level×2；滞回 <25 崩溃、>35 恢复，初值 70；压力倍率按士气 ≥75 ×0.95 / 50–74 ×1.0 / 25–49 ×1.1 / <25 ×1.2，小队与全队叠乘上限 1.5；投降门槛 90 下调为小队崩溃 85、全队崩溃 82（取最低，最后抵抗期间不能投降）；最后抵抗：全队崩溃且存活人数 ≤ max(3, 35% 初始人数) 且 30m 内有敌人 → 20 秒内压力获取 ×0.5 且不能投降（冷却 30 秒）；投降连锁：同阵营 30m 内有友军投降 → 其他士兵 +8 压力（每来源 10 秒冷却）；同小队 20m 内有人进入压力 ≥90 → 其他队友 15 秒内每秒 +1.5 压力（冷却 30 秒）；同小队阵亡沿用 +18 并记录 20 秒低落（仅状态提示）。inf_psych 关闭时士气心理效果与显示关闭。
- 指挥通信 inf_command：班长阵亡/失联后小队进入 15 秒通信中断，存活成员 brain.discipline/patience ×0.72，到期恢复原值（字段缺失只警告不新增 AI 字段）；如存在 Squad.focus 且当前为空/失效，轻量指向 40m 内最近敌人（不覆盖游戏已有 focus，不自建 AI 记忆）。
- 步兵面板（infantry_ui.gd）：保留 伤势/压力/老兵/状态 四行；无 koh1 且 inf_trauma 开启时新增「伤情：疼痛/休克/伤口负荷/骨折/挤压伤/感染/脓毒症/器官命中/分诊」行（无伤隐藏细节）；新增「小队士气：xx（稳定/动摇/低落/崩溃）」「全队士气：xx（…）」两行；状态行后追加 最后抵抗/通信中断/战友协助/低落/骨折/休克/挤压伤/感染/脓毒症 提示；koh1 行与「由断肢接管」保留。
- 原版左下角载具卡同步（不改 hull_readout.gd / hull_card.gd，只原地补丁 vm 字典，不新增扫描）：vm.crew 按真实 seats() 显示全部 3/4 行（沿用 seat/rank/name/empty/grade/faction/lead，已阵亡/缺员显示空行 empty=true，不伪造乘员名）；vm.plan.seats 按真实座位数生成；断履/断轮：原生 track_gone/tracks_dead 或 Realism+ 组件 track_l/track_r dead → plan.track[side]=2，恢复/修复后回到正常；vm.harm 同步 TRACK OFF/IMMOBILISED 与轮式车 TYRE BLOWN、全部座位 NO DRIVER/GUN SILENT/NO <岗位>（不重复添加）；联机客户端用 puppet 乘员 alive/records 与 _veh 组件状态显示；koh1 开关不影响载具卡。注意这是原版左下角卡，不是 Realism+ 自己的底部组件面板。
- 联机（协议 2 → 3）：KIND_INF 由 20 字节扩到 31 字节，追加 pain/shock/wound_load/fracture_t/fracture_part/crush_t/organ_hits/flags2（感染/脓毒症/休克锁定/战友协助/小队崩溃/全队崩溃/最后抵抗/低落）/squad_morale/team_morale/comms_t；设置同步新增 inf_trauma/inf_trauma_real/inf_aidchain/inf_morale/inf_command；客户端不独立结算、不写共享属性，只写显示镜像；晚加入随 KIND_INF 全量；协议不一致照旧拒绝。
- 测试：`--crew-selftest` 315/0；`--rp-netselftest` 在 v2.6.0 的 150 项基础上新增 KOH1.compat_534、TRAUMA.*、AID.*、MORALE.*、CMD.*、HULL.*、MPINF.*、XP.* 等（数量见发布包 test-result-v2.7.0.txt）；真实 koh1 v5.3.4 + Realism+ v2.7.0 隔离副本与无 koh1 隔离副本均跑自检；真实双实例联机仍为未实机联机。

v2.6.0 断肢（koh1 v5.2.3）共存与只读联动（koh1 为可选外部模组，不是依赖；不修改/不打包 koh1 任何文件）：
- 检测三态：KOH1_ABSENT（无 koh1 或 koh1 未启用 → Realism+ 全功能）/ KOH1_COMPAT（koh1 API 1 且版本 ≥ 5.2.3；更高版本同 API 按兼容处理并记录）/ KOH1_UNSUPPORTED（koh1 启用但 API 不可识别 → 保守关闭 Realism+ 重叠物理层、保留不重叠功能并日志警告）。每 0.25 秒轮询 root.meta["koh1"]（回退 /root/Mod_koh1_core），支持加载顺序与运行时切换。
- 让位（COMPAT/UNSUPPORTED，单机与联机房主）：停用 _sol_effects 的 55% 随机部位判定与躯干流血；停用 inf_parts 的腿慢/臂伤散布/头部踉跄；_rp_refresh_aim 不写 aim_spread（含 inf_psych 压力瞄准修正与 inf_blast 修正）；inf_blast 只保留纯 suppression（原版属性），不写 hit_limp/受伤/出血；inf_selfaid 的清醒自救/倒地自稳/流血死亡窗口/爬行限速全部停用；_rp_clear_all/_sol_restore 在 koh1 激活时不恢复/不写 aim_spread/hit_limp/hit_limp_leg/stagger_t；处决保留但对 koh1 显示在医疗/后送流程的目标不抢杀；koh1 已接管（倒地/失能/医疗后送）的单位不再被 Realism+ 投降/装死抢控制。压力对瞄准的影响因不写 aim_spread 而不生效（共存取舍，不另造平行瞄准属性）。
- 只读联动：get_incapacitation（evac_tier/arms_lost/legs_lost/downed/incap/evac_state/requires_stretcher）、get_triage（need: basic/surgery/rehab）、get_medical_status（短句）、is_net_full。伤情→压力（仅 inf_psych 开启、房主/单机；沿用 0.25s 压力节流与老兵/领导/硬核倍率）：evac_tier 1/2/3 每秒 +0.5/+1.0/+1.5；arms_lost+legs_lost>0 额外 +0.5/s（上限 evac_tier 档 +0.5）；triage surgery +0.5/s、rehab +0.2/s；being_healed 或 evac_state 为 admitted/evac/native_pickup 或 koh1 医疗短句显示治疗/后送/担架时停止；刚失能 +15 每次倒地只计一次；高伤情单位更快到达 90 阈值投降/装死。
- 面板：选中步兵面板保留伤势/压力/老兵/状态四行；koh1 激活时伤势行显示「由断肢接管」、状态行显示「由断肢接管（倒地/治疗中）」并新增一行「KOH1：后送 T… ｜ 需担架 ｜ 分诊:surgery ｜ 留院治疗中 12s …」；无 koh1 时不显示该行。联机客户端 koh1 未同步（is_net_full 非 true）时显示「KOH1：未同步（以房主为准）」。
- 联机（协议 2）：设置/握手快照新增 koh1_present、koh1_active、koh1_version、koh1_api、koh1_net_full；双方 koh1 启用状态必须一致，都启用时版本与 API 必须一致，否则房主拒绝该客户端（ACK 附带客户端 koh1 字段）或 Realism+ 回退关闭，客户端收到不一致设置快照也会停用并回 NACK；客户端不运行伤情/压力计算，只显示房主经 KIND_INF 同步的 stress；koh1 自身伤势同步走 koh1 自己的通道（Realism+ 不改其消息号与 handler）。
- 关闭/退出 koh1 后恢复 Realism+ 完整物理层并重新采样 aim_spread/hit_limp 基线（不用旧基线覆盖 koh1 当前值）。
- 0.1.250 说明：koh1 v5.2.3 的 native overlay 只按 0.1.246/0.1.247/0.1.249 哈希构建，0.1.250 上不加载 native 部分，koh1 以纯脚本/Safe 模式运行（无扩展医疗建筑/AI/原生桥，联机快照通道 net_koh1 在无 native Net 通道时 dormant）；Realism+ 不修改官方 pck、不伪造哈希。

v2.5.1 修补（只改联机握手等待、说明文档与测试记录；单机/联机数值、同步字段、UI 文案、版本门控不变）：
- 修复联机握手超时误拒：Realism+ 的 HELLO 是在客户端 LIVE 后的 STATE/catch-up 阶段下发；旧版从 LIVE 起只等 4 秒，大图/慢机 catch-up 超过 4 秒会在客户端回 ACK 前被误拒。现在改为等客户端 catch-up 完成（clients[id].catchup_t 被清除）后再给 6 秒宽限；catch-up 进行中只受 120 秒绝对上限约束；读不到 catch-up 状态时按 LIVE 起 30 秒保守等待；已收到 ACK 的客户端不会被后续计时误拒。未安装/旧版 Realism+ 的客户端最终仍会被拒绝或要求回退，拒绝理由、HELLO/ACK/NACK/DISABLE 语义、NetPart kind 251–254 / 事件 252 / MSG 29 均不变。
- 重写免工坊安装包顶层 README（与 SE 模组 README 一致）：改为说明同版本/同协议/同设置好友私服联机、房主权威与客户端只读，并删除旧版禁止联机的错误说明。
- 测试：新增握手超时无头单测 12 项（慢 catch-up 10 秒不拒、catch-up 完成后宽限内不拒/超时拒绝、快 catch-up+ACK 通过、先 ACK 后登记不误拒、读不到 catch-up 状态 30 秒兜底、catch-up 永不完成的 120 秒上限、拒绝接口不可用回退关闭）；`--rp-netselftest` 共 100 项通过；`--crew-selftest` 315 项保持通过。本机未做真实双实例联机（原因见发布包测试结果），不把单测当联机验证。

v2.5.0 联机适配（好友/私服 PvE 与 PvP；单机、原版难度、SoloSplit、数值与 UI 不变）：
- 房主权威：同版本（Realism+ v2.6.0 / 协议 2）且握手的客户端加入后，Realism+ 的装甲/组件/乘员/步兵 RP 结算、随机、目标威胁排序、爆炸免死补判、普通击毁车组与 bay 全灭只在房主执行；客户端不再各自 roll 随机或执行 _die/全灭，只接收并显示房主结果。
- 握手：房主随加入事件下发 HELLO（版本+协议+设置快照）；客户端校验后回 ACK。版本/协议不一致或未安装 Realism+（超时无 ACK）的客户端会被房主拒绝；拒绝接口不可用时 Realism+ 在联机中整体回退关闭。（v2.5.0 为 LIVE 起 4 秒；v2.5.1 起改为 catch-up 感知，见上。）
- 设置：联机以房主设置为准（difficulty、armor_scale、kind_balance、parts_*、crew_refinement、全部步兵/载具/直升机开关）；客户端 F8/Alt+F6 面板只读并提示；房主改设置即时广播。
- 同步内容：载具绝对 HP/上限、发动机/方向机/起火/观瞄/ERA/弹药架倒计时/组件 HP 与失效、直升机尾桨/起火/旋翼/挂架/导弹架；乘员 1-4 座位状态/昏迷/受伤/死亡/换岗/接替/逃兵与全灭标记；步兵流血/腿伤/臂伤/头伤/压力/老兵经验/清醒自救/倒地自稳/装死/投降/处决与搜刮进度/死因分类。晚加入客户端获得完整状态。
- 新增无头单测 `--rp-netselftest`；原 `--crew-selftest` 315 项保持通过。未做真实双实例联机验证（受发行版参数封闭与无头启动耗时限制），详见发布包内测试结果与协议说明。

拟真强化 · Realism+ v2.4.10（DefiladeSE 模组）

v2.4.10 适配正式版 v0.1.250 的官方 Balance1218（不改 Realism+ 目标血量、不叠加 360 基础值）：
- 官方 0.1.250 把坦克 HP 从 300 提到 360、弹药车 HP×1.2，并改坦克炮射程/步战 TOW 射程等；Realism+ 仍以自身上限（平衡 1.5×、硬核 1.8× × KIND_SCALE）为准。坦克/主战目标血量现在相当于官方 360 的 1.25×/1.50×，不再按旧 300 看。
- `main.gd::_vanilla_max()` 现读取 0.1.250 `Balance1218` 的官方原版上限：CLASS_MBT 坦克 360、kind 10 弹药车 198（165×1.2）；只用于比例/原版档/显示归一化，`kind_balance` 开启时 Realism+ 目标血量保持原值不变。0.1.249 及更早版本自动回退旧 300×HP_SCALE。
- 版本常量：`EXPECTED_GAME_VERSION="0.1.250"`、`MOD_VERSION="2.4.10"`；三张数据表 `game_version="v0.1.250"`；版本门控仍接受同 major.minor。
- 自测：新增 `V250.vanilla_tank_hp`、`V250.vanilla_ammo_hp`、`V250.vanilla_ifv_unchanged` 3 项；0.1.250 与 0.1.249 隔离副本 `--crew-selftest` 均 **315 项全部通过**（原 312 + 3），fail=0。未做实机对局验证。

v2.4.9 修复（不改原版 BLAST_SURVIVAL 本身，不改同档其他规则）：
- 问题：原版 `apply_blast` 的 `BLAST_SURVIVAL`（65% 概率）会把本应致死的步兵强留在 11 HP 并标记 `blast_spared=true`，随后走击飞/爬起；旧 `lethal_blast` 只判倒地且倒地前 HP>=58，因此漏掉这类“没倒地但免死”的步兵，出现被炸后不死还能爬起来。
- 修复：`lethal_blast` 开启时，若目标 `blast_spared=true`、未倒地、当前 HP<=11（`BLAST_SPARED_HP_REF=11.0`）且爆炸前 HP>11，则补判 `_die()` 并计入爆炸击杀；不把 30 HP 等“普通击飞”误杀。原版关闭/门控关闭/原版难度时保持原版行为。
- 自测：新增 `RP.lethal_blast_spared_killed`、`RP.lethal_blast_spared_hp_keep`、`RP.blast_spared_kept_when_off` 3 项；`--crew-selftest` 在 0.1.249 隔离副本 **312 项全部通过**（原 309 + 3），fail=0。修复测试类 `ThreatSoldierV248` 的 `visible` 与原生 `CharacterBody3D` 成员冲突（改 `seen`）。尚未实机复测。

v2.4.8 追加（只改变 AI 瞄准目标排序，不改伤害、索敌范围、武器射速或开火条件）：
- 主炮与机枪统一按“对自身威胁度”从高到低选择目标：正在锁定本车（brain.attack_hull == 本车）> ATGM > 火箭筒 > LMG/精确射手 > 步枪 > 支援 > 其他。
- 正在瞄准本车拥有最高优先级，即使该兵种本身火力较低；同档目标再按距离择优，避免远距离高威胁目标被近处普通步兵挤掉。
- 主炮保留原版候选过滤、扎堆和可见性检查，只在排序结果上重排；机枪保留可见性、射程、压制/移动等次级加权。当前目标仅有极小同分稳定奖励，不会跨威胁档抢占。
- 门控关闭、原版难度或联机/PvE 时直接回退原版 `_rank_targets` / `_mg_pick`；玩家手动指定目标与攻击命令不受影响。
- 自测：新增 `AIM.*` 6 项（主炮完整威胁顺序、锁定本车的步枪兵优先于 ATGM、同档距离择优、机枪同一优先级、解除锁定后改选 ATGM、空候选安全）；0.1.247 隔离副本 `--crew-selftest` **309 项全部通过**（原 303 + 新增 6），fail=0。

v2.4.7 追加（玩法数值、难度、门控、组件位置与打包结构不变；版本 2.4.7）：
- 普通击毁时搭载步兵随车全灭：Realism+ 乘员子系统激活时，注入 `vehicle_refined.gd::_knocked_out(from)` 在 `super._knocked_out(from)` 之前对有效 `bay` 调用 `bay.lost_with_hull(global_position)`；原版 `TroopBay.lost_with_hull` 清空 `inside`/`on_top` 并使仍在车内的搭载步兵死亡（`lost += 人数`）；随后基类再走 `bay.on_hull_killed(from)` 时列表已空，不再 `bail_out()` 跳车或 `throw_riders()` 甩出，`_exit_queue` 无遗留。
- 只影响 `inside`/`on_top`：已提前下车、位于车外的独立步兵不在 `bay` 列表内，不追踪、不受伤。
- 重复调用/殉爆/全损：`bay.lost_with_hull` 对已空列表不再增 `lost`、不重复结算；殉爆/全损原有全灭保持原样；不改 `troop_bay.gd`、不改 `bay.on_hull_killed` 本体、不改 `vehicle.gd::_knocked_out`。直升机有 `bay` 按同一规则处理；无 `bay` 直升机保持原 `cr_on_vehicle_knocked_out`。
- 门控回退：`crew_refinement` 关闭、原版难度、联机/PvE 或门控 `active=false` 时不预清 `bay`，仍走原版 `bay.on_hull_killed`（原有车组逃生/搭载步兵跳车行为不变）；未新增开关。
- 自测：新增 `BAY.*`（真实 `TroopBay.lost_with_hull` 清空/致死/车外不动/重复不计数、注入 `_knocked_out` 先清 bay 再 super、乘员组+bay 同时全灭、空 bay 仅车组与 v2.4.6 一致、门控关闭回退原版分支）；`--crew-selftest` 0.1.247 与 0.1.249 副本均 **303 项全部通过**（原 296 + 新增 7），fail=0。验证边界见 `NOTES-v2.4.7-搭载步兵验证.md`。

v2.4.6 修改（玩法数值、难度、门控与打包结构不变；版本 2.4.6）：
- 普通击毁：Realism+ 乘员子系统激活时，普通击毁和殉爆/全损一样，车上乘员组全部死亡（`CR_ST_DEAD`），不再弃车逃生、不生成逃生队列/逃生小人/逃生计时，`killed`/`cr_total_dead()` 与 `lost_with_hull()` 同口径；`cooked`/`lost_whole` 仍走原 `lost_with_hull()` 不重复击杀。`crew_refinement` 关闭、原版难度、联机/PvE 或门控 `active=false` 时 `escape()` 仍走原版逃生队列（原版回退）。不改 `vehicle.gd::_knocked_out`、不改 `bay` 搭载步兵（v2.4.7 起普通击毁也清空 bay 的 `inside/on_top` 随车全灭）、不改直升机 `cr_on_vehicle_knocked_out`；不重加击毁 toast。
- 组件位置修正（只改有依据的 4 辆，仅 `crew/data/component_table.json` 的 engine 位置盒；HP/乘员/装甲表均未改）：
  - M2A3（kind 9）：engine 由车尾改到车体前部偏右（前动力舱，`x>0, z<0`），按 hull 3.39×2.92×6.55 收窄，位于 transmission 上方，避免与 key 组件重叠。
  - MT-LB（kind 17）：engine 由车尾改到中前部左侧（乘员舱后方左侧，`x<0, z≈-0.5`），保持 hull 6.45m 内，避开 track_l/turret_drive/transmission。
  - M1130 Stryker（kind 19）：依据公开资料确认前部右侧动力舱后，engine 由车尾改到车体前部偏右（hull 7.29m 内），位于 transmission 上方。
  - Scud（kind 26，MAZ-543）：engine 由车尾改到车头前部（`z<0`，驾驶室前动力舱，按 13.55m 车体收窄）；`tyres=5` 标签与 3 人乘员未改。
  - 依据、新值/原值、不确定性与其他车辆只读审计（未批量改）见 `NOTES-v2.4.6-数据核对.md`；未做 WT 式复合/体积装甲或后效大改。
- 自测：新增 `T3.*` 普通击毁全灭与门控回退逃生队列、`POS.*` 组件盒越界/重叠/4 车方向与未改元数据检查；`--crew-selftest` 0.1.247 与 0.1.249 测试副本均 **296 项全部通过**（原 287 + 新增 9），fail=0。

v2.4.5 修复（玩法数值、难度、门控与打包结构不变；版本 2.4.5）：
- 合并兵牌血量抖动：`_patch_marks` 现在同一帧内同时维护成员 `e["str"]`（载具按 `hp / _veh_cap`，士兵/小队沿用原版口径）与合并牌实际绘制源 `show_e["str"]`（按 `show_e.merged` 所有成员重算平均）；数值变化才 `queue_redraw`，沿用事件缓存，不新增扫描。单牌、合并牌均稳定，血量变化随帧更新。
- 删除击毁提示：不再弹出“殉爆/全损 · 全灭”“击毁 · 弃车撤离”两条 toast；击毁/殉爆判定、统计计数与其他 toast（切难度、保存预设等）保留（乘员组逃生规则见 v2.4.6：普通击毁改为全体死亡）。
- 发动机损坏后可靠停机：新增只读查询 `realism_engine_stopped()`（组件系统发动机归零 或 旧 `st["engine"]`）；注入 `vehicle_refined._drive()` 开头直接拦截（只按刹车减速度滑行，不进入油门/倒车/脱困），`top_speed()` 与 `realism_comp_speed_factor()` 对发动机停机返回 0；主循环用 `mobility` 锁保证乘员开关关闭时也停得住；脱困倒车调度遇停机跳过；修复/重置/新局恢复移动并还原履带/轮胎导致的 mobility 系数；不写 `tracks_dead`。
- 前哨驻军步兵抽搐守卫：对 `brain.suspended`、`garrisoned()`、`glassing` 及挂有 `op_garrison`/`op_unit` 标记的前哨驻军/观察员小队成员，跳过模组 `go_prone` / `get_up_from_prone` / `stop_aiming` 姿态指令；压力崩溃装死仅在未趴下时触发、不抢占原来已趴/倒地的姿态，并增加最短保持时间 1.5 秒与起立前状态检查，避免 90 阈值附近反复切换。
- 实机说明：发动机/前哨抽搐的实机对局与对照录屏未由本机自动验证；代码审查、无头自测与对照/日志方案见交付清单。
- 自测：新增 MK.*（单牌/合并平均/稳定循环/小队原版口径）、TOAST、ENG.*（组件/旧标志/倍率/移动锁/修复/注入 top_speed+_drive）、RP.*（suspended/前哨守卫、装死最短保持）等；`--crew-selftest` 287 项全部通过（原 269 + 新增 18），加载 v2.4.5、版本 0.1.247、fail=0。

v2.1.0 适配正式版 v0.1.238～v0.1.241：新增 T-90M / M1A2 / KA-52；旧单位名称同步为 2A7V / M2A3 / AH-64 / UH-60 / M1130 / MRAP / 4X4。v2.1.1 修复正式版热键冲突与悬停板 HP 行裁切；v2.1.2 自定义数值改为蓝方 / 红方 / 叛军三个阵营子窗口。
v2.1.3 修复正式版单机 SoloSplit 窗口端血量同步：窗口血条与单位牌底血条按拟真强化上限显示，不再被官方的官方上限比例压回去。
v2.1.4 修复 SoloSplit 窗口血条在绝对血量与官方比例同步之间来回跳动（改为在官方 `NetVehicles` 更新之后再写回）；同时修正血量上限显示取整，216/217 现在显示为 216/216。
v2.1.5 适配 DefiladeSE 1.1.3 / API 2 打包；其余规则与 v2.1.4 相同。
v2.2.0 内置乘员细化子系统（原独立模组 Crew Refinement v1.0.1 并入 crew/ 目录，默认开启）：32 种载具按 1–4 人乘员与驾驶员/炮手/车长/装填手四岗位；穿透命中 10/30/60 掷死亡/受伤/昏迷（重伤 20/40/40），昏迷 4s、受伤效率×0.5、2s 换岗（换岗后 5s×0.8、装填手空缺装填×2.0）、殉爆/全损乘员全灭不撤离；主炮/火箭跳弹改为入射角+分区基础装甲厚度；点击选中单位后屏幕底部正中显示乘员状态面板（v2.3.1 起不再悬停触发）。同时载具与直升机模块损伤改为消费真实穿透命中事件（{vehicle, zone, through, angle, armor_mm, penetrated, damage}）：只有 penetrated=true 才判定模块，跳弹/未穿透不触发，同一击只判定一次；旧“掉血推断”只在总开关关闭、爆炸/非穿甲掉血等无事件情况兜底。设置并入 Realism+：F9 模组菜单或 Alt+F8 面板新增“乘员细化（内置 Crew）”（默认开）与“乘员：允许原版步兵补位”（默认关）。联机 PvP/PvE 不启用乘员与模块事件，不改网络协议。

v2.3.0 组件独立血量与位置盒（内置乘员子系统扩展）：32 种载具逐车组件表 crew/data/component_table.json（车体局部位置盒来自运行时 Vehicle.HULL）；每车 10 个独立 HP 组件——发动机、传动/变速箱、炮塔旋转机构、炮管、炮闩、左履带、右履带、观瞄、弹药架、油罐（轮式车履带行显示为左/右行走机构），主战坦克另有 ERA 独立行（次数 2/2，沿用减伤 50% 规则）；直升机只做简化 4 组件（发动机/传动/油罐/观瞄，不建位置盒，按命中分区映射）。初值（assumed，MBT 基准 × 车型等级系数 MBT1.0/IFV0.65/支援0.55/轻软0.35/直升机0.60）：发动机 130（受击系数 0.35）、传动 110（0.35）、炮塔旋转 80（0.50）、炮管 90（0.60）、炮闩 70（0.50）、履带 100（0.40）、观瞄 45（0.80）、弹药架 60（0.50）、油罐 120（0.50）；组件伤害 = through × 系数，不随难度/armor_scale 缩放。一次穿透命中同时扣车体 HP（游戏结算）与命中组件 HP（单盒优先：表面命中点沿法线向车内短射线取第一个盒）；效果：发动机停机冒烟、传动极速×0.5且无法倒车、炮塔旋转锁死、炮管射击散射约 ±4°（精度/散布大幅下降）、炮闩无法开火、履带/轮组断裂、观瞄持续瞄准抖动、弹药架被打穿后 0.6s 殉爆（全车乘员死亡+击毁；弹药车任何穿透命中即殉爆）、油罐起火持续掉血并减速 0.5，修理完成/新局/切档恢复。统一穿深判定：shell/rocket._deflect 与自车 _hit_at 复用同一次 cr_resolve_shot 结果（AP 角<70° 且穿深≥有效厚度才穿透；HEAT 角<82° 且穿深≥有效厚度；否则按跳弹处理，不扣车体血、不伤组件、不触发模块）；组件系统启用时不再用血量下降随机触发旧模块（_zone_hit/_heli_on_hit 仅在关闭 Crew 时作为 v2.1.5 兼容兜底）；原版难度硬关乘员与组件子系统；点击选中单位后底部正中同一面板显示车体 HP + 各组件 HP/状态 + 乘员行（v2.3.1 起不再悬停触发）。升级须知：请删除或停用旧的独立 mods\crew_refinement 目录，否则 Realism+ 会记录冲突警告并停用内置乘员/组件子系统。

v2.3.1 面板交互与装甲表数据：乘员/组件面板改为“点击选中单位后显示”——目标取官方 Command.command.selected_vehicles，仅在恰好选中 1 辆有效（非 dead/net_puppet）载具时显示；无选中、多选（>1 辆）或取消选择（点空地/Esc）时隐藏；点击另一辆载具切换到它；面板不读取 HoverPlate._target、不改 HoverPlate、不接管鼠标。面板缩小为宽约 590、高约 220 以内：标题 13px、正文 11px，车体 HP 单行 + 其余 11 项组件/ERA 两列网格，仍保持屏幕底部正中与 mouse_filter=IGNORE，12 项完整显示不裁切。装甲表 crew/data/armor_table.json 改为 WT Wiki 基础厚度（8 辆：Leopard 2A7V、BMP-3、T-90A、BTR-80A、T-72A、BM-13N、T-90M、M1A2）+ 三专家讨论共识（24 辆无 WT 直接对应车型，纪要 crew/data/armor_experts.md）；所有条目保留 ref_mm（mm）并按统一系数 through_per_mm=1.1 换算成游戏内 through 单位写入 front/side/rear/turret，代码只读换算后的值、armor_k=1.0 不再二次乘毫米；废止 assumed 占位（来源字段只允许 wt_wiki / expert_panel）。

v2.3.2 适配正式版 v0.1.243（build 16 Dec 13:27）：只更新乘员/组件子系统的游戏版本门控（0.1.241 → 0.1.243）和三张数据表里的 game_version；玩法、数值、界面和网络门控与 v2.3.1 相同。

v2.3.3 性能专项（玩法、数值、界面与网络门控不变）：
- UI 节点改为 SceneTree node_added/node_removed 事件增量登记，去掉稳态每 0.5s 的全树 DFS 与 stats_sheet 全树查找；_patch_marks 不再每帧递归 find_children（改缓存数组）；_patch_hull_cards 不再每帧重建全部载具字典。
- hp_display/armor_scale/modules 等高频设置改为 setting_changed 事件 + 5s 兜底刷新缓存；单进程单机永久跳过 SoloSplit 空扫（旧 SE 兼容路径保留）；_freeze_lay 无锁定时早退。
- 乘员无昏迷/计时/换岗/逃兵队列时停掉空闲物理帧（事件立即唤醒、1s 心跳重评）；底部面板按状态签名去重，未变化不重建文本；crew 门控设置变化立即生效、3s 轮询兜底。
- 诊断开关（默认关闭）：设置环境变量 REALISM_PERF_LOG=1 后启动游戏，每 5 秒在日志/控制台输出 [realism][perf] 汇总（扫描次数、find_children 次数、各补丁/20Hz/UI 平均与峰值 ms、载具/士兵/节点数）。Windows 示例：set REALISM_PERF_LOG=1 后启动 Defilade.exe。
- 回滚：停用 Realism+，或把 mods/realism_plus 换回 v2.3.2 原包后重启；本版未修改 DefiladeSE、游戏 exe/pck/project.binary 或其他模组。

v2.3.4 合并 v2.3.3 性能专项并适配正式版 v0.1.246（build 16 Dec 19:16）：更新乘员/组件子系统的游戏版本门控（0.1.243 → 0.1.246）和三张数据表里的 game_version；同时把 crew 门控兜底恢复为 0.5 秒，避免联机/分屏/版本状态切换最长 3 秒才生效（设置变化仍即时触发）。玩法、数值、界面与网络门控与 v2.3.3 相同。

v2.4.0 步兵完整状态链（全部受 parts_inf 总开关、原版难度、联机/PvP/PvE 门控约束；新增 5 个默认开启的开关）：
- 流血与失能：躯干流血平衡每次 +28 秒、上限 60 秒；硬核每次 +22 秒、上限 48 秒；流血归零走原版 _go_down。失能后死亡窗口平衡 30 秒、硬核 20 秒（直接沿用原版 downed_t 单一计时，原版 104 秒仅在未自稳时才会到达）；被治疗（being_healed）暂停兼容。失能可爬行：正常步行的 35%（精英 40%），不能开火/冲刺。处决：1.5 米内倒地敌人自动执行 2.5 秒，处决者受击、目标被救起或离开范围中断；AI 与玩家同规则。
- 自救：清醒止血平衡 8 秒 / 硬核 10 秒（未倒地、流血中、未移动/开火/被压制；移动或开火暂停、被击中清零；完成只止血，不回 HP、不修部位）。倒地自稳平衡 15 秒 / 硬核 18 秒（不移动、5 秒内未受伤、12 米内无敌人；被击中清零；每次失能最多一次；完成后停止死亡计时/流血，仍倒地不能站起/战斗）。
- 压力/心理（stress 0-100）：压制 ≥0.25 每秒 +4（硬核 +5）、8 米内友军阵亡 +18（每事件每人一次、3 秒冷却）、12 米内班长/队长阵亡 +25、被压制/交火且 10 米内无友军每秒 +3、流血每秒 +2、刚失能 +15；10 米内有班长/队长获取 ×0.75；连续 5 秒无压制/亲友阵亡/流血每秒 -5；硬核获取 ×1.2。50-74 紧张瞄准散布 ×1.15；75-89 慌乱 ×1.35；≥90 崩溃等待 3 秒：8 米内有敌人且 8 米内无班长/队长则调用原版 surrender_now 投降；8 米内无敌人则尝试原版 go_prone 装死 6 秒，失败退化为 stop_aiming 4 秒；安全后压力下降并恢复正常。
- 老兵：不写回原版军衔/经验；读取 _rifle_grade 作为初始档位，否则用隐藏经验 vet_xp。新兵 0-29 / 老兵 30-79 / 精英 ≥80；击杀 +10、击倒 +5、成功自救 +3、被救起 +5。老兵：压力获取 ×0.85、清醒自救 ×0.9、倒地自稳 ×0.9；精英：压力获取 ×0.75、清醒自救 ×0.8、倒地自稳 ×0.8、爬行 40%。与硬核倍率叠乘，四舍五入到 0.1 秒、不低于 2 秒；不新增可见等级 UI。
- 冲击波/掩体/烟尘（inf_blast）：保留近失弹（伤害 ≥40 触发，压制 3 秒、suppression +0.35、瞄准散布 ×1.6）；掩体系数取原版 trench.blast_shelter(burst, feet)（战壕 0.55 / 挖掘掩体 0.6 / 被遮挡 0.4，层叠取更有利），按系数缩放压制时长/增量/散布；爆炸信号 detonated/exploded 触发时在爆点生成 6 秒烟尘区：区内士兵瞄准散布 ×1.2、每秒 suppression +0.1；不增加任何伤害。原版无法稳定取得爆炸半径，半径 50%/100% 分级未启用，沿用当前近失弹逻辑。
- 搜刮：同阵营尸体 2 米内、15 米内无敌人、未被压制、未移动/开火，1.5 秒完成；每具尸体一次；同款弹匣 +1、手雷 +1、烟雾 +1；火箭弹仅反坦克兵（兵种 5/14/15）尸体可得；不换武器。
- 惨叫：首次失能或死亡时触发，调用原版 game.on_sound 向 12 米内敌人警戒，敌人向声源搜索 3 秒；同一士兵 10 秒冷却；不穿墙、无额外伤害。
- 载具击毁 UI：普通击毁保持原版弃车逃生（v2.4.6 起改为乘员组全灭）、殉爆/全损保持原版全灭；不再在车顶/单位头顶绘制模块故障彩字（mod_notify 保留兼容，默认 false），故障摘要合并到底部组件面板车体行“故障：发动机/方向机/…”。击毁提示走现有 toast：“击毁 · 弃车撤离” / “殉爆/全损 · 全灭”（v2.4.5 起已删除这两条提示）。
- 新增设置：inf_selfaid、inf_psych、inf_veteran、inf_scavenge、inf_scream（均默认 true）；mod_notify 默认 false；inf_blast/inf_parts 继续生效。
- 部位受击接口探查结论：v0.1.246 步兵只有 take_damage(amount, from) / _take_hit(amount, from)（from 为攻击者对象）与 add_suppression，无命中位置/骨骼/碰撞盒/弹道/武器类型参数，无法按真实命中部位结算；保留现有 55% 概率表回退（腿 30% / 臂 30% / 头 15% / 躯干 25%）。详见 NOTES-接口探查.md。

v2.4.1 修复：
- 旧爆炸/近失弹致死规则原本会提前杀死刚因流血归零倒地的士兵，导致 30/20 秒死亡窗口、自救/自稳、爬行、处决在默认平衡/硬核中失效。现在只有流血归零的倒地进入新窗口；直接 HP 归零、爆炸/高伤命中仍按原规则立即死亡。
- `inf_psych` 关闭时不再残留已积累压力的瞄准散布惩罚；只保留烟尘瞄准惩罚。
- 倒地自稳条件不满足（敌人进入 12 米、移动、受伤、处决中）时清零计时，需要连续 15/18 秒。
- 搜刮改为读取并扣除同阵营尸体的实际库存，不会凭空补弹药；空尸体不给补给。
- 自测：`--crew-selftest` 259 项全部通过（原 253 项 + 新增 6 项），加载 v2.4.1、版本 0.1.246、fail=0。

v2.4.2 界面整理（玩法与数值不变）：
- Alt+F8 主面板的“步兵部位损伤…”按钮与子面板标题改为“步兵设置… / 步兵设置”；进入后可按开/关：步兵设置（总开关）、部位损伤、冲击波/掩体/烟尘（近失弹）、自救/失能/爬行/处决、压力/心理（投降/装死）、老兵成长、搜刮尸体、惨叫警戒。
- F9 DefiladeSE 模组设置里的 `parts_inf` 总开关名称同步改为“步兵设置（总开关）”；其余步兵开关仍保留在自己的键名与说明中，方便与旧配置兼容。
- 自测：`--crew-selftest` 259 项全部通过；加载 v2.4.2、版本 0.1.246、fail=0。

v2.4.4 版本门控放宽（玩法/数值/界面/网络门控不变）：
- 游戏版本门控从“精确等于 v0.1.247”改为“同一 major.minor（0.1.x）即兼容”，以后 0.1.248 等小版本不需要再逐个改 `EXPECTED_GAME_VERSION`；数据表 `game_version` 保留最近完整自测版本 0.1.247 作为参考。
- 实际版本不是最近完整自测版本时，启动时在日志写一次 `[crew-gate] untested game build=... (last tested=0.1.247); accepting same major.minor`；0.2+ 或引擎版本 4.7.1 不匹配仍按原逻辑关闭。
- 自测新增 6 项版本兼容检查；`--crew-selftest` 269 项全部通过（原 263 + 6）；仅版本门控逻辑变化，未改玩法。

v2.4.3 状态面板与正式版 v0.1.247 适配：
- 新增选中单个步兵时的底部状态面板（仅单选中 1 名士兵且未选中载具时显示；多选/无选中/联机/原版难度隐藏；不接管鼠标）：显示伤势（流血/腿伤/臂伤/头伤剩余秒数）、压力值及 50/75/90 档位、老兵经验及 30/80 档位、站立/清醒自救进度/倒地剩余死亡时间/倒地自稳进度；面板不常驻屏幕。
- 适配正式版 v0.1.247（build 17 Dec 09:19）：`EXPECTED_GAME_VERSION` 从 0.1.246 改为 0.1.247，三张数据表 game_version 同步为 v0.1.247，MOD_VERSION 升到 2.4.3；关键脚本 `vehicle_crew.gd`、`vehicle.gd`、`shell.gd`、`rocket.gd` 未变，`soldier.gd` 仅在 `rig_done` 增加救护车/医疗后送位恢复钩子，其余变化为医疗后送/救护车/大厅/大厅网络/烟雾与爆炸特效，不破坏 Realism+ 接口。
- 自测：`--crew-selftest` 263 项全部通过（原 259 + 新增 4 项状态文本检查）；加载 v2.4.3、版本 0.1.247、fail=0。实机点击面板未由本机自动验证。

一、作用（规则对 AI 与玩家同等生效）
1. 爆炸/炮击/破片把人炸倒后直接死亡，不再只是倒地等救；硬核档小口径（步枪/机枪）
   把人打倒也有 35% 概率直接死亡。
2. 载具装甲逐单位调整（32 种，不再按五个大类的粗分类）：
   平衡/硬核档：实际血量 = 300 × 该单位系数 × 全局倍率（平衡默认 1.5、硬核 1.8）
   - 主战坦克（T-90 1.05 / T-90M 1.05 / M1A2 1.05 / 2A7V 1.00 / T-72 1.00 / 通用坦克 1.00）：全局 1.5 时 450～473 血
   - 步兵战车 / 装甲输送（BMP-3 0.60 / M2A3 0.62 / BTR-80 0.58 / M1130 0.58 / MT-LB 0.55 / 装甲输送 0.55）
   - 防雷车（两型 MRAP 0.40 / 0.45）
   - 软皮（卡车 0.24 / 皮卡 0.24 / 4X4 0.20 / 喀秋莎 0.26 / 冰雹 0.28 / 飞毛腿 0.30 / 无人车 0.10）：主炮 1 发死
   - 其他（自行火炮 0.50 / TOS 0.65 / 架桥 0.65 / 武直 1.20 / 通用直升机 0.90 / AH-64 1.00 / KA-52 1.15 / 防空 0.40 / 弹药车 0.35 / 雷达 0.30 / 工程车 0.40）
   说明：伤害端倍率不变（正面 1.0 / 侧面 1.5 / 后方 3.0 / 软皮 4.2），后部仍然最脆。
3. 部位损伤（只对主战坦克与步兵战车生效，且只在“真的被打穿掉血”时判定，跳弹不算）：
   - 后部被击穿：发动机报废（车顶红色“发动机报废”），车辆趴窝冒烟
   - 炮塔正面被击穿：方向机损坏（车顶黄色“方向机损坏”），炮塔锁死、主炮打不出；机枪仍可用
   - 有修理工把血修回去后故障自动解除
   触发概率：平衡 45%/40%，硬核 70%/60%
4. AI 载具卡住 5 秒以上（有目的地命令、速度接近 0、且不在交火）：自动倒车 7 米脱困，15 秒冷却；
   发动机已被打瘫的车不参与。
5. 故障提示：车顶悬浮文字，玩家与 AI 都显示；红色“发动机报废”、黄色“方向机损坏”、
   橙色“车体受损”（血量低于 35%）。
6. 反坦克补偿（默认关）：识别到火箭筒/反坦克导弹命中时追加 50% 伤害。
7. 步兵按兵种修正（原版所有兵种都是 100 血）：狙击手 16/反坦克 14/便携防空 13 等 85~90 血，
   机枪手 1 为 105 血，其余 100。
8. 战壕加成可调：射手伤害 +34%、战壕瞄准加成，各一个开关。

二、四档难度
- 原版：全部维持游戏原始设定（乘员细化与组件系统也在原版难度下硬性关闭，不注入、不改变装甲跳弹判定）
- 平衡（默认）：爆炸致死、逐单位血量、部位损伤、AI 脱困；战壕伤害加成关闭
- 硬核：爆炸致死 + 小口径致死、全局倍率 1.8、部位概率提高、战壕瞄准加成关闭
- 自定义（v1.7.0 新增）：按你在面板里逐单位填的数值为准；预设面板里有开关可让它再乘全局倍率（v1.7.1 新增）

三、自定义档怎么用
- Alt+F8 打开面板 → 「自定义数值（按阵营）…」→ 蓝方 / 红方 / 叛军三个窗口分别编辑
  每个窗口都列出该阵营的全部载具与步兵（当前 32 种载具、18 种步兵），逐项加减
  每项显示 ×系数 与实际血量（载具 = 300×系数，步兵 = 100×系数）
- 改动即时生效：正在场上、没死没倒地的单位血量立刻按新系数重算（按比例，不额外回满）
- 数值改动会自动把难度切到「自定义」，并存到 user://realism_plus_custom.json
- 「数值预设…」里可以把当前整套数值存成预设（最多 12 个），随时载入/覆盖/删除
- 「恢复本阵营默认」把当前阵营的逐单位数值恢复成平衡档的默认系数；三个阵营互不影响
- Alt+F6 循环切换难度；Alt+F8 面板与 F7 模组菜单里的设置是同一套，自动保存
- 自定义档默认不乘「全局装甲倍率」；需要时在预设面板顶部把「自定义档再乘全局倍率」打开（开=当前全局倍率，关=只按逐单位数值）
- 单位属性卡里的 HP 与「TO KILL」击杀数已按实际倍率同步显示；原版修理/治疗会把血量夹回 300×官方系数，mod 检测到这种夹回会还原，不会因修车掉血

四、热键冲突检测（v1.9.4）

四.5、v2.0.1 修复
- 原版档悬停血量板按该车型官方满血算（原来固定 300）
- 属性卡/切难度重算会带上阵营系数
- 切难度会同步重算场上步兵血量（死亡/倒地跳过）
- 切回原版或关部位损伤会清掉方向机锁定与故障彩字
- 预设会保存阵营系数和「自定义档再乘全局倍率」开关
- 面板键与难度键不能再绑成同一个键
开局会扫描同场景里已知的抢键模组：ai_grace（F8）、中国阵营预览（F9）。撞键时弹窗列出冲突，可当场改本模组的面板键或难度键，也可以「暂不更改」或「不再提醒」；改键时按到已被占用的键会提示换一个，不会绑定。

已验证（headless 实测）
- 爆炸致死：105 血士兵被 150 伤害命中后 dead=true
- T-90：全局 1.6 × 单位 1.05 → 血 504；改全局 1.0 → 315
- 卡车：全局 1.6 × 单位 0.24 → 血 115.2（原版 78）
- 部位损伤：发动机/方向机触发后车顶显示对应彩字；主炮 `_laid_t` 被锁 0；修车后故障清除
- 反坦克补偿：火箭筒 100 伤害命中后实际扣 150
- 自定义档：载具系数 0.24→0.48 时场上卡车 72→144 即时生效；步枪兵系数 1.0→1.5 时 100→150
- 预设：保存/载入/删除通过；子面板构建正常（载具页 29 行、预设页）
- 设置自动保存，重开游戏沿用
- 自定义档 × 全局倍率开关：系数 0.48、全局 1.6 → 场上单位 230.4 血（300×0.48×1.6），开关即时生效
- 修理夹回保护：血量高于原版上限时修车不再被夹回 300×官方系数
- 悬停板（鼠标指到单位时的血量条/百分比）按实际血量显示：T-90 掉到 252/504 时显示 50%，不再拿 300 当满血
- 悬停板同时多一行 `HP 当前 / 上限`，属性卡的数字与 TO KILL 击杀数也按实际值显示

四.6、v2.0.1 部位损伤（默认开，可单独关）
- 载具：观瞄受损（6 秒瞄具抖动）、负重轮中弹（概率断带）、尾部起火（8 秒掉血）、反应装甲（前两次侧击减伤 50%）
- 直升机：尾桨（9 秒迫降）、旋翼（爬升被压）、发动机起火（15 秒坠毁）、挂架失效（火箭不再补充）
- 步兵：腿（减速）、臂（散布）、头（震荡）、躯干流血（每次 +28 秒、累计上限 60 秒，救治暂停）、爆炸压制
- Alt+F8 面板按多个分区排列；老设置自动沿用

五、已知限制
- 悬停板、属性卡、左下角档案卡（百分比+数字，如 120/120）、屏幕下方军队栏卡片都已按实际血量显示：满血=100%（v1.7.6）
- 方向机损坏时炮塔可能轻微抖动/回正，但主炮无法完成瞄准射击
- 反坦克补偿靠命中数值匹配识别，数量相近的伤害可能误判为反坦克命中
- 默认 Alt+F8 / Alt+F6；官方 F8 是倾角镜头，F7/F9 是 DefiladeSE 的菜单键，与其它同样占用 Alt+F8 / Alt+F6 的模组可能冲突

六、v1.9.1 修复
1. 原版档下改动「载具装甲强度倍率」或「按单位修正耐久」会把场上载具改成改装血量：已修，原版档恢复官方数值
2. 原版档下切换「按单位修正耐久（载具+兵种）」会按兵种系数改步兵血量：已修，只对改装档生效
3. 步兵系数热更新后内部血量镜像未同步，可能把倒地误判成爆炸致死：已修
4. 正在等待按键绑定时关闭面板，下一次按键会被静默绑定：已修，关闭时取消绑定
5. 清理未使用变量
6. 属性卡切档后血量不刷新、切回时数字被重复缩放：已修，改为按原值重算
7. 载具/兵种数值页原来只列固定的 29/18 项：已改为跟随游戏枚举动态生成

七、移植说明（v1.9.1）
- 所有对 DefiladeSE 加载器的调用集中在 main.gd 的 `Host` 适配层：设置、事件、节点查找、单位列表、
  悬浮层、JSON 读写都走这一层
- 换加载器（例如并入统一框架）时只需改 `Host` 里的实现，玩法逻辑不用动
- 没有 SE 时适配层自带回退：设置存本地、事件由 `_process` 驱动、节点按脚本名扫描

八、热键（v1.8.0 新增可改）
- 默认：Alt+F8 打开/关闭面板，Alt+F6 切换难度
- 面板里点「热键设置…」，选「修改」后按下想用的键即可（Esc 取消），立即生效并写入 user://realism_plus_hotkeys.json
- 「恢复默认热键」可一键改回 Alt+F8 / Alt+F6
- 若与其它模组的按键冲突，改这里即可，不用等模组更新
九、适配换皮 / 新增单位的模组（v1.9.1）
- 载具表、兵种表的条目直接来自游戏本身（Vehicle.Kind、SoldierClass.Kind），不写死项数
- 别的模组换权重写单位（例如把 T-90 换成 99A）时，数值页会自动显示为一个条目，改数值即时生效
- 显示名优先取游戏内的原名并翻译；翻不出来时用内置中文名；仍没有就显示「载具12」这种编号
- 想自定义名字：在 user:// 下建 realism_plus_names.json，例如
  { "vehicles": { "12": "99A 主战坦克" } }
- 新增的 kind 默认系数 1.0（等于原版血量），在「自定义数值（按阵营）」对应窗口里调即可，不用改代码
- 若对方模组走的是「统一框架」（avrt.dll）而不是 DefiladeSE，本模组的 Host 适配层会按回退实现工作，但两套框架不能同时装
十、阵营级系数与名字（v1.9.1，v2.1.2 改版）
- v2.1.2 起，「自定义数值（按阵营）…」里是蓝方 / 红方 / 叛军三个子窗口，每个窗口只改该阵营的载具耐久与步兵血量系数；未调整项沿用基础默认值，三个阵营互不影响
- 生效规则：阵营值 × 全局倍率（平衡/硬核）；自定义档里阵营值默认不乘全局，勾选后叠加
- 名字也可分阵营：realism_plus_names.json 里写
  { "by_faction": { "red": { "vehicles": { "12": "99A 主战坦克" } } } }
- 按阵营改只在「非原版档」生效；原版档仍保持官方数值

## 十、换皮 / 新增单位（v1.9.2）

- 载具与兵种列表来自游戏真实的 Kind 枚举，换皮模组、整合包新增的单位会自动出现。
- 名字优先显示替换后的名字：实时 label() → 社区标签（community_china_labels 等）→ 名字文件（按阵营 / 通用）→ 游戏种类名/翻译 → 内置名 → 编号。
- 名字文件 user://realism_plus_names.json 可用 vehicles / infantry / by_faction 覆盖。

## 十一、组件版（统一整合包）

- 另提供「统一整合包组件版」：放到 mods/realism_plus/（mod.json + entry.gd + core.gd），由整合包 core 装载，设置存 settings.json，热键为 Alt+F8 / Alt+F6。
- 规则与工坊版同步为 v2.1.5，没有分叉。


升级 / 回退（v2.2.0）
- 升级：若之前装过独立模组 mods\crew_refinement，请先删除该目录（或在 F9 模组菜单停用它）再重启；
  否则 Realism+ 会检测到旧目录并在日志给出警告，同时停用内置乘员子系统以避免两套乘员逻辑重复注入
  （此时模块判定沿用 v2.1.5 的掉血推断，游戏仍可运行）。
- 回退到 v2.1.5：删除 mods\realism_plus 目录并放回 v2.1.5 的旧目录（只有 main.gd/mod.json/README/CHANGELOG），
  删除新增的 crew/ 子目录即可；设置项里去掉 crew_refinement / infantry_refill 不影响旧版。不修改游戏本体文件。

四、升级与回退（v2.3.0）
- 升级：先删除或停用旧的独立 mods\crew_refinement 目录（v2.2.0 起已内置到 Realism+；不删除会记录冲突警告并停用内置乘员/组件子系统），再把本包 realism_plus 覆盖到 mods\realism_plus。首次加载后 F9 / Alt+F8 可看到“乘员细化（内置 Crew）”“乘员：允许原版步兵补位”等设置。
- 回退到 v2.1.5：删除 mods\realism_plus 整个目录（含新增的 crew/ 子目录），放回 v2.1.5 的原目录（4 个文件：main.gd、mod.json、README.txt、CHANGELOG.md；备份在 D://NwCrew//backup//realism_plus_v215）。SE 配置里残留的 crew_refinement / infantry_refill 设置键不会被 v2.1.5 读取，无需处理。
- 如只需临时关闭：F9/Alt+F8 把“乘员细化（内置 Crew）”关掉，或把难度切到“原版”，两者都会让乘员与组件系统完全停用并回到 v2.1.5 行为；重新开启后组件状态在下一局重新初始化。
