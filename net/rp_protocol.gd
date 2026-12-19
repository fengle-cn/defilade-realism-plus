extends RefCounted
## Realism+ v2.9.0 联机适配 · 协议常量与纯函数
## 被 net/rp_codec.gd、net/rp_net_part.gd、net/rp_net.gd 与无头单测共用。
## 只放常量、握手判定与规范化哈希，不依赖场景树。
## v2.9.0：协议 3 → 4，设置同步新增 ammo_system/ammo_auto_ai/ammo_auto_player；
##         新增 KIND_AMMO(255) 弹药分弹种快照（房主权威）与 SUB_AMMO_FULL 晚加入全量；与协议 3 不兼容。
## v2.7.0：协议 2 → 3，设置同步新增 inf_trauma/inf_trauma_real/inf_aidchain/inf_morale/inf_command；
##         KIND_INF 载荷扩展 pain/shock/wound_load/骨折/挤压伤/器官/感染/士气/通信/最后抵抗。
## v2.6.0：协议 1 → 2，设置/握手新增 koh1_present/koh1_active/koh1_version/koh1_api/koh1_net_full；
##         双方 koh1 启用状态/版本/API 必须一致（由 koh1_compat 判定）。

const PROTO := 4
const MOD_VERSION := "2.10.0"

# 官方 NetPart 占用情况（0.1.250 核对）：kind 1-7,10,20-23,30-39,45-49,52-57,60-63,70-74,80-83,90-92,
# 105-107,112-115,121,154-155,162-163,171-173,181-182,186,191,194,196-201,230；SoloHpPart 占 250。
# Realism+ 使用 251-255（255 未被原生 NetPart 占用；若未来被占用则扩展 KIND_VEH 子字段）。
# 联机事件码：官方 32-60,64-251 中已用 32-59,60,64-127,128-251 各段；252-255 空闲（事件码为 u8）。
const KIND_SETTINGS := 251
const KIND_VEH := 252
const KIND_CREW := 253
const KIND_INF := 254
const KIND_AMMO := 255
const EV_RP := 252
# Net.Msg 枚举到 SPLIT_SEAT=28；29 起空闲，用作 Realism+ 握手/控制消息（经 Net.session.handlers 注册）。
const MSG_RP := 29

enum Sub { HELLO = 1, SETTINGS = 2, DISABLE = 3, VEH_FULL = 4, CREW_FULL = 5, INF_FULL = 6, AMMO_FULL = 7 }
enum Ack { ACK = 1, NACK = 2 }

# v2.5.1 握手等待（rp_net.gd 使用）：HELLO 在客户端 LIVE 后的 STATE/catch-up 阶段下发，
# 因此 catch-up 完成后再给 HELLO_GRACE_S；catch-up 进行中只受 CATCHUP_HARD_CAP_S 绝对上限约束；
# 读不到 catch-up 状态时按 LIVE_HARD_TIMEOUT_S 保守等待。
const HELLO_GRACE_S := 6.0
const LIVE_HARD_TIMEOUT_S := 30.0
const CATCHUP_HARD_CAP_S := 120.0
const SETTINGS_HB_S := 1.0
const VEH_HB_S := 1.0
const CREW_HB_S := 1.0
const INF_HB_S := 1.0
const INF_MIN_GAP_S := 0.2
const AMMO_HB_S := 1.0
const AMMO_MIN_GAP_S := 0.05
const VEIL_MIN_GAP_S := 0.05
const SETTINGS_CHECK_S := 0.25

# 需要随房主快照同步的设置项（影响模拟的全部开关；UI/热键类不参与）
const SYNC_KEYS := [
	"difficulty", "lethal_blast", "lethal_small", "trench_damage", "trench_aim",
	"armor_scale", "kind_balance", "modules", "mod_mbt", "mod_ifv", "at_boost",
	"unstick", "hp_display", "veh_engine", "veh_lay", "veh_optics", "veh_gear",
	"veh_fire", "veh_era", "heli_tail", "heli_rotor", "heli_fire", "heli_rack",
	"inf_parts", "inf_blast", "parts_heli", "parts_inf", "crash_fix",
	"crew_refinement", "infantry_refill", "inf_selfaid", "inf_psych",
	"inf_veteran", "inf_scavenge", "inf_scream", "inf_trauma", "inf_trauma_real",
	"inf_aidchain", "inf_morale", "inf_command",
	"ammo_system", "ammo_auto_ai", "ammo_auto_player",
]

const CAUSE_NONE := 0
const CAUSE_EXEC := 1
const CAUSE_BLEED := 2
const CAUSE_BLAST := 3
const CAUSE_OTHER := 4


static func cause_code(s: String) -> int:
	if s == "":
		return CAUSE_NONE
	if s == "处决":
		return CAUSE_EXEC
	if s == "失血":
		return CAUSE_BLEED
	if s == "爆炸":
		return CAUSE_BLAST
	return CAUSE_OTHER


static func cause_name(c: int) -> String:
	match c:
		CAUSE_EXEC:
			return "处决"
		CAUSE_BLEED:
			return "失血"
		CAUSE_BLAST:
			return "爆炸"
		CAUSE_OTHER:
			return "其他"
	return ""


static func _canon(v) -> String:
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array = d.keys()
		keys.sort()
		var out := "{"
		for k in keys:
			out += _canon(str(k)) + ":" + _canon(d[k]) + ","
		return out + "}"
	if v is Array:
		var out2 := "["
		for e in v:
			out2 += _canon(e) + ","
		return out2 + "]"
	if v is bool:
		return "true" if v else "false"
	if v is int:
		return str(v)
	if v is float:
		return "%.6f" % float(v)
	if v == null:
		return "null"
	return "\"" + str(v) + "\""


static func canonical(d) -> String:
	return _canon(d)


static func settings_hash(d) -> int:
	return _canon(d).hash()


## 客户端收到房主 HELLO 后的校验（客户端侧调用）。
## 返回 {ok, reason, settings_ok}
static func client_check_hello(proto: int, version: String, host_proto: int, host_version: String, host_hash: int, my_hash: int) -> Dictionary:
	if host_proto != proto:
		return {"ok": false, "settings_ok": false,
			"reason": "协议不一致：房主协议 %d，本端协议 %d" % [host_proto, proto]}
	if host_version != version:
		return {"ok": false, "settings_ok": false,
			"reason": "Realism+ 版本不一致：房主 v%s，本端 v%s" % [host_version, version]}
	# 32 位哈希可能以有符号 int 传输（pack_settings u32 → 有符号还原），比较时统一按无符号 32 位
	var same := (host_hash & 0xFFFFFFFF) == (my_hash & 0xFFFFFFFF)
	return {"ok": true, "settings_ok": same,
		"reason": "" if same else "设置不同（以房主为准）"}


## 房主收到客户端 ACK/NACK 后的校验（房主侧调用）。
## 返回 {ok, reason}
static func host_check_ack(host_proto: int, host_version: String, cli_proto: int, cli_version: String) -> Dictionary:
	if cli_proto != host_proto or cli_version != host_version:
		return {"ok": false,
			"reason": "Realism+ 版本不一致：房主 v%s（协议 %d），客户端 v%s（协议 %d）。请双方安装相同版本 Realism+。" % [
				host_version, host_proto, cli_version, cli_proto]}
	return {"ok": true, "reason": ""}


static func version_text(proto: int, version: String) -> String:
	return "v%s/proto%d" % [version, proto]


## v2.6.0：koh1（断肢）兼容判定。host_info/local_info 字段：
## {koh1_present, koh1_active, koh1_version, koh1_api, koh1_net_full}
## 规则：双方 koh1 启用状态必须一致；都启用时版本与 API 必须一致（否则拒绝或回退关闭）。
## koh1_net_full 不参与拒绝（0.1.250 上 koh1 native overlay 不加载时其联机通道为 dormant），
## 只用于客户端提示“未同步”与禁止客户端本地推断伤情压力。
static func koh1_compat(host_info: Dictionary, local_info: Dictionary) -> Dictionary:
	var ha := bool(host_info.get("koh1_active", false))
	var la := bool(local_info.get("koh1_active", false))
	if ha != la:
		return {"ok": false,
			"reason": "断肢模组（koh1）启用状态不一致：房主%s，本端%s。请双方同时启用或同时关闭 koh1 且版本一致。" % [
				"已启用" if ha else "未启用", "已启用" if la else "未启用"]}
	if not ha:
		return {"ok": true, "reason": ""}
	var hv := str(host_info.get("koh1_version", ""))
	var lv := str(local_info.get("koh1_version", ""))
	if hv != lv:
		return {"ok": false, "reason": "koh1 版本不一致：房主 v%s，本端 v%s。请双方安装相同版本的 koh1。" % [hv, lv]}
	var hapi := int(host_info.get("koh1_api", 0))
	var lapi := int(local_info.get("koh1_api", 0))
	if hapi != lapi:
		return {"ok": false, "reason": "koh1 接口版本不一致：房主 API %d，本端 API %d。" % [hapi, lapi]}
	return {"ok": true, "reason": ""}
