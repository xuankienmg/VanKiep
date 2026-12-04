extends SceneTree
## Đo sức mạnh bị động theo cấp (Lv1/3/5 — cấp đạt nhờ hợp thành). Chỉ số: số điểm thắng trên lưới hệ số máu yêu (đếm, chịu được kết quả không đơn điệu).
## args: tu vi, tiền tố id (vd "the." hoặc "base"), [dmg]. In ROW id điểm_Lv1 Lv3 Lv5; % = exp(điểm − điểm base) − 1.

const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const VK = preload("res://scripts/data.gd")

const SPOTS := [[5.0, 1.0], [4.0, 0.0], [3.5, 2.0], [3.0, 1.0]]
const SECTS := ["the", "kiem", "loi", "dan"]
var BASE := {6: 40.0, 12: 35.0, 18: 37.0, 24: 22.0}
var MODE := "hp"
const GRID := 18
const LO := 0.5
const HI := 5.0
var PTS := 6


## log hệ số tương đương: log(LO) + số điểm thắng × bước
func team_score(skill_for: Dictionary) -> float:
	var step := log(HI / LO) / float(GRID - 1)
	var tot := 0.0
	for w in BASE:
		var n := 0
		for i in GRID:
			if wins(skill_for, w, BASE[w] * LO * exp(step * i)):
				n += 1
		tot += float(n) * step
	return tot / BASE.size()


func wins(skill_for: Dictionary, w: int, m: float) -> bool:
	if MODE == "hp":
		Battle.ENEMY_HP_MULT = m
	else:
		Battle.ENEMY_HP_MULT = 3.5
		Battle.ENEMY_DMG_MULT = m
	var g = Game.new(7)
	g.units.clear()
	g.wave = w
	for i in 4:
		var u = g.make_unit(SECTS[i])
		u.skills = skill_for.get(SECTS[i], {})
		u.el = "Thổ"
		u.pts = PTS
		u.realm = Game.realm_for(PTS)
		u.pos = SPOTS[i][0]
		u.row = SPOTS[i][1]
		g.units.append(u)
	g.veins = 999
	var b = g.begin_battle()
	b.run_to_end()
	return b.over == "win"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	PTS = int(args[0])
	var pre: String = args[1]
	if args.size() > 2:
		MODE = args[2]
	if MODE == "dmg":
		BASE = {12: 17.86, 18: 6.89, 24: 2.78}
		print("BASE_D ", BASE)
	if pre == "base":
		print("BASE %.4f" % team_score({}))
		quit()
		return
	for id in VK.PASSIVES:
		if not id.begins_with(pre):
			continue
		var p: Dictionary = VK.PASSIVES[id]
		var row := []
		for lv in [1, 3, 5]:
			if p.tier == "truc_co_hanh":
				var acc := 0.0
				for s in SECTS:
					acc += team_score({s: {id: lv}})
				row.append(acc / 4.0)
			else:
				row.append(team_score({p.sect: {id: lv}}))
		print("ROW %s %.4f %.4f %.4f" % [id, row[0], row[1], row[2]])
	quit()
