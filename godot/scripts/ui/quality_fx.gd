extends RichTextEffect
# Hiệu ứng chữ phẩm chất đệ tử — chữ đứng yên, chỉ đổi màu/độ sáng:
#   sweep = cường độ vệt sáng lướt qua chữ (tốc độ `speed` ký tự/giây, nghỉ giữa hai lượt),
#   spark = cường độ lấp lánh từng chữ (mỗi chữ một nhịp riêng),
#   flash = cường độ chớp cả dòng, mỗi `period` giây một lần,
#   hue   = độ lệch sắc độ (vd -0.06: vàng → cam) chữ trôi qua lại, chậm, lệch pha theo chữ,
#   glow  = viền phát sáng thở: độ đục viền dao động 0,15 → `glow` (cần [outline_size] bên ngoài).
#   len   = số ký tự của dòng (để vệt sáng biết lúc nào hết dòng).
# Dùng: [qfx sweep=0.6 speed=6 spark=0.5 glow=0.9 len=11]chữ[/qfx]

var bbcode := "qfx"


func _process_custom_fx(fx: CharFXTransform) -> bool:
	var t := fx.elapsed_time
	var i := float(fx.relative_index)
	if fx.outline:
		var glow := float(fx.env.get("glow", 0.0))
		if glow > 0.0:
			var b := 0.5 + 0.5 * sin(t * 2.0)
			fx.color.a *= lerpf(0.15, glow, b * b)
		return true
	var hue := float(fx.env.get("hue", 0.0))
	if hue != 0.0:
		var w := 0.5 + 0.5 * sin(t * 0.9 - i * 0.35)
		var c := fx.color
		fx.color = Color.from_hsv(fposmod(c.h + hue * w, 1.0), minf(1.0, c.s + 0.12 * w), c.v, c.a)
	var k := 0.0
	var sweep := float(fx.env.get("sweep", 0.0))
	if sweep > 0.0:
		var span := float(fx.env.get("len", 12.0)) + 10.0 # dài dòng + khoảng nghỉ
		var p := fmod(t * float(fx.env.get("speed", 6.0)), span) - 2.0
		k = maxf(k, pow(clampf(1.0 - absf(i - p) / 2.5, 0.0, 1.0), 2.0) * sweep)
	var spark := float(fx.env.get("spark", 0.0))
	if spark > 0.0:
		var h := fposmod(sin(i * 12.9898 + 1.7) * 43758.5453, 1.0)
		k = maxf(k, pow(maxf(0.0, sin(t * (2.2 + h * 1.6) + h * TAU)), 16.0) * spark)
	var flash := float(fx.env.get("flash", 0.0))
	if flash > 0.0:
		var f := fmod(t, float(fx.env.get("period", 2.5)))
		if f < 0.3:
			k = maxf(k, (1.0 - f / 0.3) * flash)
	if k > 0.0:
		fx.color = fx.color.lerp(Color(1, 1, 0.92, fx.color.a), clampf(k, 0.0, 1.0))
	return true
