extends SceneTree
## Chụp yêu mới trong trận: godot --path godot --resolution 1920x1080 --fixed-fps 60 -s res://tests/elite_shot.gd → user://elite_*.png
## Mỗi ảnh chụp ở khung đầu tiên trạng thái trận khớp điều kiện (không theo số khung cứng).

const YS = preload("res://scripts/yeu_skills.gd")
const TK := {"the": "the.minh_vuong", "kiem": "kiem.luu_tinh", "loi": "loi.tich_ta", "dan": "dan.dai_hoan"}
const LIMIT := 1500 # khung tối đa

var main
var f := 0
var bao: Dictionary
var mau: Dictionary
var loc: Dictionary
var todo: Array = [] # [tên ảnh, điều kiện]


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.run_path = "" # không đụng bản lưu ván thật


func setup() -> void:
	main.run_path = ""
	main.start_run()
	var G = main.G
	for s in ["kiem", "loi", "dan"]:
		var u = G.make_unit(s)
		var sp: Vector2 = G.free_spot()
		u.pos = sp.x
		u.row = sp.y
		G.units.append(u)
	for u in G.units: # chiêu cố định, không choáng: cảnh lần nào cũng giống nhau, không hủy lượt gọi con / lập trận
		u.skills = {}
		u.tk = TK[u.sect]
	G.wave = 16
	main.start_battle()
	var b = main.bview.battle
	b.q.clear()
	for u in b.units:
		u.hp = 1e6
		u.max_hp = 1e6
		u.dmg = 0.1
	loc = b.spawn({"type": "u_minh_loc", "el": "Thủy", "row": 0.0}, 10.0) # hàng trên cùng: xem sừng có bị cắt
	mau = b.spawn({"type": "chu_mau", "el": "Thổ", "row": 1.0}, 10.0)
	bao = b.spawn({"type": "anh_bao", "el": "Mộc", "row": 2.0}, 10.0)
	for e in [loc, mau, bao]:
		e.hp = 1e5
		e.max_hp = 1e5
	loc.cd = 1.2 # lệch nhịp để tơ và lửa không nổ chồng lên nhau
	todo = [
		["thu_minh", func(): return int(bao.leap) == 1 and float(bao.leap_t) < 0.15],
		["bay", func(): return int(bao.leap) == 2 and float(bao.leap_t) < 0.25 and main.bview._rst(bao).fl <= 0.0],
		["dap", func(): return vfx_age("anh_land") > 0.08],
		["sau_lung", func(): return int(bao.leap) == 3 and float(bao.face) > 0.0 and vfx_age("anh_land") > 0.3],
		["song_trao", func(): return atk("anh_bao") > 0.12 and atk("anh_bao") < 0.2],
		["dat_nut", func(): return float(mau.brood_c) > 0.0 and float(mau.brood_c) < 0.35],
		["troi_len", func(): return vfx_age("brood_out") > 0.05],
		["nhen_con", func(): return vfx_age("brood_out") > 0.4],
		["doc_nha", func(): return atk("nhen_con") > 0.1],
		["to_bay", func(): return atk("chu_mau") > 0.12],
		["to_no", func(): return atk("chu_mau") > 0.42],
		["lua_bay", func(): return atk("u_minh_loc") > 0.12],
		["lua_no", func(): return atk("u_minh_loc") > 0.34],
		["bao_tran", func(): return float(loc.array_c) > 0.0 and float(loc.array_c) < 0.4],
		["tran", func(): return loc.array_on and vfx_age("minh_tran") < 0.0 and b.vfx.all(func(v): return not v.has("tran"))],
		["dau", func(): return b.units.any(func(u): return float(u.get("ven_t", 0.0)) > 0.0 and YS.in_array(b, u)) and b.units.any(func(u): return float(u.get("web_t", 0.0)) > 0.0)],
	]


## Tuổi (giây) của vfx kind mới nhất đang phát, −1 nếu không có.
func vfx_age(kind: String) -> float:
	var out := -1.0
	for v in main.bview.battle.vfx:
		if v.kind == kind and not v.new:
			out = float(v.max) - float(v.life)
	return out


## Tuổi vệt đòn thường mới nhất của loài type.
func atk(type: String) -> float:
	var out := -1.0
	for v in main.bview.battle.vfx:
		if v.kind in ["claw", "enemy_bolt"] and not v.new and v.has("ent") and v.ent.type == type:
			out = float(v.max) - float(v.life)
	return out


func snap(name: String) -> void:
	root.get_texture().get_image().save_png("user://elite_%s.png" % name)
	print("  ", name, " t=%.1f" % main.bview.battle.t)


func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		setup()
	if f <= 12:
		return false
	for x in todo.duplicate():
		if x[1].call():
			snap(x[0])
			todo.erase(x)
			break # mỗi khung một ảnh
	if todo.is_empty() and float(loc.hp) > 0.0 and loc.array_on: # cuối cùng: hươu gục, trận vỡ
		loc.hp = 0.0 # bước kế battle tự xử lý chết
		todo = [["tran_vo", func(): return vfx_age("minh_tan") > 0.2]]
	elif (todo.is_empty() and float(loc.hp) <= 0.0) or f > LIMIT:
		print("XONG elite_shot, thiếu: ", todo.map(func(x): return x[0]))
		quit()
	return false
