extends SceneTree
## Demo 27 tuyệt kĩ chủ động: godot --path godot --resolution 1920x1080 -s res://tests/tk_demo.gd
## Mỗi chiêu một trận nhỏ dựng tay (~4 giây): người ra chiêu Lv1 + đồng đội phụ khi chiêu nhắm đồng đội, 3–5 yêu đặt sẵn
## cho chiêu trúng rõ. Chỉ là cảnh trình diễn: yêu rất trâu, gần như không gây sát thương, đi chậm — không đổi luật game.
## VK_DEMO_CAPTURE=1: lưu khung (~0,1 giây thật/khung, cắt đúng phần sân) vào user://tk_demo/<NN>_<id>/f_###.png
## (%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\tk_demo\).
## VK_DEMO_ONLY=9,2: chỉ diễn các cảnh này (số thứ tự 1-based trong SCENES), theo thứ tự đã cho.
## VK_DEMO_QUICK=1: chỉ kiểm tra 2 giây mở đầu mỗi cảnh (boss: 5 giây).
## VK_DEMO_SPEED=4: tốc trận (mặc định 1). Mỗi cảnh in thời gian trận đứng hình (giây thật) và thời gian chạy chậm chờ đòn.

const VK = preload("res://scripts/data.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")

const CAST_AT := 0.3 # giây trận: người ra chiêu dùng tuyệt kĩ ngay sau khi vào trận
const SEG_T := 5.0 # giây thật mỗi chiêu (gồm ~1,5–2 s trận đứng hình lúc trình diễn tuyệt kĩ)
const SEG_T_ZONE := 6.0 # chiêu có vùng / hiệu ứng kéo dài
const CAP_EVERY := 0.1
const ENEMY_HP := 5000.0
const ENEMY_DMG := 0.3
const ENEMY_SP_K := 0.35
## Phần sân cắt ra (toạ độ bview 900×380): cổng → giữa sân, từ trên đầu người tới mép đất — nơi mọi cảnh diễn ra.
const CROP := Rect2(20, 90, 580, 290)
const SECT_NAME := {"the": "Thể tu", "kiem": "Kiếm tu", "loi": "Lôi phù sư", "dan": "Đan sư", "thu": "Ngự Thú sư", "tran": "Trận sư", "khoi": "Khôi lỗi sư"}

## Mỗi cảnh: id chiêu, hành người ra chiêu, chỗ đứng [pos, độ sâu], đồng đội [môn, hành, pos, độ sâu, phần máu],
## yêu [loại, hành, pos, độ sâu] (máu ×hp_k nếu có phần tử thứ 5).
const SCENES := [
	{"id": "the.su_tu_hong", "el": "Hỏa", "at": [2.0, 1.0], "allies": [],
		"enemies": [["lang", "Mộc", 3.1, 1.0], ["lang", "Thủy", 3.2, 0.2], ["lang", "Kim", 3.2, 1.8], ["ho", "Mộc", 3.7, 1.0]]},
	{"id": "the.minh_vuong", "el": "Thổ", "at": [2.4, 1.0], "allies": [["dan", "Mộc", 1.1, 1.0, 1.0]], "t": SEG_T_ZONE,
		"enemies": [["lang", "Thủy", 3.5, 0.5], ["lang", "Kim", 3.5, 1.5], ["ho", "Mộc", 4.2, 1.0], ["quy", "Thủy", 4.5, 0.3]]},
	{"id": "the.khang_long", "el": "Thủy", "at": [1.0, 1.0], "allies": [],
		"enemies": [["lang", "Hỏa", 3.7, 1.0], ["quy", "Kim", 4.5, 1.0], ["lang", "Mộc", 4.2, 0.2], ["lang", "Thổ", 4.2, 1.8]]},
	{"id": "kiem.luu_tinh", "el": "Kim", "at": [1.0, 1.0], "allies": [],
		"enemies": [["lang", "Mộc", 4.3, 1.0], ["ho", "Thủy", 5.0, 0.3], ["quy", "Thổ", 5.3, 1.7], ["lang", "Hỏa", 5.8, 1.0]]},
	{"id": "kiem.dai_canh", "el": "Kim", "at": [2.8, 1.0], "allies": [], "t": SEG_T_ZONE,
		"enemies": [["lang", "Mộc", 4.2, 1.0], ["lang", "Thủy", 4.8, 1.0], ["ho", "Hỏa", 4.5, 0.3], ["ho", "Thổ", 4.5, 1.7], ["quy", "Mộc", 5.1, 0.6]]},
	{"id": "kiem.luc_mach", "el": "Thủy", "at": [1.4, 1.0], "allies": [],
		"enemies": [["lang", "Hỏa", 4.4, 1.0], ["lang", "Mộc", 5.1, 1.0], ["ho", "Kim", 4.9, 0.3], ["quy", "Thổ", 4.9, 1.7]]},
	{"id": "loi.tich_ta", "el": "Kim", "at": [2.0, 1.0], "allies": [],
		"enemies": [["lang", "Mộc", 4.0, 1.0], ["ho", "Thủy", 4.3, 0.3], ["lang", "Thổ", 4.3, 1.7], ["quy", "Hỏa", 4.8, 1.0]]},
	{"id": "loi.loi_tran", "el": "Thủy", "at": [2.0, 1.0], "allies": [], "t": SEG_T_ZONE,
		"enemies": [["lang", "Mộc", 4.0, 1.0], ["lang", "Kim", 4.6, 1.0], ["ho", "Thổ", 4.3, 0.4], ["ho", "Hỏa", 4.3, 1.6]]},
	{"id": "loi.ngu_loi", "el": "Hỏa", "at": [2.0, 1.0], "allies": [],
		"enemies": [["quy", "Kim", 4.3, 1.0, 1.3], ["lang", "Mộc", 4.6, 0.3], ["lang", "Thủy", 4.6, 1.7], ["ho", "Thổ", 5.1, 1.0]]},
	{"id": "dan.dai_hoan", "el": "Kim", "at": [1.4, 1.0], "t": SEG_T_ZONE,
		"allies": [["kiem", "Kim", 2.1, 0.3, 1.0], ["the", "Thổ", 2.8, 1.0, 1.0], ["loi", "Thủy", 2.1, 1.7, 1.0]],
		"enemies": [["lang", "Mộc", 4.3, 1.0], ["ho", "Thủy", 4.6, 0.3], ["quy", "Hỏa", 4.6, 1.7]]},
	# tâm trận = đồng đội đầu tiên (theo độ sâu) có đông người quanh nhất: Kiếm tu ở giữa cụm, trận bán kính 2,5 lọt khung
	{"id": "dan.tu_linh", "el": "Mộc", "at": [2.9, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 3.8, 1.0, 0.4], ["kiem", "Kim", 3.2, 0.2, 0.45], ["loi", "Thủy", 3.2, 1.8, 0.5]],
		"enemies": [["lang", "Hỏa", 5.3, 1.0], ["ho", "Kim", 5.7, 0.4], ["lang", "Thổ", 5.7, 1.6]]},
	{"id": "dan.nhuyen_can", "el": "Mộc", "at": [2.0, 1.0], "allies": [], "t": SEG_T_ZONE,
		"enemies": [["lang", "Thủy", 4.0, 1.0], ["lang", "Kim", 4.6, 1.0], ["ho", "Hỏa", 4.3, 0.4], ["ho", "Thổ", 4.3, 1.6], ["quy", "Mộc", 4.9, 0.8]]},
	# Cảnh phụ (chỉ chạy khi VK_DEMO_ONLY gọi tới): hai đệ tử cùng chiêu ra tay cùng lúc — mỗi người phải có cảnh riêng.
	# Đồng đội có phần tử thứ 6 = id tuyệt kĩ thì cũng dùng chiêu đó ngay lúc CAST_AT.
	{"id": "the.su_tu_hong", "el": "Hỏa", "at": [2.0, 0.3], "extra": true, "t": SEG_T_ZONE,
		"allies": [["the", "Thủy", 2.0, 1.7, 1.0, "the.su_tu_hong"]],
		"enemies": [["lang", "Mộc", 3.1, 0.2], ["lang", "Kim", 3.1, 1.8], ["ho", "Mộc", 3.6, 1.0]]},
	{"id": "kiem.luc_mach", "el": "Thủy", "at": [1.4, 0.3], "extra": true, "t": SEG_T_ZONE,
		"allies": [["kiem", "Hỏa", 1.4, 1.7, 1.0, "kiem.luc_mach"]],
		"enemies": [["lang", "Hỏa", 4.4, 0.3], ["lang", "Mộc", 4.4, 1.7], ["quy", "Thổ", 5.0, 1.0]]},
	# Chiêu ra trong lúc chiêu trước đang trình diễn (phần tử thứ 7 = giây trận ra chiêu): Ngự Lôi tụ lôi (trận chạy chậm)
	# thì Sư Tử Hống ra tay; Lục Mạch đang bắn thì Lục Mạch thứ hai ra tay. Mỗi chiêu phải có đủ cảnh.
	{"id": "loi.ngu_loi", "el": "Hỏa", "at": [1.6, 0.3], "extra": true, "t": 8.0,
		"allies": [["the", "Thổ", 2.4, 1.7, 1.0, "the.su_tu_hong", 0.6]],
		"enemies": [["quy", "Kim", 4.3, 0.3, 1.3], ["lang", "Mộc", 3.4, 1.7], ["lang", "Thủy", 3.5, 1.0]]},
	{"id": "kiem.luc_mach", "el": "Thủy", "at": [1.4, 0.3], "extra": true, "t": 8.0,
		"allies": [["kiem", "Hỏa", 1.4, 1.7, 1.0, "kiem.luc_mach", 0.5]],
		"enemies": [["lang", "Hỏa", 4.4, 0.3], ["lang", "Mộc", 4.4, 1.7], ["quy", "Thổ", 5.0, 1.0]]},
	{"id": "thu.thu_hong", "el": "Kim", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "thu.linh_khe", "el": "Mộc", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "thu.ho_anh", "el": "Thủy", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "tran.phong_an", "el": "Hỏa", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "tran.cam_lo", "el": "Thổ", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "tran.huyen_mon", "el": "Kim", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "khoi.thien_ti", "el": "Mộc", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "khoi.lien_no", "el": "Thủy", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "khoi.co_quan", "el": "Hỏa", "at": [2.2, 1.0], "t": SEG_T_ZONE,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "dan.tu_linh", "extra": true, "el": "Mộc", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7], ["kiem", "Kim", 2.9, 1.6, 0.7]],
		"enemies": [["lang_vuong", "Thổ", 3.9, 1.0], ["lang", "Kim", 4.3, 0.3], ["ho", "Hỏa", 4.5, 1.8]]},
	{"id": "loi.tich_ta", "extra": true, "el": "Mộc", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7], ["kiem", "Kim", 2.9, 1.6, 0.7]],
		"enemies": [["ho_vuong", "Thổ", 3.9, 1.0], ["lang", "Kim", 4.3, 0.3], ["ho", "Hỏa", 4.5, 1.8]]},
	{"id": "dan.nhuyen_can", "extra": true, "el": "Mộc", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7], ["kiem", "Kim", 2.9, 1.6, 0.7]],
		"enemies": [["huyen_quy", "Thổ", 3.9, 1.0], ["lang", "Kim", 4.3, 0.3], ["ho", "Hỏa", 4.5, 1.8]]},
	{"id": "khoi.khien_hon", "el": "Mộc", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "thu.an_hon", "el": "Thủy", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7], ["kiem", "Kim", 2.9, 1.6, 0.7]],
		"enemies": [["lang_vuong", "Thổ", 3.9, 1.0], ["lang", "Kim", 4.3, 0.3], ["ho", "Hỏa", 4.5, 1.8]]},
	# cast: giây trận ra chiêu; hoa: bản Hoá; lethal: giây có đòn chí tử lên người mang rối; bite: giây yêu đầu còn 6 máu.
	{"id": "khoi.the_menh", "el": "Mộc", "at": [2.0, 1.0], "t": 8.0, "cast": 1.3, "lethal": 2.8,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.3], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0]]},
	{"id": "khoi.bao_liet", "el": "Hỏa", "at": [1.6, 1.0], "t": 8.0, "cast": 1.3, "hoa": true,
		"allies": [["the", "Thổ", 2.4, 0.2, 0.5]],
		"enemies": [["lang", "Hỏa", 4.0, 0.6], ["ho", "Mộc", 4.2, 1.4], ["quy", "Thổ", 4.5, 1.0], ["lang", "Kim", 5.4, 0.3]]},
	{"id": "thu.hop_nhat", "el": "Thủy", "at": [2.2, 1.0], "t": 10.0, "cast": 1.3, "hoa": true,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7]],
		"enemies": [["lang", "Kim", 3.9, 1.0], ["ho", "Hỏa", 4.5, 1.8]]},
	{"id": "thu.phe_linh", "el": "Thủy", "at": [2.2, 1.0], "t": 8.0, "cast": 1.3, "bite": 1.2,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7]],
		"enemies": [["lang", "Kim", 3.6, 1.0], ["ho", "Hỏa", 4.4, 1.8], ["quy", "Thổ", 4.6, 0.4]]},
]

var main
var f := 0
var idx := -1
var seg_t := 0.0
var cap_t := 0.0
var cap_n := 0
var quick := OS.get_environment("VK_DEMO_QUICK") == "1"
var serial_before := 0
var staged := false # đã dàn cảnh lethal / bite
var capture := OS.get_environment("VK_DEMO_CAPTURE") == "1"
var title: Label
var order: Array = [] # chỉ số cảnh sẽ diễn (VK_DEMO_ONLY), mặc định mọi cảnh
var oi := 0
var layer: CanvasLayer
var demo_speed := float(OS.get_environment("VK_DEMO_SPEED")) if OS.get_environment("VK_DEMO_SPEED").is_valid_float() else 1.0
var frz_t := 0.0 # giây thật trận đứng hình (bview._slow = 0) trong cảnh
var slow_t := 0.0 # giây thật trận chạy chậm chờ đòn (0 < _slow < 1)


func _initialize() -> void:
	if OS.get_environment("VK_DEMO_NO_FREEZE") == "1":
		preload("res://scripts/play_ui.gd").TK_FREEZE_BUDGET = 0.0
	for t in OS.get_environment("VK_DEMO_ONLY").split(",", false):
		if t.strip_edges().is_valid_int() and int(t) >= 1 and int(t) <= SCENES.size():
			order.append(int(t) - 1)
	if order.is_empty():
		for i in SCENES.size():
			if not SCENES[i].get("extra", false):
				order.append(i)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	layer = CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	title.add_theme_constant_override("outline_size", 10)
	title.visible = false
	layer.add_child(title)


func _process(delta: float) -> bool:
	f += 1
	if f == 5:
		main.start_run()
		if main.theme != null:
			title.theme = main.theme
		return false
	if f < 15:
		return false
	if idx < 0:
		_start(order[0])
		return false
	seg_t += delta
	if main.bview._slow <= 0.0:
		frz_t += delta
	elif main.bview._slow < 1.0:
		slow_t += delta
	var sim = main.bview.battle
	var cfg: Dictionary = SCENES[idx]
	if sim != null and cfg.has("lethal") and not staged and sim.t >= float(cfg.lethal):
		staged = true
		for x in sim.units:
			if float(x.tm_t) > 0.0:
				sim.hit(sim.enemies[0], x, float(x.max_hp))
	if sim != null and cfg.has("bite") and not staged and sim.t >= float(cfg.bite):
		staged = true
		sim.enemies[0].hp = 6.0
	main.field_btns.visible = false # nút tốc độ / Vào trận che sân
	var fr := _crop_rect()
	title.position = fr.position + Vector2(16, 10)
	if capture:
		cap_t += delta
		if cap_t >= CAP_EVERY:
			cap_t = fmod(cap_t, CAP_EVERY)
			_snap(fr)
	var duration := float(SCENES[idx].get("t", SEG_T)) * maxf(0.55, 1.0 / sqrt(demo_speed))
	if quick:
		duration = minf(duration, 5.0 if idx >= 25 else 2.0)
	if seg_t >= duration:
		for scene in main.bview._tk_live:
			if scene.id == "kiem.luc_mach" and scene.wait == "beams" and not main.bview.battle.zones.any(func(z): return z.kind == "beams" and is_same(z.src, scene.u)):
				push_error("Lục Mạch còn chờ sau khi hết tia: %s" % SCENES[idx].id)
		if main.bview._tk_serial <= serial_before:
			push_error("Không thi triển: %s" % SCENES[idx].id)
		print("tk_demo:   đứng hình %.2fs · chạy chậm chờ đòn %.2fs (tốc %s×)" % [frz_t, slow_t, demo_speed])
		if capture: # thời gian thật của cảnh: dựng GIF đúng nhịp dù máy chụp chậm hơn CAP_EVERY
			var fi := FileAccess.open("%s/info.txt" % _dir(idx), FileAccess.WRITE)
			fi.store_string("%.3f %d\n" % [seg_t, cap_n])
		oi += 1
		if oi >= order.size():
			print("tk_demo: xong %d chiêu" % order.size())
			main.bview._hl_reset()
			main.queue_free()
			return true
		_start(order[oi])
	return false


## Khung cắt theo toạ độ viewport: CROP của sân, giới hạn trong phần sân nhìn thấy.
func _crop_rect() -> Rect2:
	var r: Rect2 = main.bview.get_global_transform() * CROP
	return r.intersection(main.field_wrap.get_global_rect())


func _dir(i: int) -> String:
	return "user://tk_demo/%02d_%s" % [i + 1, SCENES[i].id]


func _snap(fr: Rect2) -> void:
	var img: Image = root.get_texture().get_image()
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var r := Rect2i(Vector2i(fr.position * k), Vector2i(fr.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png("%s/f_%03d.png" % [_dir(idx), cap_n])
	cap_n += 1


func _unit(G, sect: String, el: String, tk: String, pos: float, row: float) -> Dictionary:
	var u: Dictionary = G.make_unit(sect)
	u.el = el
	u.pts = 2
	u.skills = {} # không bị động: chỉ thấy tuyệt kĩ
	u.tk = tk
	u.pos = pos
	u.row = row
	return u


func _start(i: int) -> void:
	idx = i
	seg_t = 0.0
	frz_t = 0.0
	slow_t = 0.0
	cap_t = 0.0
	cap_n = 0
	var sc: Dictionary = SCENES[i]
	var id := String(sc.id)
	var a: Dictionary = VK.ACTIVES[id]
	var G = main.G
	G.units.clear()
	var caster := _unit(G, String(a.sect), String(sc.el), id, float(sc.at[0]), float(sc.at[1]))
	G.units.append(caster)
	caster.tk_hoa = bool(sc.get("hoa", false))
	staged = false
	var hp_k := {}
	var twins := {}
	for al in sc.allies:
		var o := _unit(G, String(al[0]), String(al[1]), String(al[5]) if al.size() > 5 else "", float(al[2]), float(al[3]))
		if al.size() > 5:
			twins[o.id] = float(al[6]) if al.size() > 6 else CAST_AT
		else:
			o.erase("tk")
		G.units.append(o)
		hp_k[o.id] = float(al[4])
	G.sel = -1
	G.wave = 5
	G.phase = "battle"
	var b = Battle.new(G)
	G.cur_battle = weakref(b)
	b.q.clear() # không ra yêu theo đợt: yêu đặt tay bên dưới
	for en in sc.enemies:
		var e: Dictionary = b.spawn({"type": en[0], "el": en[1], "row": float(en[3])}, float(en[2]))
		e.hp = ENEMY_HP * (float(en[4]) if en.size() > 4 else 1.0)
		e.max_hp = e.hp
		e.dmg = ENEMY_DMG
		e.sp = float(e.sp) * ENEMY_SP_K
		if e.boss:
			e.hp = e.max_hp * 0.25
			e.s2_t = 0.8
			e.s3_t = 3.0
	for fu in b.units:
		fu.act_next = float(sc.get("cast", CAST_AT)) if fu.u.id == caster.id else float(twins.get(fu.u.id, 999.0)) # chỉ người ra chiêu (và đồng đội cùng chiêu ở cảnh phụ) dùng tuyệt kĩ
		fu.hp = float(fu.max_hp) * float(hp_k.get(fu.u.id, 1.0))
	main.bview.speed = demo_speed
	main.bview.start(b)
	serial_before = main.bview._tk_serial
	main.bview.banner_t = 0.0 # bỏ biểu ngữ "ĐỢT N"
	main.render_play()
	title.text = "%d/%d · %s (%s)" % [i + 1, SCENES.size(), VK.skill_name(id), SECT_NAME[a.sect]]
	title.visible = not capture
	if capture:
		DirAccess.make_dir_recursive_absolute(_dir(i))
		for fn in DirAccess.get_files_at(_dir(i)): # xoá khung cũ của lần chạy trước
			DirAccess.remove_absolute("%s/%s" % [_dir(i), fn])
	print("tk_demo: %s" % title.text)
