extends RefCounted

# 版本探测：独立脚本动态编译，避免主入口直接引用全局类导致未知版本下整包编译失败。

static func info() -> Dictionary:
	var v := str(BuildStamp.VERSION)
	var s := str(BuildStamp.STAMP)
	var l := str(BuildStamp.label())
	return {"ok": v != "" and l != "", "version": v, "stamp": s, "label": l}
