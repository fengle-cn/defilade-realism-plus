# v2.10.2
- **v2.10.2：面板滚动 + 界面字体粗细 + “其它设置”去重 + 弹种开关（待平衡）**（协议保持 **4**；不改 `net/` 协议/握手字段/哈希，`net/*` 与 v2.10.1 逐字节一致；不改真实游戏、DefiladeSE、koh1；不改 v2.10.1 弹药平衡/数据/装填；保留 v2.10.1 全部功能与自测）。
- “其它设置”字体大小行去重（`main.gd::_build_other_settings`）：删除 v2.10.1 顶部重复的同名提示 `Label`；字号/粗细设置行各只显示一次标题；说明只放 tooltip 与底部说明，底部说明不重复标题文字。
- 界面字体粗细（`main.gd`、新增 `ui/font_weight.gd`）：
  - 设置 `ui_font_weight`：float，默认 0.75，min -0.25，max 1.5，step 0.05，标签“界面字体粗细（额外字重，0=原字重）”，描述含“推荐 0.5–1.0，0=原字重，负数变细，恢复默认 0.75；纯客户端视觉，不参与联机同步”；`_cb_font_weight` + `_on_setting_changed` 兜底；`_set_cfg` 客户端例外改为 `["ui_font_scale", "ui_font_weight"]`；两者均不加入 `MP_SYNC_KEYS`/`MP_DEFAULTS`/房主设置快照/握手哈希。
  - “其它设置”子页新增粗细行：标题 + `-` / 数值（`%.2f`）/ `+` + “恢复默认（0.75）”；`_font_weight_clamped/_nudge_font_weight/_set_font_weight_value`。
  - `ui/font_weight.gd`：扫描 `Control` 与 `Label3D` 字体资源（`font/normal_font/bold_font/italics_font/bold_italics_font/mono_font`、`Label.label_settings.font`、`Label3D.font`）；记录原 `fallbacks` 与含中文 RID 的 `embolden`/MSDF；`TextServer` 应用 `原 embolden + ui_font_weight`；缺中文拉丁字体补系统 CJK fallback（Microsoft YaHei / Microsoft JhengHei / Noto Sans CJK SC / SimHei）+ `FontVariation.variation_embolden`；`0`/退出时完整恢复并丢弃 FontVariation；弱引用队列（每帧预算 96）+ `node_added` + `theme_changed` + 2 秒心跳；快速连续改值按原值+当前值重算不叠加；与 `ui/font_size.gd` 独立共存（一个只改字号、一个只改字重，0/1.0 互不干扰）；不改外部 `chinese_font_weight`，README 写明二选一或把本模组粗细设为 0。
  - 启动 `_start_font_weight()` 在 `_mod_ready` 中 `_start_font_size()` 之后；控制器作为子节点随宿主退出 `_exit_tree` 自动恢复并断开信号。
- Alt+F8 面板整体滚动（`main.gd`）：
  - `_build_menu()`：`frame` 顶部 100、底部留 24、左右 -560..-24，竖向锚到底并 `clip_contents=true`；`frame` 内唯一外层 `ScrollContainer`（`RealismPanelScroll`，横向 `DISABLED`、纵向 `AUTO`），`_menu_box` 放入其中。
  - `_build_sub_view()`：去掉内层 `ScrollContainer` 与固定 `clampf(vh*0.62,320,620)` 高度；子页内容直接进入外层 `_menu_box`（保留 `_sub_box` VBox 兼容 `_build_*`）；主面板与全部子页统一外层滚动，无滚动套滚动。
  - 滚轮：新增 `_panel_wheel_step(button_index, pos)`；`_input` 在面板可见且鼠标在 `frame` 矩形内时对 WHEEL_UP/DOWN 调用它（`scroll_vertical ±48`，clamp 到 0..max）并 `set_input_as_handled()`；面板外不处理。
  - `_refresh_menu()` 保留当前 `scroll_vertical`（`_scroll_restore_v`，`_process` 下一帧夹紧恢复）；`_open_sub/_back_to_main` 回顶部；重建后立即 `flush_pending` 字号/粗细控制器避免高度跳动；窗口缩放由锚点适配。
- 弹种开关（待平衡）：`_build_main_view()` 在“乘员细化（内置 Crew）/乘员：允许原版步兵补位”之后、分隔线之前新增 `_add_bool_row("载具分弹种（待平衡）", "ammo_system")`；`ammo_system` 注册 `label` 改为“载具分弹种（待平衡）”，`DESCS`/描述注明弹种、穿深换算（pen_scale）、AI 选弹、装填时间仍属初步平衡、待后续实测调整，关闭回到 v2.8.0 原版整弹池/原版装填；不改 `ammo_auto_ai/ammo_auto_player` 行、不改选弹规则或数据。
- 测试（`crew/test/crew_selftest.gd`）：633→670（+37 `V102.*`：`font_weight_setting/ammo_setting_label/weight_ctrl_ready/test_font_loaded/test_font_has_cjk_rid/weight_default_075_applied/weight_dynamic_node/weight_no_stack_rapid/weight_menu_rebuild_no_stack/weight_clamp_range/weight_zero_restore_exact/size15_and_weight075_both/restore_weight_keeps_size/restore_size_keeps_weight0/weight_not_in_mp_sync/weight_client_local/other_rows_dedup/other_weight_controls/other_values_shown/other_weight_apply/other_weight_reset/ammo_checkbox_visible/ammo_toggle_off_clears/ammo_toggle_on_restores/scroll_single_container/scroll_frame_in_viewport/scroll_main_scrollable/scroll_wheel_down/scroll_wheel_up/scroll_wheel_outside_ignored/scroll_bottom_close_reachable/scroll_preserved_on_refresh/scroll_sub_single_container/scroll_sub_reset_visible/scroll_font15_panel_fits/scroll_font15_sub_bottom_reachable/scroll_font15_long_sub_reachable`）；v2.10.1 `FONT.menu_open_other` 标题断言同步 v2.10.2。`--ammo-selftest` 230/0、`--rp-netselftest` 252/0 不变。
- 版本与文档：`mod.json` version 2.10.2（description 头部追加 v2.10.2 摘要）、`main.gd` 头部/面板标题 v2.10.2、`crew/crew_subsystem.gd::MOD_VERSION` 2.10.2、`README.txt` 顶部 v2.10.2 章节与联机版本行、`CHANGELOG.md` 本节；`net/` 生产与测试文件均未改（`PROTO=4`、握手版本字段仍 2.10.0）。
- 测试结果（0.1.250 无 koh1 隔离副本，headless）：`--ammo-selftest` 230/0、`--crew-selftest` 670/0、`--rp-netselftest` 252/0；无 SCRIPT ERROR / Parse Error。详见 `test-result-v2.10.2.txt`。未实机：图形界面目视/截图、真实鼠标滚轮与字体粗细视觉效果（**未实机 GUI**）、真实双实例联机。

# v2.10.1
- **v2.10.1：弹种平衡 + KOH1 双开隐藏多余行 + “其它设置”界面字体大小**（协议保持 **4**；不改 `net/` 协议/握手字段/哈希，`rp_protocol.gd`/`rp_net.gd`/`rp_codec.gd`/`rp_net_part.gd`/`rp_perftest.gd` 与 v2.10.0 逐字节一致；不改真实游戏、不改 DefiladeSE、不改 koh1；保留 v2.10.0 全部功能与自测）。
- 穿深统一换算（`ammo/ammo_table.json` version 2.1.0→2.2.0；`ammo/ammo_subsystem.gd`）：
  - `consts` 新增唯一换算常量 `pen_scale = 0.315`（移除旧未用 `rocket_armour/tow_armour` 常量）；`pen_mm` 与 `through = pen_mm × through_per_mm(1.1)` 仍为 WT 原始数据不改写；表内移除派生 `shell_armour_k/rocket_armour`。
  - 运行时 `game_pen = through × pen_scale`；`_make_spec()` 写入 `game_pen`、`shell_armour_k = game_pen / 150`、`rocket_armour = game_pen`（壳弹/火箭/ATGM/HE/HEI/Canister 同一路径；HE 的 `blast_k` 不改）。`init_runtime` 读取 `consts.pen_scale/shell_armour`，`setup` 另读 `crew/data/armor_table.json` 的车体正面值仅用于“默认 AP 是否有效击穿”判断（`armor_front_override` 仅测试）。
  - `game_pen` 是适配当前“基础名义装甲表”（22–258.5 游戏单位）的平衡换算，不是声称与 WT 数值完全相同；未改 `armor_table.json` 的 32 条数值/`armor_k`/`through_per_mm`；未来重做复合/ERA 有效装甲表再评估 `pen_scale`。Leopard 2A7V 复合装甲被低估为既有装甲表限制，本轮不重做。
  - 校准验收（`cr_shoot_geometry`，0°、`armor_k=1.0`）：T-90M 车体正面 193.6——3BM60（200.97）穿，3BM42（158.35）/3BM46（184.34）/3BK18M（190.58）不穿；T-90A 炮塔 198.0——3BM60 穿，3BM42/3BK18M 不穿；T-90M 炮塔 258.5——3BM60 不穿（本轮限制），TOW2A（277.2）/9M117M1（259.875）穿。阈值已写入 `ammo_selftest.gd` `v101.calib_*`。
- WT 10m 数据修正（`pen_source` 记录来源；`approx` 标注近似）：3BM22 380→425、3BM42 479→457、3BM46 528→532、3OF26 43→42、DM53A1 652→653、DM63A1 652→653（approx，WT 无独立条目，与 DM53 同级统一 653）、DM11 60→37、M829A3 650→633（approx，M1A2 SEPv3 页/基础 M1A2 搭载近似）、M830A1 480→350、M1028 30 保留（approx）且 `blast_k` 2.20→1.60、`3UOF19` 删除并改为 `3OF70`（100mm HE-Frag，36mm）、新增 `TOW2A`（800mm 直射）、`TOW2B` 900→100（approx，顶攻未建模不进池）、新增 `3BM42-2`（544）。3BK18M 550 / 3BM60 580 / DM12A1 480 / M829A2 629 / 9M117M1 750 保留；装填时间 9 槽位经 WT 核对全部正确、未改；M2A3 TOW `reload_note` 写清 2 发待发/4 发总数口径。
- 弹种池与默认：TANK(0)/T-90A(12) `3BM46×4 → 3BM60×4`（默认仍 3BM42）；T-90M(29) `3BM42×4 → 3BM42-2×4`（默认仍 3BM60）；BMP-3(8) `shell` 改 `3OF70×12`（默认 3OF70，`tow` 9M117M1×4 不变）；M2A3(9) `tow` 默认/池 `TOW2A×4`（TOW2B 不在任何受支持池）；T-72(27) 维持默认 3BM22，新增 `pool_note` 注明 T-72A/T-72B 折中池；库存总数不变（池和=基准）。
- AI 选弹（`_auto_choice/_pick_light/_pick_armored/_current_valid/_ap_effective_for`）：MBT/重甲→最高穿深 APFSDS/AP（按 `game_pen`）；轻甲（IFV/APC/Stryker 等）与软皮→默认 AP 优先（不消耗顶级弹），默认 AP 用尽或 `game_pen < 目标车体正面基础名义装甲` 时回退高档 AP；步兵→HE→HEI→HEAT/ATGM→AP（不主动选 M1028 Canister）；空中→仅实际载具目标 kind ∈ CLASS_AIR 才套对空规则，不再用 `_mg_air != null` 强行切对空弹；无匹配弹种/无目标显式返回当前可用弹种（不再返回空串沿用旧弹）。
- 手动覆盖：`select_index_local()`（Alt+V/点击/`request_select`/`host_select`）设 `manual_override=true`；`_choose_for_shot()` 在 `ammo_auto_player=true` 时优先按手动选择发射下一发并清除覆盖，之后恢复自动；`ammo_auto_player=false` 时清除标记、全程手动。`_diag` 新增 `manual` 计数。
- 测试：`ammo/ammo_selftest.gd` 165→230（+65：`v101.pen_scale_single/through_per_mm_kept/wt_values/3uof19_removed/tow2b_approx_100/dm63_approx_653/m829a3_approx/m1028_blast_1_6/tow2a_800/pen_sources/he_blast_kept/tow2b_not_in_pools/spec_conversion_all/raw_through_kept/3bm60_game_pen_201/not_raw_through_as_k/he_same_path/hei_same_path/canister_same_path/atgm_9m117m1_260/atgm_tow2a_277/atgm_tow2b_35/pools_shell/pool_bmp3_3of70/pool_m2a3_tow2a/3bm42_2_in_t90m/ai_heavy_top_ap/ai_light_default_ap/ai_light_classes_default/ai_light_default_empty_top/ai_light_default_cant_pen_top/ai_infantry_he/ai_infantry_heat/ai_infantry_ap/ai_m1028_not_forced/ai_m1028_skipped_when_heat/ai_air_actual_target_he/ai_mg_air_not_forcing/ai_mg_air_only_keep_current/ai_air_no_match_nonempty/ai_air_no_match_keep/ai_no_target_nonempty/ai_tow2a/manual_override_next_shot/manual_override_one_shot_only/manual_override_request_select/manual_override_request_then_auto/manual_override_same_idx_flag/manual_sticky_when_auto_off/manual_flag_cleared_auto_off/calib_gate/calib_armor_refs/calib_pen_values/calib_t90m_front_3bm60_pen/calib_t90m_front_3bm42_no/calib_t90m_front_3bm46_no/calib_t90m_front_3bk18m_no/calib_t90a_turret_3bm60_pen/calib_t90a_turret_3bm42_no/calib_t90a_turret_3bk18m_no/calib_t90m_turret_3bm60_no/calib_t90m_turret_tow2a_pen/calib_t90m_turret_9m117m1_pen/calib_pool_specs_match`）；更新旧预期 `t90m.shell_ids/shell_counts/take_armour_k/heat_armour_k`、`auto.light_default_AP`、`auto.fallback_to_available`、`fallback.selected_empty`、`bmp.shell_3of70/tow_9m117m1`、`bradley.tow_tow2a`、`hook.pending_armour_k/bmp_main_auto/bradley_tow_manual`、`table.conversion_math`。
- KOH1 双开隐藏多余固定行（`infantry_ui.gd::status_lines`）：`koh_ov` 为真时不再追加“伤势：由断肢接管”与“状态：由断肢接管（倒地/治疗中）”固定行；保留 KOH1 动态行（断肢伤势/行动失能/后送/分诊）+ 压力/老兵/小队/全队士气；KOH1 行为空时兜底“KOH1：无伤情记录”；ABSENT 保持原 4 行（伤势/压力/老兵/状态）；UNSUPPORTED/客户端未同步的 KOH1 提示行不变。不改 `koh1_bridge.gd` 读取逻辑与 koh1 任何文件。
- 界面字体大小（`main.gd`、新增 `ui/font_size.gd`）：
  - 主面板新增“其它设置…”按钮 → `_open_sub("other")` 子页（标题“其它设置”）：显示当前值 `%.2f×`、`-`/`+`（0.05× 步长）、`恢复默认（1.0）` 按钮与说明；`_nudge_font_scale/_set_font_scale_value/_font_scale_clamped`。
  - 设置 `ui_font_scale`：float，默认 1.0，min 0.8，max 1.5，step 0.05，标签“界面字体大小倍率（0.8–1.5×）”，描述含默认 1.0/即时生效/仅影响界面/恢复默认=1.0；`_cb_font_scale` 与 `_on_setting_changed` 兜底；`_set_cfg` 对联机客户端放行 `ui_font_scale`（纯客户端视觉设置）；未加入 `MP_SYNC_KEYS`/`MP_DEFAULTS`/设置快照/握手哈希。
  - `ui/font_size.gd`：`set_scale()`（clamp 0.8–1.5，1.0 恢复全部原值并停用）、`_scan_tree_now()`（仅切换倍率时一次性扫 Control；跳过 Node2D 祖先与 Label3D）、`_inspect()`（标准字号键 `font_size/normal_font_size/bold_font_size/italics_font_size/bold_italics_font_size/mono_font_size` 记录 base/had/applied 后 `add_theme_font_size_override(max(1, round(base×scale)))`；`Label.label_settings.font_size` 按 LabelSettings 实例去重缩放）、`_on_node_added` 弱引用队列 + `_process` 每帧预算 64、`theme_changed` 回调重新入队、2 秒心跳重排已登记控件并清理失效弱引用、`_restore_all()`（原本有覆盖恢复原值/原本无覆盖移除覆盖/LabelSettings 恢复/断开信号）；不用 TextServer embolden，不碰字重。
- 版本与文档：`mod.json` version 2.10.1（description 头部追加 v2.10.1 摘要）、`main.gd` 头部/面板标题 v2.10.1、`crew/crew_subsystem.gd::MOD_VERSION` 2.10.1、`README.txt` 顶部 v2.10.1 章节、`CHANGELOG.md` 本节；`net/` 生产文件未改（`PROTO=4`、握手版本字段仍 2.10.0、`SYNC_KEYS`/哈希/NetPart 字段不变）。`net/rp_net_selftest.gd` 仅同步 UI 断言与新增哈希断言（非协议逻辑）：`KOH1.ui_rows` 9→7 行并去掉两个“由断肢接管”固定行断言、新增 `SETTINGS.ui_font_scale_client_local`。
- 测试结果（0.1.250 无 koh1 隔离副本，headless）：`--ammo-selftest` 230/0、`--crew-selftest` 633/0（含 AMMO 230、FONT.* 24）、`--rp-netselftest` 252/0；stderr 错误种类与 v2.10.0 1A 基线一致、无 SCRIPT ERROR/Parse Error。详见 `test-result-v2.10.1.txt`。未实机：图形界面目视/截图、真实双实例联机。

# v2.10.0
- **v2.10.0 增补（1A，版本号不变，协议保持 4）**：
  - 弹药悬停显示弹种种类（`ammo/ammo_ui.gd`）：每个弹药按钮（含余量 0 的 disabled 按钮；外层 `MarginContainer` 持 tooltip 并接收悬停，disabled 按钮设 `MOUSE_FILTER_IGNORE`）`tooltip_text` 为「ID · 弹种名 · 弹种：英文代号（中文类别名）」，例 `3BM42 · 3BM42 Mango · 弹种：APFSDS（尾翼稳定脱壳穿甲弹）`；中文映射覆盖 16 种 class（APFSDS/APDS/AP/HEAT/HE/HEI/API/HEIAP/Canister/ATGM/Rocket/Smoke/SAM/Artillery/MLRS/Missile），未知 class 原样显示不猜；不改原版弹药显示与按钮切换行为。
  - 装填时间显示最终值（`ammo/ammo_subsystem.gd::get_rows()` 新增 `reload_eff`；`ammo_ui.gd` 槽位标题与 `_sig_of()` 改用最终值）：本机按与实际开火同一函数 `reload_time(spec, _vet_mul(v), _cr_mult_of(v))` 计算（自动装填只取 `reload_s`，人工装填乘老兵与乘员倍率各一次）；老兵晋级/乘员受伤/缺装填手/换岗使最终值变化时签名变化并重建面板。联机客户端只显示房主权威值：`net_vehicle_snapshot` 槽记录新增 `reload_eff` 数组并纳入签名，`rp_codec.pack_ammo/unpack_ammo` 在槽记录尾部追加 `n × reload_eff u16`（0.01s；样例快照 59→69 字节，`PROTO` 仍为 4、既有字段不变），`net_apply_vehicle` 写入 `sl["reload_eff"]`，客户端 `get_rows()` 只读该值不本地推断。
  - 老兵装填平衡（`ammo/ammo_subsystem.gd` 新增 `VET_RELOAD_MUL=[1.0,0.945,0.89,0.83,0.76923]`；`_vet_mul()` 改用该表，不改游戏本体 `Veterancy.GUN_RELOAD_MUL`）：最高档（车组等级 4）10/13≈0.76923 对应 WT 王牌车组比例（Leopard 2A7V 7.8→6.0、M1A2 6.5→5.0、M2A3 TOW 13→10 均≈0.769），低等级单调递进且 1–3 档不比 4 档快；满员最高老兵≈0.769×基础（不叠到 0.75 以下），缺装填手/受伤按 Realism+ 乘员倍率 ×2.0；自动装填各档不变。`ammo_table.json` version 2.0.0→2.1.0：人工槽位新增 `reload_ace_s`（6.0/10.0/5.0），`reload_note`/`note` 记录王牌来源与 Realism+ 系数。
  - 测试：`ammo/ammo_selftest.gd` 新增 `tip.*`（3 个样例逐字、16 类映射、未知 class 原样、全受支持弹种行含余量 0）、`reff.*`（get_rows().reload_eff 与实际 `_reload_t`/`_tow_t` 误差≤0.01、自动装填各档不变、受伤/缺装填手变慢、老兵晋级变快、客户端显示房主权威值、快照签名随最终值变化）、`vet.*`（系数表单调、ace 与 WT 王牌误差≤5%、四列平衡验收）、`uisig.*`（标题/签名变化/面板重建/tooltip/disabled 包装节点）；`crew/test/crew_selftest.gd` 新增 `AMMO1A.*` 并在真实 `vehicle_refined` 类上复测，`AMMO.gate_manual_reload_once` 期望改为新系数 0.945；`net/rp_net_selftest.gd` 新增 `AMNET.codec_reload_eff_roundtrip`、样例快照 69 字节。
  - 测试结果（0.1.250 隔离副本 headless）：`--ammo-selftest` 165/0（基线 122，+43）、`--crew-selftest` 544/0（基线 489，+55）、`--rp-netselftest` 251/0（基线 250，+1）；日志与四列平衡表见 `test-result-v2.10.0-1A.txt`。
  - 文档：`README.txt` 顶部新增 1A 说明并更新 v2.9.0 公式行；`mod.json` description 头部追加 1A 摘要；版本保持 2.10.0（不升 2.11.0）。
- 逐车细化载具组件盒（仅 `crew/data/component_table.json` 数据 + 测试 + 文档；不改 `cr_comp_pick` 优先级/判定逻辑、不改碰撞/穿深/伤害/HP/倍率/乘员/装甲表、不改联机协议字段）：28 辆地面车全部由通用模板改为逐车 AABB 布局。坐标约定 x 左负右正、y 自车底向上、z 车头负车尾正，全部盒在 `hull` 内。
- 动力布置：MBT（0/7/12/27/29/30）与 BMP-3(8)、BTR-80(20)、TOS-1A(18)、架桥坦克(14)、挖掘机(24)、地面无人车(25) 后置/中后置；M2A3(9)、M1130(19)、飞毛腿(26)、多用途 APC(1)、卡车(2)、冰雹(3)、武装皮卡(4)、2S35(5)、弹药车(10)、雷达车(11)、防空(13)、MRAP(21/22)、4X4(23)、喀秋莎(28) 前置；MT-LB(17) 保持中左。前置/后置车型的变速箱按实车方向布置并与发动机错开（M2A3/M1130 发动机右前、变速箱中左前；其余前/后动力按上下 y 分层或左右错开）；保留 v2.4.6 四车位置依据（POS.fix_m2a3/mtlb/m1130/scud 全部通过）。
- 炮塔/武器：有炮塔车辆 `turret_drive` 居中上半部（|x|≤0.25W、|z|≤0.25L，z 取实车炮塔环近似：2S35 +0.14L、T-90/Leopard/M1/BMP-3/BTR-80/M1130/APC/MT-LB 等居中偏前/中、皮卡炮斗 +0.12L、MRAP/4x4/技术车车顶武器站前中）；炮管自炮塔前部向车头方向伸出（在 hull 内），炮闩位于炮塔后部/吊篮；无炮管车辆（架桥/工程/无人车/卡车/火箭炮等）不为 absent 组件造盒。
- 弹药与油罐：T-90/T-90A、T-90M、T-72、TANK、BMP-3、TOS-1A 取炮塔下方居中低位（T 系列轮盘/自动装填）；Leopard 2A7V 取前部左侧主弹药架；M1A2 取炮塔尾舱高位；卡车/皮卡/冰雹/弹药车/雷达车/MRAP/4X4/喀秋莎取车体后部或货斗；油罐统一取侧舱（|x|≥0.25W），与动力舱不完全重叠（重叠 >25% 视为失败；实测最大仅 BMP-3 油罐-发动机约 0.7%）。
- 行走机构：履带车 track_l/track_r 为左右两侧纵向盒（x≈±0.39W、宽 0.16–0.20W、长 0.88–0.90L），轮式车沿用左右行走机构语义（对称侧盒，x≈±0.38W，长 0.80–0.88L）；28 辆地面车全部左右对称分侧。
- 元数据：`component_table.json` version 1.0.0→1.1.0，每辆地面车新增 `layout{type,powertrain,source[],confidence(high/medium/low/assumed),pending_verify,note}`；`high` 仅用于有公开明确布置依据的车型（Leopard 2A7V、BMP-3、M2A3、T-90/T-90A、M1130、BTR-80、TOS-1A、Scud、T-72、T-90M、M1A2），MT-LB(17) 沿用 v2.4.6 依据为 medium/pending=false；其余 16 辆为 medium 或 low 并标 `pending_verify=true`。新增 `NOTES-v2.10.0-组件盒布局.md`（逐车列出布局、依据、置信度、pending_verify 与每盒 c/s）。
- 明确未做：ERA 保持无盒（6 辆主战坦克 era present=true boxes=[]，测试跳过）；直升机保持 `heli_zone_map`（不建盒）；不做体积装甲/弹道重算；不改 KOH1/CommandChain/整合包/GitHub。未找到逐车拆解图依据的车型保留按类推断并标 pending_verify（见 NOTES 中 confidence=low/medium 且 pending_verify=true 的条目），不宣称实车精确。
- 测试（`crew/test/crew_selftest.gd`）：所有原有测试继续通过；`COMP.shot_pen_transmission` 的“前置传动命中”测试夹具由 T-90(12) 改为前置动力布局的 M2A3(9)（T-90 变速箱随动力舱后置，原夹具与新实车布局矛盾；断言语义不变：front_low 命中 150mm AP 穿透且 comp=transmission、zone=FRONT；后续 T-90 跳弹/穿深/HEAT 判定仍用 kind 12）。新增 `POS.layout_meta`（28 车 layout 字段完整、confidence 合法、high 不得 pending）、`POS.engine_layout`（后置 12 车 z>0、前置 15 车 z<0、MT-LB 中左）、`POS.turret_ring_center`（有炮塔车 |x|≤0.25W、|z|≤0.25L、上半部）、`POS.tracks_sides`（28 车 track_l x<0/track_r x>0、左右对称、宽≤0.28W、长≥0.5L）、`POS.ammo_and_fuel`（弹药/油罐与动力舱重叠≤25%、油罐 |x|≥0.25W、T 系列轮盘低位/Leopard 前左/M1 尾舱高位/卡车后部）、`POS.key_overlap_target10`（关键组件重叠 ≤10%，实测最大 4.3% @5 engine-transmission）。`POS.bounds_all_ground`、`POS.key_overlap_budget`（≤20%）、`POS.fix_*`、`POS.unchanged_meta`、`COMP.box_present_ground`、`COMP.box_hit_all_31` 保持通过。
- 版本同步 2.10.0：`mod.json`、`main.gd` 头部/标题、`crew/crew_subsystem.gd::MOD_VERSION`、`net/rp_protocol.gd::MOD_VERSION`、`net/rp_net.gd::MOD_VERSION`、`README.txt`、`CHANGELOG.md`；联机 `PROTO` 仍为 4、设置键/哈希/NetPart 字段不变；`EXPECTED_GAME_VERSION=0.1.250`、同 major.minor 门控与引擎 4.7.1 不变。
- 测试结果：0.1.250 无 koh1 隔离副本 `--crew-selftest` 通过/失败、`POS.*`/`COMP.*` 逐项见 `test-result-v2.10.0.txt`；真实 koh1 v5.3.4 隔离副本 `--rp-netselftest` 与 `--rp-perftest` 回归见同文件。

# v2.9.0
- 载具分弹种（`ammo/` 并入模组；独立设置 `ammo_system` 默认开，原版难度不启用，关闭后完全等同 v2.8.0）：8 辆车 9 个受支持槽位——TANK(0)、LEOPARD 2A7V(7)、BMP-3(8 shell+tow)、M2A3(9 tow)、T-90/T-90A(12)、T-72(27)、T-90M(29)、M1A2(30)。其余 24 辆车（含机炮弹链、直升机、火炮/MLRS/SAM/SCUD）不启用分弹种与装填改写。
- 弹药池与同步：`ammo_subsystem.gd` 按表内权重用最大余数法把 `hull_ammo.shells/tows` 分配到各弹种（`distribute(total, weights)`；每次 0.25s 同步，外部补给/消耗后池和始终等于 `hull_ammo.shells/tows`，不出现负库存/无限弹）；弹种打空自动按表顺序回退，全空不发射空弹。`shell_refined.launch` 按当前弹种写 `armour_k/blast_k` 与 `_cr_proj_kind`（AP/APFSDS/HE→AP，HEAT→HEAT），`rocket_refined.launch` 写 `armour` 与投影类型，均保留原跳弹/`net_cosmetic`；BMP-3 100mm 主炮走 `shell_refined.launch` 无 pending 分支扣池并覆盖 `bmp_guns._main_t`。
- AI 选弹（`ammo_auto_ai` 默认开；仅单机/房主）：`_fire`/`_fire_tow` 前选弹——装甲目标→最高穿深 APFSDS/AP（无则回退 HEAT/ATGM/HE）；轻/软目标→HEAT（无则 HE）；步兵目标且无载具目标→HE（无则 HEAT/ATGM/APFSDS/AP）；空中目标→SAM/AA/HEI/HE（无合适弹种保持）；无目标保持当前，不随机切换。玩家载具默认手动（`ammo_auto_player=false`），AI 自动选弹不得覆盖玩家手动选择；池空按表顺序回退，全空走 `{"state":"empty"}` 不发射。
- 玩家手动：选中单辆受支持载具时左下弹药条（每槽一行、高亮当前弹种、显示余量/当前装填秒数、可点击切换；避让原版载具卡与 Realism+ 乘员/步兵底部面板；多选/未选中/原版难度/客户端未同步隐藏）；Alt+V 循环（跳过余量 0；多选同类一起发请求；不与 F8/F9 等热键冲突）；切弹只影响下一发，不重置进行中的装填，无额外费用。
- 装填时间：每槽 `reload_s`/`reload_mode`（auto/manual）/`reload_source`/`reload_note`，取 War Thunder Wiki 对应载具 Reload 的白板/基础（未加满乘员等级）值：TANK 7.0s auto（T-90A 参照）、LEOPARD 2A7V 7.8s manual（aces 6.0）、BMP-3 主炮 4.0s auto、BMP-3 导弹 4.0s auto（同炮自动装填，WT 未单列，标注不确定性）、M2A3 TOW 13.0s manual（同族 M3A3 Bradley，basic 13s/aces 10s，M2A3 页面 404 标注不确定性）、T-90/T-90A 7.0s auto、T-72 7.0s auto（T-72A 参照，未细分型号）、T-90M 7.0s auto、M1A2 6.5s manual（basic 6.5s/aces 5.0s）。`vehicle_refined._fire`/`_fire_tow` 用 `reload_time = reload_s × Veterancy.GUN_RELOAD_MUL[crew_grade] × _cr_reload_mult()`（仅 manual；auto 只取 reload_s）直接覆盖 `_reload_t`/`_tow_t`，不二次乘旧 RELOAD 13.5/TOW_RELOAD 45.0；无 `reload_s` 时回退旧常量。`ammo` 条目可覆盖槽位 `reload_s`。主炮弹壳与 TOW 各用对应弹种装填，不串用。`crew_refinement` 关/开不影响弹药（门控 `ammo_active` 独立，`cr_is_active` 仍控乘员逻辑）。
- 联机（协议 3→4，不兼容 v2.8.0 客户端）：`rp_protocol.gd` PROTO=4、MOD_VERSION=2.9.0、SYNC_KEYS 加 `ammo_system/ammo_auto_ai/ammo_auto_player`；`rp_net_part.gd` 新增 `KIND_AMMO=255`（0.1.250 原生未占用）与 `SUB_AMMO_FULL=7`，`kinds()` 含 255，`host_join_events/apply_event/put_event/get_event` 支持晚加入全量；`rp_codec.gd` 新增 `pack_ammo/unpack_ammo`（固定 59 字节样例：nslots + 每槽 slot/selected/n/entries(def_index,count,max)/reload_t/tow_t/shots/ver/flags，截断安全）；part 对弹药签名变化立即发（限频）且 1Hz 心跳。`rp_net.gd` 增 `mp_collect_ammo/mp_client_ammo`、stats `ammo_rx/ammo_req/ammo_accept/ammo_reject`；`MSG_RP t=3`（u32 net_id, u16 slot, u16 ammo_index）仅房主处理，用 `Net.session` 的 peer→team 映射（team_of Callable 或 clients[id].team，读不到按 host_versus 默认）校验客户端队伍拥有该载具后调用 `ammo_subsystem.host_select`，拒绝（他队/未知/已毁/非法槽位/非法索引/载荷不足）仅计数与日志并保持旧状态；客户端只读快照，不本地扣弹/不本地自动选弹，`_fire`/`_fire_tow` 不重算。`main.gd` 增 `_mp_apply_ammo`/`_mp_ammo_request` 并在 `_mp_clear_mirror`/`_mp_apply_host_settings`/match 开始结束清理状态；`_start_ammo_subsystem`/`_start_ammo_ui` 在 `_mod_ready` 注册；`realism_mp_settings_dict` 自动同步三项设置。协议 3 的 HELLO/ACK 被拒。
- 日志：`[ammo]`（表加载、每发弹种/余量、AI 自动选弹、空池不发射、BMP 主炮装填、客户端请求/房主接受拒绝、客户端切弹请求）。
- koh1 双开 UI（只读 koh1 公开 API，不改 koh1 文件/属性/通道，不把 koh1 打包进 zip）：`koh1_bridge.gd` 新增 `status_block(s)`（保留旧 `status_line(s)` 兼容）——ABSENT 返回空；客户端未同步“KOH1：未同步（以房主为准）”；UNSUPPORTED“KOH1：已启用但接口不可识别（Realism+ 已让位物理层）”；COMPAT 输出 `get_medical_status(id).lines` 全部行（最多 3 行原样，首行前缀“断肢：”，疾病/感染等行同样原样）、行动/失能（downed/incapacitated|incap/mobile/requires_stretcher/arms_lost/legs_lost/alive）、后送（`evac_tier` 0 自救/1 战地急救/2 担架→帐篷/3 危重后送 + `evac_state` + `blocked`）、分诊（`need` 映射 basic→战地急救/基础、surgery→外科/医院、rehab→康复/义肢，新值原样，附 policy/tier）；`infantry_ui.gd` 行容量 9→16、标签自动换行防 520 宽截断、保留“伤势：由断肢接管”且不重复两套伤势、压力/老兵/状态/小队士气/全队士气照旧、空行隐藏；koh1 启用/禁用/切换后即时重算不残留旧行；状态行变化输出 `[realism][koh1] UI ...` 日志。
- 版本同步 2.9.0：`mod.json`、`main.gd` 头部/标题、`crew_subsystem.gd::MOD_VERSION`、`rp_protocol.gd`、`rp_net.gd`、`README.txt`、`CHANGELOG.md`；`EXPECTED_GAME_VERSION=0.1.250`、同 major.minor 门控与引擎 4.7.1 严格匹配不变。
- 测试（0.1.250 隔离副本，headless）：`--ammo-selftest` 122/0（含 addon 原 70+ 项并扩展到装填字段/公式/覆盖/发射钩子/快照/客户端只读/设置关闭）；`--crew-selftest` 483/0（含并入弹药 122 项 + AMMO/KOHUI 新测试；修正原 `_test_injection` 未 await 的竞态与 `no_inject_when_off` 在弹药独立门控下的断言）；`--rp-netselftest` 250/0（含 AMNET 协议 4/快照/晚加入/房主 t=3 接受拒绝/客户端只读/协议 3 拒绝/设置关闭镜像）；真实 koh1 v5.3.4 隔离副本 `--rp-netselftest` 250/0；`--rp-perftest` 10/0。不引入破片系统，不改 koh1。

# v2.8.0

- 只做两件事：性能优化（不改玩法数值/规则/设置默认值/协议 3/同步字段）+ 原版左下角载具卡绘制层修复（3/4 乘员点真正显示）；保留 v2.7.0 全部功能与自测；老兵隐藏 XP 不动；koh1 仍为可选外部模组（只读 `root.get_meta("koh1")`）。
- 步兵空间查询网格化（`main.gd`）：`_rp_spatial` 每次 0.25s 节流开始时按当前 `living`/`corpses` 建一次均匀网格（cell 8.0m，`Vector2i(floor(x/8), floor(z/8))`），按队分桶；`_rp_grid_near(grid, pos, radius)` 只遍历 `ceil(radius/cell)` 范围内的桶并按“桶中心到 pos 距离 > radius + 半桶对角线”整桶跳过；候选仍用真实 `distance_to` 精确阈值。同队一次 10m 查询累计 friend10/leader10/leader8；敌队 30m 查询累计 enemy8/12/15/30 与处决候选（1.5m，最近，并列取更小 id）；尸体 2m 查询（同队且未搜刮，最近，并列取更小 id）；战友协助 3.5m 查询（同队、未倒地/投降/压制<0.25、上一 tick 未移动/开火），结果写入 `_rp[id]["buddy"]` 与 `_sol_p[id]["buddy"]`。字段名/含义不变。
- `_rp_tick_one` 不再调用 `_rp_buddy_near`（热路径去掉每 tick 全量扫描）；`_rp_buddy_near` 保留为测试/兼容包装。压力来源结算抽为 `_rp_spatial_stress`（网格实现与参考实现共用，逐行一致）。旧 O(N²) 实现保留为 `_rp_spatial_reference` 供等价测试与性能对比。
- 载具卡缓存：`_patch_hull_cards` → `_hull_patch_card(c, vv)` 按签名（`_hull_sig`：id/kind/net_puppet/seats_n/各席 alive·filler·records/原生 track_gone·tracks_dead·shedding/tyres_gone/组件 track_l·track_r dead/血量文本/原生 harm 词）缓存 crew/plan/harm；签名不变时 dossier 每帧重建 vm 仅复用缓存结果（3 个字段赋值），不重建；变化时重建并刷新 overlay；`_on_se_node_removed`/`_patch_hull_cards` 清理离场卡片缓存。
- 兵牌补丁 `_patch_marks` 在 `_process` 中降频到 10Hz（`_mark_call_ms` 100ms 间隔）；直接调用 `_patch_marks()` 的测试不受影响；`_pf_marks_patch_calls` 只在真正执行时递增。士气更新 `_morale_update` 减少临时数组/字典创建（`teams.get`/`squads.get` 复用、直接遍历字典键），公式/滞回/初值/冷却不变。疼痛/休克/骨折/挤压伤/感染计时器保持 20Hz。
- 性能统计（默认静默只累计）：`_pf_spatial_passes`、`_pf_spatial_pair_checks`、`_pf_buddy_pair_checks`、`_pf_tick_soldiers`、`_pf_hull_patch_calls`、`_pf_hull_patch_rebuilds`、`_pf_marks_patch_calls`、`_pf_morale_calls`、`_pf_grid_cells`、`_pf_last_spatial_usec`；`rp_perf_stats()/rp_perf_reset()`；`--rp-perftest` 加载 `net/rp_perftest.gd`（160 合成士兵：密集城区一半人在 30m 半径内 / 稀疏 300m 方区，固定种子；N=64/160 等价 + 160 计时 40 轮），输出 `[RPPERF]` 行。
- 载具卡绘制层：新增 `ui/hull_seat_overlay.gd`（`extends Control`，`mouse_filter=IGNORE`），由 `_hull_ensure_overlay(c)` 以 meta 去重挂到 HullCard 的 `_face` 子节点（无 `_face` 时挂卡片并加 `lift()` 偏移），随父节点释放自动清理；只画 `seats[2..]`（`_seat_points(plan, pr)`：地面车 body 30%,38% / 30%,72%；直升机机身椭圆内 a0+(-0.06L, ∓0.10H)）；样式 `seat_style(state)` 与原版 `_seat` 一致（1 小点 / 2 大淡红圈+红点 / 3 橙点 / 0 不画）；`refresh()` 在 vm 重建时调用，`draw` 信号与 `_process` 尺寸变化时重绘；不改 `hull_card.gd`/`hull_readout.gd`/`dossier.gd`。
- 版本同步 2.8.0：`mod.json`、`main.gd` 头部/标题、`crew_subsystem.gd::MOD_VERSION`、`rp_protocol.gd::MOD_VERSION`、`rp_net.gd::MOD_VERSION`、`README.txt`、`CHANGELOG.md`；`PROTO` 保持 3、NetPart 资源号不变；`EXPECTED_GAME_VERSION="0.1.250"`、同 major.minor 门控与引擎 4.7.1 严格匹配不变。
- 测试：`--crew-selftest` 315/0；`--rp-netselftest` 202 项保持 + 新增 PERF.*/HULL.cache_*/HULL.overlay_* 等；`--rp-perftest` 等价与性能对比；真实 koh1 v5.3.4 隔离副本继续 COMPAT 无 SCRIPT ERROR（结果见发布包 `test-result-v2.8.0.txt` 与 `性能对比-v2.8.0.md`）。

# v2.7.0

- 步兵全量（老兵隐藏 XP 系统不动：不接 record.xp/grade，不写回原版军衔/经验；v2.6.0 koh1 共存/联动/联机协议逻辑保留并增强；v2.5.1 握手超时修补已包含）。
- koh1 复核至 v5.3.4：`API_VER=1`、`VERSION_STR=5.3.4`、`NET_SNAPSHOT_VERSION=5.2.0`，`get_incapacitation/get_triage/get_medical_status/is_net_full` 等接口与 v5.2.3 相同（gore.gd 仅版本号、医疗建筑贴地与自检版本判断变化）；v5.3.4 新增 0.1.250 native profile（v250，18 parts + manifest）。`koh1_bridge.gd` 三态（ABSENT/COMPAT/UNSUPPORTED）与让位清单不变，新增 `KOH1.compat_534` 测试；`koh1_net_full` 为真时客户端面板用本地 koh1 状态、为假时显示「未同步（以房主为准）」。
- 新增设置（Alt+F8 → 步兵设置，默认开启；`inf_trauma_real` 默认关闭）：`inf_trauma`、`inf_trauma_real`、`inf_aidchain`、`inf_morale`、`inf_command`；`parts_inf` 仍为总开关；原版难度/联机未握手/门控关闭不生效；客户端只读。DESCS/Host 镜像/MP_SYNC_KEYS/MP_DEFAULTS/rp_protocol.SYNC_KEYS 同步。
- 独立物理伤情层（`main.gd`，仅 KOH1_ABSENT + inf_trauma；koh1 启用时整体让位）：近似命中区域（`_trauma_pick_part`，趴姿偏腿/躯干，站姿概率表，明确非真实弹着点）；`pain`/`shock`/`wound_load`；`_trauma_apply_damage`（pain += clamp(dmg×0.4,3,25)，dmg≥20 或近失弹 shock += clamp(dmg×0.5,0,35)）；`_trauma_tick_soldier`（流血 pain +0.8/s、无伤/流血 pain −0.5/s、shock −1.5/s、shock≥60 锁定/＜30 解除、骨折 60s/挤压伤 30s 计时、being_healed 提前结束、wound_load 汇总）；pain 影响瞄准 ×(1+pain/300) 与自救时间 ×(1+pain/250)，shock 锁定额外瞄准 ×1.15 并暂停清醒自救，腿骨折跛行 ≥0.28 档、臂骨折瞄准 ×1.35，挤压伤自救 ×0.8；清醒自救完成 pain −25（不回 HP）。inf_trauma 关闭时保留旧 55% 概率表基线。
- 真实创伤可选档 `inf_trauma_real`（默认关；koh1 启用时强制忽略）：97% 头部命中即死（`_real_head_kills`）；`organ_hits` 第 4 次必死，1–3 次每次本局内 `perf_aim ×0.94`、`perf_body ×0.96`（仅本局 `_sol_p`，不写 record/存档，换局清空）；有限感染链 `_trauma_real_tick`：未处理伤口/流血 45s→感染（pain +0.3/s、stress +0.3/s）→再 60s 脓毒症（pain +0.5/s、shock +0.6/s、stress +0.5/s）→再 90s 死亡；being_healed 中断并清除，自救完成中断未处理计时。
- 急救链（`inf_aidchain`）：`_rp_buddy_near`（3.5m 内未倒地/未压制/未移动开火同阵营友军）使 `_rp_selfaid_time` ÷1.25；`_rp_triage_label` 输出 紧急/优先/轻伤/稳定。
- 士气与指挥（`inf_morale`/`inf_command`，koh1 启用时也工作，只读 koh1 压力）：`_morale_calc/_morale_update`（1 秒，小队/全队 0–100，滞回 <25/>35，初值 70）；`_morale_stress_mult`（≥75 ×0.95、50–74 ×1.0、25–49 ×1.1、<25 ×1.2，小队×全队叠乘上限 1.5，最后抵抗 ×0.5）接入 `_rp_stress_mult`；`_rp_surrender_threshold`（小队崩溃 85、全队崩溃 82）；最后抵抗 20 秒（存活 ≤max(3,35% 初始人数) 且 30m 内有敌人，冷却 30 秒，期间不能投降）；`_rp_on_surrender` 投降连锁 +8（每来源 10s 冷却）；`_rp_trigger_panic_group` 同小队 20m 内 ≥90 → 队友 15s 每秒 +1.5（冷却 30s）；`grief_t` 20s 低落；`_morale_comms_start/_morale_comms_end` 班长阵亡失联 15s 内 discipline/patience ×0.72 并恢复；`_morale_focus` 在 Squad.focus 可用且为空/失效时指向 40m 内最近敌人；`_rp_spatial` 增加 enemy30。
- 步兵面板（`infantry_ui.gd`）：9 行容量；新增伤情行（疼痛/休克/伤口负荷/骨折/挤压伤/感染/脓毒症/器官命中/分诊）、小队士气/全队士气两行与状态行提示（最后抵抗/通信中断/战友协助/低落/骨折/休克/挤压伤/感染/脓毒症）；无伤隐藏伤情细节；koh1 行与「由断肢接管」保留。
- 原版左下角载具卡（`_patch_hull_cards` → `_hull_patch_vm`，不改 `hull_readout.gd`/`hull_card.gd`）：`vm.crew` 按 `v.crew.seats()` 生成全部 3/4 行（seat/rank/name/empty/grade/faction/lead，不伪造姓名）；`vm.plan.seats` 按真实座位数；`vm.plan.track` 合并原生 `track_gone/tracks_dead` 与 Realism+ 组件 `track_l/track_r` dead；轮式车 `blown` 合并 `tyres_gone` 与组件；`vm.harm` 以原生 `HullReadout.harm(v)` 为基础补齐 TRACK OFF/IMMOBILISED、TYRE BLOWN 与全部座位 NO DRIVER/GUN SILENT/NO <岗位>（去重）；客户端 puppet 同样生效。
- 联机（协议 2 → 3）：`rp_codec.gd` 的 `pack_inf/unpack_inf` 20 → 31 字节（追加 pain/shock/wound_load/fracture_t/fracture_part/crush_t/organ_hits/flags2/squad_morale/team_morale/comms_t）；`rp_net.gd::mp_collect_inf` 合并 `realism_mp_inf_extra`；`main.gd::_mp_apply_inf_obj` 写入显示镜像；设置同步新增 5 个 inf_* 键；`PROTO=3`、`MOD_VERSION=2.7.0`。
- 版本同步 2.7.0：`mod.json`、`main.gd` 头部/标题、`crew_subsystem.gd::MOD_VERSION`、`rp_protocol.gd`、`rp_net.gd`、`README.txt`、`CHANGELOG.md`；`EXPECTED_GAME_VERSION="0.1.250"`、同 major.minor 门控与引擎 4.7.1 严格匹配不变。
- 测试：`--crew-selftest` 315/0；`--rp-netselftest` 新增 KOH1.compat_534、TRAUMA.*（14 项）、AID.*（3 项）、MORALE.*（15 项）、CMD.*（2 项）、HULL.*（4 项）、MPINF.*（2 项）、XP.hidden_no_record、SETTINGS.inf_new_keys、CODEC.inf_extra_fields 等；真实 koh1 v5.3.4 + Realism+ v2.7.0 隔离副本与无 koh1 隔离副本均跑自检（结果见发布包 `test-result-v2.7.0.txt`）；真实双实例联机仍为未实机联机。

# v2.6.0

- 断肢（koh1 v5.2.3）共存与只读联动；koh1 为可选外部模组（不是依赖），不修改/不打包 koh1 文件；v2.5.1 修补已包含。
- 新增 `koh1_bridge.gd`：检测三态 `KOH1_ABSENT`（无 koh1 或 `enabled=false` → Realism+ 全功能）/ `KOH1_COMPAT`（`api_version()==1` 且 `version_string() >= 5.2.3`；更高版本同 API 按兼容处理并记录）/ `KOH1_UNSUPPORTED`（启用但 API/版本不可识别 → 保守关闭重叠物理层并警告）。每 0.25 秒轮询 `root.meta["koh1"]`（回退 `/root/Mod_koh1_core`），加载顺序与运行时启停均能切换；状态变化触发 `_koh_on_state_changed`。
- 物理层让位（`main.gd`，COMPAT/UNSUPPORTED，单机与联机房主）：`_sol_effects` 不做 55% 随机部位与躯干流血、不写 `hit_limp`/`stagger`，`inf_blast` 只保留纯 `suppression`；`_rp_refresh_aim` 直接返回（含 `inf_psych` 与 `inf_blast` 修正，绝不写 `aim_spread`）；`_rp_add_bleed` 不写 `bleed`；`_sol_tick` 不推进流血/部位计时、不调 `_go_down`；`inf_selfaid` 的清醒自救/倒地自稳/流血死亡窗口/爬行限速停用（不写 `downed_t`）；`_rp_clear_all`/`_sol_restore` 不恢复/不写 `aim_spread`/`hit_limp`/`hit_limp_leg`/`stagger_t`；进入让位时只清 `_sol_p`/`_rp` 自己的物理字段，离开后重新采样 `aim_spread`/`hit_limp` 基线。处决保留但对 koh1 `in_med_flow` 目标不抢杀；koh1 `taken_over`（倒地/失能/医疗后送）的单位不再被投降/装死抢控制。
- 只读联动：`_rp_spatial`（0.25s 节流）叠加 koh1 伤情→压力：`evac_tier` 1/2/3 每秒 +0.5/+1.0/+1.5；`arms_lost+legs_lost>0` 额外 +0.5/s（上限 evac_tier 档 +0.5）；`get_triage.need` surgery +0.5/s、rehab +0.2/s；`being_healed`、`evac_state` ∈ admitted/evac/native_pickup 或 koh1 医疗短句显示治疗/后送/担架时停止；沿用 `_rp_stress_mult`（硬核×1.2、领导×0.75、老兵×0.85/精英×0.75）；仅 `inf_psych` 开启且房主/单机生效，客户端不计算。刚失能 +15 仍为每次倒地一次。
- 步兵面板（`infantry_ui.gd`）：koh1 激活时伤势行显示「由断肢接管」、状态行显示「由断肢接管（倒地/治疗中）」并新增「KOH1：…」行（triage/evac_tier/evac_state/医疗短句）；无 koh1 不显示；联机客户端 koh1 未同步时显示「KOH1：未同步（以房主为准）」。
- 联机（协议 1 → 2）：`rp_protocol.gd` 新增 `koh1_compat(host_info, local_info)`；设置快照（`_mp_build_settings`，参与规范化哈希）新增 `koh1_present`/`koh1_active`/`koh1_version`/`koh1_api`/`koh1_net_full`；客户端 `_client_accept` 校验 koh1 一致（不一致 → 停用 + NACK + 提示）；房主 `_on_msg` 读取 ACK 附带的 koh1 字段并校验（不一致 → `_reject_client`）；`_send_ack` 写入本端 koh1 字段；房主运行时切换 koh1 会改变设置哈希并广播。客户端不运行伤情/压力计算，只显示 KIND_INF 同步的 stress；不改 koh1 的 `Net.koh1_handler`/`send_koh1` 通道。
- 版本同步 2.6.0：`mod.json`、`main.gd` 头部/标题、`crew/crew_subsystem.gd::MOD_VERSION`、`net/rp_protocol.gd`、`net/rp_net.gd`、`README.txt`、`CHANGELOG.md`；`EXPECTED_GAME_VERSION="0.1.250"`、同 major.minor 门控与引擎 4.7.1 严格匹配不变。
- 测试：`--crew-selftest` 315/0；`--rp-netselftest` 在 v2.5.1 的 100 项基础上新增 KOH1.*/MP koh1 握手项（见发布包 `test-result-v2.6.0.txt`）；隔离副本加载真实 koh1 v5.2.3 的实测结果见 `KOH1-兼容与联动-说明-v2.6.0.md`（0.1.250 仅脚本/Safe 模式；0.1.249 未实机）。

# v2.5.1

- 修补（只改联机握手等待、说明文档与测试记录；单机/联机数值、NetPart 字段、UI 文案、版本门控不变）：
- 修复联机握手超时误拒（`net/rp_net.gd`）：Realism+ 的 `HELLO` 在客户端 LIVE 后随 `STATE`/catch-up 阶段下发，旧版从 LIVE 起只等 4 秒，慢 catch-up 会在客户端回 ACK 前被误拒。现在按 `Net.session.clients[id].get("catchup_t", -1)`（游戏 `Net._on_ready` 写入、`_on_caught_up` 清除）感知 catch-up：进行中不按 4 秒拒绝（只受 LIVE 起 120 秒绝对上限约束）；`catchup_t` 被清除（完成）后再给 6 秒宽限，超时未 ACK 才拒绝；读不到 catch-up 状态时按 LIVE 起 30 秒保守等待；ACK 早于登记或已 ACK 的客户端不再被后续计时误拒。拒绝理由、HELLO/ACK/NACK/DISABLE 语义、kind 251–254 / 事件 252 / MSG 29 不变。新增仅测试用注入点 `_session_override`（正式运行恒为 null）。
- 重写免工坊安装包顶层 `README.txt` 到 v2.5.1（仅限同版本/同协议/同设置的好友/私服联机、房主权威、客户端只显示房主结果、所有玩家须安装相同版本 Realism+、不同版本/未装/设置不同按握手拒绝或回退、不做公开服反作弊）；SE zip 的 `realism_plus/README.txt`、安装包载荷 README 与顶层 README 三处内容一致；`mod.json`、`main.gd` 头部/标题、`crew_subsystem.gd::MOD_VERSION`、`rp_protocol.gd::MOD_VERSION`、`rp_net.gd::MOD_VERSION` 同步 2.5.1。
- 测试记录如实标注：`--crew-selftest` 315/0、`--rp-netselftest` 100/0（新增握手超时相关 12 项：`MGR.host_live_registered`、`MGR.slow_catchup_not_rejected`、`MGR.slow_catchup_beyond_live_cap`、`MGR.catchup_done_tracked`、`MGR.caught_grace_not_yet`、`MGR.catchup_done_timeout_reject`、`MGR.fast_catchup_ack_ok`、`MGR.ack_before_register_no_reject`、`MGR.no_catchup_state_wait`、`MGR.no_catchup_state_timeout`、`MGR.catchup_hard_cap_grace`、`MGR.catchup_hard_cap_reject`）；真实双实例联机仍为**未实机联机**；联机版仍属实验性，需真实双机复测。

# v2.5.0

- 联机适配（好友/私服 PvE 与 PvP，不追求公开服反作弊）：房主权威模拟，客户端只接收并显示房主结果；单机/原版难度/SoloSplit/门控关闭路径与数值不变。
- 新增 `net/rp_protocol.gd`（协议常量、握手判定、规范化设置哈希）、`net/rp_codec.gd`（二进制编解码纯函数）、`net/rp_net_part.gd`（`NetPart`：kind 251 设置 / 252 载具+组件 / 253 乘员 / 254 步兵；事件码 252；`Net.Msg` 29 为握手控制消息）、`net/rp_net.gd`（会话管理器）、`net/rp_net_selftest.gd`（无头单测）。全部只在 Realism+ 自有目录，不改游戏 `net_*.gd`。
- 握手与设置：房主在客户端进入 LIVE 时随 `host_join_events()` 下发 `HELLO`（协议 1 + mod 版本 2.5.0 + 设置快照 JSON + 规范化哈希 + `rp_on`）；客户端校验版本/协议一致后回 `ACK`（附本端设置哈希），不一致或主动拒绝回 `NACK`；房主 4 秒内收不到 `ACK`（未安装 Realism+）或校验失败 → 调用 `Net.session._reject()` 拒绝该客户端；拒绝接口不可用时回退为全房关闭 Realism+（广播 `DISABLE`）。联机时以房主设置快照为准，客户端 `_cfg()` 读房主镜像，F8/Alt+F6/预设/自定义等所有写入走 `_set_cfg()` 在客户端被拦截并提示“只读”；房主改设置 0.25 秒内检测并广播，快照 1 秒心跳重发。
- 载具/装甲/组件：`main.gd` 在联机客户端不执行 `_tick_vehicles` 结算（不缩放血量、不跑组件/殉爆/起火/脱困/坠机），改为应用房主同步：绝对 `hp`/上限（在官方 `NetVehicles.client_physics` 之后写回，避免被官方分数血量覆盖）、`engine/lay/fire_on/fire_t/optics_t/lay_yaw/era/ammo_fuse/ammo_blown/fuel_on/comp_on`、各组件 `hp/dead/present/charges/max_charges`（按组件显示顺序索引）、直升机 `tail/fire/rotor/rack/laser`；底部组件面板与故障行、属性卡/兵牌直接读同步后的 `_veh` 状态。房主侧仅发送变化量（最小间隔 0.045 秒）并每 1 秒心跳重发。
- 乘员：`crew_subsystem.gd` 新增联机客户端 puppet 门控（`cr_is_puppet()`）：只注入 `vehicle_crew_refined.gd` 用于显示/查询，不注入载具/炮弹/火箭脚本；`vehicle_crew_refined.gd` 在 puppet 下不调用 `Veterancy.man_hull`、不跑 `_physics_process` 结算/换岗/昏迷计时/全灭判定，`apply_hit/kill/escape/lost_with_hull/cr_on_vehicle_knocked_out/net_apply` 全部 no-op（原版位同步不覆盖房主状态），只做显示倒计时；新增 `cr_net_snapshot()/cr_net_apply()/cr_net_sig()/cr_is_net_active()/cr_is_net_puppet()`。房主完整模式导出 1-4 座位的 `slot/state/pre/stun/swap_to/swap_from/swap_t/fresh/lock` 与 `alive/killed/deathtouch/knocked`；面板（`cr_selected_vehicle`/`_tick_ui`）在 puppet 下允许显示 `net_puppet` 载具。
- 步兵 RP 状态：房主同步 `bleed/leg/arm/head`、`stress`、`xp`、`aid_t/stab_t`、`faked`、`exec_t/scav_t`、状态位（`downed/stabilized/selfstab_used/faked_prone/surrendered/death_done`）与 `death_cause` 分类；客户端 `_tick_soldiers` 只维护显示缓存并清理失效条目，不跑 `_sol_tick/_sol_effects/lethal_blast/_rp_tick_all`；`_mp_apply_inf_obj()` 把同步值写入 `_rp/_sol_p`，`infantry_ui.gd` 直接显示房主结果。同步限频：状态位变化立即发，其余最多 5Hz，心跳 1Hz；目标实例 id 不上线（仅本地使用）。
- 主机唯一判定：v2.4.8 目标威胁排序（`_rank_targets/_mg_pick`）只在房主注入脚本/AI 中运行（客户端不注入 `vehicle_refined.gd`、`net_puppet` 无 brain），不另做结果广播；v2.4.9 爆炸免死补判、v2.4.6 普通击毁车组全灭、v2.4.7 bay 全灭、殉爆延迟/组件延迟均由房主执行一次，客户端通过官方 `dead/downed/hp` + 本模组载具/乘员状态显示结果。
- 晚加入/重连/断开：`host_join_events()` 追加 `HELLO` + 全量 `VEH_FULL/CREW_FULL/INF_FULL`；客户端 catch-up 阶段 1 按顺序应用（在官方实体生成之后）；`reset_host/reset_client` 清空发送/接收缓存；离开联机时 `_mp_clear_mirror()` 清掉房主设置镜像、恢复本端设置与门控。
- 单机回归：`--crew-selftest` 0.1.250 隔离副本 **315 项全部通过**（fail=0，原 315 项未改）；新增 `--rp-netselftest` 无头单测 **88 项全部通过**（编解码往返、截断安全、哈希/握手判定、kind/事件占用、快照变化量与心跳、事件与晚加入全量、未知/过期 kind 安全、房主 ACK/拒绝/超时回退、客户端不匹配停用、单机/客户端隔离、乘员 puppet 不结算、客户端应用载具/步兵显示）。未做真实双实例联机验证（该发行版 `UserArgs.sealed()` 屏蔽内建 `--nettest` 自动对局，且无头启动约 2 分钟；详见 `变更清单-v2.5.0.md` 与 `联机协议-同步字段说明-v2.5.0.md`）。

# v2.4.10

- 适配正式版 v0.1.250 官方 `Balance1218` 原版上限：新增 `_has_balance_1218()` 检测 `res://scripts/modes/balance_1218.gd/.gdc`；`_vanilla_max()` 对 `CLASS_MBT` 坦克按 360、kind 10 弹药车按 198（165×1.2）返回原版上限；0.1.249 及更早回退旧 300×`Vehicle.HP_SCALE`。
- 仅改变原版上限/比例归一化；`kind_balance` 开启时 Realism+ 目标血量仍为 300×KIND_SCALE×armor_scale（坦克平衡 450 / 硬核 540，T-90M/M1A2 472.5 / 567），不叠加 360；不随之改动 `KIND_SCALE`、装甲/组件表或伤害公式。
- 版本：`EXPECTED_GAME_VERSION="0.1.250"`、`MOD_VERSION="2.4.10"`、`main.gd` 头部与面板标题、`mod.json`、`README.txt`；三张数据表 `game_version="v0.1.250"`；同 major.minor 门控保留。
- 自测：新增 `V250.vanilla_tank_hp`、`V250.vanilla_ammo_hp`、`V250.vanilla_ifv_unchanged`；`--crew-selftest` 0.1.250 与 0.1.249 隔离副本均 **315 项全部通过**（原 312 + 3），fail=0；未做实机对局验证。

# v2.4.9

- 修复原版 `BLAST_SURVIVAL` 免死：`apply_blast` 会把 65% 爆炸高伤步兵强留 11 HP 并设 `blast_spared=true`（`BLAST_SPARED_HP=11.0`），随后击飞/爬起；旧 `lethal_blast` 只杀倒地且倒地前 HP>=58，漏掉这批“未倒地免死”的步兵。现在 `_tick_soldiers` 在 `lethal_blast` 开启时，对 `blast_spared=true`、未倒地、`hp<=BLAST_SPARED_HP_REF+0.01` 且 `prev>BLAST_SPARED_HP_REF` 的步兵补判 `_die()`，计入 `_stats["blast"]`；`BLAST_SPARED_HP_REF=11.0`。不会误杀 30 HP 的普通击飞，`lethal_blast` 关闭/原版/门控关闭时保持原版免死。
- 测试：新增 `RP.lethal_blast_spared_killed`、`RP.lethal_blast_spared_hp_keep`、`RP.blast_spared_kept_when_off` 3 项，并修正 `ThreatSoldierV248` 的 `visible` 与原生 CharacterBody3D 成员重名（改用 `seen`）；0.1.249 隔离副本 `--crew-selftest` **312 项全部通过**（原 309 + 3），fail=0。尚未实机复测。

# v2.4.8

- 载具瞄准威胁优先级：`crew/inject/vehicle_refined.gd` 新增 `_rp_threat_score()`，覆盖 `_rank_targets`（主炮）与 `_mg_pick`（机枪）。排序为正在锁定本车 > ATGM > 火箭筒 > LMG/精确射手 > 步枪 > 支援 > 其他；同档按距离择优。
- 主炮保留原版候选过滤/扎堆/可见性检查，仅重排；机枪保留可见性、射程、压制与移动加权。当前目标仅加入同分稳定奖励，不跨威胁档抢占。
- 门控关闭、原版难度、联机/PvE 回退原版排序；不改伤害、索敌范围、射速、开火条件、手动指定目标或攻击命令。
- 自测：新增 `AIM.cannon_threat_order`、`AIM.lock_rifle_beats_atgm`、`AIM.same_tier_distance_tiebreak`、`AIM.mg_same_threat_order`、`AIM.mg_atgm_after_unlock`、`AIM.invalid_candidate_safe` 6 项；0.1.247 隔离副本 `--crew-selftest` **309 项全部通过**（原 303 + 6），fail=0。尚未进行真实对局实机验证。

# v2.4.7

- 普通击毁搭载步兵随车全灭（追加于 v2.4.6 车组全灭之上）：`crew/inject/vehicle_refined.gd::_knocked_out(from)` 在门控 `cr_is_active` 且 `bay` 有效时，先 `bay.lost_with_hull(global_position)` 再 `super._knocked_out(from)`；原版 `TroopBay.lost_with_hull` 清空 `inside`/`on_top` 并使其中未死士兵死亡、`lost += 原列表人数`，之后基类 `bay.on_hull_killed` 因列表为空不再 `bail_out`/`throw_riders`，`_exit_queue` 无遗留。
- 只清 `inside`/`on_top`：已下车/车外独立步兵不受影响；重复 `lost_with_hull` 列表为空不重复加 `lost` 或伤害；殉爆/全损原路径保持；直升机有 `bay` 同规则；不改 `troop_bay.gd` 与 `bay.on_hull_killed` 本体；不改 `vehicle.gd::_knocked_out`。
- 门控关闭/原版难度/联机/PvE/`active=false` 时仍走原版 `bay.on_hull_killed`（原版逃生/跳车行为），不新增开关。
- 自测：新增 `BAY.lost_with_hull_clears_inside_top`、`BAY.lost_with_hull_repeat_no_double`、`BAY.knocked_out_clears_inside_top`、`BAY.crew_and_bay_both_all_dead`、`BAY.crew_only_empty_bay_same_v246`、`BAY.gate_off_fallback_original_branch`、`BAY.gate_restored` 7 项；0.1.247 与 0.1.249 测试副本 `--crew-selftest` 均 **303 项全部通过**（原 296 + 7），fail=0。测试边界见 `NOTES-v2.4.7-搭载步兵验证.md`。

# v2.4.6

- 普通击毁：Realism+ 乘员子系统激活时，`vehicle_crew_refined.gd::escape()` 不再生成逃生队列/`CR_ST_ESCAPED`/逃生小人，改为 `_cr_kill_all_aboard("hull_destroyed")`，车上乘员组全部 `CR_ST_DEAD`；`killed`/`cr_total_dead()` 与 `lost_with_hull()` 同口径；`cooked`/`lost_whole` 已走 `lost_with_hull()`，重复调用不重复加 `killed`。`crew_refinement` 关闭、原版难度、联机/PvE 或门控 inactive 时仍走原版 `super.escape()` 逃生队列。不改 `vehicle.gd::_knocked_out`、不改 `bay` 载员、不改直升机 `cr_on_vehicle_knocked_out`，不重加击毁 toast。
- 组件位置修正（`crew/data/component_table.json` 仅 4 辆的 `engine` 位置盒；HP/乘员/装甲表未改）：
  - M2A3 kind 9：engine `c=[0.48,1.60,-2.45] s=[0.95,0.72,1.50]`（原 `[0,0.95,2.13]/[2.03,1.61,2.29]`）——车体前部偏右、置于 transmission 上方，按前动力舱收窄。
  - MT-LB kind 17：engine `c=[-1.27,1.14,-0.5] s=[0.50,0.72,2.10]`（原 `[0,0.59,2.1]/[1.87,1.01,2.26]`）——中前部偏左（乘员舱后左侧）。
  - M1130 Stryker kind 19：engine `c=[0.54,1.22,-2.5] s=[0.78,0.54,1.80]`（原 `[0,0.85,2.37]/[1.88,1.44,2.55]`）——车前偏右动力舱，置于 transmission 上方。
  - Scud kind 26：engine `c=[0,1.95,-4.6] s=[1.5,1.3,3.0]`（原 `[0,1.18,4.4]/[1.65,1.99,4.74]`）——车头前部（MAZ-543 驾驶室前），按前动力舱收窄；`tyres=5` 与 3 人乘员未改。
  - 依据/不确定性/其他车辆只读审计见 `NOTES-v2.4.6-数据核对.md`；未做 WT 式装甲/后效大改。
- 自测：更新 `T3.escape_*` 为新行为（普通击毁全灭、无 ESCAPED、重复 `lost_with_hull` 不重复计数），新增 `T3.escape_fallback_vanilla_queue`（门控关闭回退原版逃生队列）与 `POS.*`（全地面载具盒边界、关键组件重叠预算、4 车 engine 方向/边界/重叠、乘员数与 tyres 元数据未改）；`--crew-selftest` 0.1.247 与 0.1.249 副本均 **296 项全部通过**（原 287 + 新增 9），fail=0。

# v2.4.5

- 合并兵牌血量抖动：`_patch_marks` 统一写最终绘制值——成员 `e["str"]`（载具 `hp / _veh_cap`，士兵/小队按原版口径）+ 合并牌 `show_e["str"]`（按 `show_e.merged` 所有成员平均）；只改 `str`，保留 tone/low/key/more/merged，数值变化才重绘，沿用 v2.3.3 缓存。
- 删除击毁提示：`_toast("殉爆/全损 · 全灭")`、`_toast("击毁 · 弃车撤离")` 移除；击毁/全灭判定、弃车逃生、统计与其他 toast 不变。
- 发动机停机：新增只读 `realism_engine_stopped()`；`realism_comp_speed_factor()` 与注入 `vehicle_refined.top_speed()` 对停机返回 0；注入 `_drive()` 开头拦截（刹车滑行，不进原版驱动/倒车/脱困）；主循环 `_update_engine_lock()` 锁 `mobility=0`（乘员关闭兜底），修复/重置还原（保留履带/轮胎系数）；脱困调度跳过停机；不改 `tracks_dead`。
- 前哨步兵抽搐：新增 `_rp_posture_locked()`，对 `brain.suspended`/`garrisoned()`/`glassing`/前哨 `op_garrison`/`op_unit` 单位跳过 `go_prone`/`get_up_from_prone`/`stop_aiming`；装死增加已趴下检查、不抢占外部姿态、1.5 秒最短保持与起立前状态检查。
- 版本：`mod.json`、`main.gd` 头部/面板标题、`crew_subsystem.gd` 的 `MOD_VERSION` 均为 2.4.5；保留 `EXPECTED_GAME_VERSION="0.1.247"` 与同 major.minor 门控、引擎 4.7.1 严格匹配。
- 自测：`--crew-selftest` 287 项全部通过（原 269 + 新增 18），加载 v2.4.5、版本 0.1.247、fail=0。

# v2.4.4

- 版本门控放宽：`crew_subsystem.gd` 的 `_version_compatible()` 只要求游戏版本同 major.minor（如 0.1.x）；`EXPECTED_GAME_VERSION` 保留最近完整自测版本 `0.1.247`。匹配到未完整自测的小版本（如 0.1.248）时允许启用，并在日志中写一次 `[crew-gate] untested game build=... (last tested=0.1.247); accepting same major.minor`。0.2+ 仍关闭；引擎版本仍按 `4.7.1` 严格匹配。
- 自测：新增 `T7.ver_same_minor`、`T7.ver_patch_next`、`T7.ver_patch_prev`、`T7.ver_minor_reject`、`T7.ver_major_reject`、`T7.ver_malformed_reject` 6 项；`--crew-selftest` 269 项全部通过，无头加载 v2.4.4、版本 v0.1.247、fail=0。

# v2.4.3

- 新增选中单个步兵时的底部状态面板（`infantry_ui.gd`）：只在恰好选中 1 名有效步兵且没有选中载具时显示；显示伤势（流血/腿伤/臂伤/头伤剩余秒数）、压力值与 50/75/90 档位、老兵经验与 30/80 档位、清醒自救进度/倒地死亡倒计时/倒地自稳进度；不接管鼠标、不做悬停牌、不覆盖载具乘员面板（同选载具时隐藏步兵面板）。
- 适配正式版 v0.1.247（build 17 Dec 09:19）：`EXPECTED_GAME_VERSION` 与 `crew_subsystem.gd` 的 `MOD_VERSION` 更新为 0.1.247 / 2.4.3，三张数据表 `game_version` 同步为 `v0.1.247`。
- v0.1.247 差异复核：关键 `vehicle_crew.gd`、`vehicle.gd`、`shell.gd`、`rocket.gd` 未变；`soldier.gd` 仅在 `rig_done` 增加 `medevac_ride.body_rests(self)`；其余改动为医疗后送/救护车、大厅/网络、烟雾与爆炸特效及 utility_vehicle/quiet_units/medic_tent 等，未发现需要深度适配的接口变化。
- 自测：`--crew-selftest` 263 项全部通过（原 259 + 新增 4 项 UI 状态文本），无头加载 v2.4.3、版本 v0.1.247、fail=0。

# v2.4.2

- 界面整理：Alt+F8 主面板的“步兵部位损伤…”按钮与子面板标题改为“步兵设置… / 步兵设置”；“步兵损伤（总开关）”改为“步兵设置（总开关）”；F9 的 `parts_inf` 标签同步改为“步兵设置（总开关）”。
- 全部步兵功能开关保留在该子面板：部位损伤、冲击波/掩体/烟尘（近失弹）、自救/失能/爬行/处决、压力/心理（投降/装死）、老兵成长、搜刮尸体、惨叫警戒；总开关仍可一键关闭全部步兵效果。
- 玩法、数值、门控与设置键名不变；自测 259 项通过。

# v2.4.1

- 修复：旧 `lethal_blast` / `lethal_small` 规则在 `_tick_soldiers` 中会提前杀死刚因流血归零倒地的士兵，默认平衡/硬核下绕过 30/20 秒死亡窗口、自救/自稳、爬行和处决。现在 `_sol_tick` 对流血归零标记 `bleed_down`，只有该路径跳过旧致死判定；直接 HP 归零和爆炸/高伤命中仍按原规则立即死亡。
- 修复：`inf_psych` 关闭后 `_rp_aim_mult` 仍按旧压力值施加瞄准散布惩罚；关闭时只保留烟尘惩罚。
- 修复：倒地自稳计时在条件不满足时未清零，会在敌人离开后继续累计；现在不满足条件立即清零，需连续 15/18 秒。
- 修复：搜刮从同阵营尸体实际库存扣除（弹匣/手雷/烟雾/火箭），空尸体不刷补给；只有拿到库存才计搜刮次数。
- 自测：新增 `RP.lethal_guard_bleed_down`、`RP.lethal_blast_kept`、`RP.psych_off_aim`、`RP.selfstab_enemy_reset`、`RP.scav_empty_corpse` 等 6 项；`--crew-selftest` 259 项全部通过（原 253 + 新增 6），无头加载 v2.4.1、版本 0.1.246、fail=0。

# v2.4.0

- 新增步兵完整状态链（受 parts_inf 总开关、原版难度、联机/PvP/PvE 门控约束）：
  - 流血：平衡每次 +28 秒、上限 60 秒；硬核每次 +22 秒、上限 48 秒；归零走原版 `_go_down`。
  - 失能死亡窗口：平衡 30 秒、硬核 20 秒，直接复用原版 `downed_t` 单一计时（原版 104 秒只在未自稳时到达，无双计时叠加）；`being_healed` 暂停兼容。
  - 失能爬行限速：正常步行 35%（精英 40%），禁止开火/冲刺；处决：1.5 米内倒地敌人 2.5 秒自动执行，处决者受击/目标被救起/离开范围中断，死因记为“处决”。
  - 清醒自救：平衡 8 秒 / 硬核 10 秒；未倒地、流血、不移动/不开火/未被压制；移动/开火暂停、被击中清零；完成只止血，不回 HP、不修部位。
  - 倒地自稳：平衡 15 秒 / 硬核 18 秒；不移动、5 秒未受伤、12 米内无敌人；被击中清零；每次失能最多一次；完成后停止死亡计时/流血，仍倒地。
- 新增压力/心理系统（stress 0-100，0.25 秒节流）：压制、友军/班长阵亡、孤立、流血、刚失能来源；10 米内班长/队长获取 ×0.75；5 秒安全后每秒 -5；硬核获取 ×1.2。50/75 影响瞄准散布 ×1.15/×1.35；≥90 崩溃 3 秒后调用原版 `surrender_now` 投降，或 `go_prone` 装死 6 秒（不可用则 `stop_aiming` 4 秒）。
- 新增老兵成长：隐藏经验 `vet_xp`（读取 `_rifle_grade` 作为初始档位，不写回原版）；新兵/老兵/精英 0/30/80 阈值；击杀 +10、击倒 +5、自救 +3、被救起 +5；老兵/精英压力获取 ×0.85/×0.75、自救与自稳时间 ×0.9/×0.8、精英爬行 40%；与硬核叠乘并四舍五入 0.1 秒、下限 2 秒。
- 冲击波/掩体/烟尘：复用 inf_blast 近失弹；掩体系数取原版 `trench.blast_shelter(burst, feet)`（战壕/挖掘/遮挡，层叠取更有利）；监听弹体 `detonated`/`exploded` 信号在爆点生成 6 秒烟尘区（瞄准 ×1.2、每秒 suppression +0.1）；不增加伤害；原版无法稳定取得爆炸半径，50%/100% 分级未启用并记录限制。
- 搜刮：同阵营尸体 2 米内、15 米无敌人、未被压制、未移动/开火，1.5 秒；每具一次；弹匣/手雷/烟雾各 +1；火箭弹仅反坦克兵尸体；不换武器。
- 惨叫警戒：首次失能或死亡调用原版 `game.on_sound`，12 米内敌人搜索声源 3 秒；同一士兵 10 秒冷却。
- 载具 UI：移除车顶/单位头顶模块故障彩字（`mod_notify` 保留兼容、默认改为 false），故障摘要合并到底部组件面板车体行；击毁文案走现有 toast：“击毁 · 弃车撤离” / “殉爆/全损 · 全灭”；不改原版普通击毁弃车、殉爆/全损全灭与乘员子系统。
- 新增设置：`inf_selfaid`、`inf_psych`、`inf_veteran`、`inf_scavenge`、`inf_scream`（默认 true）；`mod_notify` 默认 false；`inf_blast`/`inf_parts` 继续生效。
- 部位接口探查：v0.1.246 步兵无命中位置/骨骼/碰撞盒/弹道/武器类型接口，保留 55% 概率表回退（见 NOTES-接口探查.md）。
- 自测：`--crew-selftest` 253 项全部通过（原 204 项 + 新增 49 项 RP.*）；无头自测加载 v2.4.0、门控 active=true reason=ok、版本 0.1.246、fail=0。

# v2.3.4

- 合并 v2.3.3 性能专项（v2.3.3 全部改动保留）并适配正式版 v0.1.246（build 16 Dec 19:16）：`EXPECTED_GAME_VERSION` 从 `0.1.243` 改为 `0.1.246`，`MOD_VERSION` 升到 `2.3.4`；`crew/data/crew_table.json`、`armor_table.json`、`component_table.json` 的 `game_version` 同步为 `v0.1.246`。
- 恢复 crew 门控 0.5 秒兜底（v2.3.3 为 3 秒），避免联机/分屏/版本状态切换最长 3 秒才停用或启用；设置变化仍由 `setting_changed` 事件立即触发。
- 0.1.246 的关键脚本 `vehicle_crew.gd`、`vehicle.gd`、`shell.gd`、`rocket.gd` 未变化；玩法、数值、界面与网络门控与 v2.3.3 相同。

# v2.3.3

- 性能专项优化（行为等价，不改玩法、数值、UI 可见内容/交互、热键或网络门控）：
  - **消除稳态整树扫描**：`_scan_ui_nodes` 从每 0.5s（悬停板为空时更频繁）全树 DFS 改为 `node_added`/`node_removed` 事件增量登记；只在开场、全部 UI 缓存为空时低频兜底。`stats_sheet.gd` 的每 0.5s `find_nodes_by_script` 同步移除。
  - **`_patch_marks` 去掉每帧递归**：首次登记时找一次标记节点，之后由节点增删事件维护缓存数组；每帧只遍历缓存，数值变化才 `queue_redraw`（阈值保持 0.01）。
  - **每帧补丁早退**：五个 `_patch_*` 在无相关节点时立即返回；`_patch_hull_cards` 的 id→载具字典改为缓存（数组变化/新载具事件立即重建，0.5s 兜底），不再每帧重建全部载具字典。
  - **设置读取缓存**：`hp_display`/`armor_scale`/`modules`/`parts_inf` 等高频设置改为本地缓存，`setting_changed` 事件刷新 + 每 5s 兜底同步，不再每帧/每单位/每 20Hz tick 重复 `api.get_setting()`。
  - **Solo HP 单进程空扫修复**：SE 明确 `single_process_sp=true` 时永久标记不需要 Solo HP 同步，不再每 0.5s 查找 `solo_split.gd`；旧 SE（无该字段）与显式关闭单进程时保留原扫描兼容路径。
  - **20Hz 循环降噪**：设置读取走缓存；`_freeze_lay` 用 `lay=true` 计数在无锁定时 O(1) 早退；不改变伤害、计时器、换岗、维修、脱困等逻辑与结算时机。
  - **乘员空闲物理帧休眠**：`vehicle_crew_refined._physics_process` 在无昏迷/计时/换岗/逃兵队列/待补空槽时用 `set_physics_process(false)` 停掉引擎每物理帧回调；命中/击杀/撤离/换岗事件立即唤醒，1s 心跳重评一次（覆盖门控切换与外部状态变化）。方法体语义不变，自测直接调用路径不受影响。
  - **门控与面板轻量化**：crew 门控从 0.5s 轮询改为设置变化事件立即触发 + 3s 兜底；`_tick_ui` 用乘员/组件状态签名去重，内容未变且面板已显示时跳过字符串/数组重建；无选中保持早退。
- 新增默认关闭的性能诊断：环境变量 `REALISM_PERF_LOG=1`，每 5s 输出整树扫描次数、各补丁/20Hz/UI/门控的调用数与平均/峰值 ms、find_children 次数、载具/士兵/节点数。关闭时无字符串拼接/日志格式化。
- 自测：`--headless -- --crew-selftest` 保持 `SELFTEST_RESULT pass=204 fail=0`。
- 交付：realism_plus-v2.3.3.zip（仅 realism_plus/）；实测前后数据与风险项见随附性能优化说明。

# v2.3.2

- 适配正式版 v0.1.243（build 16 Dec 13:27）：`crew_subsystem.gd` 的 `EXPECTED_GAME_VERSION` 从 `0.1.241` 改为 `0.1.243`，`MOD_VERSION` 升到 `2.3.2`；`crew/data/armor_table.json`、`component_table.json`、`crew_table.json` 的 `game_version` 同步为 `v0.1.243`。
- 0.1.243 只改了 19 个脚本并新增 5 个脚本；`vehicle_crew.gd`、`vehicle.gd`、`shell.gd`、`rocket.gd` 未变。本次不增改玩法、数值、组件表和网络门控。
- 交付：realism_plus-v2.3.2.zip（仅 realism_plus/）；自测 204 项全过。

# v2.3.1

- 面板改为点击选中单位后显示（不再跟随鼠标悬停）：
  - 目标来源改为官方 `Game.command.selected_vehicles`（CommandLayer）：恰好选中 1 辆有效载具时显示；无选中、多选（>1 辆）、目标 dead/invalid/net_puppet、非 Vehicle 或取消选择时隐藏；切换选中即时换车
  - 不读取 HoverPlate._target、不修改 HoverPlate、不接管鼠标点击；保持原单机门控（联机/原版难度/总开关关闭时行为不变）
  - 面板缩小：约 590×≤220（原 ~700×253）；标题 13px、正文 11px、边距/行距收紧；车体 HP 单行 + 其余 11 项组件/ERA 改为两列 GridContainer（6 行），12 项完整显示不裁切；仍底部正中、`mouse_filter=IGNORE`
- 装甲表按战雷基础厚度统一换算为游戏内单位（crew/data/armor_table.json，v2.0.0）：
  - 8 辆有 WT 直接对应：Leopard 2A7V 80/35/20/80、BMP-3 60/43/13/50、T-90A（T-90）105/80/50/180、BTR-80A 12/8/6/23、T-72A（T-72）110/80/40/125、BM-13N 5/5/5/5、T-90M 176/80/40/235、M1A2 Abrams 133/60/32/139（ref_mm，来源 wt_wiki + URL + 访问日期）
  - 24 辆无 WT 直接对应（含 4 架直升机）由 3 位专家角色（现实资料研究员 / 平衡策划 / 反方审查员）逐车给初值、互相质疑后给共识（ref_mm），纪要 crew/data/armor_experts.md；来源标 expert_panel，不再使用 assumed
  - 单位换算：`through_per_mm = 1.1`（用 T-90A/T-72A/M1A2 的 AP150/HEAT100 做锚点标定），表内同时保留 `ref_mm` 与换算后的游戏单位 `front/side/rear/turret`；代码直接读换算值、`armor_k=1.0` 不做二次换算；不混入 ERA/复合/附加装甲等效（ERA 仍由原有次数机制处理）
  - 四区定义：front/side/rear=车体正面/侧面/后面；turret=炮塔正面（多面炮塔只取正面）；全部 >0，零值政策写在表头
- 自测：更新硬编码装甲期望为数据驱动/新值；新增 ARM.*（32 条完整、无 assumed、8 WT/24 专家、来源字段、换算一致、判定读换算后单位而非 ref_mm、T-90A/T-90M/BMP-3 穿透与跳弹样例）与 UI 选中测试（无选中隐藏、单选显示、切换换车、多选隐藏、悬停变化无影响、dead/非载具隐藏、面板尺寸 560–600 宽且 ≤220 高、两列网格 12 行）；原 180 项保留并适配
- 交付：realism_plus-v2.3.1.zip（仅 realism_plus/）

# v2.3.0

- 新增：组件独立血量系统（crew/data/component_table.json，32 车 Kind 逐车配置，车体局部位置盒按运行时 Vehicle.HULL 生成）
  - 组件：发动机、传动/变速箱、炮塔旋转机构、炮管、炮闩、左履带、右履带、观瞄、弹药架、油罐；ERA 作为独立行显示剩余次数 2/2（沿用减伤 50% 规则，不占 HP）；轮式车履带行显示左/右行走机构
  - 初值（MBT 基准，等级系数 MBT1.0 / IFV0.65 / 支援0.55 / 轻软0.35 / 直升机0.60）：发动机 130×0.35、传动 110×0.35、炮塔旋转 80×0.50、炮管 90×0.60、炮闩 70×0.50、履带 100×0.40、观瞄 45×0.80、弹药架 60×0.50、油罐 120×0.50；组件伤害 = through × 系数；组件 HP 不随难度/armor_scale 缩放
  - 直升机先做简化 4 组件（发动机/传动/油罐/观瞄），不建位置盒，按命中分区（前→观瞄、侧→传动、后→发动机、顶→油罐）映射；损坏触发既有直升机效果（起火/尾桨/挂架）
  - 单盒优先：命中表面局部点沿法线向车内短射线（0.5×最小车体尺寸）取第一个组件盒；无盒命中只扣车体
- 一次穿透命中：游戏结算车体 HP，同时组件 HP 按 through×系数扣减；跳弹/未穿透不伤组件、不触发模块
  - 发动机：停机 + 冒烟（_speed=0）；传动：极速×0.5、禁止倒车；炮塔旋转：锁死（复用 lay/_freeze_lay）
  - 炮管：主炮发射散射约 ±0.07 rad（精度/散布大幅下降）；炮闩：无法开火（拦截 _fire/_ifv_fire/_fire_tow）
  - 履带：断一侧（履带车 shed_track，轮式车 blow_tyre）；观瞄：持续瞄准抖动；油罐：起火持续掉血 + 减速 0.5，直到修理
  - 弹药架：被穿透命中即进入 0.6s 殉爆倒计时，结束全车乘员死亡 + 车辆击毁；弹药车（Kind 10）任何穿透命中即殉爆；车辆先毁则不再结算
  - 修理完成 / 新开局 / 切档：组件 HP、失效、起火、殉爆倒计时全部复位
- 修正（来自 v2.2.0 检查）：
  1) 穿深口径统一：shell/rocket._deflect 与 vehicle_refined._hit_at 共用一次 cr_resolve_shot 判定（store/take 复用），车体伤害、组件伤害、模块触发使用同一结果；不再出现“车体已扣血但事件 penetrated=false”
  2) 旧掉血推断只作为关闭 Crew 时的 v2.1.5 兼容兜底；组件系统启用时不再随机调用 _zone_hit/_heli_on_hit
  3) 原版难度纳入门控：difficulty=原版 时 Crew/组件子系统完全停用（reason=difficulty_vanilla），与 README“原版全部维持游戏原始设定”一致
  4) 数据口径：armor_table.json 说明更新（WT 仅作基础厚度参考，armor_k 单点标定）；cr_estimate_chance 不再恒传 0°；组件位置盒使用 _hit_at 同口径的最终表面局部命中点 + 短射线
  5) UI 合并：底部正中同一面板显示 车体 HP + 11 行组件/ERA HP/状态 + 乘员行，不抢鼠标、无目标隐藏、0.15s→0.10s 节流
- 自测扩展：32 车数据完整、31 地面车全部 present 组件盒可采样命中、absent 不被命中、统一穿深/跳弹/未穿透、车体+组件同时扣血、同击只判一次、旧兜底不触发、炮管/炮闩/油罐/传动/炮塔/观瞄/弹药架延迟殉爆/弹药车/ERA/修理/UI 行；原 130 项全部保留
- 升级：先删除或停用旧的独立 mods\crew_refinement；本包只含 realism_plus/，版本 2.3.0

# v2.2.0

- 新增：内置乘员细化子系统（crew/，移植自 Crew Refinement v1.0.1；main.gd 在 _mod_ready 中加载，Realism+ 仍只有单个 mod.json）
  - crew/crew_subsystem.gd（门控/数据/跳弹装甲模型/命中几何/底部悬停乘员面板/旧模组冲突检测）
  - crew/inject/*.gd（vehicle_crew_refined / vehicle_refined / shell_refined / rocket_refined / version_probe，运行时子类注入）
  - crew/data/crew_table.json、armor_table.json（32 车乘员表 + 分区基础装甲表，k=1.0）
  - crew/test/crew_selftest.gd（自测，`Defilade.exe --headless -- --realism-selftest` 或 `--crew-selftest`）
- 设置并入 Realism+（api.register_setting）：新增“乘员细化（内置 Crew）”（crew_refinement，默认开启，关闭后等同 v2.1.5）；保留“乘员：允许原版步兵补位”（infantry_refill，默认关）；F9 模组菜单与 Alt+F8 面板均可切换
- 模块损伤改为真实穿透/分区事件驱动：
  - Crew 的 vehicle_refined._hit_at 产出 {vehicle, zone, through, angle, armor_mm, penetrated, damage} 事件（入射角+分区装甲+穿深计算 penetrated），直升机在 take_blast 补事件，跳弹擦伤（glancing）发 penetrated=false 抵扣事件
  - Realism+ 模块层优先消费事件：只有 penetrated=true 才调用原有 _zone_hit/_heli_on_hit（概率/效果/标签/at_boost 规则不变）；同一击只判定一次（evt_credit 抵扣）
  - 旧 hp 掉血 + last_zone 推断保留为兜底（乘员子系统关闭/旧模组占位/爆炸/非穿甲掉血/修理等无事件掉血），行为与 v2.1.5 一致
  - 覆盖地面载具与直升机模块（含反应装甲即时回血不被误判为修理回血）
- 冲突保护：检测到旧 mods\crew_refinement 仍存在时记录警告并停用内置乘员子系统，避免两套乘员逻辑同时注入
- 在线：沿用单机门控（is_online_mp / is_solo_split_active / single_process_sp / 版本 / 设置），联机与 PvE 不启用乘员和模块事件，不改网络协议

# v2.1.5

- 适配 DefiladeSE 1.1.3 / API 2；新框架单机默认使用单进程，原 SoloSplit 血量同步补丁保留但单机路径不再触发
- 规则、界面与数值与 v2.1.4 相同

# v2.1.4

- 修复：SoloSplit 窗口端血条和单位牌底部血条来回跳动。客户端不再在收到快照时立即写回绝对 hp，而是缓存后在官方 `NetVehicles` 的 `client_physics` 更新之后再写回，避免 216 与 195 互相覆盖
- 修复：单位牌血量上限显示取整，浮点 216.00000000000003 不再被 `ceil` 显示成 217，统一按四舍五入显示 216/216

# v2.1.3

- 修复：正式版 SoloSplit 单机（窗口 + headless 战斗子进程）血量同步改用独立 NetPart 发送绝对 hp，避免 NetVehicles 用官方 max_hp 比例截断；硬核/自定义上限高于官方上限时，窗口血条和单位牌底部血条不再显示不满

# v2.1.2

- 新增：自定义数值改为蓝方（西方）/ 红方（东方）/ 叛军三个阵营子窗口，每个窗口同时提供该阵营的载具耐久与步兵血量系数
- 维护：未改动的项沿用基础默认值，三个阵营的修改互不影响；数值预设与热键设置保留

# v2.1.1

- 修复：正式版中 Realism+ 面板默认 F8 与游戏倾角镜头热键冲突；默认改为 Alt+F8 面板、Alt+F6 难度，旧热键配置自动迁移
- 修复：悬停板追加 HP 行后未重新布局，最后一行被面板高度裁掉；现在改值后调用 `_layout()`
- 更新：适配正式版 v0.1.238 / v0.1.239

# v2.1.0

- 适配正式版 v0.1.238：新增载具 Kind 29 T-90M、30 M1A2、31 KA-52
- 装甲类别、逐单位耐久、部位损伤与反应装甲纳入新载具；KA-52 归入直升机类别
- 同步官方改名：2A7V、M2A3、AH-64、UH-60、M1130、MRAP、4X4
- 保留正式版特战 1.5× 减伤与 T-90M 工坊套件，不额外抵消

# v2.0.3

- 修复：改装车修理后只回到原版上限——改为监听原版 RepairJobs 任务，修理中不干预，任务结束时补到改装上限
- 修复：热键可绑定 Alt 但按 Alt 无反应（Alt 让路逻辑只应在其它热键时生效）
- 说明：本次仅 SE 独立版；统一框架组件版另行发布

# v2.0.2

- 新增：载具 / 直升机 / 步兵三个**独立损伤总开关**（关闭即清掉该类已触发状态）
- 新增：故障彩字改为**多行同时显示**（最多 4 条，溢出显示 +N 项），限时故障带整数秒倒计时
- 新增：F8 面板所有选项**悬停注释**
- 新增：**坠机落地清场**——坠机落地 2 秒仍未判死时强制判为残骸，修复卡在“正在坠落”
- 平衡调整：平衡档装甲倍率 1.6 → 1.5；硬核档 2.0 → 1.8（降低反坦克武器被血量稀释的程度）
- 说明：已保存的旧设置不会被改；切换难度档会套用新默认

# 更新日志

## v2.0.1 (2026-12-13)

### 修复
- 载具部位 / 直升机 / 步兵三块从主面板移入独立子菜单，主面板恢复一屏可读
- 原版档不再触发射手部位/爆炸压制；首次扫描按比例保留已有伤害，不再回满
- 直升机损伤受「载具部位损伤」总开关控制；单项开关关闭时清掉对应现存效果
- 直升机损伤计时接入主循环（此前 `_tick_heli` 未被调用，尾桨/旋翼/起火不生效）
- 关闭部位开关/切档时恢复直升机旋翼、挂架火箭；关闭步兵开关时清除现存效果
- 尾部/直升机起火改为按满血上限百分比掉血（载具 2.4%/秒、直升机 1.7%/秒），
  平衡档仍是 12/8 血每秒，但硬核、自定义档伤害占比一致
- 修理把血量修回来时，会同时扑灭火焰、清除观瞄抖动与断带冷却
  （此前修好车火还在烧、烧完照样报废）

## v2.0.0 (2026-12-13)

### 新增
- 载具部位损伤分区：发动机、方向机（从旧开关移入）、观瞄受损、负重轮中弹、尾部起火、反应装甲减伤
- 直升机损伤：尾桨受损（9 秒内迫降）、主旋翼受损（爬升被压）、发动机起火（15 秒坠毁）、挂架失效（火箭无法补充）
- 步兵部位损伤：腿伤减速、臂伤散布、头部震荡、躯干流血（每次 +28 秒、累计上限 60 秒，救治暂停）
- 爆炸压制：近失弹让步兵压制上升、短时打不准
- F8 面板按「载具部位损伤 / 直升机损伤 / 步兵部位损伤」分区

### 说明
- 均为中等深度：只在命中时触发一次，用计时器维持，不改伤害结算公式
- 全部可单独关闭，AI 与玩家同规则

## v1.9.5

- 修复：原版档悬停血量板分母固定 300，卡车/工程车等显示比例错误（现在按该车型官方满血算）。
- 修复：属性卡没传阵营，设置过“蓝/红/叛军”阵营系数时卡片数字与实际血量不一致。
- 修复：切难度时 `_rescale_fleet()` 丢阵营系数，导致场上车辆被通用系数覆盖。
- 修复：切难度/开关「按单位修正耐久」时不再同步场上步兵血量（现在会按新口径重算，死亡/倒地的跳过）。
- 修复：切回原版或关闭部位损伤后，方向机锁定、故障彩字仍残留（现在会清理；发动机“趴窝”原本只在模块开启时生效）。
- 修复：预设没有保存阵营系数和「自定义档再乘全局倍率」开关，载入后阵营系数沿用旧值。
- 修复：本模组面板热键和难度热键可以绑成同一个键（现在会拒绝并提示）。
- 修复：脱困设置描述写 3 秒、实际 5 秒（描述统一为 5 秒）。
- 说明：爆炸致死仍按“倒地前血量”推断，静态审查标记为需实测项，本次未改判定方式。

## v1.9.4

- 新增：开局检测同场景已知模组的热键冲突（ai_grace 用 F8、中国阵营预览用 F9），撞键时弹窗说明，可直接改本模组面板/难度热键。
- 新增：改键时拒绝已被其它模组占用的键，避免一次按键同时打开两个界面（弱机可能因此闪退）。
- 新增设置项「启动时检查热键冲突」，关掉后不再提示。
## v1.9.3

- 性能：UI 节点改为每 0.5 秒一次遍历分拣（原来每 0.3~0.4 秒 5 次全场景查找）。
- 性能：`card kind=` 调试日志默认关闭，设 `REALISM_DEBUG=1` 才输出。
- 防呆：`小口径失能致死` 在非硬核档标灰禁用并注明「仅硬核」，不再点了没反应。
- 规则本体无改动。

## v1.9.2

- 新增：单位名优先显示替换/新增后的名字。顺序：实时 `label()` → 社区标签（`community_china_labels` / `community_labels` / `unit_labels`）→ 名字文件（按阵营 / 通用）→ 游戏种类名/翻译 → 内置名 → 编号。整合包 + 中国阵营实测数值页显示 99A主战坦克。
- 新增：统一整合包组件版（`mods/realism_plus/`：`mod.json` + `entry.gd` + `shim.gd` + `core_main.gd`），由整合包 core 装载；设置存 `settings.json`，F8 面板 / F6 切难度不变。
- 规则本体无改动。

## v1.9.1

- 新增：按阵营的单位数值覆写（`fac_veh` / `fac_inf`），阵营系数优先于通用系数。
- 新增：按阵营的单位名字覆盖（名字文件 `by_faction`）。
- 面板顶部增加阵营选择：全部 / 蓝方 / 红方 / 叛军。

## v1.9.0

- 可移植 Host 适配层：不再硬绑 DefiladeSE，第三方加载器或裸 main.gd 都能跑。
- 单位表改为读 `Vehicle.Kind` / `SoldierClass.Kind` 动态枚举，换皮/新增单位自动识别。
- 载具图标血条、悬停血量板、档案卡百分比统一按模组口径显示。

## v1.8.0

- 热键可改：F8 面板、F6 切难度，面板内点热键即可改绑，Esc 取消。

## v1.7.0

- 新增「自定义」难度档：逐单位调整耐久，改完即时生效。
- 自定义数值预设：保存 / 载入 / 删除 / 恢复默认。

## v1.6.0

- 热键与设置持久化；车顶故障文字对玩家与 AI 同时显示；修理后自动消除故障。

## v1.5.0

- 载具图标血条、悬停血量条、档案卡按模组口径显示；切回原版恢复血量。

## v1.4.0

- 难度面板（F8）、F10 循环难度、设置自动保存。

## v1.3.0

- 部位损伤与车顶彩色故障文字（发动机报废 / 方向机损坏）。

## v1.2.0

- 载具部位损伤、步兵按兵种耐久、AI 脱困、反坦克补偿、战壕加成开关。

## v1.1.0

- 三档难度：原版 / 平衡 / 硬核；载具血量逐单位系数 × 全局倍率。

## v1.0.0

- 首个版本：爆炸/炮击致死、载具血量逐单位调整。

# v2.4.0

- 新增步兵完整状态链（受 parts_inf 总开关、原版难度、联机/PvP/PvE 门控约束）：
  - 流血：平衡每次 +28 秒、上限 60 秒；硬核每次 +22 秒、上限 48 秒；归零走原版 `_go_down`。
  - 失能死亡窗口：平衡 30 秒、硬核 20 秒，直接复用原版 `downed_t` 单一计时（原版 104 秒只在未自稳时到达，无双计时叠加）；`being_healed` 暂停兼容。
  - 失能爬行限速：正常步行 35%（精英 40%），禁止开火/冲刺；处决：1.5 米内倒地敌人 2.5 秒自动执行，处决者受击/目标被救起/离开范围中断，死因记为“处决”。
  - 清醒自救：平衡 8 秒 / 硬核 10 秒；未倒地、流血、不移动/不开火/未被压制；移动/开火暂停、被击中清零；完成只止血，不回 HP、不修部位。
  - 倒地自稳：平衡 15 秒 / 硬核 18 秒；不移动、5 秒未受伤、12 米内无敌人；被击中清零；每次失能最多一次；完成后停止死亡计时/流血，仍倒地。
- 新增压力/心理系统（stress 0-100，0.25 秒节流）：压制、友军/班长阵亡、孤立、流血、刚失能来源；10 米内班长/队长获取 ×0.75；5 秒安全后每秒 -5；硬核获取 ×1.2。50/75 影响瞄准散布 ×1.15/×1.35；≥90 崩溃 3 秒后调用原版 `surrender_now` 投降，或 `go_prone` 装死 6 秒（不可用则 `stop_aiming` 4 秒）。
- 新增老兵成长：隐藏经验 `vet_xp`（读取 `_rifle_grade` 作为初始档位，不写回原版）；新兵/老兵/精英 0/30/80 阈值；击杀 +10、击倒 +5、自救 +3、被救起 +5；老兵/精英压力获取 ×0.85/×0.75、自救与自稳时间 ×0.9/×0.8、精英爬行 40%；与硬核叠乘并四舍五入 0.1 秒、下限 2 秒。
- 冲击波/掩体/烟尘：复用 inf_blast 近失弹；掩体系数取原版 `trench.blast_shelter(burst, feet)`（战壕/挖掘/遮挡，层叠取更有利）；监听弹体 `detonated`/`exploded` 信号在爆点生成 6 秒烟尘区（瞄准 ×1.2、每秒 suppression +0.1）；不增加伤害；原版无法稳定取得爆炸半径，50%/100% 分级未启用并记录限制。
- 搜刮：同阵营尸体 2 米内、15 米无敌人、未被压制、未移动/开火，1.5 秒；每具一次；弹匣/手雷/烟雾各 +1；火箭弹仅反坦克兵尸体；不换武器。
- 惨叫警戒：首次失能或死亡调用原版 `game.on_sound`，12 米内敌人搜索声源 3 秒；同一士兵 10 秒冷却。
- 载具 UI：移除车顶/单位头顶模块故障彩字（`mod_notify` 保留兼容、默认改为 false），故障摘要合并到底部组件面板车体行；击毁文案走现有 toast：“击毁 · 弃车撤离” / “殉爆/全损 · 全灭”；不改原版普通击毁弃车、殉爆/全损全灭与乘员子系统。
- 新增设置：`inf_selfaid`、`inf_psych`、`inf_veteran`、`inf_scavenge`、`inf_scream`（默认 true）；`mod_notify` 默认 false；`inf_blast`/`inf_parts` 继续生效。
- 部位接口探查：v0.1.246 步兵无命中位置/骨骼/碰撞盒/弹道/武器类型接口，保留 55% 概率表回退（见 NOTES-接口探查.md）。
- 自测：`--crew-selftest` 253 项全部通过（原 204 项 + 新增 49 项 RP.*）；无头自测加载 v2.4.0、门控 active=true reason=ok、版本 0.1.246、fail=0。
