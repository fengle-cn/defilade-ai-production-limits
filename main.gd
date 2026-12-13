extends Node
## AI 生产限制（全部单位版）—— FORSAKEN 模组工坊入口脚本。
## 可禁止敌方 AI 生产的任意单位：载具、步兵班组卡、单兵兵种。
## 生效方式（两层）：
##   1) 载具：运行时把型号从敌方阵营的编制表 Faction.ROSTER 里摘掉，AI 根本不会下单；
##   2) 所有单位：看门狗每 0.4s 扫一遍 AI 的工厂/兵营队列，发现被禁单位立即取消并全额退款，
##      不管 AI 从哪条路径排的队都拦得住。
## 菜单：F4 开/关，Esc 关闭；勾选即时生效并自动保存。
## 1.1.1：未启用项前置白色空框（选中显示 ☑），黑底上也能一眼区分；
##        识别到敌方阵营后，列表只显示该阵营能生产的载具/班组/兵种，
##        未识别（如主菜单）时显示全部。
## 1.2.0：支持多个 AI 队伍分别调节。观战「AI 打 AI」时菜单顶部出现队伍分页
##        （全部 AI / 队0 / 队1 …），每个 AI 队可单独设置禁用清单；
##        「全部 AI」页是共享清单，对所有 AI 生效，队伍页是叠加的单队清单。
##        载具编制表 Faction.ROSTER 是阵营级：同阵营的两支 AI 队只能共用同一份载具禁表，
##        队列拦截与开局清理仍按队伍分开。
## 1.3.0：加可移植 Host 适配层（换加载器 / 第三方加载器 / 直接跑 main.gd 都能挂）；
##        载具和兵种不再写死：直接从 Vehicle.Kind / SoldierClass.Kind 枚举，
##        其他模组换皮或新增的单位会自动出现在菜单里；
##        名字优先取「替换/新增单位名」（翻译或名字文件），其次内置名；
##        名字文件 user://ai_units_names.json，支持 by_faction 按阵营覆盖。

const CFG_PATH := "user://ai_limits_all.cfg"
const HOTKEY := KEY_F4
const TICK := 0.4
const MENU_LAYER := 145

# ---------------- 单位表 ----------------
# 载具：{"kind": Vehicle.Kind, "tool": CommandLayer.Tool 或 -1, "name": 中文}
const VEHICLES := [
	{"kind": 12, "tool": 47, "name": "T-90 主战坦克"},
	{"kind": 8, "tool": 35, "name": "BMP-3 步兵战车"},
	{"kind": 20, "tool": 65, "name": "BTR-80 装甲运兵车"},
	{"kind": 17, "tool": -1, "name": "MT-LB 装甲输送车"},
	{"kind": 18, "tool": 61, "name": "TOS-1A 喷火坦克"},
	{"kind": 21, "tool": 62, "name": "Kozak-5 装甲车"},
	{"kind": 6, "tool": 23, "name": "米-24 雌鹿直升机"},
	{"kind": 3, "tool": 16, "name": "冰雹火箭炮"},
	{"kind": 5, "tool": 18, "name": "2S35 自行火炮"},
	{"kind": 13, "tool": 48, "name": "自行防空车"},
	{"kind": 27, "tool": 79, "name": "T-72 主战坦克"},
	{"kind": 26, "tool": 81, "name": "SCUD 战术导弹车"},
	{"kind": 28, "tool": 80, "name": "喀秋莎火箭炮"},
	{"kind": 0, "tool": 15, "name": "主战坦克"},
	{"kind": 7, "tool": 34, "name": "豹2 主战坦克"},
	{"kind": 9, "tool": 36, "name": "布雷德利 步兵战车"},
	{"kind": 19, "tool": 64, "name": "斯特赖克 装甲车"},
	{"kind": 15, "tool": -1, "name": "阿帕奇 武装直升机"},
	{"kind": 16, "tool": 52, "name": "黑鹰 直升机"},
	{"kind": 2, "tool": 19, "name": "运输卡车"},
	{"kind": 10, "tool": 30, "name": "弹药补给车"},
	{"kind": 14, "tool": 51, "name": "架桥车"},
	{"kind": 24, "tool": 75, "name": "工程挖掘机"},
	{"kind": 25, "tool": 78, "name": "无人地面载具"},
	{"kind": 4, "tool": 17, "name": "武装皮卡"},
	{"kind": 1, "tool": 14, "name": "装甲运兵车（通用）"},
	{"kind": 22, "tool": 63, "name": "MaxxPro 防雷车"},
	{"kind": 23, "tool": 66, "name": "军用吉普"},
	{"kind": 11, "tool": -1, "name": "雷达车"},
]

# 单兵兵种：{"kind": SoldierClass.Kind, "tool": CommandLayer.Tool, "name": 中文}
const INFANTRY := [
	{"kind": 0, "tool": 9, "name": "步枪兵"},
	{"kind": 1, "tool": 10, "name": "机枪手"},
	{"kind": 2, "tool": 12, "name": "精确射手"},
	{"kind": 3, "tool": 11, "name": "医疗兵"},
	{"kind": 5, "tool": 27, "name": "火箭筒手"},
	{"kind": 6, "tool": 13, "name": "无人机操作员"},
	{"kind": 7, "tool": 21, "name": "迫击炮射手"},
	{"kind": 9, "tool": 29, "name": "医疗后送兵"},
	{"kind": 10, "tool": 31, "name": "工兵"},
	{"kind": 13, "tool": 49, "name": "防空导弹兵"},
	{"kind": 14, "tool": 56, "name": "反坦克导弹手"},
	{"kind": 16, "tool": 59, "name": "狙击手"},
]

# 步兵班组卡（SQUAD_CARDS.UNIT_BASE = 220 起）
const CARDS := [
	{"kind": 220, "tool": 67, "name": "步枪班"},
	{"kind": 221, "tool": 68, "name": "机枪班"},
	{"kind": 222, "tool": 69, "name": "反坦克组"},
	{"kind": 223, "tool": 70, "name": "侦察组"},
	{"kind": 224, "tool": 71, "name": "工兵班"},
	{"kind": 225, "tool": 72, "name": "防空导弹组"},
	{"kind": 226, "tool": 73, "name": "迫击炮组"},
	{"kind": 227, "tool": 74, "name": "狙击组"},
	{"kind": 228, "tool": 76, "name": "反坦克导弹组"},
	{"kind": 229, "tool": 77, "name": "支援组"},
	{"kind": 230, "tool": 83, "name": "特种部队"},
	{"kind": 210, "tool": 60, "name": "机械化步兵班"},
]

const DEFAULT_KEYS := [
	"veh:12", "veh:8", "veh:20", "veh:17", "veh:18",
	"veh:21", "veh:6", "veh:3", "veh:5", "veh:13",
]

const NAMES_FILE := "user://ai_units_names.json"


# ---------------- 可移植适配层 ----------------
# 1.3.0：不再硬绑 FORSAKEN/DefiladeSE。外层 API 有哪个方法就转发哪个，
# 没有的走本地实现（轮询对局、遍历场景找节点、自建 CanvasLayer 放菜单）。
# 换加载器、直接跑 main.gd、第三方加载器都能挂上。
class Host extends RefCounted:
	var inner = null
	var _nodes_cache: Dictionary = {}
	var _nodes_t: Dictionary = {}
	var _fallback_in_match := false
	var _subs: Dictionary = {}
	var _settings: Dictionary = {}
	var _specs: Dictionary = {}

	func attach(p_inner) -> void:
		inner = p_inner
		if inner != null and inner.has_method("get_setting"):
			_settings["enabled"] = inner.get_setting("enabled", _settings.get("enabled", true))

	func _has(m: String) -> bool:
		return inner != null and inner.has_method(m)

	func log_info(msg: String) -> void:
		if _has("log_info"):
			inner.log_info(msg)
		else:
			print("[AI限制] ", msg)

	func get_setting(key: String, def_value):
		if _has("get_setting"):
			return inner.get_setting(key, def_value)
		return _settings.get(key, def_value)

	func set_setting(key: String, value) -> void:
		_settings[key] = value
		if _has("set_setting"):
			inner.set_setting(key, value)
		_emit("setting_changed", {"key": key, "value": value})

	func register_setting(key: String, spec: Dictionary) -> void:
		_specs[key] = spec
		if _has("register_setting"):
			inner.register_setting(key, spec)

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

	func get_tree():
		if _has("get_tree"):
			return inner.get_tree()
		return Engine.get_main_loop() as SceneTree

	func get_game():
		if _has("get_game"):
			var g = inner.get_game()
			if g != null and is_instance_valid(g):
				return g
		for n in find_nodes_by_script("game.gd"):
			if n != null and is_instance_valid(n):
				return n
		return null

	func find_nodes_by_script(script_name: String) -> Array:
		if _has("find_nodes_by_script"):
			var r = inner.find_nodes_by_script(script_name)
			if r is Array:
				return r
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


# ---------------- 动态单位表（换皮 / 新增单位自动识别） ----------------

func _dyn_veh_kinds() -> Array:
	var out: Array = []
	var src = Vehicle.Kind
	if src is Dictionary:
		for nm in src.keys():
			out.append(int(src[nm]))
	else:
		for e in VEHICLES:
			out.append(int(e["kind"]))
	out.sort()
	return out


func _dyn_inf_kinds() -> Array:
	var out: Array = []
	var src = SoldierClass.Kind
	if src is Dictionary:
		for nm in src.keys():
			out.append(int(src[nm]))
	else:
		for e in INFANTRY:
			out.append(int(e["kind"]))
	out.sort()
	return out


func _veh_name(k: int) -> String:
	# 优先级：名字文件（按阵营）> 名字文件（通用）> 游戏种类名（含其他模组替换后的翻译）> 内置名 > 编号
	for f in _enemy_factions_for_scope():
		var mk := "f%d" % int(f)
		var fac: Dictionary = _names_fac.get(mk, {})
		if fac.has(k):
			return String(fac[k])
	if _names.has(k):
		return String(_names[k])
	var live := _live_veh_name(k)
	if live != "":
		return live
	var tl := _meta_tool_name(_tool_for_veh_kind(k))
	if tl != "":
		return tl
	var raw := ""
	var base = Vehicle.KIND_NAME
	if base is Array and k >= 0 and k < base.size():
		raw = String(base[k])
	if raw != "":
		var t := tr(raw)
		if t != "" and t != raw:
			return t
		return raw
	for e in VEHICLES:
		if int(e["kind"]) == k:
			return String(e["name"])
	return "载具 %d" % k


func _inf_name(k: int) -> String:
	for f in _enemy_factions_for_scope():
		var mk := "f%d" % int(f)
		var fac: Dictionary = _names_inf.get(mk, {})
		if fac.has(k):
			return String(fac[k])
	if _names_inf_any.has(k):
		return String(_names_inf_any[k])
	var tl := _meta_tool_name(_tool_for_inf_kind(k))
	if tl != "":
		return tl
	var raw := ""
	var base = SoldierClass.NAME
	if base is Array and k >= 0 and k < base.size():
		raw = String(base[k])
	if raw != "":
		var t := tr(raw)
		if t != "" and t != raw:
			return t
		return raw
	for e in INFANTRY:
		if int(e["kind"]) == k:
			return String(e["name"])
	return "兵种 %d" % k


func _card_name(tool: int, fallback: String) -> String:
	if _names_card.has(tool):
		return String(_names_card[tool])
	var tl := _meta_tool_name(tool)
	if tl != "":
		return tl
	return fallback


func _meta_tool_name(tool: int) -> String:
	## 社区整合包会把自己的单位名写进 Engine meta（如 community_china_labels: {tool: 名字}）。
	## 有的话优先显示替换/新增单位名。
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


func _live_veh_name(k: int) -> String:
	## 场上已有该型号时，直接读它当前的显示名（换皮模组会在 label() 里返回新名字）。
	var arr: Array = []
	if _game != null and is_instance_valid(_game):
		var vs = _game.get("vehicles")
		if vs is Array:
			arr = vs
	if arr.is_empty():
		arr = _h.get_vehicles() if _h != null else []
	for v in arr:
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


func _veh_list() -> Array:
	var out: Array = []
	for k in _dyn_veh_kinds():
		out.append({"kind": k, "tool": _tool_for_veh_kind(k), "name": _veh_name(k)})
	return out


func _inf_list() -> Array:
	var out: Array = []
	for k in _dyn_inf_kinds():
		out.append({"kind": k, "tool": _tool_for_inf_kind(k), "name": _inf_name(k)})
	return out


func _card_list() -> Array:
	var out: Array = []
	for e in CARDS:
		out.append({"kind": int(e["kind"]), "tool": int(e["tool"]),
			"name": _card_name(int(e["tool"]), String(e["name"]))})
	return out


func _tool_for_veh_kind(k: int) -> int:
	for e in VEHICLES:
		if int(e["kind"]) == k:
			return int(e["tool"])
	return -1


func _tool_for_inf_kind(k: int) -> int:
	for e in INFANTRY:
		if int(e["kind"]) == k:
			return int(e["tool"])
	return -1


func _load_names() -> void:
	_names.clear()
	_names_fac.clear()
	_names_inf_any.clear()
	_names_inf.clear()
	_names_card.clear()
	var data = _h.load_json(NAMES_FILE, {})
	if not (data is Dictionary):
		return
	var d: Dictionary = data
	var vd: Dictionary = d.get("vehicles", {})
	for k in vd.keys():
		_names[int(str(k))] = str(vd[k])
	var id: Dictionary = d.get("infantry", {})
	for k in id.keys():
		_names_inf_any[int(str(k))] = str(id[k])
	var cd: Dictionary = d.get("cards", {})
	for k in cd.keys():
		_names_card[int(str(k))] = str(cd[k])
	var fd: Dictionary = d.get("by_faction", {})
	for f in fd.keys():
		var inner: Dictionary = fd[f]
		var t: Dictionary = {}
		var vv: Dictionary = inner.get("vehicles", {})
		for k in vv.keys():
			t[int(str(k))] = str(vv[k])
		_names_fac["f%d" % int(str(f).trim_prefix("f"))] = t
		var ti: Dictionary = {}
		var ii: Dictionary = inner.get("infantry", {})
		for k in ii.keys():
			ti[int(str(k))] = str(ii[k])
		_names_inf["f%d" % int(str(f).trim_prefix("f"))] = ti

# ---------------- 状态 ----------------
var _enabled := true
var _banned: Dictionary = {}
var _game: Node = null
var _net: Node = null
var _armed := false
var _seen: Dictionary = {}
var _roster_orig: Dictionary = {}
var _tick_t := 0.0
var _find_t := 0.0
var _ui: CanvasLayer = null
var _checks: Dictionary = {}
var _count_label: Label = null
var _api: Variant = null
var _debug := false
var _stats: Dictionary = {}
var _ui_t := 0.0
var _enemy_label: Label = null
var _filter_label: Label = null
var _list_box: VBoxContainer = null
var _roster_base: Dictionary = {}
var _last_enemy_sig := ""
var _scope := -1
var _team_banned: Dictionary = {}
var _tab_row: HBoxContainer = null
var _tab_buttons: Dictionary = {}
var _hint_label: Label = null
var _h: Host = null
var _names: Dictionary = {}
var _names_fac: Dictionary = {}
var _names_inf_any: Dictionary = {}
var _names_inf: Dictionary = {}
var _names_card: Dictionary = {}
var _booted := false

func _mod_init(api) -> void:
	_api = api
	_h = Host.new()
	_h.attach(api)
	name = "AIProductionLimits"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_boot()

func _ready() -> void:
	_ready_guard()
	_boot()

func _ready_guard() -> void:
	if _h == null:
		_h = Host.new()
		_h.attach(_api)
	for other in get_tree().root.get_children():
		if other != self and String(other.name) == "AIProductionLimits":
			queue_free()
			return

func _boot() -> void:
	if _booted:
		return
	_booted = true
	_debug = OS.get_cmdline_user_args().has("--ailimits-debug")
	_load_names()
	_capture_roster()
	if not _load_cfg():
		for k in DEFAULT_KEYS:
			_banned[k] = true
		_save_cfg()
	print("[AI限制] 已加载：共享 %d 项、单队 %d 队，F4 打开菜单" % [_banned.size(), _team_banned.size()])
	print("[AI限制] 动态单位：载具 %d、班组卡 %d、兵种 %d" % [_veh_list().size(), _card_list().size(), _inf_list().size()])
	_log("已加载：共享 %d 项、单队 %d 队，F4 打开菜单" % [_banned.size(), _team_banned.size()])

func _capture_roster() -> void:
	## 记录各阵营原始的载具编制，用于「只显示敌方可用载具」过滤；擦除编制前必须调用。
	if not _roster_base.is_empty():
		return
	for f in range(Faction.ROSTER.size()):
		var line: Variant = Faction.ROSTER[f]
		if line is Array:
			_roster_base[f] = (line as Array).duplicate()

func _log(text: String) -> void:
	if _h != null:
		_h.log_info(text)
	elif _api != null and _api.has_method("log_info"):
		_api.log_info(text)

# ---------------- 主循环 ----------------

func _process(delta: float) -> void:
	if _h != null:
		_h.fallback_tick(delta)
	_find_t += delta
	if _net == null or not is_instance_valid(_net):
		if _find_t < 0.5:
			return
		_find_t = 0.0
		_net = _find_net()
		if _net == null:
			return
		_game = _net.get("game")
	_maybe_new_match()
	if not _armed:
		_arm()
		return
	_tick_t += delta
	if _tick_t < TICK:
		return
	_tick_t = 0.0
	if _enabled and _any_bans():
		_apply_roster()
		_drain_queues()
	if _ui != null and _ui.visible:
		_ui_t += TICK
		if _ui_t >= 1.0:
			_ui_t = 0.0
			_refresh_enemy_label()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == HOTKEY:
		_toggle_menu()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE and _ui != null and _ui.visible:
		_ui.visible = false
		get_viewport().set_input_as_handled()

# ---------------- 阵营与生效 ----------------

func _teams() -> Array:
	## 当前对局实际参战的队伍编号：优先用 cfg.teams（战役/三方图可变），兜底 [0,1]。
	var out: Array = []
	if _game != null and is_instance_valid(_game):
		var cfg_any: Variant = _game.get("cfg")
		if cfg_any != null:
			var teams_any: Variant = cfg_any.get("teams")
			if teams_any is Array:
				for t in (teams_any as Array):
					out.append(int(t))
	if out.is_empty():
		out = [0, 1]
	return out

func _ai_teams() -> Array:
	var out: Array = []
	if _game == null or not is_instance_valid(_game):
		return out
	for t in _teams():
		if bool(_game.call("human_team", int(t))):
			continue
		out.append(int(t))
	return out

func _ai_factions() -> Array:
	var out: Array = []
	if _game == null:
		return out
	for t in _ai_teams():
		var f := int(Game.faction_of(int(t)))
		if f >= 0 and not out.has(f):
			out.append(f)
	return out

func _faction_name(f: int) -> String:
	match f:
		Faction.Kind.BLUE:
			return "西方（蓝）"
		Faction.Kind.RED:
			return "东方（红）"
		Faction.Kind.REBELS:
			return "叛军"
	return "阵营%d" % f

# ---------------- 多队支持（1.2.0） ----------------

func _team_label(t: int) -> String:
	return "队%d·%s" % [int(t), _faction_name(int(Game.faction_of(int(t))))]

func _multi_ai() -> bool:
	return _ai_teams().size() >= 2

func _scope_team() -> int:
	## 当前编辑范围：-1 = 全部 AI 共享清单；>=0 = 单个 AI 队伍。队伍消失时回落到共享页。
	if _scope < 0 or not _ai_teams().has(_scope):
		_scope = -1
	return _scope

func _team_set(team: int) -> Dictionary:
	if not _team_banned.has(int(team)):
		_team_banned[int(team)] = {}
	return _team_banned[int(team)] as Dictionary

func _banned_for(team: int) -> Dictionary:
	## 某个 AI 队伍实际生效的禁用清单 = 共享清单 + 该队单独清单。
	var out: Dictionary = {}
	for k in _banned.keys():
		out[k] = true
	for k in _team_set(int(team)).keys():
		out[k] = true
	return out

func _editing_set() -> Dictionary:
	var t := _scope_team()
	if t < 0:
		return _banned
	return _team_set(t)

func _any_bans() -> bool:
	if not _banned.is_empty():
		return true
	for t in _team_banned.keys():
		if not (_team_banned[t] as Dictionary).is_empty():
			return true
	return false

func _banned_vehicle_kinds_of(bans: Dictionary) -> Array:
	var out: Array = []
	for e in VEHICLES:
		if bans.has("veh:%d" % int(e["kind"])):
			out.append(int(e["kind"]))
	return out

func _banned_units_of(bans: Dictionary) -> Dictionary:
	var units: Dictionary = {}
	for e in VEHICLES:
		if bans.has("veh:%d" % int(e["kind"])):
			units[int(e["kind"])] = true
	for e in INFANTRY:
		if bans.has("inf:%d" % int(e["kind"])):
			units[int(e["kind"])] = true
	for e in CARDS:
		if bans.has("card:%d" % int(e["kind"])):
			units[int(e["kind"])] = true
	return units

func _banned_tools_of(bans: Dictionary) -> Array:
	var tools: Array = []
	for e in VEHICLES:
		if bans.has("veh:%d" % int(e["kind"])) and int(e["tool"]) >= 0:
			tools.append(int(e["tool"]))
	for e in INFANTRY:
		if bans.has("inf:%d" % int(e["kind"])) and int(e["tool"]) >= 0:
			tools.append(int(e["tool"]))
	for e in CARDS:
		if bans.has("card:%d" % int(e["kind"])) and int(e["tool"]) >= 0:
			tools.append(int(e["tool"]))
	return tools

func _enemy_factions_for_scope() -> Array:
	var t := _scope_team()
	if t < 0:
		return _ai_factions()
	var f := int(Game.faction_of(int(t)))
	return [f] if f >= 0 else []

func _enemy_summary() -> String:
	if _game == null or not is_instance_valid(_game):
		return "尚未进入对局"
	var teams := _ai_teams()
	if teams.is_empty():
		return "未识别到 AI 队伍"
	var parts: PackedStringArray = []
	for t in teams:
		parts.append(_team_label(int(t)))
	var all_ai := teams.size() == _teams().size()
	var head := "全部为 AI（观战）：" if all_ai else "已识别敌方："
	var tail := ""
	var t := _scope_team()
	if _multi_ai():
		tail = "　｜　当前调节：%s" % ("全部 AI 共享清单" if t < 0 else _team_label(t))
	return head + "，".join(parts) + tail

func _apply_roster() -> void:
	## 每个 AI 队伍按自己生效的清单擦编制；同一阵营有多支 AI 队时取并集（编制表阵营级）。
	var per_faction: Dictionary = {}
	for team in _ai_teams():
		var f := int(Game.faction_of(int(team)))
		if f < 0 or f >= Faction.ROSTER.size():
			continue
		var kinds := _banned_vehicle_kinds_of(_banned_for(int(team)))
		if kinds.is_empty():
			continue
		var acc: Array = per_faction.get(f, [])
		for k in kinds:
			if not acc.has(k):
				acc.append(k)
		per_faction[f] = acc
	if per_faction.is_empty():
		_restore_roster()
		return
	for f in per_faction.keys():
		if int(f) < 0 or int(f) >= Faction.ROSTER.size():
			continue
		var line: Array = Faction.ROSTER[int(f)] as Array
		if not _roster_orig.has(int(f)):
			_roster_orig[int(f)] = (line as Array).duplicate()
		for k in (per_faction[f] as Array):
			if line.has(k):
				line.erase(k)

func _restore_roster() -> void:
	if _roster_orig.is_empty():
		return
	for f in _roster_orig.keys():
		if int(f) < Faction.ROSTER.size():
			Faction.ROSTER[int(f)] = (_roster_orig[int(f)] as Array).duplicate()
	_roster_orig.clear()

func _drain_queues() -> void:
	## 直接扫 AI 的建造/训练队列（营房、兵营、宿舍），把被禁单位从队列里撤掉并退款。
	## 不用 SupplyNet.cancel_unit：它按「我方 force」匹配队列条目，AI 的队列在某些模式下匹配不到。
	## 1.2.0：按队伍各自的生效清单拦截。
	for team in _ai_teams():
		var units := _banned_units_of(_banned_for(int(team)))
		if units.is_empty():
			continue
		_drain_team(int(team), units)

func _drain_team(team: int, units: Dictionary) -> void:
	var producers: Array = []
	var sheds: Variant = _net.get("facilities")
	if sheds is Array:
		producers.append_array(sheds as Array)
	if _net.has_method("quarters"):
		var qs: Variant = _net.call("quarters", team)
		if qs is Array:
			producers.append_array(qs as Array)
	for p in producers:
		if not is_instance_valid(p):
			continue
		var q: Variant = p.get("queue")
		if not (q is Array) or (q as Array).is_empty():
			continue
		var pt: Variant = p.get("team")
		if pt == null or int(pt) != team:
			continue
		var queue: Array = q as Array
		for i in range(queue.size() - 1, -1, -1):
			var u := int(queue[i])
			if units.has(u):
				_cancel_shed(p, i, u)

func _cancel_shed(shed: Node, i: int, unit: int) -> void:
	var paid: Variant = shed.call("cancel_at", i)
	if not (paid is Vector2):
		return
	var team := _team_of(shed)
	var back := paid as Vector2
	if back.x < 0.0:
		back.x = _price_of(team, unit)
	if back.y < 0.0:
		back.y = _men_of(shed, unit)
	var cf: Variant = shed.get("cancel_force")
	var force := int(cf) if cf != null and int(cf) >= 0 else -1
	_stats["n"] = int(_stats.get("n", 0)) + 1
	_stats["u:%d" % unit] = int(_stats.get("u:%d" % unit, 0)) + 1
	if back.x > 0.0:
		_net.call("credit", team, back.x, force)
	if back.y > 0.0:
		_net.call("credit_men", team, back.y)
	if _debug:
		print("[AI限制] direct cancel unit=%d team=%d refund=%s" % [unit, team, str(back)])

func _tool_for_unit(unit: int) -> int:
	var tv := _tool_for_veh_kind(unit)
	if tv >= 0:
		return tv
	for e in CARDS:
		if int(e["kind"]) == unit:
			return int(e["tool"])
	var ti := _tool_for_inf_kind(unit)
	if ti >= 0:
		return ti
	return -1

func _price_of(team: int, unit: int) -> float:
	if _net == null or not _net.has_method("unit_price"):
		return 0.0
	var t := _tool_for_unit(unit)
	if t < 0:
		return 0.0
	return float(_net.call("unit_price", team, t))

func _men_of(shed: Node, unit: int) -> float:
	if _net == null or not _net.has_method("men_for"):
		return 0.0
	return float(_net.call("men_for", int(shed.get("kind")), unit))

func _team_of(shed: Node) -> int:
	return int(shed.get("team"))

# ---------------- 开局处理 ----------------

func _arm() -> void:
	if _game == null or not is_instance_valid(_game):
		return
	var vehicles: Variant = _game.get("vehicles")
	if not (vehicles is Array) or (vehicles as Array).is_empty():
		return
	_armed = true
	for v in (vehicles as Array):
		if is_instance_valid(v):
			_seen[int(v.get_instance_id())] = true
	if _enabled:
		_drop_banned_starters()
	_refresh_enemy_label()

func _drop_banned_starters() -> void:
	var per_team: Dictionary = {}
	for t in _ai_teams():
		per_team[int(t)] = _banned_units_of(_banned_for(int(t)))
	for v in (_game.get("vehicles") as Array):
		if not is_instance_valid(v):
			continue
		var t := int(v.get("team"))
		if not per_team.has(t):
			continue
		if (per_team[t] as Dictionary).has(int(v.get("kind"))):
			v.call_deferred("queue_free")

func _maybe_new_match() -> void:
	## 一局结束后清空计数；下一局开局时 _arm 会重新识别敌方并重新擦编制。
	if not _armed or _game == null or not is_instance_valid(_game):
		return
	var vs: Variant = _game.get("vehicles")
	if vs is Array and (vs as Array).is_empty():
		_armed = false
		_seen.clear()
		_stats.clear()
		_restore_roster()

# ---------------- 菜单 ----------------

func _toggle_menu() -> void:
	if _ui == null:
		_build_ui()
	_ui.visible = not _ui.visible
	if _ui.visible:
		_sync_ui()

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "AIProductionMenu"
	_ui.layer = MENU_LAYER
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.10, 0.97)
	sb.border_color = Color(0.86, 0.52, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	box.add_child(_make_label("AI 生产限制 · 全部单位", 24, Color(1.0, 0.86, 0.6)))
	_enemy_label = _make_label(_enemy_summary(), 15, Color(0.86, 0.9, 0.66))
	box.add_child(_enemy_label)
	_hint_label = _make_label("", 14, Color(0.8, 0.84, 0.9))
	box.add_child(_hint_label)
	box.add_child(_make_toggle_row("__enabled", "启用限制"))
	_filter_label = _make_label("", 14, Color(0.7, 0.83, 0.96))
	box.add_child(_filter_label)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	box.add_child(_tab_row)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 2)
	scroll.add_child(_list_box)
	_rebuild_sections()

	_count_label = _make_label("", 15, Color(0.72, 0.9, 0.72))
	box.add_child(_count_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	row.add_child(_make_button("全部禁止", func() -> void: _set_all_kind(true)))
	row.add_child(_make_button("全部允许", func() -> void: _set_all_kind(false)))
	row.add_child(_make_button("恢复默认", func() -> void: _restore_default()))
	row.add_child(_make_button("只禁载具", func() -> void: _ban_only_vehicles()))
	row.add_child(_make_button("关闭菜单", func() -> void: _ui.visible = false))
	box.add_child(_make_label("F4 打开/关闭菜单 · Esc 关闭 · 设置保存在游戏 user 目录 ai_limits_all.cfg", 13, Color(0.62, 0.66, 0.72)))

	center.add_child(panel)
	_ui.add_child(center)
	get_tree().root.add_child(_ui)
	_ui.visible = false
	_sync_ui()

func _add_section(list: Node, title: String, table: Array, prefix: String, enemies: Array) -> void:
	## 识别到敌方阵营后，只显示敌方阵营能生产的条目；未识别时显示全部。
	var shown: Array = []
	for e in table:
		if _entry_visible(prefix, int(e["kind"]), int(e["tool"]), enemies):
			shown.append(e)
	if shown.is_empty():
		return
	var head := _make_label("%s（%d）" % [title, shown.size()], 18, Color(1.0, 0.79, 0.45))
	head.custom_minimum_size = Vector2(0, 34)
	list.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	list.add_child(grid)
	for e in shown:
		var key := "%s:%d" % [prefix, int(e["kind"])]
		grid.add_child(_make_toggle_row(key, String(e["name"])))

func _entry_visible(prefix: String, kind: int, tool: int, enemies: Array) -> bool:
	if enemies.is_empty():
		return true
	match prefix:
		"veh":
			for f in enemies:
				var base: Array = _roster_base.get(int(f), [])
				if base.has(kind):
					return true
			return false
		"card":
			for f in enemies:
				if _card_allowed(tool, int(f)):
					return true
			return false
		"inf":
			for f in enemies:
				if SquadCards.side_fields(int(f), kind):
					return true
			return false
	return true

func _card_allowed(tool: int, f: int) -> bool:
	if tool < 0:
		return true
	return bool(SquadCards.card_for_side(tool, f))

func _make_toggle_row(key: String, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(20, 20)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _box_style(false))
	var tick := Label.new()
	tick.text = "✓"
	tick.set_anchors_preset(Control.PRESET_FULL_RECT)
	tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tick.add_theme_font_size_override("font_size", 14)
	tick.add_theme_font_override("font", _make_font())
	tick.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.visible = false
	frame.add_child(tick)
	var btn := Button.new()
	btn.text = label
	btn.flat = true
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.tooltip_text = "点击切换：禁止 / 允许"
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_font_override("font", _make_font())
	btn.pressed.connect(_toggle_key.bind(key))
	row.add_child(frame)
	row.add_child(btn)
	_checks[key] = {"btn": btn, "frame": frame, "tick": tick}
	return row

func _box_style(on: bool) -> StyleBoxFlat:
	## 未勾选：白边框空框；已勾选：橙色实心 + ✓，黑底上一眼可辨。
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	if on:
		sb.bg_color = Color(0.98, 0.66, 0.24)
		sb.border_color = Color(1.0, 0.9, 0.66)
		sb.set_border_width_all(2)
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.border_color = Color(0.93, 0.95, 0.99)
		sb.set_border_width_all(2)
	return sb

func _make_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC"])
	return font

func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", _make_font())
	return label

func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_font_override("font", _make_font())
	button.pressed.connect(action)
	return button

func _sync_ui() -> void:
	var t := _scope_team()
	var eff := _banned if t < 0 else _banned_for(t)
	for key in _checks:
		var row: Dictionary = _checks[key]
		var k := String(key)
		var on := _enabled if k == "__enabled" else eff.has(k)
		(row["frame"] as Panel).add_theme_stylebox_override("panel", _box_style(on))
		(row["tick"] as Label).visible = on
		if k != "__enabled" and t >= 0:
			var btn := row.get("btn") as Button
			if btn != null:
				var glob := _banned.has(k)
				btn.disabled = glob
				btn.tooltip_text = "已由「全部 AI」共享清单禁用；如要单队放行，请先到共享页取消" if glob else "点击切换：本队禁止 / 允许"
	if _count_label != null:
		if t < 0:
			_count_label.text = "当前禁止 %d 项（共享清单，对所有 AI 生效）" % _banned.size()
		else:
			_count_label.text = "共享 %d 项 ｜ 本队单独 %d 项 ｜ 本队生效 %d 项" % [
				_banned.size(), _team_set(t).size(), eff.size()]
	_refresh_enemy_label()

func _refresh_tabs() -> void:
	if _tab_row == null:
		return
	for c in _tab_row.get_children():
		_tab_row.remove_child(c)
		c.queue_free()
	_tab_buttons.clear()
	_tab_row.visible = _multi_ai()
	if not _multi_ai():
		return
	var cur := _scope_team()
	_add_tab_button(-1, "全部 AI（共享）", cur)
	for team in _ai_teams():
		_add_tab_button(int(team), _team_label(int(team)), cur)

func _add_tab_button(team: int, text: String, current: int) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_font_override("font", _make_font())
	var active := int(team) == int(current)
	b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6) if active else Color(0.72, 0.78, 0.86))
	if int(team) < 0:
		b.tooltip_text = "共享清单：勾选后对所有 AI 队伍生效"
	else:
		b.tooltip_text = "只调节这个 AI 队伍（与共享清单叠加）"
	b.pressed.connect(_set_scope.bind(int(team)))
	_tab_row.add_child(b)
	_tab_buttons[int(team)] = b

func _set_scope(team: int) -> void:
	_scope = int(team)
	_rebuild_sections()

func _enemy_sig() -> String:
	return "%s|%s" % [str(_teams()), str(_ai_factions())]

func _rebuild_sections() -> void:
	if _list_box == null:
		return
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	var keep_enable: Variant = _checks.get("__enabled", null)
	_checks.clear()
	if keep_enable != null:
		_checks["__enabled"] = keep_enable
	var enemies := _enemy_factions_for_scope()
	_last_enemy_sig = _enemy_sig()
	_refresh_tabs()
	_add_section(_list_box, "载具", _veh_list(), "veh", enemies)
	_add_section(_list_box, "步兵队伍（班组卡）", _card_list(), "card", enemies)
	_add_section(_list_box, "单兵兵种", _inf_list(), "inf", enemies)
	_sync_ui()

func _refresh_enemy_label() -> void:
	if _enemy_label != null:
		_enemy_label.text = _enemy_summary()
	if _hint_label != null:
		if _multi_ai():
			_hint_label.text = "「全部 AI」页对所有 AI 队伍生效；队伍页是叠加的单队清单；同阵营的队伍共用载具编制表"
		else:
			_hint_label.text = "以下禁用对识别到的 AI 生效；改动即时生效并自动保存"
	if _filter_label != null:
		var t := _scope_team()
		if _enemy_factions_for_scope().is_empty():
			_filter_label.text = "尚未识别 AI 阵营，先显示全部单位；开局识别后自动只列该阵营兵种"
		elif t < 0:
			_filter_label.text = "菜单只显示 AI 阵营能生产的单位（敌方阵容变化会自动刷新）"
		else:
			_filter_label.text = "当前只显示 %s 能生产的单位" % _team_label(t)
	if _enemy_sig() != _last_enemy_sig:
		_last_enemy_sig = _enemy_sig()
		if _list_box != null:
			_rebuild_sections()

func _toggle_key(key: String) -> void:
	if key == "__enabled":
		_enabled = not _enabled
		_save_cfg()
		_apply_now()
		_sync_ui()
		return
	var t := _scope_team()
	var set := _editing_set()
	if t >= 0 and _banned.has(key):
		_sync_ui()
		return
	if set.has(key):
		set.erase(key)
	else:
		set[key] = true
	_save_cfg()
	_apply_now()
	_sync_ui()

func _set_all_kind(value: bool) -> void:
	var set := _editing_set()
	set.clear()
	if value:
		for e in _veh_list():
			set["veh:%d" % int(e["kind"])] = true
		for e in _inf_list():
			set["inf:%d" % int(e["kind"])] = true
		for e in _card_list():
			set["card:%d" % int(e["kind"])] = true
	_save_cfg()
	_apply_now()
	_sync_ui()

func _restore_default() -> void:
	var set := _editing_set()
	set.clear()
	for k in DEFAULT_KEYS:
		set[String(k)] = true
	_save_cfg()
	_apply_now()
	_sync_ui()

func _ban_only_vehicles() -> void:
	var set := _editing_set()
	set.clear()
	for e in VEHICLES:
		set["veh:%d" % int(e["kind"])] = true
	_save_cfg()
	_apply_now()
	_sync_ui()

func _apply_now() -> void:
	_restore_roster()
	if _enabled:
		_apply_roster()
	var t := _scope_team()
	if t < 0:
		_notice("AI 生产限制：共享清单已禁止 %d 项" % _banned.size())
	else:
		_notice("AI 生产限制：%s 已生效 %d 项" % [_team_label(t), _banned_for(t).size()])

# ---------------- 配置 ----------------

func _load_cfg() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return false
	if not cfg.has_section_key("ban", "keys"):
		return false
	_enabled = bool(cfg.get_value("ban", "enabled", true))
	_banned.clear()
	_team_banned.clear()
	var raw: Variant = cfg.get_value("ban", "keys", [])
	if raw is Array:
		var arr: Array = raw as Array
		for k in arr:
			_banned[String(k)] = true
	var raw_teams: Variant = cfg.get_value("ban", "team_bans", [])
	if raw_teams is Array:
		var tarr: Array = raw_teams as Array
		for line in tarr:
			var parts := String(line).split("|", true, 1)
			if parts.size() != 2:
				continue
			var team := int(parts[0])
			var set: Dictionary = _team_banned.get(team, {})
			for k in parts[1].split(",", false):
				if not k.is_empty():
					set[k] = true
			_team_banned[team] = set
	return true

func _save_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ban", "enabled", _enabled)
	var keys: Array = []
	for k in _banned.keys():
		keys.append(String(k))
	cfg.set_value("ban", "keys", keys)
	var team_lines: Array = []
	for team in _team_banned.keys():
		var set: Dictionary = _team_banned[team]
		if set.is_empty():
			continue
		var parts: Array = []
		for k in set.keys():
			parts.append(String(k))
		team_lines.append("%d|%s" % [int(team), ",".join(PackedStringArray(parts))])
	cfg.set_value("ban", "team_bans", team_lines)
	cfg.save(CFG_PATH)

# ---------------- 工具 ----------------

func _find_net() -> Node:
	if not is_inside_tree():
		return null
	if _h != null:
		var found: Array = _h.find_nodes_by_script("supply_net.gdc")
		if found.is_empty():
			found = _h.find_nodes_by_script("supply_net.gd")
		for n in found:
			if n != null and is_instance_valid(n):
				return n
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Variant = stack.pop_back()
		if n is Node:
			var node := n as Node
			var sc := node.get_script() as Script
			if sc != null:
				var p := String(sc.resource_path)
				if p.ends_with("supply_net.gdc") or p.ends_with("supply_net.gd"):
					return node
			for c in node.get_children():
				stack.append(c)
	return null

func _notice(text: String) -> void:
	_print_line(text)
	_toast(text)

func _print_line(text: String) -> void:
	print("[AI限制] ", text)

func _toast(text: String) -> void:
	if not is_inside_tree():
		return
	var root := get_tree().root
	var old := root.get_node_or_null("AIProductionToast")
	if old != null:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "AIProductionToast"
	layer.layer = MENU_LAYER + 5
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.10, 0.92)
	sb.border_color = Color(0.86, 0.52, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.add_child(_make_label(text, 20, Color(1.0, 0.93, 0.82)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(panel)
	layer.add_child(center)
	root.add_child(layer)
	get_tree().create_timer(2.5).timeout.connect(layer.queue_free)
