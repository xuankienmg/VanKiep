extends SceneTree
## Sinh ảnh nét bút "mực viền kim" cho tên bị động trong trận (battle_view.gd, passive_fx.callout).
## Mẫu: design/demo-net-but.html (biến thể C). Chạy:
##   godot --headless --path godot -s res://tools/make_callout_brush.gd
## -> res://assets/fx/callout_brush.png (tất định: seed cố định).

const W := 520
const H := 132
const X0 := 18.0   # mép trái nét
const X1 := 504.0  # chóp đuôi
const INK := Color(0.08, 0.05, 0.025, 0.93)
const GOLD := Color(0.85, 0.64, 0.25, 1.0)


func _init() -> void:
	var edge := FastNoiseLite.new() # mép xơ
	edge.seed = 7
	edge.frequency = 0.045
	edge.fractal_octaves = 3
	var streak := FastNoiseLite.new() # vệt lông bút: kéo dài theo chiều ngang
	streak.seed = 11
	streak.frequency = 1.0
	streak.fractal_octaves = 2
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in W:
		var t := (float(x) - X0) / (X1 - X0)
		if t < 0.0 or t > 1.0:
			continue
		for y in H:
			var c := Color(0, 0, 0, 0)
			# lớp vàng: cùng dáng, lệch xuống, mép ít xơ
			var g := _cover(t, float(y) - 7.0, edge.get_noise_1d(x * 1.0 + 300.0) * 2.5)
			if g > 0.0 and y > 66: # chỉ lộ viền vàng ở mép dưới
				c = Color(GOLD, g)
			# lớp mực: mép xơ + vệt khô (đậm dần về đuôi)
			var top := float(y) < 64.0
			var k := _cover(t, float(y), edge.get_noise_1d(x * 1.0 + (0.0 if top else 900.0)) * 7.0)
			if k > 0.0:
				var s := (streak.get_noise_2d(x * 0.006, y * 0.33) + 1.0) * 0.5
				var dry := lerpf(0.6, 1.15, smoothstep(0.4, 1.0, t)) # cuối nét bút cạn mực
				var a := clampf(2.1 - s * 2.6 * dry, 0.0, 1.0) * k * INK.a
				c = _over(Color(INK, a), c)
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	var path := "res://assets/fx/callout_brush.png"
	img.save_png(path)
	print("đã ghi ", path)
	quit()


## Độ phủ (0..1) của dáng nét tại t (0 = đầu, 1 = chóp đuôi), toạ độ y; n = nhiễu mép (px).
func _cover(t: float, y: float, n: float) -> float:
	var cy := 64.0 + 5.0 * sin(t * PI * 1.2) - 4.0 * t
	var h := 27.0 - 4.0 * t
	if t < 0.05: # đầu tròn, đặt bút
		h *= sqrt(1.0 - pow((0.05 - t) / 0.05, 2.0))
	if t > 0.74: # thu bút: thon dần, vẩy xuống
		var u := (t - 0.74) / 0.26
		h *= 1.0 - pow(u, 1.4)
		cy += 12.0 * u
	h += n
	var d := absf(y - cy)
	return clampf(h - d + 0.5, 0.0, 1.0) # khử răng cưa 1 px


func _over(top: Color, bot: Color) -> Color:
	var a := top.a + bot.a * (1.0 - top.a)
	if a <= 0.0:
		return Color(0, 0, 0, 0)
	var rgb := (Color(top.r, top.g, top.b) * top.a + Color(bot.r, bot.g, bot.b) * bot.a * (1.0 - top.a)) / a
	return Color(rgb.r, rgb.g, rgb.b, a)
