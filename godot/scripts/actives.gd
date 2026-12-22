extends RefCounted
## Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md).
## Phần thuần: kho chiêu, cấp, hợp thành, chữ mô tả. Phần trong trận (cast / tick) ở cuối file — battle.gd chỉ gọi.

const VK = preload("res://scripts/data.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const EPS := 1e-6
const C_HEAL := Color(0.45, 1.0, 0.6) # = Battle.C_HEAL


## Chiêu không gọi câu phụ của môn (Battle.school_cast): Khôi Lỗi tự triệu hồi / tăng lực, Hợp Nhất bỏ linh hồ chặn đường.
const NO_SCHOOL := ["tame", "puppet", "overdrive", "soul_link", "substitute", "bomb", "merge"]

## Người đang thi triển / chủ vùng đang chạy (chỉ để _vfx gắn v.src cho lớp hiển thị).
static var _caster = null

## Id tuyệt kĩ của môn, đúng thứ tự khai báo trong VK.ACTIVES.
static func pool(sect: String) -> Array:
	var out: Array = []
	for id in VK.ACTIVES:
		if VK.ACTIVES[id].sect == sect:
			out.append(id)
	return out


## Rút 1 tuyệt kĩ của môn bằng luồng r (Game.tk_rng — không đụng luồng bàn quay).
static func roll(sect: String, r: RandomNumberGenerator) -> String:
	var p: Array = pool(sect)
	return p[r.randi_range(0, p.size() - 1)]


## Tuyệt kĩ của đệ tử u; đệ tử dựng tay (test) không có "tk" thì lấy chiêu đầu kho của môn.
static func unit_tk(u) -> String:
	var id := String(u.get("tk", ""))
	return id if VK.ACTIVES.has(id) else String(pool(String(u.sect))[0])


## Bậc tuyệt kĩ của u: theo cảnh giới (VK.SKILL_BASE_LV + realm) + 1 nếu đã nhận thẻ Thăng Cấp (u.tk_up). Không còn cấp
## riêng tăng qua hợp thành (2026-12-21).
static func unit_lv(u) -> int:
	return clampi(VK.SKILL_BASE_LV + int(u.get("realm", 0)) + int(u.get("tk_up", 0)), 1, VK.TK_MAX_LV)


## Số bậc cộng thêm từ thẻ Thăng Cấp (0/1).
static func unit_up(u) -> int:
	return clampi(int(u.get("tk_up", 0)), 0, 1)


static func tk_name(id: String) -> String:
	return String(VK.ACTIVES[id].name)


## Hệ số sức mạnh theo bậc: +20% mỗi bậc trên 1 (Luyện Khí = bậc 3 = ×1,4).
static func power(lv: int) -> float:
	return 1.0 + 0.2 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1)


## Hồi chiêu theo bậc: −5% mỗi bậc trên 1.
static func cd(id: String, lv: int) -> float:
	return float(VK.ACTIVES[id].cd) * (1.0 - 0.05 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1))


## Tuyệt kĩ sau khi d hợp vào t: [id, tk_up]. Hợp thành không tăng bậc. Cùng chiêu → giữ Thăng Cấp nếu một bên có;
## khác chiêu → giữ chiêu của t, trừ khi chỉ d đã Thăng Cấp thì lấy chiêu (và Thăng Cấp) của d.
static func merged(t, d) -> Array:
	var ta: String = unit_tk(t)
	var ua: int = unit_up(t)
	var tb: String = unit_tk(d)
	var ub: int = unit_up(d)
	if ta == tb:
		return [ta, maxi(ua, ub)]
	if ub > ua:
		return [tb, ub]
	return [ta, ua]


# ---------- Hoá tuyệt kĩ (VK.TK_HOA) ----------
## Đệ tử u đã Hoá tuyệt kĩ chưa (u.tk_hoa; trong trận f.tk_hoa).
static func is_hoa(u) -> bool:
	return bool(u.get("tk_hoa", false))


static func hoa_name(id: String) -> String:
	return String(VK.TK_HOA[id].name)


## Tên chiêu đang dùng (tên Hoá nếu đã Hoá).
static func unit_tk_name(u) -> String:
	var id := unit_tk(u)
	return hoa_name(id) if is_hoa(u) else tk_name(id)


## Tham số chiêu id (bản Hoá nếu hoa): bản gốc + đè trường của VK.TK_HOA (r_k nhân bán kính). Không đổi bảng gốc.
static func params(id: String, hoa: bool) -> Dictionary:
	var a: Dictionary = VK.ACTIVES[id]
	if not hoa:
		return a
	var o: Dictionary = a.duplicate()
	for k in VK.TK_HOA[id]:
		o[k] = VK.TK_HOA[id][k]
	if o.has("r_k"):
		o.r = float(o.r) * float(o.r_k)
	if o.has("dmg_k"):
		o.dmg = float(o.dmg) * float(o.dmg_k)
	o["hoa"] = true
	return o


## Hoá sau khi d hợp vào t, chiêu kết quả tk: Hoá đi theo chiêu (cùng chiêu lấy OR; khác chiêu chỉ giữ Hoá của bên có
## chiêu thắng). Luật cách (a): Hoá của nguồn nhận ở mốc cao hơn cảnh giới đích bị bỏ. lost = tên Hoá bị mất.
static func merged_hoa(t, d, tk: String) -> Dictionary:
	var th: bool = is_hoa(t) and unit_tk(t) == tk
	var dh: bool = is_hoa(d) and unit_tk(d) == tk and int(d.get("tk_hoa_realm", 0)) <= int(t.realm)
	var realm := 0
	if th:
		realm = int(t.get("tk_hoa_realm", 0))
	if dh:
		realm = int(d.get("tk_hoa_realm", 0)) if not th else mini(realm, int(d.get("tk_hoa_realm", 0)))
	var lost: Array = []
	if is_hoa(t) and unit_tk(t) != tk:
		lost.append(hoa_name(unit_tk(t)))
	if is_hoa(d) and not dh and not (th and unit_tk(d) == tk):
		lost.append(hoa_name(unit_tk(d)))
	return {"hoa": th or dh, "realm": realm, "lost": lost}


## Một câu mô tả cơ chế Hoá của chiêu id ở cấp lv.
static func hoa_text(id: String, lv: int) -> String:
	var h: Dictionary = VK.TK_HOA[id]
	var a: Dictionary = VK.ACTIVES[id]
	match String(a.kind):
		"puppet": return "Tăng máu hộ vệ thêm 50%." if a.role == "guard" else "Tăng hệ số sát thương mỗi phát lên 130% công trước các hệ số tăng lực."
		"overdrive": return "Kéo dài 7 giây, giảm 40% sát thương nhận vào."
		"tame": return "Tăng xác suất thu phục cơ bản lên 80%, tối đa 90%."
		"hunt": return "Linh hồ săn đuổi trong 6 giây, đòn thường khi săn gây thêm 50% sát thương."
		"stampede": return "Sau %s giây, đàn thú thứ hai lao qua cùng đường, gây %s sát thương và choáng %s giây." % [num(h.echo_t), _pct(h.echo_k), num(h.echo_stun)]
		"soul_link": return "Nối tối đa %d yêu. Khi một yêu bị nối chết, các yêu còn lại choáng %s giây. Boss chỉ choáng nửa thời gian." % [int(h.n), num(h.death_stun)]
		"mark": return "Khi mục tiêu chết, ấn nhảy sang yêu khác trong %s ô với thời gian còn lại." % num(h.jump_r)
		"substitute": return "Khi rối vỡ, yêu trong %s ô quanh người được cứu choáng %s giây. Boss chỉ choáng nửa thời gian." % [num(h.stun_r), num(h.stun)]
		"bomb": return "Sau %s giây, %d rối con rơi xuống các yêu gần tâm nổ nhất trong %s ô. Mỗi con nổ gây %s công trong bán kính %s ô." % [num(h.echo_t), int(h.n), num(h.child_reach), _pct(h.child_k * power(lv)), num(h.child_r)]
		"merge": return "Khi hết hợp thể, linh hồ vồ yêu gần nhất, gây sát thương bằng %s lần công." % num(h.pounce * power(lv))
		"devour": return "Hạ được yêu bằng chiêu này thì hoàn %s hồi chiêu. Tính chung trần hoàn hồi chiêu %s mỗi lần dùng." % [_pct(h.refund), _pct(VK.TK_REFUND_CAP)]
		"roar": return "Sau %s giây, gầm lần nữa, gây %s sát thương lần đầu và choáng %s giây." % [num(h.echo_t), _pct(h.echo_k), num(h.echo_stun)]
		"guard": return "Khi giáp vỡ hoặc hết hạn, gây nổ trong bán kính %s ô. Sát thương bằng %s lượng sát thương giáp đã chặn." % [num(h.burst_r), _pct(h.burst_k)]
		"dash": return "Kéo yêu thường trúng chiêu về điểm dừng rồi gây nổ với %s sát thương ban đầu trong bán kính %s ô." % [_pct(h.blast_k), num(h.blast_r)]
		"sky_strike": return "Giáng %d kiếm lên tối đa %d yêu nhiều máu nhất. Mỗi kiếm gây %s sát thương gốc. Kiếm dư đánh lại các mục tiêu đó với %s sát thương gốc." % [int(h.swords), int(h.swords), _pct(h.sword_k), _pct(h.extra_k)]
		"sword_array":
			if h.get("follow", false):
				return "Kiếm trận đi theo mục tiêu và có bán kính gấp %s lần. Khi mục tiêu bị hạ, trận đứng yên." % num(h.r_k)
			return "Kiếm trận đứng yên, bán kính tăng từ %s lên %s ô. Nhốt yêu trong trận và chém lần lượt từng yêu." % [num(a.r), num(h.r)]
		"six_beams": return "Dồn %d đạo kiếm khí vào yêu gần nhất. Đạo cuối gây sát thương gấp %s lần nếu cả %d đạo đều trúng." % [int(a.n), num(h.last_k), int(a.n)]
		"net": return "Khi mục tiêu bị hạ, lưới lan sang một yêu trong bán kính %s ô và kéo dài nửa thời gian. Chỉ lan một lần." % num(h.spread_r)
		"field": return "Mỗi nhịp kéo yêu về tâm %s ô, riêng boss là %s ô. Sát thương mỗi nhịp tăng lên %s lần." % [num(h.pull), num(h.boss_pull), num(h.dmg_k)]
		"smite": return "Tia sét thứ hai đánh yêu nhiều máu nhất còn lại, gây %s sát thương của tia đầu." % _pct(h.second_k)
		"buff": return "Người nhận buff hồi %s máu tối đa mỗi giây. Khi hết hạn, buff chuyển sang một đồng đội trong bán kính %s ô và kéo dài nửa thời gian." % [_pct(h.regen), num(h.spread_r)]
		"heal_array": return "Mỗi nhịp hồi máu gây sát thương cho yêu trong trận bằng %s lượng máu hồi mỗi nhịp." % _pct(h.drain_k)
		"debuff": return "Yêu bị suy yếu nhận thêm %s sát thương từ mọi nguồn" % _pct(h.amp)
	return ""


# ---------- Thẻ đột phá: buff tuyệt kĩ (VK.TK_BUFFS) ----------
## Id các buff thường trực của u, theo thứ tự nhận (u.tk_buffs = [{"id", "realm"}]).
static func unit_buffs(u) -> Array:
	return u.get("tk_buffs", []).map(func(e): return String(e.id))


## Buff b có tác dụng với chiêu tk không; up = số Thăng Cấp đã nhận (Thăng Cấp chỉ một lần; Quảng Vực / Bạo Phát theo kind).
static func buff_ok(tk: String, b: String, up: int) -> bool:
	var kind := String(VK.ACTIVES[tk].kind)
	match b:
		"lv": return up < 1
		"area": return VK.TKB_AREA_FIELDS.has(kind)
		"crit": return VK.TKB_CRIT_KINDS.has(kind)
	return VK.TK_BUFFS.has(b)


## Buff hợp lệ đầu tiên (thứ tự VK.TK_BUFFS, bỏ lv) chưa có trong own; "" nếu hết.
static func _first_free_buff(tk: String, own: Array) -> String:
	for b in VK.TK_BUFFS:
		if b != "lv" and not own.has(b) and buff_ok(tk, b, 0):
			return b
	return ""


## Danh sách buff (dict {id, realm}) sau khi áp lên chiêu tk: buff không hợp chiêu đổi thành buff hợp lệ chưa có
## đầu tiên (giữ realm), không còn thì bỏ. Không đổi mảng gốc.
static func fix_buffs(tk: String, buffs: Array) -> Array:
	return _resolve_buffs(tk, buffs).buffs


static func _resolve_buffs(tk: String, buffs: Array) -> Dictionary:
	var out: Array = []
	var replacements := {}
	var kept := PackedStringArray()
	var own: Array = []
	for e in buffs:
		if buff_ok(tk, String(e.id), 0):
			out.append(e.duplicate())
			own.append(String(e.id))
			kept.append(String(e.id))
	for e in buffs:
		if buff_ok(tk, String(e.id), 0):
			continue
		var nb := _first_free_buff(tk, own)
		replacements[String(e.id)] = nb
		if nb != "":
			out.append({"id": nb, "realm": int(e.realm)})
			own.append(nb)
	return {"buffs": out, "kept": kept, "replaced": replacements}


## Kết quả dùng chung cho thẻ xem trước và Game.pick_boon. Chỉ sao chép dữ liệu tuyệt kỹ.
static func transform_result(u, card: String, realm: int) -> Dictionary:
	var change := card.begins_with("tks:")
	var rest := card.substr(4) if change else ""
	var target := rest.get_slice("+", 0) if change else unit_tk(u)
	var result := _resolve_buffs(target, u.get("tk_buffs", [])) if change else {
		"buffs": u.get("tk_buffs", []).duplicate(true), "kept": unit_buffs(u), "replaced": {}}
	var gift := rest.get_slice("+", 1) if rest.contains("+") and result.buffs.size() < VK.TK_BUFF_SLOTS else ""
	if gift != "":
		result.buffs.append({"id": gift, "realm": realm})
	var state := {
		"tk": target, "tk_up": unit_up(u), "realm": int(u.get("realm", 0)),
		"tk_hoa": not change or is_hoa(u), "tk_hoa_realm": u.get("tk_hoa_realm", 0) if change else realm,
		"tk_buffs": result.buffs,
	}
	return {"state": state, "kept": result.kept, "replaced": result.replaced, "gift": gift}


static func transform_preview(u, card: String, realm: int) -> Dictionary:
	var result := transform_result(u, card, realm)
	var state: Dictionary = result.state
	var stats := unit_preview(state, unit_lv(state))
	var notes := PackedStringArray()
	if card != "tkh" and is_hoa(u):
		notes.append("Vẫn giữ Hoá")
	if not result.kept.is_empty():
		var names := PackedStringArray()
		for id in result.kept:
			names.append(buff_name(id))
		notes.append("Giữ lại · " + ", ".join(names))
	for old in result.replaced:
		var replacement: String = result.replaced[old]
		if replacement.is_empty():
			notes.append("Mất · " + buff_name(old))
		else:
			notes.append("Thay · %s → %s" % [buff_name(old), buff_name(replacement)])
	if result.gift != "":
		notes.append("Nhận thêm · " + buff_name(result.gift))
	return {"title": unit_tk_name(state), "lv": unit_lv(state), "cd": stats.cd, "detail": stats.detail, "notes": notes}


## Buff sau khi d hợp vào t (luật cách (a)): nguồn chỉ góp buff nhận ở mốc ≤ cảnh giới của đích; giữ buff đích trước,
## thêm buff nguồn chưa trùng tới đủ VK.TK_BUFF_SLOTS; rồi hợp với chiêu kết quả tk. lost = id buff của nguồn bị bỏ.
static func merged_buffs(t, d, tk: String) -> Dictionary:
	var out: Array = []
	var own: Array = []
	for e in t.get("tk_buffs", []):
		out.append(e.duplicate())
		own.append(String(e.id))
	var lost: Array = []
	for e in d.get("tk_buffs", []):
		var id := String(e.id)
		if own.has(id):
			continue
		if int(e.realm) > int(t.realm) or out.size() >= VK.TK_BUFF_SLOTS:
			lost.append(id)
			continue
		out.append(e.duplicate())
		own.append(id)
	return {"buffs": fix_buffs(tk, out), "lost": lost}


## Thẻ tuyệt kĩ của một lượt đột phá (rút bằng r = Game.boon_rng): Tăng lực · Hoá ("tkh"; đã Hoá thì Tăng lực khác) ·
## Đổi chiêu. Thiếu buff thì bù bằng Đổi chiêu sang chiêu còn lại. Thẻ: "tkb:<buff>", "tkh", "tks:<tk>" hoặc
## "tks:<tk>+<buff>" (đổi chiêu khi còn ô: tặng thêm buff). Không trùng thẻ.
static func offer_tk(u, r: RandomNumberGenerator) -> Array:
	var tk := unit_tk(u)
	var up := unit_up(u)
	var own := unit_buffs(u)
	var cand: Array = []
	for b in VK.TK_BUFFS:
		if own.has(b) or not buff_ok(tk, b, up):
			continue
		cand.append(b) # đủ ô buff vẫn rút được: chọn thì thay một buff cũ (Game.pick_boon replace)
	var cards: Array = []
	for i in 2:
		if i == 1 and not is_hoa(u):
			cards.append("tkh")
			continue
		if cand.is_empty():
			continue
		var k := r.randi_range(0, cand.size() - 1)
		cards.append("tkb:" + String(cand[k]))
		cand.remove_at(k)
	var others: Array = pool(String(u.sect)).filter(func(id): return id != tk)
	while cards.size() < 3 and not others.is_empty():
		var k := r.randi_range(0, others.size() - 1)
		var s: String = others[k]
		others.remove_at(k)
		var c := "tks:" + s
		var kept: Array = fix_buffs(s, u.get("tk_buffs", [])).map(func(e): return String(e.id))
		if kept.size() < VK.TK_BUFF_SLOTS: # đổi chiêu còn ô thì tặng thêm buff
			var g := _first_free_buff(s, kept)
			if g != "":
				c += "+" + g
		cards.append(c)
	if cards.size() > 3:
		cards.resize(3)
	return cards


## Tên buff.
static func buff_name(b: String) -> String:
	return String(VK.TK_BUFFS[b].name)


## Mô tả một buff với chiêu tk.
static func buff_text(b: String, tk: String) -> String:
	match b:
		"lv": return "Tuyệt kỹ mạnh thêm một bậc: +%s sức mạnh, −%s hồi chiêu. Chỉ nhận một lần." % [_pct(0.2), _pct(0.05)]
		"cd": return "Giảm %s thời gian hồi chiêu. Đầu trận, dùng tuyệt kỹ sớm hơn %s giây." % [_pct(1.0 - VK.TKB_CD), num(VK.TKB_FIRST)]
		"pow":
			var effect: String = {
				"guard": "lượng giáp nhận được", "heal_array": "lượng máu hồi",
				"soul_link": "sát thương và phần san (tối đa 50%)", "mark": "sát thương đòn vồ",
				"substitute": "lượng máu giữ lại", "bomb": "máu khôi lỗi và sát thương nổ", "merge": "mức cộng công và tốc đánh",
				"puppet": "máu và sát thương khôi lỗi", "overdrive": "mức cộng công cho khôi lỗi", "tame": "xác suất thu phục (tối đa 90%)", "buff": "mức cộng công và tốc đánh", "debuff": "mức giảm công, tốc chạy và tốc đánh của mục tiêu",
			}.get(VK.ACTIVES[tk].kind, "sát thương tuyệt kỹ")
			return "Tăng %s %s." % [_pct(VK.TKB_POW - 1.0), effect]
		"first_power": return "Lần dùng tuyệt kỹ đầu tiên trong trận mạnh gấp %s lần." % num(VK.TKB_FIRST_POWER)
		"area":
			var f: Array = VK.TKB_AREA_FIELDS.get(String(VK.ACTIVES[tk].kind), [])
			var parts: Array = []
			for k in f:
				if k == "+n":
					continue
				parts.append({"r": "bán kính", "dur": "thời gian duy trì", "reach": "tầm lao", "pierce_r": "tầm xuyên", "slow_dur": "thời gian làm chậm", "splash_r": "bán kính lan"}[k])
			return "Tăng %s %s." % [_pct(VK.TKB_AREA - 1.0), " và ".join(parts)] + (" Thêm một mục tiêu." if f.has("+n") else "")
		"crit": return "Tuyệt kỹ có %s cơ hội gây sát thương gấp %s lần." % [_pct(VK.TKB_CRIT_RATE), num(VK.TKB_CRIT_MULT)]
	return ""


## Tiêu đề + mô tả một thẻ tuyệt kĩ cho đệ tử u: [tiêu đề, mô tả].
static func card_text(card: String, u) -> Array:
	var tk := unit_tk(u)
	if card == "tkh" or card.begins_with("tks:"):

		var preview := transform_preview(u, card, int(u.get("realm", 0)))
		var tag := "Hoá" if card == "tkh" else "Đổi chiêu"
		return [tag + " · " + preview.title, "\n".join(preview.notes) + ("\n" if not preview.notes.is_empty() else "") + preview.detail]
	if card.begins_with("tkb:"):
		var b := card.substr(4)
		var title := "Tăng lực · %s" % buff_name(b)
		if b == "lv":
			return [title, buff_text(b, tk)]
		if unit_buffs(u).size() >= VK.TK_BUFF_SLOTS:
			return [title, buff_text(b, tk) + "\nĐã đủ %d tăng lực. Chọn một tăng lực để thay." % VK.TK_BUFF_SLOTS]
		return [title, buff_text(b, tk)]
	return [card, ""]


## Số gọn kiểu Việt: 3.0 → "3", 5.4 → "5,4".
static func num(x: float) -> String:
	if is_equal_approx(x, round(x)):
		return str(int(round(x)))
	return str(snappedf(x, 0.01)).replace(".", ",")


static func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


## Hiệu ứng của tuyệt kĩ id ở cấp lv (một câu, số đã nhân sức mạnh).
static func effect_text(id: String, lv: int) -> String:
	return _describe_effect(VK.ACTIVES[id], power(lv))


static func _describe_effect(a: Dictionary, pw: float) -> String:
	var extra := {"thu":"Gọi thêm linh hồ trong 5 giây.", "tran":"Đồng đội trong 2 ô nhận khiên bằng 6% máu tối đa.", "khoi":""}
	var detail := _effect_text(a, pw)
	var sect: String = a.sect
	return detail + " · " + extra[sect] if extra.has(sect) and a.kind not in NO_SCHOOL else detail


static func _effect_text(a: Dictionary, pw: float) -> String:
	match String(a.kind):
		"puppet":
			var role := "hộ vệ tuyến đầu, thu hút yêu thường trong 2 ô" if a.role == "guard" else "xạ thủ tuyến sau, bắn mỗi 0,7 giây"
			return "Gọi %s trong %s giây. Máu bằng %s máu tối đa của chủ, mỗi đòn gây %s công của chủ. Gọi lại sẽ thay thế con cũ." % [role, num(a.dur), _pct(a.hp * pw), _pct(a.mult * pw)]
		"overdrive":
			return "Trong %s giây, toàn bộ khôi lỗi phe ta, kể cả con mới gọi, tăng %s công và giảm %s sát thương nhận vào." % [num(a.dur), _pct(a.atk * pw), _pct(a.dr)]
		"tame":
			return "Có %s cơ hội thu phục yêu thường gần nhất trong %s ô. Yêu chiến đấu cho mình %s giây rồi trở về phe địch nếu còn sống. Thất bại vẫn hồi chiêu." % [_pct(tame_chance(a, pw)), num(a.r), num(a.dur)]
		"soul_link":
			return "Nối tơ tối đa %d yêu gần nhất trong tầm, gây sát thương bằng %s công cho mỗi con. Trong %s giây, khi một yêu bị nối trúng đòn, các yêu còn lại chịu %s sát thương đó. Boss chỉ chịu một nửa phần san." % [int(a.n), _pct(a.mult * pw), num(a.dur), _pct(link_share(a, pw))]
		"mark":
			return "Linh hồ vồ yêu nhiều máu nhất trong tầm đánh mở rộng thêm %s ô, ưu tiên boss, gây sát thương bằng %s lần công. Mục tiêu chịu thêm %s sát thương từ mọi nguồn trong %s giây." % [num(a.extra), num(a.mult * pw), _pct(a.amp), num(a.dur)]
		"substitute":
			return "Gắn rối thế thân lên đồng đội có tỉ lệ máu thấp nhất trong %s giây. Lần đầu máu về 0, rối vỡ thay: người đó còn %s máu tối đa và miễn sát thương %s giây." % [num(a.dur), _pct(keep_pct(a, pw)), num(a.inv)]
		"bomb":
			return "Thả rối chạy vào cụm yêu đông nhất trong tầm đánh mở rộng thêm %s ô rồi nổ, gây %s công lên mọi yêu trong bán kính %s ô. Rối có %s máu tối đa của chủ, bị hạ giữa đường thì nổ tại chỗ." % [num(a.extra), _pct(a.mult * pw), num(a.r), _pct(a.hp * pw)]
		"merge":
			return "Linh hồ nhập vào chủ nhân trong %s giây: +%s công, +%s tốc đánh, hồi máu bằng %s sát thương gây ra. Trong lúc đó linh hồ rời sân, sau đó trở lại với đầy máu." % [num(a.dur), _pct(a.atk * pw), _pct(a.aspd * pw), _pct(a.leech)]
		"devour":
			return "Cắn yêu ít máu nhất trong tầm, gây sát thương bằng %s lần công. Hạ được yêu thì chủ nhân và linh hồ thêm %s công tới hết đợt, cộng dồn tối đa %d lần." % [num(a.mult * pw), _pct(a.stack), int(a.max)]
		"hunt":
			return "Lệnh cho linh hồ vồ yêu ít máu nhất, gây %s lần công và tập trung săn mục tiêu đó trong %s giây." % [num(a.mult * pw), num(a.dur)]
		"stampede":
			return "Đàn linh thú lao thẳng %s ô về phía trước trên dải rộng %s ô, gây %s sát thương × hệ số tu vi, choáng %s giây và đẩy lùi yêu thường. Boss chỉ choáng nửa thời gian." % [num(a.r), num(2.0 * a.half_width), num(a.dmg * pw), num(a.stun)]
		"roar":
			return "Yêu trong bán kính %s ô chịu %s sát thương × hệ số tu vi và choáng %s giây. Boss chỉ choáng nửa thời gian. Yêu thường còn bị đẩy lùi." % [num(a.r), num(a.dmg * pw), num(a.stun)]
		"guard":
			return "Trong %s giây, nhận giáp bằng %s máu tối đa, giảm %s sát thương phải chịu và buộc yêu trong bán kính %s ô tấn công mình." % [num(a.dur), _pct(a.shield * pw), _pct(a.dr), num(a.r)]
		"dash":
			return "Lao tới yêu gần nhất trong %s ô, gây sát thương bằng %s lần công và đẩy lùi mục tiêu. Yêu cùng hàng phía sau trong %s ô chịu %s sát thương của đòn này." % [num(a.reach), num(a.mult * pw), num(a.pierce_r), _pct(a.pierce)]
		"sky_strike":
			if a.has("swords"):
				return "Giáng %d kiếm lên các yêu nhiều máu nhất. %s" % [int(a.swords), _rain_damage(a, pw)]
			return "Giáng kiếm vào yêu gần tông môn nhất trên toàn sân, gây sát thương bằng %s lần công." % num(a.mult * pw)
		"sword_array":
			if a.get("confine", false):
				return "Nhốt yêu trong kiếm trận bán kính %s ô suốt %s giây, làm chậm %s. Cứ %s giây, chém lần lượt một yêu với sát thương bằng %s lần công." % [num(a.r), num(a.dur), _pct(a.slow), num(a.every), num(a.mult * pw)]
			return "Dựng kiếm trận bán kính %s ô trong %s giây. Cứ %s giây, chém một yêu với sát thương bằng %s lần công. Yêu trong trận bị làm chậm %s." % [num(a.r), num(a.dur), num(a.every), num(a.mult * pw), _pct(a.slow)]
		"six_beams":
			return "Phóng %d đạo kiếm khí xa hơn tầm đánh %s ô. Mỗi đạo gây sát thương bằng %s lần công và xuyên tới một yêu phía sau, gây %s sát thương ban đầu." % [int(a.n), num(a.extra), num(a.mult * pw), _pct(a.pierce)]
		"net":
			return "Đánh tối đa %d yêu trong tầm, gây %s sát thương × hệ số tu vi và làm chậm %s trong %s giây. Yêu đánh xa chịu sát thương gấp %s lần." % [int(a.n), num(a.dmg * pw), _pct(a.slow), num(a.slow_dur), num(a.ranged)]
		"field":
			return "Tạo trận sét bán kính %s ô trong %s giây. Cứ %s giây, yêu trong trận chịu %s sát thương × hệ số tu vi và bị làm chậm %s." % [num(a.r), num(a.dur), num(a.every), num(a.dmg * pw), _pct(a.slow)]
		"smite":
			return "Tụ sét %s giây rồi đánh yêu nhiều máu nhất trong tầm đánh mở rộng thêm %s ô. Gây sát thương bằng %s lần công và choáng %s giây. Boss chỉ choáng nửa thời gian. Yêu trong bán kính %s ô chịu %s sát thương lan." % [num(a.windup), num(a.extra), num(a.mult * pw), num(a.stun), num(a.splash_r), _pct(a.splash)]
		"buff":
			return "Buff cho %d đồng đội có công cao nhất trong bán kính %s ô. Họ nhận +%s công và +%s tốc đánh trong %s giây." % [int(a.n), num(a.r), _pct(a.atk * pw), _pct(a.aspd * pw), num(a.dur)]
		"heal_array":
			return "Tạo vùng hồi máu bán kính %s ô trong %s giây. Đồng đội bên trong hồi %s máu × hệ số tu vi mỗi giây." % [num(a.r), num(a.dur), num(a.hps * pw)]
		"debuff":
			return "Yêu trong bán kính %s ô bị giảm %s công, tốc chạy và tốc đánh trong %s giây. Mức giảm với boss chỉ bằng một nửa." % [num(a.r), _pct(minf(float(a.cap), a.amt * pw)), num(a.dur)]
	return ""


## "CD 7,6s · <hiệu ứng>".
static func text(id: String, lv: int) -> String:
	return "CD %ss · %s" % [num(cd(id, lv)), effect_text(id, lv)]


## Tooltip: tên, rồi từng cảnh giới (▸ đánh dấu cảnh giới hiện tại; realm < 0: không đánh dấu).
static func tooltip(id: String, realm := -1) -> String:
	var lines := [tk_name(id)]
	for r in VK.REALMS.size():
		lines.append("%s %s: %s" % ["▸" if r == realm else "  ", VK.REALMS[r], text(id, VK.SKILL_BASE_LV + r)])
	return "\n".join(lines)


# ======================================================================
# Trong trận. b = Battle (RefCounted), u = đệ tử trong trận (dict), ev = [[nguồn, đích, sát thương], ...]
# (battle.step áp qua hit(): ngũ hành, né, giáp, credit đều tính). Tất định: không dùng ngẫu nhiên.
# ======================================================================

static func _first_cast(id: String, buffs: Array) -> float:
	return maxf(0.0, float(VK.ACTIVES[id].first) - (VK.TKB_FIRST if buffs.has("cd") else 0.0))


static func _cast_cd(id: String, lv: int, buffs: Array) -> float:
	return cd(id, lv) * (VK.TKB_CD if buffs.has("cd") else 1.0)


# Không dùng bộ tích luỹ bạo kích thật khi xem trước.
static func _preview_power(a: Dictionary, lv: int, buffs: Array, first := false, crit := false) -> float:
	var pw := power(lv) * _buff_pw({"tkb": buffs, "tk_n": 0 if first else 1}, a)
	return pw * VK.TKB_CRIT_MULT if crit else pw


static func _rain_damage(a: Dictionary, pw: float) -> String:
	return "Mỗi kiếm gây %s lần công, kiếm dư đánh lại mục tiêu với %s lần công." % [
		num(a.mult * pw * a.sword_k), num(a.mult * pw * a.extra_k)]


## Chỉ nêu phần thay đổi khi dùng lần đầu hoặc khi bạo kích.
static func _conditional_effect(a: Dictionary, pw: float) -> String:
	match String(a.kind):
		"soul_link": return "%s công mỗi yêu, san %s sát thương." % [_pct(a.mult * pw), _pct(link_share(a, pw))]
		"guard": return "Giáp bằng %s máu tối đa." % _pct(a.shield * pw)
		"substitute": return "Giữ lại %s máu tối đa." % _pct(keep_pct(a, pw))
		"bomb": return "Vụ nổ gây %s công." % _pct(a.mult * pw)
		"buff", "merge": return "+%s công và +%s tốc đánh." % [_pct(a.atk * pw), _pct(a.aspd * pw)]
		"debuff": return "Giảm %s công, tốc chạy và tốc đánh." % _pct(minf(float(a.cap), a.amt * pw))
		"heal_array": return "Hồi %s máu × hệ số tu vi mỗi giây." % num(a.hps * pw)
		"puppet", "overdrive": return _effect_text(a, pw)
		"tame": return "Xác suất thu phục %s." % _pct(tame_chance(a, pw))
		"stampede", "roar", "net": return "%s sát thương × hệ số tu vi." % num(a.dmg * pw)
		"field": return "%s sát thương × hệ số tu vi mỗi nhịp." % num(a.dmg * pw)
		"six_beams": return "%s lần công mỗi đạo." % num(a.mult * pw)
		"sword_array": return "%s lần công mỗi nhịp." % num(a.mult * pw)
		"sky_strike":
			if a.has("swords"):
				return _rain_damage(a, pw)
	return "%s lần công." % num(a.mult * pw)


## Dùng cùng bộ tăng lực cho cấp hiện tại và cấp kế tiếp, không thay đổi trạng thái trận.
static func unit_preview(u, lv: int) -> Dictionary:
	var id := unit_tk(u)
	var buffs := unit_buffs(u)
	var a := _area(params(id, is_hoa(u)), buffs)
	var lines := PackedStringArray([_describe_effect(a, _preview_power(a, lv, buffs))])
	if buffs.has("cd"):
		lines.append("Dùng lần đầu sau %s giây." % num(_first_cast(id, buffs)))
	if buffs.has("first_power"):
		lines.append("Tiên Cơ · Lần đầu dùng chiêu: " + _conditional_effect(a, _preview_power(a, lv, buffs, true)))
	if buffs.has("crit") and VK.TKB_CRIT_KINDS.has(a.kind):
		lines.append("Bạo Phát · Khi bạo kích (%s): %s" % [_pct(VK.TKB_CRIT_RATE),
			_conditional_effect(a, _preview_power(a, lv, buffs, false, true))])
	if is_hoa(u):
		# Hệ số bán kính và sát thương Hoá đã nằm trong các số ở trên.
		match String(a.kind):
			"sword_array": lines.append("◈ Hoá · Trận đi theo mục tiêu cho đến khi mục tiêu bị hạ." if a.get("follow", false) else "◈ Hoá · Kiếm trận đứng yên và nhốt yêu trong phạm vi rộng hơn.")
			"field": lines.append("◈ Hoá · Mỗi nhịp kéo yêu về tâm %s ô, riêng boss là %s ô." % [num(a.pull), num(a.boss_pull)])
			"sky_strike": pass # Đã mô tả từng kiếm của bản Hoá.
			_: lines.append("◈ Hoá · " + hoa_text(id, lv))
	return {"cd": num(_cast_cd(id, lv, buffs)) + " giây", "detail": "\n".join(lines)}


## Cùng mẫu câu cho hai trạng thái để UI ghép từng cặp chỉ số.
## Không truyền bộ tích luỹ bạo kích của trận vào phần xem trước.
static func buff_preview(u, added: String, removed := "") -> Array:
	var id := unit_tk(u)
	var before := unit_buffs(u)
	# Trong panel Nhân vật, so sánh khi chưa có và khi có riêng tăng lực đang xem.
	before.erase(added)
	var after := before.duplicate()
	after.erase(removed)
	if added != "lv":
		after.append(added)
	var preview := []
	for upgraded in [false, true]:
		var buffs: Array = after if upgraded else before
		var lv := mini(VK.TK_MAX_LV, unit_lv(u) + int(upgraded and added == "lv" and unit_up(u) == 0))

		var a := _area(params(id, is_hoa(u)), buffs)
		var first := added == "first_power"
		var pw := _preview_power(a, lv, buffs, first, added == "crit" and upgraded)
		var lines := PackedStringArray()
		if added == "crit" or removed == "crit":
			lines.append("Tỉ lệ bạo kích tuyệt kỹ %s." % _pct(VK.TKB_CRIT_RATE if buffs.has("crit") else 0.0))
		if removed == "first_power":
			lines.append("Sức mạnh lần đầu ×%s." % num(VK.TKB_FIRST_POWER if buffs.has("first_power") else 1.0))
		var context := "Lần dùng đầu" if first else ("Sát thương khi tuyệt kỹ bạo kích" if added == "crit" else "Hiệu quả tuyệt kỹ")
		lines.append(context + "\n" + _describe_effect(a, pw))
		preview.append({
			"cd": num(_cast_cd(id, lv, buffs)) + " giây",
			"first": num(_first_cast(id, buffs)) + " giây",
			"detail": "\n".join(lines),
		})
	return preview


## Gắn trạng thái tuyệt kĩ vào đệ tử f khi vào trận (battle._init).
static func setup_unit(f, u) -> void:
	f["tk"] = unit_tk(u)
	f["tk_lv"] = unit_lv(u)
	f["tk_hoa"] = is_hoa(u) # Hoá (thẻ đột phá)
	f["tkb"] = unit_buffs(u) # buff thẻ đột phá
	f["tk_n"] = 0 # số lần thi triển thành công trong đợt (Tiên Cơ)
	f["act_next"] = _first_cast(f.tk, f.tkb)
	f["taunt_t"] = 0.0  # Bất Động Minh Vương: khiêu khích còn bao lâu
	f["taunt_r"] = 0.0
	f["tk_sh"] = 0.0    # phần giáp do Minh Vương cấp (hết giờ thì mất phần còn lại)
	f["tk_sh_t"] = 0.0
	f["dh_t"] = 0.0     # Đại Hoàn Đan: buff công / tốc đánh
	f["dh_atk"] = 0.0
	f["dh_aspd"] = 0.0
	f["dh_regen"] = 0.0 # Đại Hoàn Lưu Chuyển: hồi % máu/giây, lan một lần khi hết hạn
	f["dh_spread"] = false
	f["dh_base"] = 0.0
	f["dh_rt"] = 0.0
	f["mv_burst_r"] = 0.0 # Minh Vương Phản Chấn: nổ khi giáp vỡ / hết hạn (0 = không)
	f["mv_burst_k"] = 0.0
	f["tm_t"] = 0.0     # Thế Mệnh Khôi: rối thế thân còn bao lâu, giữ lại bao nhiêu phần máu, choáng khi vỡ (Hoá)
	f["tm_keep"] = 0.0
	f["tm_stun_r"] = 0.0
	f["tm_stun"] = 0.0
	f["hn_t"] = 0.0     # Nhân Thú Hợp Nhất: còn bao lâu, công / tốc đánh cộng thêm, hút máu, đòn vồ khi hết (Hoá)
	f["hn_atk"] = 0.0
	f["hn_aspd"] = 0.0
	f["hn_leech"] = 0.0
	f["hn_pounce"] = 0.0
	f["pl_n"] = 0       # Phệ Linh: số tầng, % công cộng thêm
	f["pl_atk"] = 0.0
	f["tk_cid"] = 0      # số thứ tự lần thi triển (gắn vào sát thương tuyệt kĩ: Battle._tag_tk)
	f["tk_last"] = -1e9  # giờ trận của lần thi triển gần nhất (sàn giảm hồi chiêu VK.TK_CD_FLOOR)
	f["tk_cdv"] = 0.0    # hồi chiêu đã tính cấp + buff của lần đó (Tru Tiên hoàn theo phần trăm của số này)
	f["tk_ref"] = 0.0    # đã hoàn bao nhiêu giây cho lần đó (trần VK.TK_REFUND_CAP)


## Nhuyễn Cân Thực Cốt: yêu e nhận thêm bao nhiêu phần sát thương (0 nếu hết hạn). Battle.enemy_dmg áp, trần VK.AMP_CAP.
static func amp(e) -> float:
	return float(e.get("nc_amp", 0.0)) if float(e.get("nc_t", 0.0)) > 0.0 else 0.0


## Linh Hồ Ấn Hồn: yêu e nhận thêm bao nhiêu phần sát thương.
static func mark_amp(e) -> float:
	return float(e.get("ah_amp", 0.0)) if float(e.get("ah_t", 0.0)) > 0.0 else 0.0


## Mức debuff Nhuyễn Cân đang có trên yêu e (0 nếu hết hạn).
static func weak(e) -> float:
	return float(e.get("nc_amt", 0.0)) if float(e.get("nc_t", 0.0)) > 0.0 else 0.0


## % tốc đánh cộng thêm từ Đại Hoàn Đan và Nhân Thú Hợp Nhất.
static func haste(u) -> float:
	var h := float(u.get("dh_aspd", 0.0)) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0
	return h + (float(u.get("hn_aspd", 0.0)) if float(u.get("hn_t", 0.0)) > 0.0 else 0.0)


## % công cộng thêm từ tuyệt kĩ (luật ở PassiveFx.might vì strike đọc, tránh preload vòng).
static func might(u) -> float:
	return PassiveFx.might(u)


## Đệ tử đang khiêu khích yêu e (Minh Vương còn hạn, e trong bán kính), gần nhất; null nếu không có.
static func taunter(b, e, pool: Array):
	var best = null
	var bd := INF
	for u in pool:
		if not u.alive or float(u.get("taunt_t", 0.0)) <= 0.0:
			continue
		var d: float = b.dist(u, e)
		if d - float(e.get("body", 0.0)) > float(u.taunt_r) + EPS: # trừ thân boss to như _roar
			continue
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and u.ord < best.ord):
			best = u
			bd = d
	return best


## Tới lượt thì dùng tuyệt kĩ (battle.step gọi cho mỗi đệ tử còn sống, sau đòn thường). Không có mục tiêu: mất lượt.
static func try_cast(b, u, ev: Array) -> void:
	if b.t < float(u.act_next) - EPS:
		return
	var cdv: float = _cast_cd(u.tk, u.tk_lv, u.get("tkb", []))
	cdv = maxf(VK.TK_CD_FLOOR, cdv * (1.0 - float(u.get("relic_cd_pct", 0)) / 100.0) - float(u.get("relic_cd_s", 0)))
	u.act_next = float(u.act_next) + cdv
	u.tk_cid = int(u.get("tk_cid", 0)) + 1
	u.tk_last = b.t
	u.tk_cdv = cdv
	u.tk_ref = 0.0
	cast(b, u, ev)


## Giảm hồi chiêu tuyệt kĩ của u secs giây (Hộ Pháp, Bạo Khí, Tru Tiên). Không đưa lần kế về trước lần thi triển
## gần nhất + VK.TK_CD_FLOOR; không tích phần dư bị cắt.
static func cdr(b, u, secs: float) -> void:
	if not u.has("act_next") or secs <= 0.0:
		return
	var nx: float = maxf(float(u.act_next) - secs, float(u.get("tk_last", -1e9)) + VK.TK_CD_FLOOR)
	if nx < float(u.act_next):
		u.act_next = nx


## Tru Tiên Kiếm Ý: hoàn frac × hồi chiêu của lần thi triển cid, cộng dồn tối đa VK.TK_REFUND_CAP mỗi lần.
static func refund(b, u, cid: int, frac: float) -> void:
	if cid != int(u.get("tk_cid", -1)):
		return # lần thi triển cũ: hồi chiêu đã chạy sang lần mới
	var room: float = VK.TK_REFUND_CAP * float(u.tk_cdv) - float(u.tk_ref)
	var amt: float = minf(room, frac * float(u.tk_cdv))
	if amt <= 0.0:
		return
	u.tk_ref = float(u.tk_ref) + amt
	cdr(b, u, amt)


## Tham số chiêu sau Quảng Vực (bản sao nếu có đổi).
static func _area(a: Dictionary, tkb: Array) -> Dictionary:
	if not tkb.has("area") or not VK.TKB_AREA_FIELDS.has(String(a.kind)):
		return a
	var o: Dictionary = a.duplicate()
	for k in VK.TKB_AREA_FIELDS[String(a.kind)]:
		if k == "+n":
			o.n = int(o.n) + 1
		else:
			o[k] = float(o[k]) * VK.TKB_AREA
	return o


## Hệ số sức mạnh của lần thi triển này do buff thẻ đột phá: Uy Lực, Tiên Cơ (lần đầu trong đợt), Bạo Phát (bộ tích luỹ).
static func _buff_pw(u, a: Dictionary) -> float:
	var tkb: Array = u.get("tkb", [])
	var m := 1.0
	if tkb.has("pow"):
		m *= VK.TKB_POW
	if tkb.has("first_power") and int(u.get("tk_n", 0)) == 0:
		m *= VK.TKB_FIRST_POWER
	if tkb.has("crit") and VK.TKB_CRIT_KINDS.has(String(a.kind)) and u.has("acc") and PassiveFx.proc(u, "tk_crit", VK.TKB_CRIT_RATE):
		m *= VK.TKB_CRIT_MULT
	return m


## Thi triển tuyệt kĩ của u ngay. Trả false nếu không có mục tiêu (không hình, không tác dụng).
static func cast(b, u, ev: Array) -> bool:
	var a: Dictionary = _area(params(String(u.tk), bool(u.get("tk_hoa", false))), u.get("tkb", []))
	var pw: float = power(int(u.tk_lv)) * _buff_pw(u, a)
	var ok := false
	_caster = u
	match String(a.kind):
		"puppet":
			var p = b.deploy_puppet(u, a, pw)
			_vfx(b, String(u.tk).get_slice(".", 1), u, p, String(u.el), 0.75, false, p)
			ok = true
		"overdrive":
			b.empower_puppets(a, pw)
			_vfx(b, "co_quan", u, u, String(u.el), a.dur)
			ok = true
		"tame": ok = _tame(b, u, a, pw)
		"soul_link": ok = _soul_link(b, u, a, pw, ev)
		"mark": ok = _mark(b, u, a, pw, ev)
		"substitute": ok = _substitute(b, u, a, pw)
		"bomb": ok = _bomb(b, u, a, pw)
		"merge": ok = _merge(b, u, a, pw)
		"devour": ok = _devour(b, u, a, pw, ev)
		"hunt": ok = _hunt(b, u, a, pw, ev)
		"stampede": ok = _stampede(b, u, a, pw, ev)
		"roar": ok = _roar(b, u, a, pw, ev)
		"guard": ok = _guard(b, u, a, pw, ev)
		"dash": ok = _dash(b, u, a, pw, ev)
		"sky_strike": ok = _sky_strike(b, u, a, pw, ev)
		"sword_array": ok = _sword_array(b, u, a, pw, ev)
		"six_beams": ok = _six_beams(b, u, a, pw, ev)
		"net": ok = _net(b, u, a, pw, ev)
		"field": ok = _field(b, u, a, pw, ev)
		"smite": ok = _smite(b, u, a, pw, ev)
		"buff": ok = _buff(b, u, a, pw, ev)
		"heal_array": ok = _heal_array(b, u, a, pw, ev)
		"debuff": ok = _debuff(b, u, a, pw, ev)
	if ok:
		if a.kind != "hunt" and a.kind not in NO_SCHOOL: # hunt tự gọi trước khi phát lệnh
			b.school_cast(u,ev)
		u.tk_n = int(u.get("tk_n", 0)) + 1
		if u.has("fxt"):
			PassiveFx.on_tk_cast(b, u) # công pháp nhóm tuyệt kĩ (Dịch Cân, Bạo Khí, Chưởng Tâm Lôi)
		if String(a.kind) != "heal_array": # Bạo Khí Đan Hương: mọi tuyệt kĩ đều tạo hương quanh người dùng (Tụ Linh Trận tự ghi quanh tâm trận)
			u.lo_t = VK.BAO_KHI_DUR
			u.lo_pos = float(u.pos)
			u.lo_row = float(u.row)
		_vfx(b, "charge", u, u, String(u.el), 0.3)
		_callout(b, u, String(a.name)) # bản Hoá: tên Hoá (params đè name)
		u.atk_t = 0.28
	_caster = null
	return ok


## Sau di chuyển và tách đội hình, giữ yêu đã ở trong trận tại mép nếu chúng bước ra.
static func confine_enemies(zones: Array, enemies: Array) -> void:
	for z in zones:
		if not z.get("confine", false):
			continue
		var old_center := Vector2(z.pos, z.row)
		var center := old_center
		if z.has("follow") and z.follow.alive:
			center = Vector2(z.follow.pos, z.follow.row)
		for e in enemies:
			if Vector2(e.prev_pos, e.prev_row).distance_to(old_center) > float(z.r) + EPS:
				continue
			var offset := Vector2(e.pos, e.row) - center
			if offset.length() > float(z.r):
				var edge := center + offset.limit_length(float(z.r))
				e.pos = edge.x
				e.row = edge.y


## Mỗi bước: đếm giờ trạng thái, chạy các vùng / hàng đợi trong b.zones (sát thương thêm vào ev).
static func tick(b, ev: Array, dt: float) -> void:
	for u in b.units:
		u.taunt_t = maxf(0.0, float(u.get("taunt_t", 0.0)) - dt)
		var dh0: bool = float(u.get("dh_t", 0.0)) > 0.0
		u.dh_t = maxf(0.0, float(u.get("dh_t", 0.0)) - dt)
		if dh0:
			_dh_tick(b, u, dt)
		u.tm_t = maxf(0.0, float(u.get("tm_t", 0.0)) - dt)
		if float(u.get("hn_t", 0.0)) > 0.0:
			_hn_tick(b, u, dt, ev)
		if float(u.get("tk_sh_t", 0.0)) > 0.0:
			u.tk_sh_t = maxf(0.0, float(u.tk_sh_t) - dt)
			if float(u.get("mv_burst_r", 0.0)) > 0.0 and (u.tk_sh_t <= 0.0 or float(u.shield) <= EPS):
				_mv_burst(b, u, ev) # Minh Vương Phản Chấn: giáp vỡ hoặc hết hạn
			if u.tk_sh_t <= 0.0: # hết pháp tướng: mất phần giáp Minh Vương còn lại
				u.shield = maxf(0.0, float(u.shield) - minf(float(u.tk_sh), float(u.shield)))
				u.tk_sh = 0.0
	for e in b.enemies:
		e.nc_t = maxf(0.0, float(e.get("nc_t", 0.0)) - dt)
		e.kh_t = maxf(0.0, float(e.get("kh_t", 0.0)) - dt)
		e.ah_t = maxf(0.0, float(e.get("ah_t", 0.0)) - dt)
		if float(e.get("ln_t", 0.0)) > 0.0:
			if not e.alive and bool(e.get("ln_ok", false)):
				_net_spread(b, e)
			e.ln_t = 0.0 if not e.alive else maxf(0.0, float(e.ln_t) - dt)
	var keep: Array = []
	for z in b.zones:
		if _zone(b, z, ev, dt):
			keep.append(z)
	b.zones = keep


## Một mục trong b.zones; trả true nếu còn giữ.
static func _zone(b, z: Dictionary, ev: Array, dt: float) -> bool:
	var u = z.src
	_caster = u
	var keep := _zone_step(b, z, ev, dt, u)
	_caster = null
	return keep


static func _zone_step(b, z: Dictionary, ev: Array, dt: float, u) -> bool:
	match String(z.kind):
		"beams": # Lục Mạch Thần Kiếm: mỗi `every` giây một đạo
			if not u.alive:
				return false
			if b.t >= float(z.next) - EPS:
				z.next = float(z.next) + float(z.every)
				_beam_shot(b, z, ev)
				z.shots = int(z.shots) - 1
			return int(z.shots) > 0
		"smite": # Ngự Lôi Chân Quyết: tụ lôi rồi giáng
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_smite_fire(b, u, z.a, float(z.pw), ev)
			return false
		"bomb": # Bạo Liệt Khôi: rối chạy tới mục tiêu rồi nổ
			return _bomb_step(b, z, ev, u)
		"bomb_echo": # Tử Mẫu Liên Hoàn: rối con rơi quanh tâm nổ
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_bomb_children(b, z, ev, u)
			return false
		"stampede_echo":
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_stampede(b, u, z.a, z.pw, ev, z.origin)
			return false
		"echo": # Hống Chấn Tam Giới: tiếng gầm thứ hai
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_roar_echo(b, u, z.a, float(z.pw), ev)
			return false
	if z.has("follow") and z.follow.alive: # Thiên La Cơ Trận
		z.pos = float(z.follow.pos)
		z.row = float(z.follow.row)
		if z.has("v"):
			z.v.from = z.pos
			z.v.to = z.pos
			z.v.fr = z.row
			z.v.tr = z.row
	# vùng có nhịp: Đại Canh Kiếm Trận, Lôi Trận, Tụ Linh Trận
	if b.t >= float(z.next) - EPS:
		z.next = float(z.next) + float(z.every)
		_pulse(b, z, ev)
	z.left = float(z.left) - dt
	return float(z.left) > EPS


## Yêu (trong tầm reach của u) có nhiều yêu còn sống trong bán kính r quanh nó nhất; hoà: gần u hơn. null nếu không có.
static func _crowd(b, u, reach: float, r: float):
	var best = null
	var bn := -1
	for e in b.in_range(u, b.enemies, reach):
		var n := 0
		for o in b.enemies:
			if o.alive and b.dist(o, e) <= r + EPS:
				n += 1
		if n > bn:
			best = e
			bn = n
	return best


## Yêu cùng hàng (lệch độ sâu ≤ 0,5) ngay phía sau tg (xa tông môn hơn) trong khoảng r; null nếu không có.
static func _behind(b, tg, r: float):
	var best = null
	for o in b.enemies:
		if not o.alive or o == tg or absf(float(o.row) - float(tg.row)) > 0.5 + EPS:
			continue
		var dx: float = float(o.pos) - float(tg.pos)
		if dx < -EPS or dx > r + EPS:
			continue
		if best == null or float(o.pos) < float(best.pos) - EPS or (absf(float(o.pos) - float(best.pos)) <= EPS and o.ord < best.ord):
			best = o
	return best


static func _stun(e, s: float) -> void:
	e.stun_t = maxf(float(e.stun_t), s * (0.5 if e.boss else 1.0))


## Phát vfx "tk_<kind>" cho lớp hiển thị (from/to: người, yêu hoặc tâm vùng {pos,row}). hold: lặp suốt dur; ent: bám theo người này.
static func _vfx(b, kind: String, from, to, el: String, dur: float, hold := false, ent = null) -> Dictionary:
	b.add_vfx("tk_" + kind, float(from.pos), float(to.pos), VK.EL_COLOR.get(el, Color.WHITE), dur, float(from.row), float(to.row), el)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	if _caster != null: # chỉ cho lớp hiển thị: ghép vfx đúng người ra chiêu khi hai đệ tử cùng chiêu (luật không đọc)
		v["src"] = int(_caster.ord)
	v["on_enemy"] = not bool(to.get("is_unit", false))
	if hold:
		v["hold"] = dur
	if ent != null:
		v["ent"] = ent
	return v


## Tên tuyệt kĩ nổi trên đầu người ra chiêu (nét bút như bị động: battle_view._draw_callout đọc f.skill).
static func _callout(b, u, name: String) -> void:
	b.add_fx(u.pos, name, VK.EL_COLOR[u.el], -6.0, true, true, u.row)
	var f: Dictionary = b.fx[b.fx.size() - 1]
	var n := 0 # trùng lúc với tên bị động: xếp tầng như PassiveFx.callout
	for o in b.fx:
		if not is_same(o, f) and o.get("skill", false) and o.life > 0.6 and absf(float(o.pos) - float(u.pos)) < 0.5 and absf(float(o.row) - float(u.row)) < 0.5:
			n += 1
	f.skill = true
	f.life = 1.5
	f.jx = 0.0
	f.dy = -6.0 - 40.0 * n
	f.dy0 = f.dy


## vfx của nhịp phụ (Hoá): lớp hiển thị không ghép vào cảnh của lần ra chiêu và không đóng băng trận (battle_view).
static func _extra(v: Dictionary) -> Dictionary:
	v["extra"] = true
	return v


## Hống Chấn Tam Giới: gầm lần hai quanh chỗ đang đứng, echo_k sát thương, choáng echo_stun, không đẩy.
static func _roar_echo(b, u, a: Dictionary, pw: float, ev: Array) -> void:
	var any := false
	for e in b.enemies:
		if e.alive and float(b.dist(u, e)) - float(e.get("body", 0.0)) <= float(a.r) + EPS:
			ev.append([u, e, float(a.dmg) * float(u.pm) * pw * float(a.echo_k)])
			_stun(e, float(a.echo_stun))
			any = true
	if any:
		var kind := "hong_chan" if u.tk == "the.su_tu_hong" else "su_tu_hong"
		_extra(_vfx(b, kind, u, u, String(u.el), 0.7))


## Minh Vương Phản Chấn: nổ quanh người, sát thương = burst_k × lượng giáp Minh Vương đã đỡ (không nhân Uy Lực lần hai).
static func _mv_burst(b, u, ev: Array) -> void:
	var absorbed: float = float(u.tk_sh) - minf(float(u.tk_sh), maxf(0.0, float(u.shield)))
	var r: float = float(u.mv_burst_r)
	var k: float = float(u.mv_burst_k)
	u.mv_burst_r = 0.0
	if not u.alive:
		return
	_caster = u
	_extra(_vfx(b, "minh_vuong_phan_chan", u, u, String(u.el), 1.08))
	if absorbed > EPS:
		for e in b.enemies:
			if e.alive and float(b.dist(u, e)) - float(e.get("body", 0.0)) <= r + EPS:
				ev.append([u, e, absorbed * k])
	_caster = null


## Lôi Võng Lan: yêu e dính lưới vừa chết → lưới bắn sang yêu còn sống gần nhất trong spread_r, nửa thời gian còn lại.
static func _net_spread(b, e) -> void:
	var best = null
	var bd := INF
	for o in b.enemies:
		if not o.alive or o == e:
			continue
		var d: float = b.dist(o, e)
		if d > float(e.ln_r) + EPS:
			continue
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and o.ord < best.ord):
			best = o
			bd = d
	e.ln_ok = false
	if best == null:
		return
	var left: float = float(e.ln_t) * 0.5
	PassiveFx.apply_slow(best, float(e.ln_slow), left)
	best.ln_t = left
	best.ln_ok = false
	best.ln_r = e.ln_r
	best.ln_slow = e.ln_slow
	_caster = e.get("ln_src")
	var v: Dictionary = _extra(_vfx(b, "ngu_loi_lan", e, best, "Kim", 0.4))
	v["link"] = true
	_caster = null


## Đại Hoàn Lưu Chuyển (mỗi bước khi u đang có đan): hồi regen máu tối đa mỗi giây; hết hạn thì lan sang 1 đồng đội.
static func _dh_tick(b, u, dt: float) -> void:
	if float(u.get("dh_regen", 0.0)) <= 0.0:
		return
	if u.alive:
		u.dh_rt = float(u.dh_rt) + dt
		if float(u.dh_rt) >= 1.0 - EPS:
			u.dh_rt = float(u.dh_rt) - 1.0
			var amt: float = minf(float(u.max_hp) * float(u.dh_regen), float(u.max_hp) - float(u.hp))
			if amt > EPS:
				u.hp = float(u.hp) + amt
				b.add_num(u, amt, "heal", C_HEAL)
	if float(u.dh_t) > 0.0:
		return
	var spread: bool = bool(u.dh_spread)
	var regen: float = float(u.dh_regen)
	u.dh_regen = 0.0
	u.dh_spread = false
	if not spread:
		return
	var best = null
	var bd := INF
	for o in b.units:
		if not o.alive or o == u or float(o.get("dh_t", 0.0)) > 0.0:
			continue
		var d: float = b.dist(o, u)
		if d > float(VK.TK_HOA["dan.dai_hoan"].spread_r) + EPS:
			continue
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and o.ord < best.ord):
			best = o
			bd = d
	if best == null:
		return
	best.dh_t = float(u.dh_base) * 0.5
	best.dh_atk = float(u.dh_atk)
	best.dh_aspd = float(u.dh_aspd)
	best.dh_regen = regen
	best.dh_spread = false
	best.dh_base = float(u.dh_base) * 0.5
	best.dh_rt = 0.0
	_caster = u
	_extra(_vfx(b, "dai_hoan", best, best, "Kim", float(best.dh_t), true, best))
	_caster = null


# ---- từng kiểu chiêu (Task 4–7 viết thân hàm) ----

static func link_share(a: Dictionary, pw: float) -> float: # Thiên Ti Khiên Hồn: phần sát thương san sang mỗi yêu cùng nhóm
	return minf(float(a.share_cap), float(a.share) * pw)


static func _unit_by_ord(b, ord_id: int):
	for u in b.units:
		if int(u.ord) == ord_id:
			return u
	return null


## Thiên Ti Khiên Hồn: nối n yêu gần nhất trong tầm thành một nhóm. Yêu đang ở nhóm khác thì chuyển sang nhóm này.
static func _soul_link(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var in_r: Array = b.in_range(u, b.enemies, float(u.range))
	if in_r.is_empty():
		return false
	b.kh_seq += 1
	for i in mini(int(a.n), in_r.size()):
		var e = in_r[i]
		e.kh_id = b.kh_seq
		e.kh_t = float(a.dur)
		e.kh_dur = float(a.dur)
		e.kh_on = float(b.t)
		e.kh_share = link_share(a, pw)
		e.kh_stun = float(a.get("death_stun", 0.0))
		e.kh_src = int(u.ord)
		ev.append([u, e, float(u.dmg) * float(a.mult) * pw])
		_vfx(b, "khien_hon", u, e, String(u.el), 0.6, false, e)
	return true


## Các yêu còn sống khác cùng nhóm tơ với e; rỗng nếu tơ đã hết hạn hoặc chủ đã gục.
static func link_group(b, e) -> Array:
	if float(e.get("kh_t", 0.0)) <= 0.0:
		return []
	var src = _unit_by_ord(b, int(e.kh_src))
	if src == null or not src.alive:
		return []
	return b.enemies.filter(func(o): return not is_same(o, e) and o.alive and o.hp > 0.0 and float(o.get("kh_t", 0.0)) > 0.0 and int(o.kh_id) == int(e.kh_id))


## Yêu e vừa nhận d sát thương (trước enemy_dmg) khi còn hp0 máu. Trừ máu thẳng nên không san tiếp vòng hai.
static func share_damage(b, e, d: float, hp0: float) -> void:
	if float(e.get("kh_t", 0.0)) <= 0.0 or b.t <= float(e.kh_on) + EPS: # đòn đầu của chính chiêu này không san
		return
	var part := minf(d, maxf(hp0, 0.0)) * float(e.kh_share)
	if part <= EPS:
		return
	var src = _unit_by_ord(b, int(e.kh_src))
	for o in link_group(b, e):
		var dd: float = b.enemy_dmg(o, part * (0.5 if o.boss else 1.0))
		b.credit(src, o, dd)
		o["last_src"] = src
		o.last_khac = false
		o.hp -= dd
		b.react(o, "hit", String(src.el))
		b.add_num(o, dd, "", Color.WHITE)
		if b.t >= float(o.kh_hit) + 0.2 - EPS: # chỉ hiển thị: tơ loé
			o.kh_hit = b.t


## Yêu e vừa gục (Battle._enemy_dead): cơ chế Hoá của chiêu đang bám trên nó.
static func enemy_dead(b, e) -> void:
	if float(e.get("kh_stun", 0.0)) > 0.0:
		for o in link_group(b, e):
			_stun(o, float(e.kh_stun))
	e.kh_t = 0.0
	if float(e.get("ah_t", 0.0)) > 0.0 and float(e.ah_jump) > 0.0:
		var src = _unit_by_ord(b, int(e.ah_src))
		var next = _mark_target(b.enemies.filter(func(o): return not is_same(o, e) and b.dist(o, e) <= float(e.ah_jump) + EPS))
		if src != null and next != null:
			_set_mark(b, src, next, float(e.ah_amp), float(e.ah_t), float(e.ah_jump))
	e.ah_t = 0.0
	if e.has("phe_by"):
		_devour_kill(b, e.phe_by, e)
		e.erase("phe_by")


# ---- Thế Mệnh Khôi / Bạo Liệt Khôi / Nhân Thú Hợp Nhất / Phệ Linh (spec 2026-12-22-bon-tuyet-ki-khoi-thu) ----

static func keep_pct(a: Dictionary, pw: float) -> float:
	return minf(float(a.keep_cap), float(a.keep) * pw)


## Thế Mệnh Khôi: gắn rối lên đồng đội có tỉ lệ máu thấp nhất chưa có rối; ai cũng có thì làm mới cho người thấp nhất.
static func _substitute(b, u, a: Dictionary, pw: float) -> bool:
	var best = null
	for renew in [false, true]:
		for o in b.units:
			if not o.alive or o.hp <= 0.0 or (not renew and float(o.tm_t) > 0.0):
				continue
			if best == null or o.hp / o.max_hp < best.hp / best.max_hp - EPS:
				best = o
		if best != null:
			break
	if best == null:
		return false
	var fresh: bool = float(best.tm_t) <= 0.0
	best.tm_t = maxf(float(best.tm_t), float(a.dur))
	best.tm_keep = keep_pct(a, pw) if fresh else maxf(float(best.tm_keep), keep_pct(a, pw))
	if fresh or a.has("stun"):
		best.tm_stun_r = float(a.get("stun_r", 0.0))
		best.tm_stun = float(a.get("stun", 0.0))
	_vfx(b, "the_menh", u, best, String(u.el), 0.6, false, best)
	return true


## Đệ tử u vừa hết máu: rối thế thân vỡ thay (một lần). Trả true nếu được cứu. Miễn sát thương ngắn để các đòn khác
## trong cùng bước không giết luôn.
static func cheat_death(b, u) -> bool:
	if u.hp > 0.0 or not u.alive or float(u.get("tm_t", 0.0)) <= 0.0:
		return false
	u.tm_t = 0.0
	u["tm_broke"] = b.t # chỉ hiển thị: giáp rối vỡ
	u.hp = float(u.max_hp) * float(u.tm_keep)
	u.inv_t = maxf(float(u.inv_t), float(VK.ACTIVES["khoi.the_menh"].inv))
	b.add_fx(u.pos, "Thế mệnh!", Color("ff9947"), -20.0, true, true, u.row)
	if float(u.tm_stun) > 0.0:
		for e in b.in_range(u, b.enemies, float(u.tm_stun_r)):
			_stun(e, float(u.tm_stun))
	return true


## Bạo Liệt Khôi: thả rối chạy tới yêu có đông yêu quanh nó nhất.
static func _bomb(b, u, a: Dictionary, pw: float) -> bool:
	var e = _crowd(b, u, float(u.range) + float(a.extra), float(a.r))
	if e == null:
		return false
	var p = b.deploy_puppet(u, a, pw)
	b.zones.append({"kind": "bomb", "src": u, "p": p, "tg": e, "a": a, "pw": pw})
	_vfx(b, "bao_liet", u, p, String(u.el), 0.75, false, p)
	return true


const BOMB_SPEED := 3.8
const BOMB_NEAR := 0.5


static func _bomb_step(b, z: Dictionary, ev: Array, u) -> bool:
	var p = z.p
	if not u.alive: # chủ gục: rối biến mất, không nổ (như các rối khác)
		p.alive = false
		return false
	if p.alive and b.t < float(p.until) - EPS:
		if not z.tg.alive or z.tg.hp <= 0.0:
			var next = b.nearest(p, b.enemies)
			if next == null:
				return true
			z.tg = next
		var near: float = BOMB_NEAR + float(z.tg.get("body", 0.0))
		b.approach(p, z.tg, BOMB_SPEED, near)
		if b.dist(p, z.tg) > near + EPS:
			return true
	p.alive = false
	p.until = b.t
	var a: Dictionary = z.a
	_explode(b, u, p, float(a.r), float(a.mult) * float(z.pw), ev)
	if not a.has("child_k"):
		return false
	z.kind = "bomb_echo"
	z.left = float(a.echo_t)
	return true


static func _bomb_children(b, z: Dictionary, ev: Array, u) -> void:
	var a: Dictionary = z.a
	var near: Array = b.in_range(z.p, b.enemies, float(a.child_reach))
	for e in near.slice(0, int(a.n)):
		_explode(b, u, e, float(a.child_r), float(a.child_k) * float(z.pw), ev)


## Nổ tại chỗ at: k lần công của u lên mọi yêu trong r, nhân phần công của Cơ Quan Trận.
static func _explode(b, u, at, r: float, k: float, ev: Array) -> void:
	var d: float = float(u.dmg) * k * (1.0 + b.puppet_bonus("atk"))
	for e in b.in_range(at, b.enemies, r):
		ev.append([u, e, d])
	if b.show_fx("khoi_no", u, at, 0.0, 2.6): # chỉ hình (battle_view_fx._bt_*)
		var v: Dictionary = b.vfx[b.vfx.size() - 1]
		v.ent = {"pos": float(at.pos), "row": float(at.row)}
		v.r = r


## Nhân Thú Hợp Nhất: linh hồ chính rời sân tới hết giờ, chủ nhân thêm công, tốc đánh và hút máu.
static func _merge(b, u, a: Dictionary, pw: float) -> bool:
	u.hn_t = float(a.dur)
	u.hn_atk = float(a.atk) * pw
	u.hn_aspd = float(a.aspd) * pw
	u.hn_leech = float(a.leech)
	u.hn_pounce = float(a.get("pounce", 0.0)) * pw
	for p in b.companions:
		if p.owner.ord == u.ord and p.fox and p.until == INF:
			p.alive = false
			p.respawn = b.t + float(a.dur)
	_vfx(b, "hop_nhat", u, u, String(u.el), 0.7, false, u)
	return true


static func _hn_tick(b, u, dt: float, ev: Array) -> void:
	if not u.alive:
		u.hn_t = 0.0
		return
	u.hn_t = maxf(0.0, float(u.hn_t) - dt)
	if float(u.hn_t) > EPS:
		return
	u.hn_t = 0.0
	if float(u.hn_pounce) <= 0.0:
		return
	var e = b.nearest(u, b.enemies)
	if e == null:
		return
	ev.append([u, e, float(u.dmg) * float(u.hn_pounce)])
	if b.show_fx("thu_cao", u, e, 0.0, 0.7): # chỉ hình (battle_view_fx._tc_update)
		b.vfx[b.vfx.size() - 1].ent = e


## u vừa gây d sát thương thật cho yêu: hút máu khi đang hợp thể (Battle.hit gọi).
static func leech(b, u, d: float) -> void:
	if float(u.get("hn_t", 0.0)) <= 0.0 or not u.alive or u.hp <= 0.0:
		return
	var amt: float = minf(d * float(u.hn_leech), float(u.max_hp) - float(u.hp))
	if amt > EPS:
		u.hp += amt
		b.add_num(u, amt, "heal", C_HEAL)


## Phệ Linh: cắn yêu ít máu nhất trong tầm; Battle.hit ghi e.phe_by khi chính cú cắn hạ yêu.
static func _devour(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var best = null
	for e in b.in_range(u, b.enemies, float(u.range)):
		if e.hp > 0.0 and (best == null or e.hp < best.hp - EPS or (absf(e.hp - best.hp) <= EPS and e.ord < best.ord)):
			best = e
	if best == null:
		return false
	ev.append([u, best, float(u.dmg) * float(a.mult) * pw])
	_vfx(b, "phe_linh", u, best, String(u.el), 0.7, false, best)
	return true


static func _devour_kill(b, u, e) -> void:
	var a := params(String(u.tk), bool(u.get("tk_hoa", false)))
	u.pl_n = mini(int(a.max), int(u.pl_n) + 1)
	u.pl_atk = float(a.stack) * int(u.pl_n)
	if a.has("refund"):
		refund(b, u, int(u.tk_cid), float(a.refund))
	if b.show_fx("tu_linh_drain", u, e, 0.0, 0.77): # chỉ hình (battle_view_fx._tld_update)
		b.vfx[b.vfx.size() - 1].ent = e


## Mục tiêu của ấn trong danh sách: boss trước, rồi nhiều máu hiện tại nhất, rồi ord nhỏ. null nếu rỗng.
static func _mark_target(list: Array):
	var best = null
	for e in list:
		if not e.alive or e.hp <= 0.0:
			continue
		if best == null or (e.boss and not best.boss):
			best = e
		elif e.boss == best.boss and (e.hp > best.hp + EPS or (absf(e.hp - best.hp) <= EPS and e.ord < best.ord)):
			best = e
	return best


static func _set_mark(b, src, e, amount: float, left: float, jump: float) -> void:
	e.ah_amp = maxf(mark_amp(e), amount)
	e.ah_t = maxf(float(e.ah_t), left)
	e.ah_jump = jump
	e.ah_src = int(src.ord)
	if b.show_fx("an_hon_mark", src, e, 0.0, float(e.ah_t)): # chỉ hình (battle_view_fx._ncm_update)
		b.vfx[b.vfx.size() - 1].ent = e


static func _mark(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var e = _mark_target(b.in_range(u, b.enemies, float(u.range) + float(a.extra)))
	if e == null:
		return false
	_set_mark(b, u, e, float(a.amp), float(a.dur), float(a.get("jump_r", 0.0)))
	ev.append([u, e, float(u.dmg) * float(a.mult) * pw])
	_vfx(b, "an_hon", u, e, String(u.el), 0.6, false, e)
	return true


static func tame_chance(a: Dictionary, pw: float) -> float:
	return minf(0.9, float(a.chance) * pw / power(VK.SKILL_BASE_LV))


static func _tame(b, u, a: Dictionary, pw: float) -> bool:
	for e in b.in_range(u, b.enemies, a.r):
		if e.boss or e.hp <= 0:
			continue
		var success: bool = b.tame_rng.randf() < tame_chance(a, pw)
		var v := _vfx(b, "linh_khe", u, e, String(u.el), 0.7, false, e)
		v.success = success
		if success:
			b.tame(u, e, a.dur)
		b.note(("Thu phục thành công: " if success else "Thu phục thất bại: ") + e.name)
		return true
	return false


static func _hunt(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var target = null
	for e in b.enemies:
		if e.alive and (target == null or e.hp < target.hp):
			target = e
	if target == null:
		return false
	# Gọi hoặc làm mới linh hồ phụ trước khi phát lệnh, kể cả lúc hồ chính đang hồi sinh.
	b.school_cast(u, ev)
	u.hunt_target = target
	u.hunt_until = b.t + float(a.dur)
	u.hunt_k = a.get("hunt_k", 1.0)
	ev.append([u, target, float(u.dmg) * float(a.mult) * pw])
	_vfx(b, "ho_anh", u, target, String(u.el), 0.6, false, target)
	return true


# Lưu tâm từ lúc xuất chiêu để đàn thứ hai chạy đúng đường cũ.
static func _stampede(b, u, a: Dictionary, pw: float, ev: Array, origin = null) -> bool:
	var echo := origin != null
	if not echo:
		origin = {"pos": float(u.pos), "row": float(u.row)}
	var hits := []
	for e in b.enemies:
		var dx := float(e.pos) - float(origin.pos)
		var dy := absf(float(e.row) - float(origin.row))
		if not e.alive or dx < 0.0 or dx > float(a.r) + float(e.get("body", 0.0)) + EPS or dy > float(a.half_width) + EPS:
			continue
		hits.append([e, clampf(dx / float(a.r), 0, 1)])
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw * (float(a.echo_k) if echo else 1.0)])
		_stun(e, float(a.echo_stun) if echo else float(a.stun))
		if not echo and not e.boss:
			e.pos = minf(10.0, float(e.pos) + float(a.push))
	if hits.is_empty() and not echo:
		return false
	var v := _vfx(b, "thu_hong_echo" if echo else "thu_hong", u, origin, String(u.el), 0.7)
	v.hits = hits
	v.reach = float(a.r)
	if not echo and a.has("echo_t"):
		b.zones.append({"kind":"stampede_echo", "src":u, "origin":origin, "left":a.echo_t, "a":a, "pw":pw})
	return true


## Sư Tử Hống: yêu trong bán kính r (tới mép thân) chịu dmg × tu vi, choáng (boss nửa), yêu thường bị đẩy lùi.
static func _roar(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var hit: Array = []
	for e in b.enemies:
		if e.alive and float(b.dist(u, e)) - float(e.get("body", 0.0)) <= float(a.r) + EPS:
			hit.append(e)
	if hit.is_empty():
		return false
	for e in hit:
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw])
		_stun(e, float(a.stun))
		if not e.boss:
			e.pos = minf(10.0, float(e.pos) + float(a.push))
	_vfx(b, "su_tu_hong", u, u, String(u.el), 0.7)
	if a.has("echo_t"): # Hống Chấn Tam Giới
		b.zones.append({"kind": "echo", "src": u, "left": float(a.echo_t), "a": a, "pw": pw})
	return true


## Bất Động Minh Vương: giáp + giảm sát thương nhận + khiêu khích trong dur giây.
static func _guard(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var sh: float = float(a.shield) * float(u.max_hp) * pw
	u.shield = float(u.shield) + sh
	u.tk_sh = float(u.tk_sh) + sh
	u.tk_sh_t = float(a.dur)
	u.taunt_t = float(a.dur)
	u.taunt_r = float(a.r)
	var cur: float = float(u.dr_pct) if float(u.dr_t) > 0.0 else 0.0
	u.dr_pct = maxf(cur, float(a.dr))
	u.dr_t = maxf(float(u.dr_t), float(a.dur))
	if a.has("burst_r"): # Minh Vương Phản Chấn
		u.mv_burst_r = float(a.burst_r)
		u.mv_burst_k = float(a.burst_k)
	_vfx(b, "minh_vuong_halo", u, u, String(u.el), float(a.dur), true, u)
	_vfx(b, "minh_vuong_giap", u, u, String(u.el), float(a.dur), true, u)
	return true


## Long Trảo (id the.khang_long): lao tới yêu gần nhất trong reach, mult × công, đẩy lùi; yêu cùng hàng ngay sau chịu pierce.
static func _dash(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.in_range(u, b.enemies, float(a.reach))
	if cand.is_empty():
		return false
	var tg = cand[0]
	var bh = _behind(b, tg, float(a.pierce_r))
	var from := {"pos": float(u.pos), "row": float(u.row), "is_unit": true}
	u.pos = clampf(float(tg.pos) - 0.6 - float(tg.get("body", 0.0)), 0.0, 10.0)
	u.row = float(tg.row)
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	if bh != null:
		ev.append([u, bh, d * float(a.pierce)])
	tg.pos = minf(10.0, float(tg.pos) + float(a.boss_push if tg.boss else a.push))
	_vfx(b, "khang_long_dash", from, u, String(u.el), 0.35)
	var hit := _vfx(b, "khang_long_hit", u, tg, String(u.el), 0.6)
	if a.has("blast_r"): # Long Hành: kéo yêu thường đã trúng về cuối đường lao rồi nổ
		var end := {"pos": float(tg.pos), "row": float(tg.row)}
		if bh != null and not bh.boss:
			bh.pos = end.pos
			bh.row = end.row
		for o in b.enemies:
			if o.alive and float(b.dist(o, end)) - float(o.get("body", 0.0)) <= float(a.blast_r) + EPS:
				ev.append([u, o, d * float(a.blast_k)])
		# Cảnh Long Trảo phát móng tại nhịp trúng. Giữ đúng đích khi hai yêu bị kéo trùng chỗ.
		hit["long_hanh_target"] = tg
	return true


## Đại Canh Kiếm Trận: trận bán kính r tại yêu đông nhất trong tầm, dur giây; nhịp chém ở _pulse.
static func _sword_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "sword_array", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every), "i": 0,
		"dmg": float(u.dmg) * float(a.mult) * pw, "slow": float(a.slow), "confine": a.get("confine", false)}
	b.zones.append(z)
	var v: Dictionary = _vfx(b, "dai_canh_tran", z, z, "Kim", float(a.dur), true) # trận đồ Canh Kim: luôn sắc Kim
	v["floor_r"] = float(a.r) # lớp vẽ: trận đồ dưới đất
	if a.get("follow", false): # Thiên La Cơ Trận
		z["follow"] = c
		z["v"] = v
	return true


## Lục Mạch Thần Kiếm: xếp n đạo vào hàng đợi (mỗi every giây), đạo đầu ngay bước này.
static func _six_beams(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var reach: float = float(u.range) + float(a.extra)
	if b.in_range(u, b.enemies, reach).is_empty():
		return false
	var z := {"kind": "beams", "src": u, "shots": int(a.n), "next": float(b.t), "every": float(a.every), "i": 0,
		"reach": reach, "dmg": float(u.dmg) * float(a.mult) * pw, "pierce": float(a.pierce), "pierce_r": float(a.pierce_r)}
	if a.has("focus"): # Lục Mạch Quy Nhất: dồn vào yêu gần nhất; đạo cuối ×last_k nếu cả n đạo trúng nó
		z["focus"] = b.in_range(u, b.enemies, reach)[0]
		z["all"] = true
		z["last_k"] = float(a.last_k)
	b.zones.append(z)
	return true


## Một đạo kiếm khí: xoay vòng yêu trong tầm (gần trước), xuyên sang yêu cùng hàng ngay phía sau.
static func _beam_shot(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	var tg = null
	var dmg: float = float(z.dmg)
	if z.has("focus"):
		if not z.focus.alive: # mục tiêu chết giữa chừng: chuyển sang yêu gần nó nhất, mất thưởng đạo cuối
			z.all = false
			z.focus = b.nearest(z.focus, b.enemies)
			if z.focus == null:
				z.erase("focus")
				return
		tg = z.focus
		if int(z.shots) == 1 and bool(z.all):
			dmg *= float(z.last_k)
			if b.show_fx("luc_mach_crit", u, tg, 0.0): # chỉ hình (battle_view._lmc_update): nổ chí mạng ở đích đạo cuối
				b.vfx[b.vfx.size() - 1].ent = tg
	else:
		var tgs: Array = b.in_range(u, b.enemies, float(z.reach))
		if tgs.is_empty():
			return
		tg = tgs[int(z.i) % tgs.size()]
	z.i = int(z.i) + 1
	ev.append([u, tg, dmg])
	var bh = _behind(b, tg, float(z.pierce_r))
	if bh != null:
		ev.append([u, bh, dmg * float(z.pierce)])
	var v: Dictionary = _vfx(b, "luc_mach", u, tg, String(u.el), 0.15)
	v["link"] = true # kéo giãn tia từ tay tới đích


## Tịch Tà Thần Lôi: tối đa n yêu trong tầm, dmg × tu vi (yêu đánh xa × ranged), chậm.
static func _net(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var in_r: Array = b.in_range(u, b.enemies, float(u.range))
	if in_r.is_empty():
		return false
	for i in mini(int(a.n), in_r.size()):
		var e = in_r[i]
		var mul: float = float(a.ranged) if String(e.get("ai", "")) != "" else 1.0
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw * mul])
		PassiveFx.apply_slow(e, float(a.slow), float(a.slow_dur))
		if a.has("spread_r"): # Lôi Võng Lan: ghi lưới để lan khi yêu chết (tick)
			e.ln_t = float(a.slow_dur)
			e.ln_ok = true
			e.ln_r = float(a.spread_r)
			e.ln_slow = float(a.slow)
			e.ln_src = u
		_vfx(b, "tich_ta", u, e, "Kim", 0.6) # kim lôi trừ tà: luôn sắc Kim
	return true


## Lôi Trận: trận sét bán kính r tại yêu đông nhất trong tầm; nhịp ở _pulse.
static func _field(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "field", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"dmg": float(a.dmg) * float(u.pm) * pw, "slow": float(a.slow), "slow_dur": float(a.slow_dur)}
	if a.has("pull"): # Lôi Trận Hấp Dẫn
		z["pull"] = float(a.pull)
		z["boss_pull"] = float(a.boss_pull)
	b.zones.append(z)
	var v: Dictionary = _vfx(b, "loi_tran", z, z, String(u.el), float(a.dur), true)
	v["floor_r"] = float(a.r) # lớp vẽ: trận đồ sét dưới đất
	return true


## Ngự Lôi Chân Quyết: tụ lôi windup giây (hàng đợi "smite") rồi _smite_fire.
static func _smite(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	if b.in_range(u, b.enemies, float(u.range) + float(a.extra)).is_empty():
		return false
	b.zones.append({"kind": "smite", "src": u, "left": float(a.windup), "a": a, "pw": pw})
	_vfx(b, "ngu_loi_tu", u, u, String(u.el), float(a.windup))
	return true


## Thiên lôi giáng yêu nhiều máu nhất trong tầm + extra (hoà: gần hơn), choáng, lan sang yêu trong splash_r.
static func _smite_fire(b, u, a: Dictionary, pw: float, ev: Array) -> void:
	var cands: Array = b.in_range(u, b.enemies, float(u.range) + float(a.extra))
	if cands.is_empty():
		return
	var tg = cands[0]
	for e in cands:
		if float(e.hp) > float(tg.hp) + EPS:
			tg = e
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	_stun(tg, float(a.stun))
	_vfx(b, "ngu_loi", u, tg, String(u.el), 0.7)
	for o in b.enemies:
		if o.alive and o != tg and float(b.dist(o, tg)) <= float(a.splash_r) + EPS:
			ev.append([u, o, d * float(a.splash)])
			var v: Dictionary = _vfx(b, "ngu_loi_lan", tg, o, String(u.el), 0.4)
			v["link"] = true
	if a.has("second_k"): # Song Lôi: tia thứ hai vào yêu nhiều máu nhất khác
		var t2 = null
		for e in cands:
			if e != tg and e.alive and (t2 == null or float(e.hp) > float(t2.hp) + EPS):
				t2 = e
		if t2 != null:
			ev.append([u, t2, d * float(a.second_k)])
			_extra(_vfx(b, "ngu_loi", u, t2, String(u.el), 0.7))


## Đại Hoàn Đan: n đồng đội có công cao nhất trong bán kính r (kể cả mình) được +% công, +% tốc đánh trong dur giây.
static func _buff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.units.filter(func(o): return o.alive and float(b.dist(u, o)) <= float(a.r) + EPS)
	cand.sort_custom(func(x, y): return float(x.dmg) > float(y.dmg) if absf(float(x.dmg) - float(y.dmg)) > EPS else x.ord < y.ord)
	for i in mini(int(a.n), cand.size()):
		var o = cand[i]
		var fresh: bool = float(o.get("dh_t", 0.0)) <= 0.0 # đang có buff: giữ mức mạnh hơn, không để chiêu yếu đè
		o.dh_t = float(a.dur) if fresh else maxf(float(o.dh_t), float(a.dur))
		o.dh_atk = float(a.atk) * pw if fresh else maxf(float(o.get("dh_atk", 0.0)), float(a.atk) * pw)
		o.dh_aspd = float(a.aspd) * pw if fresh else maxf(float(o.get("dh_aspd", 0.0)), float(a.aspd) * pw)
		if a.has("regen"): # Đại Hoàn Lưu Chuyển
			o.dh_regen = float(a.regen)
			o.dh_spread = true
			o.dh_base = float(a.dur)
			if fresh:
				o.dh_rt = 0.0
		elif fresh:
			o.dh_regen = 0.0
			o.dh_spread = false
		_vfx(b, "dai_hoan_orb", o, o, "Kim", 0.5)
		_vfx(b, "dai_hoan", o, o, "Kim", float(a.dur), true, o)
	return true


## Tụ Linh Trận: trận bán kính r tại đồng đội có nhiều đồng đội quanh nhất (hoà: thứ tự), dur giây; hồi ở _pulse.
## Ghi lo_t/lo_pos/lo_row quanh tâm trận cho Bạo Khí Đan Hương (PassiveFx.tick đọc, bán kính VK.DAN_LO_RADIUS; cast() ghi quanh người dùng cho các chiêu khác).
static func _heal_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var best = null
	var bn := -1
	for o in b.units:
		if not o.alive:
			continue
		var n := 0
		for p in b.units:
			if p.alive and float(b.dist(p, o)) <= float(a.r) + EPS:
				n += 1
		if n > bn:
			best = o
			bn = n
	if best == null:
		return false
	var z := {"kind": "heal_array", "src": u, "pos": float(best.pos), "row": float(best.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"heal": float(a.hps) * float(u.pm) * pw * float(a.every)}
	if a.has("drain_k"): # Tụ Linh Phản Sát: yêu trong trận mất drain_k × lượng hồi danh nghĩa mỗi nhịp
		z["drain"] = float(z.heal) * float(a.drain_k)
	b.zones.append(z)
	u.lo_t = float(a.dur)
	u.lo_pos = z.pos
	u.lo_row = z.row
	var v1: Dictionary = _vfx(b, "tu_linh_lap", z, z, "Mộc", 0.8)
	v1.on_enemy = false
	var v2: Dictionary = _vfx(b, "tu_linh", z, z, "Mộc", float(a.dur), true)
	v2.on_enemy = false
	v2["floor_r"] = float(a.r) # lớp vẽ: trận đồ dưới đất
	return true


## Thập Hương Nhuyễn Cân Tán: yêu trong bán kính r quanh yêu đông nhất trong tầm bị −amt×power (trần cap; boss nửa).
static func _debuff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var amt: float = minf(float(a.cap), float(a.amt) * pw)
	var seal := _vfx(b, "nhuyen_can_rac", u, c, String(u.el), float(a.dur) if u.tk == "tran.huyen_mon" else 0.6)
	seal.floor_r = a.r
	for e in b.enemies:
		if e.alive and float(b.dist(e, c)) <= float(a.r) + EPS:
			if float(e.get("nc_t", 0.0)) <= 0.0:
				e.nc_amp = 0.0 # khuếch đại cũ đã hết hạn: bản thường không kéo dài nó
			e.nc_amt = maxf(weak(e), amt * (0.5 if e.boss else 1.0))
			e.nc_t = maxf(float(e.nc_t), float(a.dur))
			if a.has("amp"): # Nhuyễn Cân Thực Cốt
				e.nc_amp = maxf(amp(e), float(a.amp))
				if u.tk != "tran.huyen_mon" and b.show_fx("nhuyen_can_mark", u, e, 0.0, float(e.nc_t)):
					b.vfx[b.vfx.size() - 1].ent = e
			_vfx(b, "nhuyen_can", e, e, String(u.el), float(a.dur), true, e)
	return true


## Một nhịp của vùng z.
static func _pulse(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	match String(z.kind):
		"sword_array": # một tơ kiếm chém 1 yêu trong trận (gần tâm trước, xoay vòng); cả trận bị vây chậm
			var ins: Array = b.enemies.filter(func(o): return o.alive and float(b.dist(o, z)) <= float(z.r) + EPS)
			if ins.is_empty():
				return
			ins.sort_custom(func(x, y):
				var dx: float = b.dist(x, z)
				var dy: float = b.dist(y, z)
				return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
			var tg = ins[int(z.i) % ins.size()]
			z.i = int(z.i) + 1
			ev.append([u, tg, float(z.dmg)])
			for o in ins:
				PassiveFx.apply_slow(o, float(z.slow), float(z.every) + 0.1)
			_vfx(b, "dai_canh_hit", tg, tg, "Kim", 0.4)
		"field": # Lôi Trận: mọi yêu trong trận (Hấp Dẫn: kéo về tâm)
			for o in b.enemies:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS:
					ev.append([u, o, float(z.dmg)])
					PassiveFx.apply_slow(o, float(z.slow), float(z.slow_dur))
					if z.has("pull"):
						var to_c := Vector2(float(z.pos) - float(o.pos), float(z.row) - float(o.row))
						var step: float = minf(to_c.length(), float(z.boss_pull if o.boss else z.pull))
						if to_c.length() > EPS:
							var mv: Vector2 = to_c.normalized() * step
							o.pos = float(o.pos) + mv.x
							o.row = float(o.row) + mv.y
							if u.tk != "tran.phong_an" and b.show_fx("loi_tran_pull", u, o, 0.9, 0.43):
								var pv: Dictionary = b.vfx[b.vfx.size() - 1]
								pv.ent = u
								pv.tgt = o
		"heal_array": # Tụ Linh Trận: đồng đội đứng trong trận hồi máu
			for o in b.units:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS and float(o.max_hp) - float(o.hp) > EPS:
					var amt: float = minf(float(z.heal), float(o.max_hp) - float(o.hp))
					o.hp = float(o.hp) + amt
					b.add_num(o, amt, "heal", C_HEAL)
			if z.has("drain"):
				for e in b.enemies:
					if e.alive and float(b.dist(e, z)) <= float(z.r) + EPS:
						ev.append([u, e, float(z.drain)])
						if u.tk != "tran.cam_lo" and b.show_fx("tu_linh_drain", u, e, 0.9, 0.77):
							b.vfx[b.vfx.size() - 1].ent = e


## Lưu Tinh Nhất Kiếm: kiếm từ trời giáng xuống yêu gần tông môn nhất toàn sân (pos nhỏ nhất; hoà: thứ tự tạo).
static func _sky_strike(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var tg = null
	for e in b.enemies:
		if e.alive and (tg == null or float(e.pos) < float(tg.pos) - EPS or (absf(float(e.pos) - float(tg.pos)) <= EPS and e.ord < tg.ord)):
			tg = e
	if tg == null:
		return false
	if a.has("swords"): # Lưu Tinh Vũ
		return _sky_rain(b, u, a, pw, ev)
	ev.append([u, tg, float(u.dmg) * float(a.mult) * pw])
	var v: Dictionary = _vfx(b, "luu_tinh", u, tg, String(u.el), 0.6)
	v["fall"] = true # lớp vẽ: kiếm rơi từ trên cao trước khi nổ
	return true


## Lưu Tinh Vũ: swords kiếm vào các yêu nhiều máu nhất (hoà: thứ tự tạo), mỗi yêu một kiếm sword_k; thiếu yêu thì kiếm
## dư xoay vòng vào các yêu đã có kiếm, mỗi kiếm dư extra_k. Cùng một cảnh điều phối cả ba kiếm.
static func _sky_rain(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var tgs: Array = b.enemies.filter(func(e): return e.alive)
	tgs.sort_custom(func(x, y): return float(x.hp) > float(y.hp) if absf(float(x.hp) - float(y.hp)) > EPS else x.ord < y.ord)
	var n := int(a.swords)
	if tgs.size() > n:
		tgs.resize(n)
	var base: float = float(u.dmg) * float(a.mult) * pw
	for i in n:
		var tg = tgs[i % tgs.size()]
		ev.append([u, tg, base * float(a.sword_k if i < tgs.size() else a.extra_k)])
		var v: Dictionary = _vfx(b, "luu_tinh", u, tg, String(u.el), 0.6)
		v["fall"] = true
		v["rain_target"] = tg
	return true
