extends SceneTree
## Tách bg_lane.png (1920×800) thành 2 lớp:
##   bg_lane_sky.png    — trời, núi, mây (đục, kín cả khung; chỗ cổng được vá bằng trời phản chiếu)
##   bg_lane_ground.png — mặt sân + cổng tông môn (trong suốt phía trên đường chân trời)
## Chạy: godot --headless --path godot -s res://tools/split_bg_lane.gd

const SRC := "res://assets/backgrounds/bg_lane.png"
const OUT_SKY := "res://assets/backgrounds/bg_lane_sky.png"
const OUT_GROUND := "res://assets/backgrounds/bg_lane_ground.png"
const OUT_MASK := "user://bg_lane_split_mask.png" # ảnh kiểm tra mặt nạ cổng

const HORIZON := 350 # mép sau của sân (px trên ảnh 1920×800)
const FEATHER := 6 # độ mềm của đường chân trời
const GATE_MAX_X := 260 # cổng nằm gọn trong x < 260 (theo brief)
const GATE_GROW := 3 # nới mặt nạ cổng để không sót viền
const MAX_GAP := 8 # khe trời tối đa vẫn coi là bên trong cổng
const DILATE := 6 # nới mặt nạ cổng theo mọi hướng


func _init() -> void:
	# đã có nền nhiều lớp do Codex vẽ (brief §11) → không ghi đè lớp trời/sân của Codex
	if FileAccess.file_exists("res://assets/backgrounds/bg_lane_mountains_mid.png"):
		print("Đã có bg_lane_mountains_mid.png (nền nhiều lớp của Codex) — dừng, không tách đè.")
		quit()
		return
	var src := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	# 1) mặt nạ cổng phía trên chân trời: pixel tối hoặc đậm màu (trời nhạt, ít bão hoà)
	var gate := PackedByteArray()
	gate.resize(w * h)
	for y in HORIZON + FEATHER:
		# cổng bị khung trái cắt, nên mỗi hàng là một khối liền từ mép trái:
		# quét từ trái, dừng ở khoảng trời đầu tiên rộng hơn MAX_GAP (để không ăn sang cây/núi phía sau)
		var first := -1
		var last := -1
		for x in GATE_MAX_X:
			var c := src.get_pixel(x, y)
			if c.get_luminance() < 0.68 or c.s > 0.26:
				if first < 0:
					first = x
				last = x
			elif first >= 0 and x - last > MAX_GAP:
				break
		if last >= 0 and first <= 40:
			for x in mini(last + GATE_GROW + 1, w):
				gate[y * w + x] = 1
	# đầu đao cong (vàng cam, đậm màu) tách khỏi thân mái bởi khe trời: bắt riêng theo độ bão hoà.
	# Cây và núi phía sau đều xám nhạt nên không bị bắt nhầm.
	for y in HORIZON + FEATHER:
		for x in GATE_MAX_X:
			var c := src.get_pixel(x, y)
			if c.s > 0.34 and c.v > 0.35:
				gate[y * w + x] = 1
	# nới mặt nạ theo cả hai chiều (DILATE px) để nuốt viền mái, đầu đao cong và vệt sáng dưới mái
	var grown := gate.duplicate()
	for y in HORIZON + FEATHER:
		for x in GATE_MAX_X + DILATE:
			if gate[y * w + x] == 1:
				continue
			var hit := false
			for dy in range(-DILATE, DILATE + 1):
				var yy := y + dy
				if yy < 0 or yy >= HORIZON + FEATHER:
					continue
				for dx in range(-DILATE, DILATE + 1):
					var xx := x + dx
					if xx >= 0 and xx < w and gate[yy * w + xx] == 1:
						hit = true
						break
				if hit:
					break
			if hit:
				grown[y * w + x] = 1
	gate = grown
	# bỏ đốm lẻ: hàng chỉ có vài pixel mà hai hàng kề không có gì
	for y in range(1, HORIZON + FEATHER - 1):
		var row := 0
		for x in GATE_MAX_X:
			row += gate[y * w + x]
		if row > 0 and row < 6 and gate[(y - 1) * w + 2] == 0 and gate[(y + 1) * w + 2] == 0:
			for x in GATE_MAX_X:
				gate[y * w + x] = 0

	# 2) lớp sân: dưới chân trời đục, mép mềm; cổng giữ nguyên
	var ground := src.duplicate()
	for y in h:
		var a := clampf(float(y - (HORIZON - FEATHER)) / float(FEATHER * 2), 0.0, 1.0)
		for x in w:
			var aa := 1.0 if gate[y * w + x] == 1 else a
			if aa < 1.0:
				var c := src.get_pixel(x, y)
				c.a = aa
				ground.set_pixel(x, y, c)

	# 3) lớp trời: vá chỗ cổng bằng trời phản chiếu qua mép phải của cổng
	var sky := src.duplicate()
	for y in HORIZON + FEATHER:
		var edge := -1
		for x in range(GATE_MAX_X + GATE_GROW, -1, -1):
			if gate[y * w + x] == 1:
				edge = x
				break
		if edge < 0:
			continue
		for x in edge + 1:
			var mx := clampi(2 * (edge + 1) - x, 0, w - 1)
			sky.set_pixel(x, y, src.get_pixel(mx, y))
	# dưới chân trời của lớp trời: kéo dài hàng chân trời xuống để lớp trời kín khung (bị sân che)
	for y in range(HORIZON + FEATHER, h):
		for x in w:
			sky.set_pixel(x, y, sky.get_pixel(x, HORIZON + FEATHER - 1))

	var mask := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			mask.set_pixel(x, y, Color.WHITE if gate[y * w + x] == 1 else Color.BLACK)
	sky.save_png(ProjectSettings.globalize_path(OUT_SKY))
	ground.save_png(ProjectSettings.globalize_path(OUT_GROUND))
	mask.save_png(ProjectSettings.globalize_path(OUT_MASK))
	print("đã tách: ", OUT_SKY, " + ", OUT_GROUND)
	quit()
