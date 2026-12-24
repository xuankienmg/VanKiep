## Lịch động tác rảnh lúc xếp quân: ai diễn, khi nào. Không Node, không đụng sim — battle_view gọi tick() mỗi khung rồi
## phát động tác bằng cutout_rig.play_act(). Ngẫu nhiên riêng, chỉ ảnh hưởng hình.
extends RefCounted

const WAIT_MIN := 6.0 # giây nghỉ giữa hai động tác của một người
const WAIT_MAX := 14.0
const FIRST_MIN := 1.5 # lần đầu sau khi ra sân
const MAX_BUSY := 2 # số người diễn cùng lúc trên cả sân
const GAP := 0.8 # hai người không bắt đầu sát nhau

var rng := RandomNumberGenerator.new()
var _wait := {} # id → giây còn phải nghỉ
var _last := {} # id → động tác vừa diễn, để không lặp lại liền
var _gap := 0.0


## ready: id → số động tác của người đang rảnh trên sân; busy: số người đang diễn.
## Trả [id, chỉ số động tác] của người bắt đầu diễn ở khung này, [] nếu không có.
func tick(dt: float, ready: Dictionary, busy: int) -> Array:
	_gap = maxf(0.0, _gap - dt)
	var who := -1
	for id in ready:
		if not _wait.has(id):
			_wait[id] = rng.randf_range(FIRST_MIN, WAIT_MAX)
		_wait[id] = float(_wait[id]) - dt
		# nhiều người cùng tới lượt: người chờ lâu nhất trước
		if int(ready[id]) > 0 and _wait[id] <= 0.0 and (who < 0 or _wait[id] < _wait[who]):
			who = id
	if who < 0 or busy >= MAX_BUSY or _gap > 0.0:
		return []
	_wait[who] = rng.randf_range(WAIT_MIN, WAIT_MAX)
	_gap = GAP
	return [who, pick(who, int(ready[who]))]


## Chọn một động tác, tránh lặp lại động tác vừa diễn.
func pick(id: int, n: int) -> int:
	var i := rng.randi_range(0, n - 1)
	if n > 1 and i == int(_last.get(id, -1)):
		i = (i + 1) % n
	_last[id] = i
	return i


func clear() -> void:
	_wait.clear()
	_last.clear()
	_gap = 0.0
