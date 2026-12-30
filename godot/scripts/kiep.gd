extends RefCounted
## Luật độ kiếp (spec docs/superpowers/specs/2026-12-30-do-kiep-design.md): hàm static nhận b = Battle, tất định.
## Trạng thái b.kiep = {f, realm, i, end, why, left}; rỗng nếu đợt này không ai độ kiếp.
## end: "" đang độ | "win" | "fail"; why: "bolts" | "early" | "dead" | "lose"; left = số tia chưa giáng lúc chốt.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const EPS := 1e-6
const COL := Color("c79bff")

## Núm, theo cảnh giới sắp lên (2 Kết Đan, 3 Nguyên Anh).
static var TIMES := {2: [4.0, 8.0, 12.0], 3: [4.0, 7.0, 10.0, 13.0, 16.0]}
static var PCT := {2: 0.25, 3: 0.3}
static var SPLASH_R := 0.6
static var SPLASH_K := 0.5


static func setup(b) -> void:
	b.kiep = {}
	for f in b.units:
		if f.u.get("kiep", false):
			b.kiep = {"f": f, "realm": int(f.u.realm) + 1, "i": 0, "end": "", "why": "", "left": 0}
			return


static func active(b) -> bool:
	return not b.kiep.is_empty() and b.kiep.end == ""


static func times(b) -> Array:
	return TIMES[b.kiep.realm]


## Giáng tia tới giờ. Gọi sau lượt đánh, trước khi xét ai ngã.
static func tick(b) -> void:
	if not active(b) or not b.kiep.f.alive:
		return
	while b.kiep.i < times(b).size() and b.t + EPS >= float(times(b)[b.kiep.i]):
		b.kiep.i += 1
		_strike(b)


static func _strike(b) -> void:
	var f = b.kiep.f
	var pct: float = PCT[b.kiep.realm]
	for o in b.units:
		if o.alive and o != f and b.dist(o, f) <= SPLASH_R + EPS:
			_hurt(b, o, float(o.max_hp) * pct * SPLASH_K)
	_hurt(b, f, float(f.max_hp) * pct)


## Không né, không hồi chiêu khi mất máu, không phản đòn; miễn thương, giảm sát thương và khiên vẫn tính.
static func _hurt(b, tgt, d: float) -> void:
	var tone: String = VK.sect_tone("loi")
	tgt.hit_t = 0.15
	if float(tgt.inv_t) > 0.0:
		b.add_fx(tgt.pos, Txt.t("fx.immune"), COL, 0.0, false, true, tgt.row)
		b.react(tgt, "armor", tone)
		return
	d *= 1.0 - float(tgt.get("relic_dr", 0)) / 100.0
	d = PassiveFx.mitigate(b, tgt, d)[0]
	if d <= 0.0:
		b.react(tgt, "armor", tone)
		return
	tgt.hp -= d
	b.add_fx(tgt.pos, b.dmg_text(d), COL, 0.0, tgt == b.kiep.f, true, tgt.row)
	b.react(tgt, "hit", tone, tgt == b.kiep.f)


## Chốt kết quả một lần. Gọi cuối bước, sau mọi hồi sinh và sau khi biết trận kết thúc chưa.
static func settle(b) -> void:
	if not active(b):
		return
	var left: int = times(b).size() - int(b.kiep.i)
	if not b.kiep.f.alive:
		_finish(b, "fail", "dead", left)
	elif left <= 0:
		_finish(b, "win", "bolts", 0)
	elif b.over == "win":
		_finish(b, "win", "early", left)
	elif b.over == "lose":
		_finish(b, "fail", "lose", left)


static func _finish(b, end: String, why: String, left: int) -> void:
	b.kiep.end = end
	b.kiep.why = why
	b.kiep.left = left
	b.note(log_text(b))


static func log_text(b) -> String:
	return Txt.t("log.kiep_" + String(b.kiep.end), {"sect": VK.sect_name(b.kiep.f.sect), "realm": VK.realm_name(b.kiep.realm)})
