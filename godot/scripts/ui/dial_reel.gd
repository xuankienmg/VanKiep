extends Control
## Trống cuộn biểu tượng trong một cung lúc khai quẻ (CHỈ hình ảnh). Kết quả đã có sẵn: dải hình bắt đầu bằng ký hiệu
## đang hiện, kết thúc bằng ký hiệu trúng, quãng đường co giãn cho dừng đúng ô. Demo nhịp: design/demo-quay-banh-rang.html.

const Fx = preload("res://scripts/ui/dial_fx.gd")
const START := 0.15 # giây bắt đầu cuộn (sau nhịp lấy đà của vành)
const SPEED := 15.0 # hình mỗi giây
const END_K := 0.33 # phần tốc độ còn lại lúc chốt
const BRAKE := 0.2 # giây hãm trước khi chốt
const BRAKE_NEAR := 0.55 # suýt trúng: hãm lâu hơn
const STEP_K := 0.8 # khoảng cách hai hình = STEP_K × đường kính cung
const N := 120 # số mốc của bảng quãng đường

var strip: Array = []
var stop_t := 1.0
var pos := 0.0
var vel := 0.0
var _dist := PackedFloat32Array()


func _init(sz: float) -> void:
	size = Vector2(sz, sz)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/fx/shader/dial_reel.gdshader")
	m.set_shader_parameter("center", size / 2.0)
	m.set_shader_parameter("radius", sz / 2.0 - 2.0)
	material = m
	hide()


func _speed(t: float, brake: float) -> float:
	return SPEED * smoothstep(START, START + 0.16, t) * lerpf(1.0, END_K, smoothstep(stop_t - brake, stop_t, t))


func begin(from: String, to: String, syms: Array, stop: float, near: bool) -> void:
	stop_t = stop
	var brake := BRAKE_NEAR if near else BRAKE
	_dist = PackedFloat32Array([0.0])
	for k in N:
		_dist.append(_dist[k] + _speed((k + 0.5) / N * stop, brake) * stop / N)
	var count := maxi(2, roundi(_dist[N]))
	var fit := count / _dist[N]
	for k in N + 1:
		_dist[k] *= fit
	strip = [from]
	for j in range(1, count): # hai hình liền nhau khác nhau, hình áp chót khác kết quả
		var pool := syms.filter(func(s): return s != strip[j - 1] and (j < count - 1 or s != to))
		strip.append(pool[randi() % pool.size()] if not pool.is_empty() else to)
	strip.append(to)
	advance(0.0)
	show()


func advance(t: float) -> void:
	var x := clampf(t / stop_t, 0.0, 1.0) * N
	var a := mini(int(x), N - 1)
	pos = lerpf(_dist[a], _dist[a + 1], x - a)
	vel = (_dist[a + 1] - _dist[a]) * N / stop_t
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var h := size.x * STEP_K
	var smear := vel / 60.0 * h * 0.8 # nhoè theo quãng đi trong một khung 1/60 giây
	for j in range(maxi(0, int(pos) - 1), mini(strip.size(), int(pos) + 3)):
		var p := c + Vector2(0, (pos - j) * h) # hình mới trôi từ trên xuống
		if smear < 1.5:
			Fx.draw_sym(self, strip[j], p, size.x)
			continue
		for m in range(-4, 5):
			Fx.draw_sym(self, strip[j], p + Vector2(0, m * 0.4 * smear), size.x, 0.3 - absf(m) * 0.045)
