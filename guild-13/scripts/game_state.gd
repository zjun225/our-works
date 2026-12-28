extends Node
## 全局状态：角色、金钱、地点、存档。所有剧情要改的东西都从这里走。

const SAVE_PATH := "user://save1.json"

var hero := default_hero()


func default_hero() -> Dictionary:
	return {
		"name": "无名",
		"gender": "未定",
		"race": "人族",
		"job": "见习剑士",
		"origin": "",              # 身世
		"trait": "",               # 性格倾向
		"hobby": "",               # 个人爱好
		"skill": "",               # 独有技能
	"skills": [],              # 受训技能（来自技能总表）
		"skill_desc": "",
		"level": 1,
		"exp": 0,
		"hp": 30,
		"hp_max": 30,
		"mp": 10,
		"mp_max": 10,
		"ep": 1200,                # 存在值（文档里的 EP）
		"ep_max": 1200,
		"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10,
	}

# 四维双向认知：友善 / 爱慕 / 敬畏 / 警惕信任（各 -10 ~ +10）
var relations := {}
var world_map := {}
var chargen := {}
var skills: Array = []


func rel_of(key: String) -> Dictionary:
	if not relations.has(key):
		relations[key] = {
			"name": key, "race": "？", "relation": "未见",
			"mood": "", "favor": 0, "love": 0, "awe": 0, "trust": 0,
			"their_label": "未知", "their_quote": "", "my_label": "未知", "my_quote": "",
		}
	return relations[key]


func init_relations() -> void:
	## 三个能长期交往的 NPC，先立住，后面按剧情涨落
	relations = {
		"receptionist": {
			"name": "受付娘", "race": "人族", "relation": "初次见面",
			"mood": "公事公办，略微好奇",
			"favor": 2, "love": 0, "awe": 0, "trust": 1,
			"their_label": "刚登记的新人 013",
			"their_quote": "这个号最近没人要。",
			"my_label": "说话很短的人",
			"my_quote": "她压编号的时候，压得比该压的久。",
		},
		"innkeeper": {
			"name": "旅店老板", "race": "人族", "relation": "雇主",
			"mood": "紧绷，话少",
			"favor": 0, "love": 0, "awe": 0, "trust": -1,
			"their_label": "公会派来的人",
			"their_quote": "差不多就上来说一声。",
			"my_label": "有个女儿的人",
			"my_quote": "他说到「顾不上」的时候，眼睛往楼梯看了一眼。",
		},
		"old_man": {
			"name": "卖绳子的老人", "race": "人族", "relation": "未见",
			"mood": "",
			"favor": 0, "love": 0, "awe": 0, "trust": 0,
			"their_label": "未知", "their_quote": "",
			"my_label": "未知", "my_quote": "",
		},
	}


func bump_rel(key: String, field: String, delta: int) -> void:
	var r := rel_of(key)
	r[field] = clampi(int(r.get(field, 0)) + delta, -10, 10)


func set_rel(key: String, patch: Dictionary) -> void:
	var r := rel_of(key)
	for k in patch:
		r[k] = patch[k]


func add_relation(key: String, npc_name: String, npc_race: String) -> void:
	var r := rel_of(key)
	r["name"] = npc_name
	r["race"] = npc_race
	r["relation"] = "初识"

var money := 12                # 铜币（开局带的盘缠）
var guild_rank := 1            # 公会七级，1 最低
var card_no := "013"           # 公会证编号——主线的钩子
var place := "guild"           # 当前地点 key
var turn := 0                  # 回合/天数
var flags := {}                # 剧情标记
var done_scenes := []          # 已看过的场景
var pending_echo := {}         # 选项的回声，下一场开头播一次（不入存档）
var bag := []                  # 背包 [{id, n}]
var party := []                # 同伴 key

var last_check := {}
var place_history := {}        # 每个地点各自的正文记录 {place: String}
var quests := []              # 已接的委托 [{id, deadline_turn, state, took_turn}]
var quest_defs := {}          # data/quests.json
var world := {}
var scenes := {}


func load_data() -> void:
	quest_defs = _read_json("res://data/quests.json")
	if not (quest_defs is Dictionary):
		quest_defs = {}
	init_relations()
	world_map = _read_json("res://data/world_map.json")
	chargen = _read_json("res://data/chargen.json")
	skills = _read_json("res://data/skills.json").get("skills", [])
	world = _read_json("res://data/world.json")
	if world.is_empty():
		push_error("world.json 读不出来")
	var dir := DirAccess.open("res://data/story")
	if dir:
		dir.list_dir_begin()
		var f := dir.get_next()
		while f != "":
			if f.ends_with(".json") and not f.begins_with("_"):   # _ 开头是草稿，不加载
				var d = _read_json("res://data/story/" + f)
				if d is Dictionary:
					for k in d.keys():
						scenes[k] = d[k]
			f = dir.get_next()
		dir.list_dir_end()
	else:
		push_error("data/story 目录不存在")


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var j := JSON.new()
	if j.parse(txt) != OK:
		push_error("JSON 解析失败 %s: %s" % [path, j.get_error_message()])
		return {}
	return j.data


func place_info(key: String) -> Dictionary:
	if world.has("places") and world["places"].has(key):
		return world["places"][key]
	return {}


func scene_at(key: String) -> Dictionary:
	## 找出该地点第一个可触发的场景：条件越具体越优先
	var best := {}
	var best_score := -1
	for id in scenes.keys():
		var sc: Dictionary = scenes[id]
		if sc.get("place", "") != key:
			continue
		# repeat 场景不进 done_scenes，可以反复触发
		if not bool(sc.get("repeat", false)) and done_scenes.has(id):
			continue
		if not bool(sc.get("entry", true)):
			continue   # 只能被 goto_scene / 战斗结算进入，不参与地点入口挑选
		var w: Dictionary = sc.get("when", {})
		if w.has("flag") and not flags.has(w["flag"]):
			continue
		if w.has("notFlag") and flags.has(w["notFlag"]):
			continue
		if w.has("turnGte") and turn < int(w["turnGte"]):
			continue
		if w.has("flagsAny"):
			var any_hit := false
			for f in w["flagsAny"]:
				if flags.has(str(f)):
					any_hit = true
					break
			if not any_hit:
				continue
		if w.has("flagsAll"):
			var all_hit := true
			for f in w["flagsAll"]:
				if not flags.has(str(f)):
					all_hit = false
					break
			if not all_hit:
				continue
		# 分层：显式 priority 优先（主线 50、对质 60、结局 70），
		# 其次才是条件个数；同分时仍按遍历顺序（所以重要场景都应带 priority）
		var score := int(sc.get("priority", 0)) * 100 + w.size() * 10
		if str(sc.get("kind", "")) == "ambient":
			score -= 5
		if score > best_score:
			best_score = score
			best = sc.duplicate(true)
			best["_id"] = id
	return best


func apply(effect: Variant) -> void:
	if not (effect is Dictionary):
		return
	for k in effect.keys():
		var v = effect[k]
		match k:
			"flag":
				flags[str(v)] = true
			"flags":
				for f in v:
					flags[str(f)] = true
			"money":
				money += int(v)
			"exp":
				hero["exp"] += int(v)
			"hp":
				hero["hp"] = clampi(hero["hp"] + int(v), 0, hero["hp_max"])
			"mp":
				hero["mp"] = clampi(hero["mp"] + int(v), 0, hero["mp_max"])
			"rank":
				guild_rank = clampi(guild_rank + int(v), 1, 7)
			"item":
				add_item(str(v), 1)
			"goto":
				place = str(v)
			"quest":
				accept_quest(str(v))
			"done_quest":
				finish_quest(str(v))


func accept_quest(id: String) -> bool:
	if not quest_defs.has(id):
		return false
	for q in quests:
		if str(q["id"]) == id and str(q["state"]) == "active":
			return false
	var d: Dictionary = quest_defs[id]
	quests.append({
		"id": id, "state": "active",
		"took_turn": turn,
		"deadline_turn": turn + int(d.get("deadline", 6)),
	})
	return true


func finish_quest(id: String) -> bool:
	## 交付：发钱发经验（同一委托只能结一次）
	for q in quests:
		if str(q["id"]) == id and str(q["state"]) == "active":
			var d: Dictionary = quest_defs.get(id, {})
			var rw: Dictionary = d.get("reward", {})
			money += int(rw.get("money", 0))
			hero["exp"] += int(rw.get("exp", 0))
			guild_rank = clampi(guild_rank + int(rw.get("rank", 0)), 1, 7)
			q["state"] = "done"
			return true
	return false


func quest_left(q: Dictionary) -> int:
	return int(q.get("deadline_turn", 0)) - turn


func active_quests() -> Array:
	var out := []
	for q in quests:
		if str(q["state"]) == "active":
			out.append(q)
	return out


func tick_quests() -> Array:
	## 回合推进后调一次：到期的判失败，返回刚失败的委托名
	var broken := []
	for q in quests:
		if str(q["state"]) != "active":
			continue
		if turn > int(q.get("deadline_turn", 0)):
			q["state"] = "failed"
			flags["quest_failed_" + str(q["id"])] = true
			var d: Dictionary = quest_defs.get(str(q["id"]), {})
			broken.append(str(d.get("name", q["id"])))
	return broken


func line_ok(l: Dictionary) -> bool:
	## 单行条件：lines[] 里可以带 when，条件不满足这行就不出现
	var w: Dictionary = l.get("when", {})
	if w.is_empty():
		return true
	if w.has("flag") and not flags.has(w["flag"]):
		return false
	if w.has("notFlag") and flags.has(w["notFlag"]):
		return false
	if w.has("turnGte") and turn < int(w["turnGte"]):
		return false
	if w.has("moneyGte") and money < int(w["moneyGte"]):
		return false
	if w.has("flagsAny"):
		var any_hit := false
		for f in w["flagsAny"]:
			if flags.has(str(f)):
				any_hit = true
				break
		if not any_hit:
			return false
	if w.has("flagsAll"):
		for f in w["flagsAll"]:
			if not flags.has(str(f)):
				return false
	return true


func add_item(id: String, n: int) -> void:
	for it in bag:
		if it["id"] == id:
			it["n"] = int(it["n"]) + n
			return
	bag.append({"id": id, "n": n})


func save_game(path: String = SAVE_PATH) -> bool:
	var d := {
		"hero": hero, "money": money, "guild_rank": guild_rank, "card_no": card_no,
		"place": place, "turn": turn, "flags": flags, "done_scenes": done_scenes,
		"relations": relations,
		"bag": bag, "party": party, "quests": quests,
		"place_history": place_history,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("存档写不进去：" + path)
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var d = _read_json(path)
	# 老存档迁移：默认值打底，存档只覆盖它有的字段
	var base := default_hero()
	for k in (d.get("hero", {}) as Dictionary):
		base[k] = d["hero"][k]
	hero = base
	if not d.has("relations") or (d.get("relations") as Dictionary).is_empty():
		init_relations()
	if not (d is Dictionary):
		return false
	money = int(d.get("money", 0))
	guild_rank = int(d.get("guild_rank", 1))
	card_no = str(d.get("card_no", "013"))
	place = str(d.get("place", "guild"))
	turn = int(d.get("turn", 0))
	flags = d.get("flags", {})
	done_scenes = d.get("done_scenes", [])
	bag = d.get("bag", [])
	quests = d.get("quests", [])
	place_history = d.get("place_history", {})
	if not (place_history is Dictionary):
		place_history = {}
	party = d.get("party", [])
	if d.has("relations"):
		relations = d["relations"]
	return true


func money_text() -> String:
	var g := money / 10000
	var s := (money % 10000) / 100
	var c := money % 100
	if g > 0:
		return "%d 金 %d 银 %d 铜" % [g, s, c]
	if s > 0:
		return "%d 银 %d 铜" % [s, c]
	return "%d 铜" % c


## 判定：d20 + 属性修正 + 等级加成，返回五档（借参考文档的分档）
func attr_mod(attr: String) -> int:
	var key := {"力": "str", "敏": "dex", "体": "con", "智": "int", "感": "wis", "魅": "cha"}
	var k: String = key.get(attr, "str")
	return int(floor((hero[k] - 10) / 2.0))


func skill_attr(skill_name: String) -> String:
	for sk in skills:
		if str(sk["name"]) == skill_name:
			return str(sk["attr"])
	return ""


func is_trained(skill_name: String) -> bool:
	return skill_name in (hero.get("skills", []) as Array)


func roll_check(attr: String, dc: int, adv: int = 0) -> Dictionary:
	# 传进来的可能是技能名：转成属性，并按受训加值
	var skill_name := ""
	var attr_key := attr
	var skill_mod := 0
	var sa := skill_attr(attr)
	if sa != "":
		skill_name = attr
		attr_key = sa
		if is_trained(skill_name):
			skill_mod = 2
	## 房规五档判定。adv >0 优势，<0 劣势（2d20 取高/取低，不叠加，互相抵消）
	var r1 := randi_range(1, 20)
	var r2 := randi_range(1, 20)
	var roll := r1
	var note := ""
	if adv > 0:
		roll = maxi(r1, r2)
		note = "　（优势 2d20=%d/%d 取高）" % [r1, r2]
	elif adv < 0:
		roll = mini(r1, r2)
		note = "　（劣势 2d20=%d/%d 取低）" % [r1, r2]

	# 修正：属性 + 等级，总修正封顶 +10（房规：避免数值膨胀）
	var mod: int = attr_mod(attr_key) + skill_mod + int((int(hero["level"]) - 1) / 2)
	mod = mini(mod, 10)
	var total: int = roll + mod

	# 五档（房规 §六）
	var tier := "失败"
	if roll == 1 or total <= dc - 10:
		tier = "大失败"
	elif total >= dc + 10 or roll == 20:
		tier = "大成功"
	elif total >= dc + 5:
		tier = "强成功"
	elif total >= dc:
		tier = "成功"

	var label := attr if skill_name == "" else "%s／%s" % [skill_name, attr_key]
	last_check = {
		"attr": attr_key, "skill": skill_name, "dc": dc, "roll": roll, "mod": mod,
		"total": total, "tier": tier, "adv": adv,
		"line": "【判定·%s】d20=%d　修正%+d%s　合计 %d　对 DC %d → %s%s" % [
			label, roll, mod, ("（含受训 +2）" if skill_mod > 0 else ""), total, dc, tier, note],
	}
	return last_check


func roll_attack(ac: int, atk_mod: int = -99, adv: int = 0) -> Dictionary:
	## 房规 §十七/§十九：d20 + 攻击修正 ≥ AC 命中；自然 20 重击；自然 1 自动失手
	var use_mod := atk_mod
	if use_mod == -99:
		use_mod = mini(attr_mod("力") + int((int(hero["level"]) - 1) / 2), 10)
	var r1 := randi_range(1, 20)
	var r2 := randi_range(1, 20)
	var roll := r1
	if adv > 0:
		roll = maxi(r1, r2)
	elif adv < 0:
		roll = mini(r1, r2)
	var total := roll + use_mod
	var kind := "失手"
	if roll == 1:
		kind = "自动失手"
	elif roll == 20:
		kind = "重击"
	elif total >= ac:
		kind = "命中"
	return {
		"roll": roll, "mod": use_mod, "total": total, "ac": ac, "kind": kind,
		"line": "【攻击判定】d20=%d　修正%+d　合计 %d　对 AC %d → %s" % [roll, use_mod, total, ac, kind],
	}


func ac_of(target: Dictionary) -> int:
	## 房规 §十四：AC = 10 + 敏修正 + 护甲 + 盾
	var dex: int = int(target.get("dex", 10))
	var dex_mod: int = int(floor((dex - 10) / 2.0))
	return 10 + dex_mod + int(target.get("armor", 0)) + int(target.get("shield", 0)) + int(target.get("cover", 0))


