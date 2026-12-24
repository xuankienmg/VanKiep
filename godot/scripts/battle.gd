extends RefCounted
## Mô phỏng một đợt trên một sơn môn, bước 0,1 giây. Tất định (không dùng ngẫu nhiên).
## Autobattle: đệ tử và yêu cùng lao vào nhau. Mỗi bên nhắm kẻ địch gần nhất, chạy tới khi vào tầm đánh rồi đánh.
## Chỉ số chính: máu, công, tốc đánh (đòn/giây), tầm đánh (đo thẳng theo cả vị trí lẫn độ sâu).
## Thua khi cả đội gục (hoặc hết giờ): mất 1 máu cho mỗi yêu còn sống / chưa xuất hiện, boss tính BOSS_LOSS.
## Thứ tự mỗi bước: yêu xuất hiện → di chuyển → đánh & thần thông (boss: chiêu 2 thay đánh thường, Huyết Lang Quang) → chiêu 3 boss → hồi máu → hồi sinh → kiểm tra kết thúc.
## Máu/công yêu = chỉ số gốc × ENEMY_*_MULT × VK.wave_scale(đợt) (cả yêu do boss triệu); boss nhân thêm BOSS_*_MULT.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Passives = preload("res://scripts/passives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const Actives = preload("res://scripts/actives.gd")
const DT := 0.1
const ROW_CYCLE := [1, 0, 2]
static var ENEMY_HP_MULT := 3.8 # chỉnh thử cân bằng (2026-12-05: 3,5 → 3,25; 2026-12-08: 3,25 → 3,6 → 4,0; 2026-12-11: 4,0 → 4,2; 2026-12-21: 4,2 → 3,8)
static var ENEMY_DMG_MULT := 1.2 # 2026-12-08: 1 → 1,1 → 1,2; 2026-12-11: 1,2 → 1,26; 2026-12-21: 1,26 → 1,15; 2026-12-23: 1,15 → 1,2
## Hệ số riêng cho boss (nhân thêm sau ENEMY_*_MULT): boss không được nhân số lượng theo đợt nên tụt sau yêu thường.
static var BOSS_HP_MULT := 2.2 # 2026-12-07: 1 → 2; 2026-12-08: 2 → 2,2
static var BOSS_DMG_MULT := 1.65 # 2026-12-07: 1 → 1,5; 2026-12-08: 1,5 → 1,65
## Nhịp ra yêu: mỗi nhóm thả SPAWN_PACK con cùng lúc (rải 3 hàng), cách nhau SPAWN_EVERY giây.
## 2026-12-07: 1 con/1 s → 3 con/1,5 s (2 con/giây mỗi nhóm, ra thành từng đợt dồn).
static var SPAWN_PACK := 3
static var SPAWN_EVERY := 1.5
## Nhóm pha 1 trong VK.WAVES ra sau khi con cuối của pha 0 xuất hiện PHASE_GAP giây (2026-12-11).
static var PHASE_GAP := 2.0
## Nhịp ra theo vai trò (VK.enemy_role), giây kể từ đầu pha: tường khiên mở màn, cận chiến theo sau, Yêu Vu nấp sau tường,
## Bạo Thi vào lúc xáp lá cà, yêu nhanh + boss ập vào khi đội đã vướng trận, Hắc Nha tới sau cùng (2026-12-21).
## Mỗi pha dời cả lịch cho vai trò sớm nhất có mặt ra ở giây 0 (pha chỉ có yêu nhanh thì vẫn ra ngay).
static var ROLE_DELAY := {"khien": 0.0, "chu_luc": 0.8, "ho_tro": 1.5, "bao": 2.0, "nhanh": 2.5, "boss": 2.5, "rinh": 3.0}
## Vai trò đứng hàng giữa (được che hai bên); vai trò khác rải đều 3 hàng theo ROW_CYCLE trong từng nhóm.
const ROLE_MID := ["ho_tro", "boss"]
## Hồi chiêu nền giữa hai nhịp hồi máu của Đan sư (giây, ở tốc đánh 1,0). Tốc đánh / Hồi Xuân Đan / aura chia nhỏ mức này.
## 2026-12-07: trước là 1/tốc đánh (~1 s) → 2 s.
static var HEAL_CD := 2.0
## Bật tuyệt kĩ chủ động (Actives). Test đo bị động / số liệu cũ tắt để khỏi lệch (passive_test).
static var TK_ON := true
## Luật chung (2026-12-21): đệ tử mất máu thì hồi tuyệt kĩ giảm HURT_CDR giây cho mỗi 100% máu tối đa đã mất
## (mất 10% máu → −0,4 s), qua Actives.cdr (sàn TK_CD_FLOOR). Cộng thêm với Hộ Pháp Kim Thân. 0 = tắt. Núm cân bằng.
static var HURT_CDR := 4.0
const EPS := 1e-6
const C_GOOD := Color(0.37, 0.78, 0.48)
const C_BAD := Color(0.95, 0.45, 0.4)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_LEAK := Color(1.0, 0.5, 0.38)
const C_HEAL := Color(0.45, 1.0, 0.6)
# Màu số nổi thống nhất theo loại: sát thương trắng (C_DMG), hồi máu xanh lá (C_HEAL), bạo kích đỏ (C_CRIT).
const C_DMG := Color(1.0, 1.0, 1.0)
const C_CRIT := Color(1.0, 0.27, 0.22)

var g # game
var m: Dictionary
var n := 0
var t := 0.0
var units: Array = []
var enemies: Array = []
var q: Array = []
var ord := 0
var veins_lost := 0
var survivors := 0 # số yêu còn sống/chưa ra khi thua trận
## Thống kê: id đệ tử → sát thương thực gây cho yêu trong trận này (chỉ ghi, không ảnh hưởng diễn biến).
var dmg_by := {}
## Vùng / hàng đợi tuyệt kĩ đang hiệu lực (Actives.tick chạy mỗi bước).
var zones: Array = []
var link_next := 1.0 # nhịp sét nối Cửu Thiên Lôi Ngục kế tiếp (PassiveFx.links)
const TIME_LIMIT := 90.0 # quá giờ mà chưa diệt hết yêu thì tính thua
const SEP := 0.45 # khoảng cách tối thiểu giữa hai người cùng phe (tránh chồng lên nhau)
## Khoảng cách tối thiểu yêu ↔ đệ tử, đo theo màn hình: độ sâu nhân GAP_DEPTH_K (1 độ sâu chỉ ~27 px, 1 vị trí ~76 px, sprite cao ~60 px: lệch sâu che gần như không tách hình)
## để yêu không đứng chồng che hình đệ tử. Yêu to (boss) khai "gap" riêng trong VK.ENEMY; phần dư so với UNIT_GAP
## là "body" (bán kính thân): tầm đánh của yêu cộng thêm body, đệ tử đánh/tiếp cận yêu tính tới mép thân (trừ body).
const UNIT_GAP := 0.6
const GAP_DEPTH_K := 0.2
## Trần dịch chuyển mỗi bước của keep_gap: yêu bị đẩy dần ra khỏi thân đệ tử, không bao giờ "nhảy" (boss to từng bị đẩy
## xuyên cả hàng đệ tử). Lớn hơn bước đi nhanh nhất của yêu (sp 2,5 × DT) để vẫn chặn được yêu đang lao vào.
## sim_test "Vị trí yêu không nhảy" giữ bất biến này.
const KEEP_GAP_STEP := 0.3
## Trần tổng dịch chuyển mỗi bước của separate (đẩy tách người cùng phe), cùng lí do.
const SEP_STEP := 0.2
## ── Boss: 3 chiêu ── (1) đánh thường cào/cắn; (2) chiêu hồi chiêu mạnh hơn đánh thường ("s2" trong VK.ENEMY);
## (3) chiêu riêng chỉ dùng khi còn ≤ BOSS_LOW máu, có hồi chiêu, lần đầu ngay khi tụt xuống ("skill").
## Chiêu 2 thay một lượt đánh thường khi đã hồi và có đệ tử trong tầm; lần đầu sau S2_FIRST giây kể từ khi boss ra.
## area "target": trúng mục tiêu + mọi đệ tử cách mục tiêu ≤ r; "self": mọi đệ tử cách mép thân boss ≤ r;
## "front": mọi đệ tử phía trước boss (pos ≤ boss), cách mép thân ≤ r theo chiều ngang, mọi độ sâu.
## windup: số giây đứng tụ lực trước khi đòn ra (đứng yên, không đánh; choáng thì dừng đếm) — hồi chiêu tính từ lúc bắt đầu.
## show: thời lượng vfx cho lớp vẽ (giây, theo demo output/tuyet-ky-boss-phoi-hop-v4 và huyen-quy-dia-chan-pixelfx-v2).
const S2_FIRST := 3.0
const S2 := {
	"huyet_trao": {"cd": 5.0, "mult": 2.5, "r": 0.8, "area": "target", "show": 1.33}, # Lang Vương
	"vi_phong": {"cd": 5.0, "mult": 1.6, "r": 1.5, "area": "self", "show": 1.23}, # Hồ Vương
	# Huyền Quy nhấc mình rồi dậm: vết nứt toả khắp sân phía trước (demo output/huyen-quy-dia-chan-pixelfx-v2)
	"dia_chan": {"cd": 6.0, "mult": 1.8, "r": 6.5, "area": "front", "windup": 0.7, "show": 2.6}, # Huyền Quy
}
const BOSS_LOW := 0.5
## Chiêu 3 Hồ Vương — Cửu Vĩ Hiệu Lệnh: mỗi SUMMON_EVERY giây đứng hú HOWL_WINDUP giây (đứng yên, không đánh) rồi 9 hồ con
## lao vào từ cuối sân (SUMMON_POS), chia 3 hàng (demo output/tuyet-ky-boss-phoi-hop-v4). Huyền Quy — Huyền Giáp: giảm SHELL_CUT
## sát thương nhận trong SHELL_DUR giây, hồi SHELL_EVERY giây.
const SUMMON_EVERY := 6.0
const HOWL_WINDUP := 0.7
const HOWL_SHOW := 1.8 # lớp vẽ: dáng hú + sóng âm kéo dài ngần này giây
const SUMMON_POS := 10.0
## Hồ con = SUMMON_MULT × mọi chỉ số Phong Hồ thường cùng đợt (máu, công, tốc chạy, tốc đánh, tầm). 2026-12-11: 0,5 → 1,0.
static var SUMMON_MULT := 1.0
const SHELL_CUT := 0.6
const SHELL_DUR := 4.0
const SHELL_EVERY := 10.0
## Chiêu 3 Lang Vương — Huyết Lang Quang (chùm sáng AOE): cứ BEAM_EVERY giây (tính từ lúc bắt đầu tụ khí).
## Đứng tụ khí BEAM_CHARGE giây (choáng thì dừng đếm), phun rồi đứng thêm BEAM_HOLD giây. Trúng mọi đệ tử phía trước
## (pos ≤ boss) có độ sâu lệch ≤ BEAM_HALF, mỗi người BEAM_MULT × công boss.
const BEAM_EVERY := 4.0
const BEAM_CHARGE := 1.4
const BEAM_HOLD := 0.9
const BEAM_HALF := 0.9 # dưới 1,0: boss đứng giữa sân, sát mép trên / dưới vẫn né được
const BEAM_MULT := 2.0
var revive_first_used := false
var over := "" # "" | win | lose
var fx: Array = [] # số bay, tách khỏi mô phỏng
var vfx: Array = [] # hiệu ứng đòn đánh/âm thanh cho lớp hiển thị (không ảnh hưởng mô phỏng)
var fxdup := {} # khoá vfx đã phát trong bước hiện tại (gộp hiệu ứng trùng)
var fxlast := {} # lần phát vfx gần nhất theo khoá (cho hiệu ứng có thời gian chờ)
var sfx_q: Array = [] # tên âm phụ (khắc hệ, boss xuất hiện) cho lớp hiển thị phát; không ảnh hưởng mô phỏng
## Phản ứng nhận đòn cho lớp hiển thị (chớp, giật lùi, tia va chạm, ngưng khung…): {tgt, kind, el, heavy}.
## kind: "hit" (trúng, mất máu) | "dodge" (né) | "armor" (giáp/miễn nuốt hết) | "kill" (yêu bị hạ).
## heavy: đòn khắc hành lên yêu, đòn boss lên đệ tử, hạ yêu bằng đòn khắc. Chỉ ghi, không ảnh hưởng mô phỏng.
var hits: Array = []
const HITS_MAX := 128 # chạy headless (test/bot) không ai đọc: chặn trên để khỏi phình


func react(tgt, kind: String, el := "", heavy := false) -> void:
	if hits.size() < HITS_MAX:
		hits.append({"tgt": tgt, "kind": kind, "el": el, "heavy": heavy})
const KHAC_SFX := {"Kim": "khac_kim", "Mộc": "khac_moc", "Thủy": "khac_thuy", "Hỏa": "khac_hoa", "Thổ": "khac_tho"}


func queue_sfx(name: String) -> void:
	if sfx_q.size() < 8:
		sfx_q.append(name)
var log_lines: Array = []


func _init(game) -> void:
	g = game
	tame_rng.seed = int(game.seed_val) ^ (int(game.wave) * 7919) ^ 0x7ABE
	m = game.mods
	var field: Array = g.on_field()
	var bonuses := preload("res://scripts/formations.gd").bonuses(field,m,g.heir_id,g.formation_focus)
	var sects := {}
	for u in field:
		sects[u.sect] = true
	for u in field:
		var mh: float = g.u_max_hp(u)
		var f := {
			"is_unit": true, "u": u, "sect": u.sect, "el": u.el, "pos": float(u.pos), "row": float(u.row),
			"hp": mh, "max_hp": mh, "dmg": g.u_dmg(u), "range": g.u_range(u), "aspd": g.u_aspd(u),
			"cd": 0.0, "acd": 0.0, "inv_t": 0.0, "alive": true, "prev_pos": float(u.pos), "prev_row": float(u.row),
			"kt_used": false, "rev_used": false, "ult": g.unit_ult(u),
			"ord": ord, "hit_t": 0.0, "atk_t": 0.0,
			"pm": g.pts_mult(u),
			"dr_base": g.sect_stat(u, "dr"),
		}
		f["next_ult"] = float(VK.ULTS.get(String(f.ult), {}).get("first", 5.0 if u.sect == "kiem" else 3.0))
		PassiveFx.setup(f, Passives.effects(u))
		Actives.setup_unit(f, u)
		f["relic_cd_pct"] = g.shop.eff("tk_cd_pct")
		f["relic_cd_s"] = g.shop.eff("tk_cd_sect_s", u.sect)
		f["relic_dr"] = g.shop.eff("dr_pct", u.sect)
		f["revive_pct"] = g.shop.eff("revive_once_pct")
		f["first_hit"] = maxf(1.0, g.shop.eff("first_hit_mult"))
		f["leech_pct"] = g.shop.eff("lifesteal_pct")
		var buffs: Dictionary = bonuses[u.id]
		f["formation"] = buffs
		if buffs.get("outside",false):
			f.dmg *= 0.85
		f["sword_next"] = 4.0
		f["sword_hits"] = 0
		f["sword_target"] = -1
		f["counter_hits"] = 0
		f.aspd *= 1.0 + 0.1 * float(buffs.get("line",0))
		f.dr_base += 0.1 * float(buffs.get("triangle",0)) + 0.2 * float(buffs.get("heart",0))
		f.shield += mh * (float(buffs.get("fortress",0)) + 0.12 * float(buffs.get("square",0)) + (0.05 if m.get("start_shield",false) else 0.0))
		f.dmg *= 1.0 + 0.12 * float(buffs.get("elements",0)) + (0.02 * mini(4,sects.size()) if m.get("diversity",false) else 0.0)
		units.append(f)
		ord += 1
	for owner in units:
		if owner.sect in ["thu","khoi"]:
			_summon(owner)
	_build_queue()


## Hàng đợi ra yêu của đợt: pha 0 từ giây 0, pha 1 sau khi con cuối pha 0 ra + PHASE_GAP. Trong pha, mỗi nhóm bắt đầu
## theo vai trò (ROLE_DELAY, dời để vai trò sớm nhất ra ở giây 0) rồi thả bầy SPAWN_PACK con mỗi SPAWN_EVERY giây;
## mỗi bầy rải 3 hàng giữa → trên → dưới, Yêu Vu và boss đứng hàng giữa (ROLE_MID).
func _build_queue() -> void:
	q.clear()
	var idx := 0
	var p0_end := 0.0
	for ph in 2:
		var grps: Array = VK.WAVES[g.wave - 1].filter(func(gr): return VK.group_phase(gr) == ph)
		if grps.is_empty():
			continue
		var lead := INF
		for grp in grps:
			lead = minf(lead, float(ROLE_DELAY.get(VK.enemy_role(grp[0]), 0.0)))
		var base: float = 0.0 if ph == 0 else p0_end + PHASE_GAP
		for grp in grps:
			var role := VK.enemy_role(grp[0])
			var start: float = base + float(ROLE_DELAY.get(role, 0.0)) - lead
			for i in VK.group_count(grp, g.wave, g.surge):
				var ts: float = start + floorf(float(i) / SPAWN_PACK) * SPAWN_EVERY
				var row: float = 1.0 if role in ROLE_MID else float(ROW_CYCLE[i % 3])
				q.append({"t": ts, "type": grp[0], "el": grp[1], "i": idx, "row": row, "role": role})
				if ph == 0:
					p0_end = maxf(p0_end, ts)
				idx += 1
	q.sort_custom(func(a, b): return a.t < b.t if a.t != b.t else a.i < b.i)


## (máu, công) thật của một yêu loại `type` ở đợt `wave`: gốc × ENEMY_*_MULT × VK.wave_scale × (BOSS_*_MULT × surge nếu boss).
## surge = Game.surge (yêu triều cảm ứng): yêu thường nhận qua số lượng (VK.group_count), boss nhận qua máu/công.
static func enemy_stats(type: String, wave: int, surge := 1.0) -> Vector2:
	var d = VK.ENEMY[type]
	var ws: Vector2 = VK.wave_scale(wave)
	var hp: float = d.hp * ENEMY_HP_MULT * ws.x
	var dmg: float = d.dmg * ENEMY_DMG_MULT * ws.y
	if VK.is_boss(type):
		hp *= BOSS_HP_MULT * surge
		dmg *= BOSS_DMG_MULT * surge
	return Vector2(hp, dmg)


## Phần máu đội còn lại (0..1): tổng máu đệ tử còn sống / tổng máu tối đa. Dùng cho yêu triều cảm ứng.
func team_hp_ratio() -> float:
	var hp := 0.0
	var mx := 0.0
	for u in units:
		mx += u.max_hp
		if u.alive:
			hp += maxf(0.0, u.hp)
	return hp / mx if mx > 0.0 else 0.0


func spawn(sp: Dictionary, pos: float) -> Dictionary:
	var d = VK.ENEMY[sp.type]
	var st := enemy_stats(sp.type, g.wave, g.surge)
	if g.trial("blood"):
		st.x *= 1.25
	if g.trial("wrath"):
		st.y *= 1.2
	var hp: float = st.x
	var e := {
		"is_unit": false, "type": sp.type, "el": sp.el, "pos": pos,
		"hp": hp, "max_hp": hp, "sp": d.sp, "dmg": st.y, "boss": VK.is_boss(sp.type),
		"aspd": float(d.aspd), "range": float(d.range) + maxf(0.0, float(d.get("gap", UNIT_GAP)) - UNIT_GAP),
		"gap": float(d.get("gap", UNIT_GAP)), "body": maxf(0.0, float(d.get("gap", UNIT_GAP)) - UNIT_GAP),
		"cd": 0.0, "slow_t": 0.0, "slow_amt": 0.0, "stun_t": 0.0, "alive": true, "ord": ord, "name": VK.enemy_name(sp.type),
		"last_khac": false, "hit_t": 0.0, "atk_t": 0.0, "death_t": 0.0, "prev_pos": pos, "row": float(sp.get("row", 1.0)), "prev_row": float(sp.get("row", 1.0)),
		"skill": String(d.get("skill", "")), "shell_t": 0.0, "s3_t": 0.0,
		"s2": String(d.get("s2", "")), "s2_t": t + S2_FIRST, "s2_c": 0.0, "s2_tg": null, "s3_c": 0.0,
		"beam": String(d.get("skill", "")) == "beam", "beam_c": 0.0, "beam_hold": 0.0,
		"ai": String(d.get("ai", "")), "boom": bool(d.get("boom", false)),
		"vu": bool(d.get("heal", false)), "vu_t": VK.VU_EVERY * 0.5, "vu_cd": 0.0,
		"nc_t": 0.0, "nc_amt": 0.0, "nc_amp": 0.0, # Thập Hương Nhuyễn Cân Tán (Actives.weak / amp)
		"kh_id": 0, "kh_t": 0.0, "kh_dur": 0.0, "kh_on": 0.0, "kh_share": 0.0, "kh_stun": 0.0, "kh_src": -1, "kh_hit": -1.0, # Thiên Ti Khiên Hồn
		"ah_t": 0.0, "ah_amp": 0.0, "ah_jump": 0.0, "ah_src": -1, # Linh Hồ Ấn Hồn
		"ln_t": 0.0, "ln_ok": false, # Lôi Võng Lan: lưới còn bao lâu, còn lan được không
		"born": t, "born_row": float(sp.get("row", 1.0)), # chỉ hiển thị: lúc/hàng xuất hiện (battle_view khe nứt + hiện thân)
	}
	ord += 1
	enemies.append(e)
	if e.boss and g.trial("boss"):
		var variant := VK.boss_waves().find(g.wave)
		e["ki_next"] = t + 4.0
		e.name = Txt.t("name.boss_variant.%d" % clampi(variant,0,2), {"name": e.name})
		e["ki_variant"] = variant
	if e.boss:
		queue_sfx("boss_appear")
	return e


## Đệ tử yêu e nhắm tới. Hắc Nha ("back"): người có máu tối đa thấp nhất (hàng sau, Đan sư); còn lại: gần nhất.
func _enemy_target(e, pool: Array):
	var tn = Actives.taunter(self, e, pool) # Bất Động Minh Vương khiêu khích
	if tn != null:
		return tn
	if not e.boss:
		var guard = null
		var closest := 2.0 + EPS
		for p in companions:
			if p.alive and p.get("role", "") == "guard" and dist(e, p) <= closest:
				guard = p
				closest = dist(e, p)
		if guard != null:
			return guard
	if e.ai != "back":
		if not companions.is_empty() and not e.boss and e.ai == "":
			return nearest(e, pool + companions)
		return nearest(e, pool)
	var best = null
	for u in pool:
		if not u.alive:
			continue
		if best == null or u.max_hp < best.max_hp - EPS or (absf(u.max_hp - best.max_hp) <= EPS and u.ord < best.ord):
			best = u
	return best


## Bạo Thi bị hạ: nổ, VK.THI_BOOM × công lên mọi đệ tử trong VK.THI_R (đi qua hit: né/giáp/miễn vẫn tính).
func _thi_boom(e) -> void:
	if not e.get("boom", false):
		return
	add_vfx("thi_boom", e.pos, e.pos, VK.EL_COLOR[e.el], 0.5, e.row, e.row, e.el)
	add_fx(e.pos, Txt.t("fx.boom"), C_BAD, -18.0, true, false, e.row)
	for u in units:
		if u.alive and dist(e, u) <= VK.THI_R + EPS:
			hit(e, u, e.dmg * VK.THI_BOOM)


## Yêu Vu: mỗi VK.VU_EVERY giây hồi VK.VU_HEAL máu tối đa cho yêu còn sống trong VK.VU_R (kể cả chính nó).
## Mỗi yêu chỉ nhận một lần hồi mỗi VU_EVERY giây (vu_cd) — nhiều Yêu Vu không cộng dồn lên cùng một con.
func _vu_heal() -> void:
	for o in enemies:
		o.vu_cd = maxf(0.0, float(o.get("vu_cd", 0.0)) - DT)
	for e in enemies:
		if not e.alive or not e.get("vu", false) or e.stun_t > 0.0:
			continue
		e.vu_t -= DT
		if e.vu_t > EPS:
			continue
		e.vu_t = VK.VU_EVERY
		var any := false
		for o in enemies:
			if not o.alive or o.vu_cd > EPS or o.hp >= o.max_hp - EPS or dist(e, o) > VK.VU_R + EPS:
				continue
			var amt: float = minf(o.max_hp * VK.VU_HEAL, o.max_hp - o.hp)
			o.hp += amt
			o.vu_cd = VK.VU_EVERY - EPS
			add_num(o, amt, "heal", C_HEAL)
			any = true
		if any:
			e.bite_started = t
			e.atk_t = 0.28
			add_vfx("vu_heal", e.pos, e.pos, C_HEAL, 0.6, e.row, e.row, e.el)


## Sát thương thật yêu e nhận từ d (Huyền Giáp giảm SHELL_CUT; Nhuyễn Cân Thực Cốt tăng, trần VK.AMP_CAP).
## Mọi nguồn gây sát thương lên yêu đi qua đây.
func enemy_dmg(e, d: float) -> float:
	d *= 1.0 + minf(VK.AMP_CAP, Actives.amp(e) + Actives.mark_amp(e) + float(e.get("kv", 0.0))) * VK.effect_k(e) # Nhuyễn Cân + Ấn Hồn + Kiếm Vực, trần chung; boss kháng

	return d * (1.0 - SHELL_CUT) if float(e.get("shell_t", 0.0)) > 0.0 else d


## Boss còn ≤ BOSS_LOW máu (điều kiện chiêu 3).
static func boss_low(e) -> bool:
	return e.hp <= e.max_hp * BOSS_LOW + EPS


## Chiêu 3 của boss còn sống (sau lượt đánh, trước hồi máu). Huyết Lang Quang chạy riêng trong _lang_beam (cần đứng tụ khí).
func _boss_skills() -> void:
	for e in enemies.duplicate(): # summon thêm yêu vào enemies trong lúc duyệt
		if not e.boss or not e.alive:
			continue
		if float(e.get("s3_c", 0.0)) > 0.0: # Cửu Vĩ Hiệu Lệnh: đang hú, hết giờ thì hồ con ùa vào
			e.s3_c -= DT
			if e.s3_c <= EPS:
				e.s3_c = 0.0
				for i in 9:
					var cub := spawn({"type": "ho", "el": e.el, "row": float(i % 3)}, SUMMON_POS)
					cub.name = Txt.t("name.enemy.fox_cub")
					for stat in ["hp", "max_hp", "dmg", "sp", "aspd", "range"]:
						cub[stat] *= SUMMON_MULT
				note(Txt.t("log.boss_summon", {"enemy": e.name}))
			continue
		if not boss_low(e) or t < e.s3_t - EPS:
			continue
		match e.skill:
			"shell":
				e.s3_t = t + SHELL_EVERY
				e.shell_t = SHELL_DUR
				add_vfx("huyen_giap", e.pos, e.pos, C_BLUE, SHELL_DUR, e.row, e.row, e.el)
				vfx[vfx.size() - 1].ent = e # lớp vẽ: khiên bám theo boss
				add_fx(e.pos, Txt.t("fx.shell"), C_BLUE, -20.0, true, false, e.row)
				note(Txt.t("log.boss_shell", {"enemy": e.name}))
			"summon_fox":
				e.s3_t = t + SUMMON_EVERY
				e.s3_c = HOWL_WINDUP
				add_vfx("ho_hieu_lenh", e.pos, e.pos, VK.EL_COLOR[e.el], HOWL_SHOW, e.row, e.row, e.el)
				vfx[vfx.size() - 1].ent = e # lớp vẽ: dáng hú + sóng âm theo boss
				add_fx(e.pos, Txt.t("fx.howl"), C_BAD, -20.0, true, false, e.row)


## Chiêu 2 sẵn sàng (đã hồi) — gọi khi boss tới lượt đánh và có mục tiêu trong tầm.
func s2_ready(e) -> bool:
	return String(e.get("s2", "")) != "" and t >= float(e.s2_t) - EPS


## Chiêu 2 của boss lên mục tiêu tg (thay một lượt đánh thường). Đòn đi qua ev → hit() như đòn thường.
func _boss_s2(e, tg, ev: Array) -> void:
	var s: Dictionary = S2[e.s2]
	e.s2_t = t + float(s.cd)
	add_fx(e.pos, "%s!" % Txt.t("name.boss_skill." + e.s2), C_BAD, -20.0, true, false, e.row)
	if float(s.get("windup", 0.0)) > 0.0:
		e.s2_c = float(s.windup) # tụ lực: đòn ra ở _boss_s2_tick khi đếm hết
		e.s2_tg = tg
		return
	_boss_s2_fire(e, tg, ev)


## Đếm tụ lực chiêu 2 (gọi trong lượt đánh của yêu, đã bỏ qua khi choáng). Trả true khi boss đang bận tụ lực.
func _boss_s2_tick(e, ev: Array) -> bool:
	if float(e.get("s2_c", 0.0)) <= 0.0:
		return false
	e.s2_c -= DT
	if e.s2_c <= EPS:
		e.s2_c = 0.0
		var tg = e.get("s2_tg")
		_boss_s2_fire(e, tg if tg != null and tg.alive else e, ev)
	return true


## Đòn chiêu 2 ra: chọn người trúng theo area, đẩy vào ev → hit() như đòn thường.
func _boss_s2_fire(e, tg, ev: Array) -> void:
	var s: Dictionary = S2[e.s2]
	var r: float = float(s.r)
	var hit_u: Array = []
	for u in units:
		if not u.alive:
			continue
		var ok: bool
		match String(s.area):
			"target":
				ok = u == tg or dist(tg, u) <= r + EPS
			"front":
				ok = float(u.pos) <= float(e.pos) + EPS and float(e.pos) - float(e.body) - float(u.pos) <= r + EPS
			_:
				ok = u == tg or dist(e, u) - float(e.body) <= r + EPS
		if ok:
			hit_u.append(u)
	for u in hit_u:
		ev.append([e, u, e.dmg * float(s.mult)])
	add_vfx(e.s2, e.pos, tg.pos, VK.EL_COLOR[e.el], float(s.get("show", 0.55)), e.row, tg.row, e.el)
	vfx[vfx.size() - 1].rad = r + (0.0 if s.area == "target" else float(e.body)) # bán kính vùng (đơn vị vị trí) cho lớp vẽ
	vfx[vfx.size() - 1].ent = e # lớp vẽ: boss lao tới / lắc mình theo vfx
	note(Txt.t("log.boss_skill", {"enemy": e.name, "skill": Txt.t("name.boss_skill." + e.s2), "n": hit_u.size()}))


## Boss đang tụ khí hoặc vừa phun Huyết Lang Quang: đứng yên, không đánh thường.
static func beam_busy(e) -> bool:
	return e.get("beam_c", 0.0) > 0.0 or e.get("beam_hold", 0.0) > 0.0


## Huyết Lang Quang của Lang Vương (gọi trong lượt đánh của yêu, đã bỏ qua khi choáng). Trả true khi boss bận chiêu.
## Đòn trúng đẩy vào ev → đi qua hit() như đòn thường (né, giáp, miễn, Kim Thân…).
func _lang_beam(e, ev: Array) -> bool:
	if e.beam_c > 0.0:
		e.beam_c -= DT
		if e.beam_c > EPS:
			return true
		e.beam_c = 0.0
		e.beam_hold = BEAM_HOLD
		var n_hit := 0
		for u in units:
			if u.alive and float(u.pos) <= float(e.pos) + EPS and absf(float(u.row) - float(e.row)) <= BEAM_HALF + EPS:
				ev.append([e, u, e.dmg * BEAM_MULT])
				n_hit += 1
		add_vfx("lang_beam", e.pos, 0.0, Color(1.0, 0.1, 0.3), BEAM_HOLD, e.row, e.row, e.el)
		note(Txt.t("log.boss_beam", {"enemy": e.name, "n": int(n_hit)}))
		return true
	if e.beam_hold > 0.0:
		e.beam_hold = maxf(0.0, e.beam_hold - DT)
		return true
	if boss_low(e) and t >= e.s3_t - EPS:
		e.s3_t = t + BEAM_EVERY
		e.beam_c = BEAM_CHARGE
		add_vfx("lang_charge", e.pos, e.pos, Color(1.0, 0.1, 0.3), BEAM_CHARGE, e.row, e.row, e.el)
		add_fx(e.pos, Txt.t("fx.beam"), C_BAD, -20.0, true, false, e.row)
		return true
	return false


## Khoảng cách giữa hai người trên sân (vị trí ngang và độ sâu cùng đơn vị).
static func dist(a, b) -> float:
	return Vector2(float(a.pos) - float(b.pos), float(a.row) - float(b.row)).length()


## Kẻ địch còn sống gần nhất trong danh sách (hoà: thứ tự tạo).
func nearest(src, pool: Array):
	var best = null
	var bd := INF
	for o in pool:
		if not o.alive:
			continue
		var d := dist(src, o)
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and o.ord < best.ord):
			best = o
			bd = d
	return best


## Những người còn sống trong tầm r của src (tính tới mép thân: trừ "body" của yêu to), gần nhất trước.
func in_range(src, pool: Array, r: float) -> Array:
	var out := pool.filter(func(o): return o.alive and dist(src, o) - float(o.get("body", 0.0)) <= r + EPS)
	out.sort_custom(func(x, y):
		var dx := dist(src, x)
		var dy := dist(src, y)
		return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
	return out


## Chạy về phía tgt với tốc độ spd, dừng lại khi vừa vào tầm r.
func approach(f, tgt, spd: float, r: float) -> void:
	var d := dist(f, tgt)
	if d <= r + EPS:
		return
	var dir := Vector2(float(tgt.pos) - float(f.pos), float(tgt.row) - float(f.row)) / d
	var stepv := minf(spd * DT, d - r)
	f.pos = clampf(float(f.pos) + dir.x * stepv, 0.0, 10.0)
	f.row = clampf(float(f.row) + dir.y * stepv, 0.0, 2.0)


## Yêu tiến về ô đứng trước mặt đệ tử tu (cùng độ sâu, cách gap theo hướng yêu đang ở), dừng khi đã áp sát
## (cách ≤ gap + 0,1, không quá tầm đánh). Nhắm ô cùng làn thay vì nhắm thẳng người: yêu xếp hàng hai bên đệ tử
## thay vì đứng chồng trước/sau; boss to áp sát để chiêu vùng quanh thân (Địa Chấn, Vĩ Phong Quét) với tới.
func approach_slot(e, tu, spd: float) -> void:
	if dist(e, tu) <= minf(float(e.range), eff_gap(e) + 0.1) + EPS:
		return
	var side := 1.0 if float(e.pos) >= float(tu.pos) - EPS else -1.0
	var slot := Vector2(float(tu.pos) + side * eff_gap(e), float(tu.row))
	var v := slot - Vector2(float(e.pos), float(e.row))
	var d := v.length()
	if d <= EPS:
		return
	var stepv := minf(spd * DT, d)
	e.pos = clampf(float(e.pos) + v.x / d * stepv, 0.0, 10.0)
	e.row = clampf(float(e.row) + v.y / d * stepv, 0.0, 2.0)


## Khoảng giữ thật của yêu: gap nhưng không vượt 85% tầm đánh (yêu tầm ngắn vẫn với tới được).
static func eff_gap(e) -> float:
	return minf(float(e.get("gap", UNIT_GAP)), float(e.range) * 0.85)


## Đẩy yêu ra khỏi vùng thân đệ tử (theo chiều ngang, về phía yêu đang đứng) — đệ tử không bị xê dịch.
## Khoảng đo theo màn: Vector2(lệch vị trí, lệch độ sâu × GAP_DEPTH_K) ≥ eff_gap.
func keep_gap(pool_u: Array, pool_e: Array) -> void:
	for e in pool_e:
		if not e.alive:
			continue
		var gp := eff_gap(e)
		var p0 := float(e.pos)
		for u in pool_u:
			if not u.alive:
				continue
			var dr := (float(e.row) - float(u.row)) * GAP_DEPTH_K
			if absf(dr) >= gp - EPS:
				continue
			var need := sqrt(gp * gp - dr * dr)
			var dx := float(e.pos) - float(u.pos)
			if absf(dx) >= need - EPS:
				continue
			var side := 1.0 if dx >= 0.0 else -1.0
			# Sát mép phải (đệ tử cận chiến đuổi tới pos > 10 − gap): giữ yêu ở mép, chấp nhận chồng thân.
			# Trước đây lật sang phía cổng → boss to bị đẩy xuyên cả hàng đệ tử, "nhảy" ra sau lưng đội hình.
			e.pos = clampf(float(u.pos) + side * need, 0.0, 10.0)
		e.pos = clampf(float(e.pos), p0 - KEEP_GAP_STEP, p0 + KEEP_GAP_STEP)


## Đẩy nhẹ những người cùng phe đứng quá sát nhau (tất định). Tổng dịch chuyển mỗi người mỗi bước ≤ SEP_STEP:
## bầy đông dồn ở mép (đợt cuối) cộng dồn lực đẩy qua mọi cặp từng dồn một con lùi cả ô trong một bước.
func separate(pool: Array) -> void:
	var p0: Array = []
	for f in pool:
		p0.append(Vector2(float(f.pos), float(f.row)))
	_separate_pairs(pool)
	for i in pool.size():
		var f = pool[i]
		var o: Vector2 = p0[i]
		var mv := (Vector2(float(f.pos), float(f.row)) - o).limit_length(SEP_STEP)
		f.pos = o.x + mv.x
		f.row = o.y + mv.y


func _separate_pairs(pool: Array) -> void:
	for i in pool.size():
		for j in range(i + 1, pool.size()):
			var a = pool[i]
			var b = pool[j]
			if not a.alive or not b.alive:
				continue
			var v := Vector2(float(b.pos) - float(a.pos), float(b.row) - float(a.row))
			var d := v.length()
			if d >= SEP:
				continue
			var dir := v / d if d > EPS else Vector2(0.0, 1.0)
			var push := (SEP - d) * 0.5
			a.pos = clampf(float(a.pos) - dir.x * push, 0.0, 10.0)
			a.row = clampf(float(a.row) - dir.y * push, 0.0, 2.0)
			b.pos = clampf(float(b.pos) + dir.x * push, 0.0, 10.0)
			b.row = clampf(float(b.row) + dir.y * push, 0.0, 2.0)


func add_fx(pos: float, text: String, col: Color, dy := 0.0, big := false, on_unit := false, row := 1.0, hidden := false) -> void:
	# nhiều chữ bật ra cùng lúc trên một mục tiêu: xếp tầng lên trên và so le trái/phải để không dính vào nhau
	# (số ẩn không chiếm tầng và không đẩy chữ khác)
	var n := 0
	for i in range(fx.size() - 1, maxi(-1, fx.size() - 11), -1):
		var o: Dictionary = fx[i]
		if hidden:
			break
		if o.life > 0.65 and not o.get("hide", false) and absf(float(o.pos) - pos) < 0.5 and absf(float(o.row) - row) < 0.5:
			n += 1
	var jx: float = randf_range(-8.0, 8.0) + (0.0 if n == 0 else (1.0 if n % 2 == 1 else -1.0) * (14.0 + 4.0 * n))
	fx.append({"pos": pos, "text": text, "col": col, "life": 0.9, "dy": dy - 22.0 * n, "dy0": dy - 22.0 * n, "jx": jx, "big": big, "on_unit": on_unit, "row": row})


const BOSS_NUM_SEC := 0.6


## Số sát thương / hồi máu lên một mục tiêu. Đòn cùng loại dồn dập vào cùng mục tiêu (số cũ còn mới, life > 0,5)
## được cộng dồn vào số đang hiện thay vì bật thêm số mới — đỡ rối khi nhiều đệ tử đánh một yêu.
## Boss bị đánh liên tục nên số gộp quá BOSS_NUM_SEC giây (f.age, giờ hiển thị do battle_view cộng) thì chốt, bật số mới.
## kind: "khac" (khắc, to), "bi" (bị khắc, nhỏ), "" (thường), "hurt" (đệ tử bị đánh), "heal" (hồi máu, có dấu +).
func add_num(tgt, val: float, kind: String, col: Color, dy := 0.0) -> void:
	for i in range(fx.size() - 1, maxi(-1, fx.size() - 16), -1):
		var o: Dictionary = fx[i]
		if is_same(o.get("key"), tgt) and o.get("kind") == kind and o.life > 0.5:
			if tgt.get("boss", false) and float(o.get("age", 0.0)) >= BOSS_NUM_SEC:
				break
			o.val += val
			o.text = ("+%d" % roundi(o.val)) if kind == "heal" else dmg_text(o.val)
			o.life = 0.9 # bật lại (phóng to) và giữ chỗ cũ
			o.dy = o.dy0
			o.hide = num_hidden(tgt, float(o.val), kind)
			return
	var text := ("+%d" % roundi(val)) if kind == "heal" else dmg_text(val)
	var hide := num_hidden(tgt, val, kind)
	add_fx(tgt.pos, text, col, dy, false, tgt.is_unit, tgt.row, hide)
	var f: Dictionary = fx[fx.size() - 1]
	f.key = tgt
	f.kind = kind
	f.val = val
	f.hide = hide


## Số quá nhỏ thì không hiện (chỉ hình ảnh, 2026-12-19): vẫn cộng dồn ẩn, tổng đủ ngưỡng thì hiện như thường.
## Yêu thường: dưới NUM_MIN_ENEMY máu tối đa; số "bị khắc" luôn ẩn; đệ tử mất máu: dưới NUM_MIN_UNIT máu tối đa.
## Chí mạng / khắc hành / boss / hồi máu luôn hiện.
static var NUM_MIN_ENEMY := 0.03
static var NUM_MIN_UNIT := 0.05


func num_hidden(tgt, total: float, kind: String) -> bool:
	match kind:
		"bi":
			return true
		"":
			return not tgt.is_unit and not tgt.get("boss", false) and total < NUM_MIN_ENEMY * float(tgt.max_hp)
		"hurt":
			return total < NUM_MIN_UNIT * float(tgt.max_hp)
	return false


func add_vfx(kind: String, from: float, to: float, col := Color.WHITE, dur := 0.3, fr := 1.0, tr := 1.0, el := "") -> void:
	vfx.append({"kind": kind, "from": from, "to": to, "col": col, "life": dur, "max": dur, "new": true, "fr": fr, "tr": tr, "el": el})




func note(s: String) -> void:
	log_lines.push_front("%04.1fs · %s" % [t, s])
	if log_lines.size() > 30:
		log_lines.pop_back()


## Ghi sát thương đệ tử f gây cho yêu e vào dmg_by — gọi TRƯỚC khi trừ e.hp; chỉ tính phần không vượt máu còn lại.
## Mọi chỗ đệ tử gây sát thương cho yêu (kể cả nguồn mới thêm sau này) phải gọi hàm này.
func credit(f, e, d: float) -> void:
	if f == null or not f.get("is_unit", false) or not f.has("u"):
		return
	var real := minf(d, maxf(float(e.hp), 0.0))
	if real <= 0.0:
		return
	var id: int = f.u.id
	dmg_by[id] = float(dmg_by.get(id, 0.0)) + real


## Hình tạm (dùng lại sprite bị động sk_*) cho cơ chế chưa có hình riêng (docs/hieu-ung-chua-co.md); mỗi cặp
## nguồn–đích phát lại sau cd giây. Chỉ hiển thị, mô phỏng không đọc.
## Một trận đồ và các phản ứng trên đúng những người nhận hiệu ứng.
func tran_fx(skill: String, src, anchor, radius: float, duration: float, targets: Array, cd := 0.0, delay := 0.0) -> void:
	if show_fx(skill, src, anchor, cd, duration + delay):
		var v: Dictionary = vfx[-1]
		v.array_id = skill
		v.floor_r = radius
		v.targets = targets
		v.delay_fx = delay
		v.anchor = anchor
		v.px = true


func show_fx(kind: String, src, tgt, cd := 1.0, dur := 0.8) -> bool:
	var key := "show:%s:%d:%d" % [kind, int(src.get("ord", 0)), int(tgt.get("ord", 0))]
	if t < float(fxlast.get(key, -999.0)) + cd or vfx.size() >= PassiveFx.VFX_MAX:
		return false
	fxlast[key] = t
	add_vfx(kind, src.pos, tgt.pos, VK.EL_COLOR[src.el], dur, src.row, tgt.row, src.el)
	vfx[vfx.size() - 1]["on_enemy"] = not tgt.get("is_unit", false)
	return true


## Giảm hồi chiêu tuyệt kĩ (PassiveFx gọi qua đây để khỏi preload vòng actives ↔ passive_fx).
func tk_cdr(u, secs: float) -> void:
	Actives.cdr(self, u, secs)


## Gắn nhãn sát thương tuyệt kĩ cho các đòn ev[n0..] (Tru Tiên, Chưởng Tâm Lôi): phần tử 4 = số lần thi triển của
## người ra chiêu, nhân hệ số lôi ấn của lần đó.
func _tag_tk(ev: Array, n0: int) -> void:
	for i in range(n0, ev.size()):
		var x: Array = ev[i]
		var src = x[0]
		if not src.get("is_unit", false) or x.size() > 4:
			continue
		while x.size() < 4:
			x.append(false)
		x.append(int(src.get("tk_cid", 0)))
		x[2] = float(x[2]) * float(src.get("tk_mul", 1.0))


## Người Hộ Giáo Pháp Tướng gần tgt nhất (khác tgt, còn sống, trong bán kính; hoà: ord nhỏ); null nếu không có.
func _guardian(tgt):
	var best = null
	var bd := INF
	var r: float = float(VK.ULTS.ho_giao.r)
	for o in units:
		if o == tgt or not o.alive or String(o.ult) != "ho_giao":
			continue
		var d: float = dist(o, tgt)
		if d <= r + EPS and (d < bd - EPS or (absf(d - bd) <= EPS and o.ord < best.ord)):
			best = o
			bd = d
	return best


## Đệ tử tgt nhận d sát thương từ src: miễn → né → giảm/giáp → máu; Kim Thân giữ 1 máu. Trả sát thương trừ vào máu,
## −1 nếu không trừ (miễn/né/giáp nuốt hết — không hiện số). transfer = phần Hộ Giáo chuyển sang: không né, không phản đòn.
func _unit_take(src, tgt, d: float, transfer := false) -> float:
	tgt.hit_t = 0.15
	if tgt.inv_t > 0.0:
		add_fx(tgt.pos, Txt.t("fx.immune"), C_YEL, 0.0, false, true, tgt.row)
		react(tgt, "armor", src.el)
		return -1.0
	d *= 1.0 - float(tgt.get("relic_dr", 0)) / 100.0
	var inc: Array = PassiveFx.incoming(self, src, tgt, d, transfer) # né, giảm sát thương, giáp
	if inc.is_empty():
		react(tgt, "dodge", src.el)
		return -1.0 # bị né: không mất máu
	d = inc[0]
	if d <= 0.0:
		react(tgt, "armor", src.el)
		if not transfer:
			PassiveFx.on_hit_taken(self, src, tgt, inc[1]) # giáp nuốt hết vẫn phản/làm chậm
		return -1.0
	react(tgt, "hit", src.el, src.get("boss", false))
	tgt.hp -= d
	PassiveFx.on_hurt(self, tgt, d)
	if HURT_CDR > 0.0 and float(tgt.max_hp) > 0.0: # bị đánh thì tuyệt kĩ hồi nhanh hơn
		tk_cdr(tgt, HURT_CDR * d / float(tgt.max_hp))

	Actives.cheat_death(self, tgt) # Thế Mệnh Khôi: dùng trước Kim Thân
	if tgt.hp <= 0.0 and String(tgt.ult) == "kim_than" and not tgt.kt_used:
		tgt.hp = 1.0
		tgt.inv_t = 2.0
		tgt.kt_used = true
		add_fx(tgt.pos, Txt.t("fx.golden_body"), C_YEL, -18.0, true, true, tgt.row)
	if not transfer:
		PassiveFx.on_hit_taken(self, src, tgt, inc[1])
		if m.get("counter",false) and tgt.sect == "the" and tgt.hp > 0 and src.get("alive",false) and not src.is_unit:
			tgt.counter_hits += 1
			if tgt.counter_hits % 5 == 0:
				hit(tgt,src,tgt.dmg)
				add_fx(tgt.pos,Txt.t("fx.iron_fist"),C_YEL,-16,true,true,tgt.row)
	return d


## tk ≥ 0: đòn của tuyệt kĩ (số lần thi triển của src, Battle._tag_tk).
func hit(src, tgt, base: float, crit := false, tk := -1, basic := false) -> void:
	if tgt.get("tamed", false):
		return
	var mul: float = VK.mult(src.el, tgt.el)
	if src.is_unit and mul > 1.0:
		mul = minf(1.6, mul + float(m.get("khac_add", 0.0)))
	var d: float = base * mul
	if tgt.get("pet",false):
		if not tgt.alive:
			return
		if tgt.owner.sect == "khoi":
			d *= 1.0 - puppet_bonus("dr")
		tgt.hp -= d * PassiveFx.weaken_mult(self,src) * (1.0-Actives.weak(src))
		if tgt.hp <= 0:
			tgt.alive = false
			if tgt.has("beast"):
				tgt.beast.hp = 0.0
				tgt.beast.tamed = false
				tgt.until = t
			elif tgt.has("role"):
				tgt.until = t
			else:
				tgt.respawn = t+5.0
			add_fx(tgt.pos,Txt.t("fx.dispel"),C_YEL,-12,false,true,tgt.row)
		return
	if m.get("storm",false) and src.is_unit and src.sect == "loi" and tgt.get("slow_t",0.0) > 0:
		d *= 1.1
	if not src.is_unit and tgt.is_unit:
		d *= PassiveFx.weaken_mult(self, src) # Bách Hoa Mê Hương
		d *= 1.0 - Actives.weak(src) # Thập Hương Nhuyễn Cân Tán
	if src.is_unit:
		if mul > 1.0:
			g.stats.khac += 1
			queue_sfx(KHAC_SFX.get(src.el, ""))
		elif mul < 1.0:
			g.stats.bi += 1
		else:
			g.stats.neu += 1
	tgt.hit_t = 0.15
	if tgt.is_unit:
		if not src.is_unit: # Hộ Giáo Pháp Tướng: chuyển một phần sang người bảo hộ (tách trước giảm trừ)
			var gd = _guardian(tgt)
			if gd != null:
				var tr: float = d * float(VK.ULTS.ho_giao.share)
				d -= tr
				if show_fx("ho_giao", gd, tgt, 1.0): # chỉ hình: khiên trên người được che + luồng về người Hộ Giáo (battle_view._hg_update)
					vfx[-1].ent = gd # pháp tướng + vòng trận của người này loé (_hg_aura)
				var dg := _unit_take(src, gd, tr, true)
				if dg >= 0.0:
					add_num(gd, dg, "hurt", C_DMG)
		var dd := _unit_take(src, tgt, d)
		if dd < 0.0:
			return
		d = dd
	else:
		if src.is_unit:
			if mul > 1.0:
				d *= 1.0 + g.shop.eff("khac_dmg_pct") / 100.0
			if tgt.get("boss", false):
				d *= 1.0 + g.shop.eff("boss_dmg_pct") / 100.0
			if tk >= 0:
				d *= 1.0 + g.shop.eff("tk_dmg_pct") / 100.0
			elif basic:
				d *= float(src.get("first_hit", 1.0))
				src.first_hit = 1.0
		var raw := d
		var hp0: float = tgt.hp
		d = enemy_dmg(tgt, d)
		credit(src, tgt, d)
		if src.is_unit:
			tgt["last_src"] = src # Phần Thiên nổ lan ghi cho người hạ yêu
		tgt.hp -= d
		if src.is_unit:
			Actives.share_damage(self, tgt, raw, hp0)
			var dealt := minf(d, maxf(hp0, 0.0))
			Actives.leech(self, src, dealt)
			if basic and src.hp > 0 and src.leech_pct > 0:
				src.hp = minf(src.max_hp, src.hp + dealt * src.leech_pct / 100.0)
		tgt.last_khac = src.is_unit and mul > 1.0
		react(tgt, "hit", src.el, tgt.last_khac)
		if tk >= 0 and src.is_unit and tgt.alive:
			_tk_hit_enemy(src, tgt, tk)
			if hp0 > 0.0 and tgt.hp <= 0.0 and String(src.get("tk", "")) == "thu.phe_linh":
				tgt["phe_by"] = src # Phệ Linh: chính cú cắn hạ yêu (Actives.enemy_dead)
	# màu theo loại số: sát thương trắng, bạo kích đỏ; khắc/bị khắc chỉ đổi cỡ chữ, không đổi màu
	if crit:
		add_num(tgt, d, "crit", C_CRIT)
	elif tgt.is_unit:
		add_num(tgt, d, "hurt", C_DMG)
	else:
		add_num(tgt, d, "khac" if mul > 1.0 else ("bi" if mul < 1.0 else ""), C_DMG)


## Sau một đòn tuyệt kĩ lần cid của src lên yêu tgt: Tru Tiên kết liễu yêu thường dưới ngưỡng; yêu gục bởi tuyệt kĩ
## ghi người hạ (mỗi yêu một lần) để hoàn hồi chiêu ở _enemy_dead.
func _tk_hit_enemy(src, tgt, cid: int) -> void:
	if tgt.hp > 0.0 and not tgt.boss:
		for e in PassiveFx.fx(src, "tk_execute"):
			if tgt.hp < tgt.max_hp * float(e.threshold) - EPS:
				credit(src, tgt, tgt.hp)
				add_fx(tgt.pos, Txt.t("fx.execute"), C_BAD, -20.0, true, false, tgt.row)
				tgt.hp = 0.0
				PassiveFx.callout(self, "tk_execute", src)
				if show_fx("tru_tien_cut", src, tgt, 0.0, 1.0): # chỉ hình (battle_view._tt_update): kiếm đỏ cắm xuống yêu bị kết liễu
					vfx[-1].ent = tgt
				break
	if tgt.hp <= 0.0 and not tgt.has("tk_kill"):
		tgt["tk_kill"] = [src, cid]


## Một yêu vừa gục: Ất Mộc hồi máu, Bạo Thi nổ, Tru Tiên hoàn hồi chiêu, Độc Kinh hồi quanh chỗ chết.
func _enemy_dead(e) -> void:
	Actives.enemy_dead(self, e)
	if m.get("sword_leech",false) and e.has("last_src"):
		var killer = e.last_src
		if killer.sect == "kiem" and killer.alive and killer.hp > 0:
			var heal := minf(killer.max_hp * 0.03, killer.max_hp - killer.hp)
			killer.hp += heal
			if heal > 0:
				add_num(killer,heal,"heal",C_HEAL)
	PassiveFx.on_kill(self)
	_thi_boom(e)
	if e.has("tk_kill"):
		var k: Array = e.tk_kill
		for x in PassiveFx.fx(k[0], "tk_execute"):
			Actives.refund(self, k[0], int(k[1]), float(x.refund))
			if show_fx("tru_tien", k[0], k[0], 1.0): # chỉ hình (battle_view._tt_update): hoàn hồi chiêu, bám theo Kiếm tu
				vfx[vfx.size() - 1].ent = k[0]
	if not e.get("dk", []).is_empty():
		var dk: Dictionary = VK.ULTS.doc_kinh
		if show_fx("doc_kinh", e, e, 0.0, 1.92): # chỉ hình (battle_view._dk_update): vòng hồi + khói độc ở chỗ yêu gục
			vfx[vfx.size() - 1].r = float(dk.r)
		for o in units:
			if o.alive and dist(o, e) <= float(dk.r) + EPS:
				var amt: float = minf(float(o.max_hp) * float(dk.heal), float(o.max_hp) - float(o.hp))
				o.hp += amt
				if amt >= 0.5:
					add_num(o, amt, "heal", C_HEAL, -12.0)
		e.dk = []


## Chữ số sát thương nổi: số nguyên (làm tròn), dưới 1 thì một chữ số thập phân.
static func dmg_text(d: float) -> String:
	if d < 0.95:
		return "%.1f" % d
	return str(roundi(d))


var lightning := {}
var strike_at := 6.0


func _trial_tick(allies: Array, foes: Array) -> void:
	if allies.is_empty() or foes.is_empty():
		return
	if g.trial("storm"):
		if lightning.is_empty() and t >= strike_at - 1.0:
			var mark = allies[int(strike_at / 6.0 - 1) % allies.size()]
			lightning = {"pos":mark.pos,"row":mark.row}
		if t >= strike_at:
			for u in allies:
				if dist(u,lightning) <= 1.2 and u.inv_t <= 0.0:
					var damage: float = u.max_hp * 0.12
					var absorb := minf(damage,u.shield)
					u.shield -= absorb
					u.hp -= damage - absorb
					add_num(u,damage-absorb,"hurt",C_DMG)
			add_fx(lightning.pos,Txt.t("fx.sky_thunder"),C_YEL,-16,true,true,lightning.row)
			lightning = {}
			strike_at += 6.0
	if g.trial("boss"):
		for foe in foes:
			if not foe.has("ki_next") or t < foe.ki_next:
				continue
			foe.ki_next += 6.0
			var target = nearest(foe,allies)
			match int(foe.ki_variant):
				0:
					foe.aspd = minf(float(VK.ENEMY[foe.type].aspd)*1.6,foe.aspd*1.15)
					add_fx(foe.pos,Txt.t("fx.wrath"),C_YEL,-18,true,false,foe.row)
				1:
					var before: float = target.hp
					hit(foe,target,foe.dmg * 0.8)
					foe.hp = minf(foe.max_hp,foe.hp + maxf(0.0,before-maxf(0,target.hp)))
					add_fx(foe.pos,Txt.t("fx.leech"),C_YEL,-18,true,false,foe.row)
				_:
					for u in allies:
						hit(foe,u,foe.dmg * 0.4)
					add_fx(foe.pos,Txt.t("fx.punish"),C_YEL,-18,true,false,foe.row)


func step() -> void:
	if over != "":
		return
	t = n / 10.0
	fxdup.clear()
	while not q.is_empty() and q[0].t <= t + EPS:
		spawn(q.pop_front(), 10.0)
	_release_beasts()
	var alive_u := units.filter(func(u): return u.alive)
	var alive_e := enemies.filter(func(e): return e.alive)
	for f in units + enemies:
		f.prev_pos = f.pos # cho lớp hiển thị nội suy giữa hai bước
		f.prev_row = f.row
	for e in alive_e:
		e.slow_t = maxf(0.0, e.slow_t - DT)
		e.stun_t = maxf(0.0, e.stun_t - DT)
		e.shell_t = maxf(0.0, e.shell_t - DT)
	if n == 0:
		PassiveFx.wave_start(self)
	PassiveFx.tick(self, DT)
	PassiveFx.tick_poison(self, DT)
	if not companions.is_empty():
		_tick_companions(alive_e)

	# di chuyển: hai bên lao vào nhau
	for u in alive_u:
		var tg = nearest(u, alive_e)
		if tg != null:
			approach(u, tg, VK.UNIT_SPEED, u.range + float(tg.get("body", 0.0)))
	for e in alive_e:
		if e.stun_t > 0.0 or beam_busy(e) or float(e.s2_c) > 0.0 or float(e.s3_c) > 0.0: # boss đang chiêu: đứng yên
			continue
		var tu = _enemy_target(e, alive_u)
		if tu != null:
			var factor: float = ((1.0 - e.slow_amt * VK.effect_k(e)) if e.slow_t > 0.0 else 1.0) * (1.0 - Actives.weak(e))
			if e.ai != "": # yêu đánh xa (Hắc Nha, Yêu Vu): đứng ở mép tầm, không áp sát
				approach(e, tu, e.sp * factor, float(e.range) - 0.1)
			else:
				approach_slot(e, tu, e.sp * factor)
	separate(alive_u)
	separate(alive_e)
	keep_gap(alive_u, alive_e)
	Actives.confine_enemies(zones, alive_e)
	for caster in alive_u:
		if caster.sect == "tran":
			for ally in alive_u:
				if dist(caster,ally) <= 2.0:
					ally.aura_aspd = maxf(ally.aura_aspd,0.18 if caster.u.get("evolved","") != "" else 0.12)
	# Kiếm Vực: yêu trong tầm của Kiếm tu có thần thông này nhận thêm sát thương (nhiều nguồn: lấy mức cao nhất)
	for e in alive_e:
		e.kv = 0.0
	for u in alive_u:
		if String(u.ult) == "kiem_vuc":
			var inr: Array = in_range(u, enemies, u.range)
			for e in inr:
				e.kv = maxf(float(e.kv), float(VK.ULTS.kiem_vuc.amp))
			if not inr.is_empty() and show_fx("kiem_vuc", u, u, 3.0, 1.62): # chỉ hình (battle_view._kv_update), bám theo Kiếm tu
				vfx[vfx.size() - 1].ent = u

	# đánh & thần thông
	var ev: Array = []
	if TK_ON: # đếm giờ tuyệt kĩ trước lượt thi triển: hiệu ứng mới tạo ở bước này không bị trừ 0,1s ngay
		Actives.tick(self, ev, DT)
		_tag_tk(ev, 0)
	PassiveFx.links(self, ev)
	for u in alive_u:
		# Đan sư: "cd" dành cho hồi máu, đánh thường dùng "acd" riêng
		var ck := "acd" if u.sect == "dan" else "cd"
		u[ck] = maxf(0.0, float(u[ck]) - DT)
		var in_r := in_range(u, enemies, u.range)
		if u.formation.has("swords") and t + EPS >= u.sword_next:
			var foe = nearest(u,alive_e)
			if foe != null:
				u.sword_next = t + 4.0
				ev.append([u,foe,u.dmg * 0.6 * u.formation.swords,false])
				add_vfx("kiem",u.pos,foe.pos,C_YEL,0.32,u.row,foe.row,u.el)
		if u.dmg > 0.0 and u[ck] <= EPS and not in_r.is_empty():
			var s0: Array = PassiveFx.strike(self, u, in_r[0], u.dmg)
			ev.append([u, in_r[0], s0[0], s0[1], -1, true]) # phần tử 4 = bạo kích (số nổi màu đỏ)
			if m.get("sword_speed",false) and u.sect == "kiem":
				u.sword_hits = mini(4,u.sword_hits + 1) if u.sword_target == in_r[0].ord else 0
				u.sword_target = in_r[0].ord
			u[ck] = 1.0 / (u.aspd * (1.0 + 0.03 * u.sword_hits + float(u.aura_aspd) + Actives.haste(u) + PassiveFx.aspd_bonus(self, u)))
			u.atk_t = 0.28
			u.attack_started = t
			add_vfx(u.sect, u.pos, in_r[0].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[0].row, u.el)
			if float(u.get("hn_t", 0.0)) > 0.0:
				vfx.back().claw = true # chỉ hình: đang hợp thể thì đòn thường là vệt móng
			if s0[1]:
				PassiveFx.emit(self, "crit", u, in_r[0])
			if u.sect == "loi":
				var sa: float = minf(float(VK.FX_CAPS.slow), PassiveFx.slow_amount(u) + g.sect_stat(u.u, "slow") + 0.1 * float(u.formation.get("wind",0)) + (0.1 if u.u.get("evolved","") != "" else 0.0))
				in_r[0].slow_t = 1.0
				in_r[0].slow_amt = sa
				_loi_splash(u, in_r[0], sa, ev)
			PassiveFx.after_attack(self, u, in_r, ev)
		if TK_ON:
			var n1 := ev.size()
			Actives.try_cast(self, u, ev)
			_tag_tk(ev, n1)
		if String(u.ult) != "" and t >= u.next_ult - EPS:
			_ult_tick(u, in_r, ev)
	for e in alive_e:
		if not e.alive or e.stun_t > 0.0:
			continue
		if _boss_s2_tick(e, ev): # đang tụ lực chiêu 2
			continue
		if float(e.s3_c) > 0.0: # đang hú Cửu Vĩ Hiệu Lệnh
			continue
		if e.beam and _lang_beam(e, ev):
			continue
		e.cd = maxf(0.0, e.cd - DT)
		var b = _enemy_target(e, units)
		if b != null and dist(e, b) > e.range + EPS and e.ai == "back":
			b = nearest(e, units) # mục tiêu hàng sau còn ngoài tầm: mổ người gần nhất trong lúc chờ
		if b != null and dist(e, b) <= e.range + EPS and e.cd <= EPS:
			e.cd = 1.0 / (e.aspd * (1.0 - Actives.weak(e)))
			e.atk_t = 0.28
			if s2_ready(e): # chiêu 2 boss thay lượt đánh thường
				_boss_s2(e, b, ev)
				continue
			e.bite_started = t
			if not e.boss and e.ai == "":
				e.scratch = not e.get("scratch", true)
			ev.append([e, b, e.dmg])
			if e.ai != "":
				add_vfx("enemy_bolt", e.pos, b.pos, VK.EL_COLOR[e.el], 0.3, e.row, b.row, e.el)
			else:
				add_vfx("claw", e.pos, b.pos, VK.EL_COLOR[e.el], 0.25, e.row, b.row, e.el)
			vfx[vfx.size() - 1].ent = e # lớp vẽ: đòn đánh thường theo loài (yeu_fx.gd)
	if not g.trials.is_empty():
		_trial_tick(alive_u,alive_e)
	for x in ev:
		hit(x[0], x[1], x[2], x.size() > 3 and bool(x[3]), int(x[4]) if x.size() > 4 else -1, x.size() > 5 and bool(x[5]))
	for u in units:
		u.inv_t = maxf(0.0, u.inv_t - DT)
	var died: Array = []
	for u in alive_u:
		if u.hp <= 0.0 and not Actives.cheat_death(self, u):
			if float(u.get("revive_pct", 0)) > 0.0:
				u.hp = u.max_hp * u.revive_pct / 100.0
				u.revive_pct = 0.0
				add_fx(u.pos, Txt.t("fx.revive"), C_YEL, -16.0, false, true, u.row)
				continue
			u.alive = false
			u.hp = 0.0
			died.append(u)
			add_vfx("unit_die", u.pos, u.pos, Color.WHITE, 0.3, u.row, u.row)
			add_fx(u.pos, Txt.t("fx.down"), C_LEAK, -16.0, false, true, u.row)
			note(Txt.t("log.unit_down", {"sect": VK.sect_name(u.sect)}))
	var burst: float = float(m.get("khac_burst", 0.0))
	var killed: Array = []
	for e in alive_e:
		if e.alive and e.hp <= 0.0:
			e.alive = false
			e.death_t = 0.6
			killed.append(e)
			react(e, "kill", "", e.last_khac)
			add_vfx("enemy_die", e.pos, e.pos, Color.WHITE, 0.3, e.row, e.row)
			note(Txt.t("log.kill_khac" if e.last_khac else "log.kill", {"enemy": e.name}))
			_enemy_dead(e)
	# Phần Thiên: yêu bị hạ bằng đòn khắc nổ lan
	if burst > 0.0:
		for k in killed:
			if not k.last_khac:
				continue
			add_fx(k.pos, Txt.t("fx.burst"), C_BAD, -20.0, true, false, k.row)
			for o in enemies:
				if o.alive and dist(o, k) <= 1.0 + EPS:
					var bd: float = enemy_dmg(o, burst)
					credit(k.get("last_src"), o, bd)
					o.hp -= bd
					add_fx(o.pos, dmg_text(bd), C_DMG, 0.0, false, false, o.row)
					react(o, "hit", "Hỏa")
					if o.hp <= 0.0:
						o.alive = false
						react(o, "kill")
						_enemy_dead(o)

	_boss_skills()
	_vu_heal()

	# hồi máu
	var low_mul: float = float(m.get("low_hp_heal_mult", 1.0))
	for u in alive_u:
		if u.sect != "dan" or g.u_heal(u.u) <= EPS: # Đan không có chỉ số hồi máu (chưa có bị động hồi) thì không hồi theo nhịp
			continue
		u.cd = maxf(0.0, u.cd - DT)
		if u.cd > EPS:
			continue
		var c := units.filter(func(o): return o != u and o.alive and dist(u, o) <= u.range + EPS and o.max_hp - o.hp > EPS)
		if c.is_empty():
			continue
		c.sort_custom(func(a, b):
			var ra: float = a.hp / a.max_hp
			var rb: float = b.hp / b.max_hp
			return ra < rb if absf(ra - rb) > EPS else a.ord < b.ord)
		PassiveFx.heal_round(self, u, c, low_mul)
		u.cd = HEAL_CD / (u.aspd * (1.0 + PassiveFx.heal_speed(u) + float(u.aura_aspd) + Actives.haste(u)))
		u.atk_t = 0.28
		u.attack_started = t

	# hồi sinh: Cửu Chuyển (Đan sư) trước, rồi Bất Diệt Đan
	for d in units:
		if not (String(d.ult) == "cuu_chuyen" and d.alive and not d.rev_used):
			continue
		var cand := died.filter(func(o): return o != d and not o.alive)
		if cand.is_empty():
			continue
		cand.sort_custom(func(a, b): return a.ord < b.ord)
		var c0 = cand[0]
		c0.alive = true
		c0.hp = c0.max_hp * 0.5
		c0.inv_t = maxf(float(c0.inv_t), VK.DAN_REVIVE_INV)
		d.rev_used = true
		add_fx(c0.pos, Txt.t("fx.soul_back"), C_BLUE, -24.0, true, true, c0.row)
	var rf: float = float(m.get("revive_first", 0.0))
	if rf > 0.0 and not revive_first_used:
		var cand2 := died.filter(func(o): return not o.alive)
		if not cand2.is_empty():
			cand2.sort_custom(func(a, b): return a.ord < b.ord)
			var c1 = cand2[0]
			c1.alive = true
			c1.hp = c1.max_hp * rf
			revive_first_used = true
			add_fx(c1.pos, Txt.t("fx.undying"), C_BLUE, -24.0, true, true, c1.row)

	for u in units:
		u.hit_t = maxf(0.0, u.hit_t - DT)
	for e in enemies:
		e.hit_t = maxf(0.0, e.hit_t - DT)

	n += 1
	t = n / 10.0
	if q.is_empty() and enemies.all(func(e): return not e.alive and not e.get("tamed", false)):
		over = "win"
	elif units.all(func(u): return not u.alive) or t >= TIME_LIMIT - EPS:
		_lose()


## Thua trận: mất 1 máu cho mỗi yêu còn sống hoặc chưa xuất hiện (boss tính BOSS_LOSS).
## Hộ Sơn Trận (block_first_leak): lần thua đầu tiên của ván chỉ mất nửa máu (làm tròn lên).
func _lose() -> void:
	over = "lose"
	survivors = 0
	var loss := 0
	for e in enemies:
		if e.alive or e.get("tamed", false):
			survivors += 1
			loss += VK.BOSS_LOSS if e.boss else 1
	for sp in q:
		survivors += 1
		loss += VK.BOSS_LOSS if VK.is_boss(sp.type) else 1
	if loss > 0 and bool(m.get("block_first_leak", false)) and not g.leak_block_used:
		g.leak_block_used = true
		var saved := loss / 2 # giữ phần làm tròn xuống → mất phần làm tròn lên
		loss -= saved
		add_fx(1.0, Txt.t("fx.gate_block", {"n": saved}), C_BLUE, 0.0, true, true, 1.0)
		note(Txt.t("log.gate_block", {"n": loss, "saved": saved}))
	if loss > 0:
		loss = maxi(1, loss - int(g.shop.eff("vein_loss_minus")))
	g.veins -= loss
	veins_lost = loss
	if loss > 0:
		add_vfx("leak", 0.0, 0.0, Color(1, 0.3, 0.2), 0.6, 1.0, 1.0)
		add_fx(1.0, Txt.t("fx.lose_veins", {"n": loss}), C_LEAK, 0.0, true, true, 1.0)
		note(Txt.t("log.team_down", {"left": survivors, "n": loss}))


## Lôi bạo (bẩm sinh): đòn thường của Lôi phù sư nổ lan lên yêu khác quanh mục tiêu; yêu bị lan cũng chậm.
## Bán kính / % cộng thêm từ Chưởng Tâm Lôi (splash_up), trần FX_CAPS. Đòn lan không gọi after_attack (không dây chuyền).
func _loi_splash(u, tg, slow_amt: float, ev: Array) -> void:
	var r: float = minf(float(VK.FX_CAPS.splash_r), VK.LOI_SPLASH_R + PassiveFx.splash_bonus(u, "r"))
	if String(u.get("ult", "")) == "loi_bao": # Lôi Bạo Thể: rộng gấp đôi (sau trần)
		r *= float(VK.ULTS.loi_bao.r_k)
		if show_fx("loi_bao", u, u, 4.0, 1.32): # chỉ hình: nhịp bùng hào quang thường trực của Lôi tu (battle_view._lb_aura)
			vfx[vfx.size() - 1].ent = u
		if show_fx("loi_bao_hit", u, tg, 0.0, 0.46): # chỉ hình (battle_view._lb_update): vòng nổ lan ở mục tiêu, đúng bán kính
			var lv: Dictionary = vfx[vfx.size() - 1]
			lv.ent = u
			lv.r = r
	var pct: float = minf(float(VK.FX_CAPS.splash_pct), VK.LOI_SPLASH_PCT + PassiveFx.splash_bonus(u, "pct"))
	if pct <= 0.0:
		return
	var any := false
	for o in enemies:
		if o.alive and o != tg and dist(o, tg) <= r + EPS:
			ev.append(PassiveFx.strike_ev(self, u, o, u.dmg * pct))
			PassiveFx.apply_slow(o, slow_amt, 1.0) # không hạ cấp chậm mạnh/lâu hơn đang có (Lôi Võng, Quý Thủy…)
			any = true
	if any and String(u.get("ult", "")) != "loi_bao": # Lôi Bạo Thể đã có vòng nổ riêng (loi_bao_hit)
		PassiveFx.emit(self, "blast", u, tg, 0.5)

## Thần thông theo nhịp của u (đã tới u.next_ult). Kim Thân / Hộ Giáo / Kiếm Vực / Lôi Bạo / Cửu Chuyển / Độc Kinh
## không theo nhịp: móc ở hit, step, _loi_splash, hồi sinh, PassiveFx.
## Linh thú và mộc ngẫu nằm ngoài danh sách đệ tử, không chiếm chỗ,
## không nhận thẻ, không giữ trận sau khi chủ bị hạ.
var tame_rng := RandomNumberGenerator.new()
var puppet_buffs: Array = []
var kh_seq := 0 # số nhóm nối tơ gần nhất (Actives._soul_link)


func tame(owner, e, duration: float) -> void:
	e.alive = false
	e.tamed = true
	companions.append({"owner":owner, "beast":e, "pet":true, "is_unit":true, "alive":true,
		"ord":ord, "el":e.el, "pos":e.pos, "row":e.row, "hp":e.hp, "max_hp":e.max_hp,
		"until":t + duration, "respawn":INF, "cd":t, "power_until":0.0, "fox":false, "range":e.range})
	ord += 1


func _release_beasts() -> void:
	for i in range(companions.size() - 1, -1, -1):
		var p = companions[i]
		if not p.has("beast") or p.until > t + EPS:
			continue
		companions.remove_at(i)
		var e = p.beast
		e.tamed = false
		e.alive = p.alive and p.hp > 0
		e.hp = maxf(0, p.hp)
		e.pos = p.pos
		e.row = p.row
		e.prev_pos = e.pos
		e.prev_row = e.row
		e.stun_t = 0.0
		e.slow_t = 0.0
		e.cd = maxf(0, p.cd - t)
		if e.alive:
			add_fx(e.pos, Txt.t("fx.untamed"), C_YEL, -16, false, false, e.row)


func deploy_puppet(owner, a: Dictionary, pw: float) -> Dictionary:
	var tank: bool = a.role == "guard"
	for i in range(companions.size() - 1, -1, -1):
		var old = companions[i]
		if a.role != "bomber" and old.owner.ord == owner.ord and old.get("role", "") == a.role: # rối nổ đang chạy thì để nổ nốt
			companions.remove_at(i)
	var hp := float(owner.max_hp) * float(a.hp) * pw
	var p := {"owner":owner, "role":a.role, "pet":true, "is_unit":true, "alive":true,
		"ord":ord, "el":owner.el, "pos":clampf(owner.pos + (1.05 if tank else -0.65), 0, 10),
		"row":clampf(owner.row + (0.28 if tank else -0.28), 0, 2), "hp":hp, "max_hp":hp,
		"until":t + float(a.dur), "duration":float(a.dur), "respawn":INF, "cd":t, "power_until":0.0, "fox":false,
		"range":0.85 if tank else 4.6, "mult":float(a.mult) * pw, "interval":1.4 if tank else 0.7}
	ord += 1
	companions.append(p)
	return p


func empower_puppets(a: Dictionary, pw: float) -> void:
	puppet_buffs = puppet_buffs.filter(func(buff): return buff.until > t)
	puppet_buffs.append({"until":t + float(a.dur), "atk":float(a.atk) * pw, "dr":float(a.dr)})


func puppet_bonus(stat: String) -> float:
	var best := 0.0
	for buff in puppet_buffs:
		if buff.until > t + EPS:
			best = maxf(best, buff[stat])
	return best


var companions: Array = []


func _summon(owner, temporary := false) -> void:
	var fox: bool = owner.sect == "thu"
	var hp: float = owner.max_hp * (0.65 if fox else 0.45)
	var p := {"owner":owner, "pet":true, "is_unit":true, "alive":true, "ord":ord,
		"el":owner.el, "pos":owner.pos, "row":clampf(owner.row + (0.45 if temporary else -0.35),0,2),
		"hp":hp, "max_hp":hp, "until":t + 5.0 if temporary else INF, "respawn":INF,
		"cd":0.0, "power_until":0.0, "fox":fox, "range":0.85 if fox else 3.5}
	ord += 1
	companions.append(p)


func _companion_strike(p, foe, multiplier: float, ev: Array) -> void:
	var owner = p.owner
	var power := 1.25 if owner.u.get("evolved","") != "" else 1.0
	if owner.sect == "khoi":
		power *= 1.0 + puppet_bonus("atk")
	if p.power_until > t:
		power *= 2.0
	power *= 1.0 + float(owner.get("pl_atk", 0.0)) # Phệ Linh
	ev.append([owner,foe,owner.dmg * multiplier * power,false])
	add_vfx(owner.sect,p.pos,foe.pos,VK.EL_COLOR[owner.el],0.26,p.row,foe.row,owner.el)
	if p.has("role"):
		vfx.back().puppet = p.role


func _tick_companions(foes: Array) -> void:
	var ev := []
	for i in range(companions.size()-1,-1,-1):
		var p = companions[i]
		var owner = p.owner
		if p.until <= t:
			companions.remove_at(i)
			continue
		if p.has("beast"):
			var enemy = nearest(p, foes)
			if enemy != null and p.alive:
				var e = p.beast
				approach(p, enemy, e.sp, p.range)
				if t + EPS >= p.cd and dist(p, enemy) <= p.range + EPS:
					p.cd = t + 1.0 / maxf(0.01, e.aspd)
					p.strike = t
					ev.append([owner, enemy, e.dmg])
					add_vfx("thu", p.pos, enemy.pos, C_BLUE, 0.24, p.row, enemy.row, p.el)
			continue
		if not owner.alive:
			if p.has("role"):
				companions.remove_at(i)
				continue
			p.alive = false
			p.respawn = t + 1.0
			continue
		if not p.alive:
			if t < p.respawn:
				continue
			p.pos = owner.pos
			p.row = owner.row
			p.hp = p.max_hp
			p.alive = true
		if p.get("role", "") == "bomber": # Bạo Liệt Khôi chạy và nổ trong Actives._bomb_step
			continue
		var hunt = owner.get("hunt_target")
		var hunting: bool = p.fox and t < owner.get("hunt_until", 0.0) and hunt != null and hunt.alive
		var foe = hunt if hunting else nearest(p,foes)
		if foe == null:
			continue
		var speed := 3.8 if hunting or p.get("role", "") == "guard" else (2.6 if p.fox else 1.6)
		approach(p,foe,speed,p.range)
		if t + EPS >= p.cd and dist(p,foe) <= p.range + EPS:
			p.cd = t + float(p.get("interval", 1.1 if p.fox else 1.4))
			p.strike = t
			var mult := float(p.get("mult", 0.78 if p.fox else 0.9))
			_companion_strike(p,foe,mult * (float(owner.hunt_k) if hunting else 1.0),ev)
	for event in ev:
		hit(event[0],event[1],event[2])


func school_cast(u, ev: Array) -> void:
	match u.sect:
		"thu":
			for p in companions:
				if p.owner.ord == u.ord and p.fox and p.until < INF:
					p.until = t + 5.0
					p.alive = true
					p.hp = p.max_hp
					return
			_summon(u,true)
		"tran":
			for ally in units:
				if ally.alive and dist(u,ally) <= 2.0:
					ally.shield += ally.max_hp * 0.06
		"khoi":
			for p in companions:
				if p.owner.ord == u.ord and p.alive:
					var target = nearest(p,enemies)
					if target != null:
						for i in 3:
							_companion_strike(p,target,0.6,ev)


func _school_ult(u, data: Dictionary, ev: Array) -> void:
	u.next_ult += data.every
	add_fx(u.pos,VK.ult_name(u.ult),C_YEL,-22,true,true,u.row)
	if u.sect == "tran":
		var affected: Array = []
		if u.ult == "dia_phuc":
			for foe in in_range(u,enemies,u.range):
				affected.append(foe)
				foe.stun_t = maxf(foe.stun_t,0.4 if foe.boss else 1.0)
		else:
			for ally in units:
				if ally.alive and dist(u,ally) <= 2.0:
					affected.append(ally)
					if u.ult == "thien_can":
						ally.shield += ally.max_hp * 0.12
					else:
						ally.hp = minf(ally.max_hp,ally.hp+ally.max_hp*0.1)
		tran_fx(u.ult, u, u, u.range if u.ult == "dia_phuc" else 2.0, {"dia_phuc":1.0,"thien_can":2.0,"sinh_mon":1.7}[u.ult], affected)
		return
	if u.ult == "bach_ho":
		u.hp = minf(u.max_hp,u.hp+u.max_hp*0.08)
	for p in companions:
		if not p.alive or p.owner.ord != u.ord or p.has("beast") or p.has("role"):
			continue
		var target = nearest(p,enemies)
		match u.ult:
			"than_thu": p.power_until = t + 8.0
			"bach_ho": p.hp = minf(p.max_hp,p.hp+p.max_hp*0.25)
			"da_liep":
				for foe in enemies:
					if foe.alive and foe.hp < target.hp:
						target = foe
				if target != null:
					_companion_strike(p,target,2.5,ev)
			"thien_co_no":
				if target != null:
					for i in 4:
						_companion_strike(p,target,0.8,ev)
			"dong_giap":
				var weak = u
				for ally in units:
					if ally.alive and ally.hp/ally.max_hp < weak.hp/weak.max_hp:
						weak = ally
				weak.shield += weak.max_hp * 0.22
			"pha_quan":
				if target != null:
					for foe in in_range(target,enemies,1.5):
						_companion_strike(p,foe,1.8,ev)


func _ult_tick(u, in_r: Array, ev: Array) -> void:
	var id: String = String(u.ult)
	var d: Dictionary = VK.ULTS.get(id, {})
	if u.sect in ["thu","tran","khoi"] and not d.is_empty():
		if float(u.get("hn_t", 0.0)) > 0.0:
			return # đang hợp thể: chờ linh hồ trở lại
		_school_ult(u,d,ev)
		return
	match id:
		"van_kiem":
			u.next_ult += 5.0
			for e in in_r:
				ev.append([u, e, 12.0])
				add_vfx("van_kiem", u.pos, e.pos, VK.EL_COLOR[u.el], 0.6, u.row, e.row, u.el)
			if not in_r.is_empty():
				add_fx(u.pos, Txt.t("fx.ult_swords"), C_YEL, -20.0, true, true, u.row)
		"thien_loi":
			u.next_ult += 6.0
			if not in_r.is_empty():
				var e0 = in_r[0]
				e0.stun_t = maxf(e0.stun_t, 0.75 if e0.boss else 1.5)
				add_vfx("thien_loi", e0.pos, e0.pos, Color(1, 0.9, 0.5), 0.5, e0.row, e0.row, u.el)
				add_fx(e0.pos, Txt.t("fx.stunned"), C_YEL, -20.0, true, false, e0.row)
		"ban_thach":
			u.next_ult += float(d.every)
			var any := false
			for e in enemies:
				if e.alive and dist(u, e) - float(e.get("body", 0.0)) <= float(d.r) + EPS:
					e.stun_t = maxf(e.stun_t, float(d.boss_stun) if e.boss else float(d.stun))
					ev.append([u, e, float(u.max_hp) * float(d.hp_k)])
					any = true
			if any:
				if show_fx("ban_thach", u, u, 0.0, 2.6): # chỉ hình (battle_view._bt_*): đất nứt + bụi + đá văng
					vfx[-1].ent = u
					vfx[-1].r = float(d.r)
				add_fx(u.pos, Txt.t("fx.ult_quake"), C_YEL, -20.0, true, true, u.row)
		"doan_hon":
			u.next_ult += float(d.every)
			var tg = null
			for e in in_r:
				if tg == null or e.hp > tg.hp + EPS or (absf(e.hp - tg.hp) <= EPS and e.ord < tg.ord):
					tg = e
			if tg != null:
				ev.append(PassiveFx.strike_ev(self, u, tg, u.dmg * float(d.mult)))
				if show_fx("doan_hon", u, tg, 0.0, 0.76): # chỉ hình (battle_view._dh_update): nhát chém cong trên yêu, bám theo yêu
					vfx[-1].ent = tg
				add_fx(u.pos, Txt.t("fx.ult_sever"), C_YEL, -20.0, true, true, u.row)
		"loi_kiep":
			u.next_ult += float(d.every)
			var pool: Array = enemies.filter(func(e): return e.alive)
			pool.sort_custom(func(a, b): return a.hp > b.hp if absf(a.hp - b.hp) > EPS else a.ord < b.ord)
			var j := 0
			for e in pool.slice(0, int(d.n)):
				ev.append([u, e, float(d.dmg) * float(u.pm)])
				if show_fx("loi_kiep", u, e, 0.0, 1.42): # chỉ hình (battle_view._lk_*): mây giông + sét giáng xuống yêu
					vfx[-1].ent = e
					vfx[-1].seed = float(j * 19 + 3)
				j += 1
			if not pool.is_empty():
				add_fx(u.pos, Txt.t("fx.ult_thunder"), C_YEL, -20.0, true, true, u.row)
		"van_linh":
			u.next_ult += float(d.every)
			if show_fx("van_linh", u, u, 0.0, 2.1): # chỉ hình (battle_view._vl_update): sóng ngọc lan từ chân Đan sư
				vfx[-1].ent = u
			for o in units:
				if not o.alive:
					continue
				var amt: float = minf(float(o.max_hp) * float(d.pct), float(o.max_hp) - float(o.hp))
				o.hp += amt
				if amt >= 0.5:
					add_num(o, amt, "heal", C_HEAL, -12.0)
					if show_fx("van_linh_heal", u, o, 0.0, 1.75): # chỉ hình: vòng ngọc + đốm sáng trên người được hồi
						vfx[-1].ent = o
			add_fx(u.pos, Txt.t("fx.ult_elixir"), C_HEAL, -20.0, true, true, u.row)
		_:
			u.next_ult = INF # thần thông không theo nhịp


func run_to_end() -> void:
	var guard := 0
	while over == "" and guard < 20000:
		step()
		guard += 1
