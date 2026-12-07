# Định hình vai 4 môn phái — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mỗi môn (Thể, Kiếm, Lôi, Đan) có vai rõ qua chỉ số gốc, đặc tính bẩm sinh (Lôi nổ lan, Đan độc) và 5 bị động thay cho bị động lệch vai.

**Architecture:** Chỉ số gốc ở `VK.SECT` (`scripts/data.gd`). Núm đặc tính bẩm sinh là `static var` trong `data.gd` để test/bot chỉnh được. Nổ lan của Lôi cài trong vòng đánh `battle.gd` (hàm mới `_loi_splash`). Độc bẩm sinh của Đan và hai kiểu hiệu ứng mới (`splash_up`, `lo_power`) cài trong `scripts/passive_fx.gd`. Mô tả và thang cấp nằm ở `scripts/passives.gd`. Battle vẫn tất định.

**Tech Stack:** Godot 4.7 / GDScript. Test là script `SceneTree` (`tests/passive_test.gd`, `tests/sim_test.gd`), không có framework.

**Spec:** `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md`. Kế hoạch có một chỗ lệch spec: núm bẩm sinh là `static var` (không phải `const`) để test tắt được nổ lan ở các test bị động cũ. Task 8 sửa lại spec cho khớp.

**Lệnh test** (Godot không có trong PATH; mọi lệnh chạy từ thư mục gốc repo, timeout ~3 phút):

```bash
GODOT="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path godot -s res://tests/passive_test.gd
"$GODOT" --headless --path godot -s res://tests/sim_test.gd
```

Mặc định chỉ in `FAIL` và dòng `== Kết quả: N FAIL`; exit 1 nếu có FAIL. Đặt `VK_VERBOSE=1` để in cả `PASS`.

**Không** chạy `balance.gd` trong kế hoạch này (xem Task 8).

---

## Bản đồ file

| File | Thay đổi |
|---|---|
| `godot/scripts/data.gd` | Chỉ số `SECT`; `static var` núm bẩm sinh; `FX_TYPES`, `FX_CAPS`, `FX_VFX`; dữ liệu 5 bị động |
| `godot/scripts/battle.gd` | `_loi_splash` gọi sau đòn thường của Lôi; lò đan ghi vị trí/thời hạn lên người cast |
| `godot/scripts/passive_fx.gd` | `apply_poison`, độc bẩm sinh Đan trong `after_attack`; `splash_bonus`; `lo_power` trong `tick`, `power()` cộng `lo_pow` |
| `godot/scripts/passives.gd` | `PRIMARY` + `fx_text` cho `splash_up`, `lo_power`; bỏ `loi.ho_the` khỏi atlas icon |
| `godot/data/skill_tree.json` | Chữ của `cp.dan_tc` |
| `godot/assets/skills/passives/dan.kim_dan.png` | Đổi tên thành `dan.kim_dan_cu.png` để icon mượn có hiệu lực |
| `godot/tests/passive_test.gd` | Sửa test phụ thuộc chỉ số/độc/`loi.ho_the`; thêm test mới |
| `docs/TODO.md`, `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md`, `CLAUDE.md` | Ghi việc sau, sửa spec, ghi chú núm mới |

---

### Task 1: Chỉ số gốc 4 môn

**Files:**
- Modify: `godot/scripts/data.gd:33,39,45` (các dòng `"name": "... tu"/"Lôi phù sư"` trong `SECT`)
- Modify: `godot/tests/passive_test.gd` (khối "sét nổ" ~dòng 438 và "lan sét" ~dòng 446)

- [ ] **Step 1: Đổi chỉ số trong `VK.SECT`**

Trong `godot/scripts/data.gd`:

```gdscript
		"name": "Thể tu", "short": "Thể", "hp": 48.0, "dmg": 3.5, "aspd": 1.4, "range": 1.0,
```
```gdscript
		"name": "Kiếm tu", "short": "Kiếm", "hp": 22.0, "dmg": 9.0, "aspd": 0.8, "range": 4.0,
```
```gdscript
		"name": "Lôi phù sư", "short": "Lôi", "hp": 26.0, "dmg": 3.5, "aspd": 1.5, "range": 3.0,
```
(Đan giữ nguyên: `"hp": 30.0, "dmg": 3.0, "aspd": 1.0, "range": 3.0`.)

- [ ] **Step 2: Sửa test đang ghi cứng sát thương Lôi = 11**

Sát thương 11 là 5 (gốc) + 6 (Ngũ Lôi Oanh Đỉnh / Ngũ Lôi Chính Pháp Lv3). Đổi các test này sang đọc `u.dmg`. Trong `godot/tests/passive_test.gd`, khối `== Hiệu ứng: sét nổ`:

```gdscript
	print("== Hiệu ứng: sét nổ (Ngũ Lôi Oanh Đỉnh Lv3)")
	var a5 := arena([["loi", {"loi.oanh_dinh": 3}, 3.0, 1.0]])
	var e5b = add_dummy(a5[0], 4.0, 1.0)
	var e5c = add_dummy(a5[0], 5.2, 1.0)
	var d5: float = a5[0].units[0].dmg
	run_attacks(a5[0], a5[0].units[0], 5)
	check(absf((1e9 - a5[1].hp) - (5.0 * d5 + 0.6 * d5)) < 0.01, "Mục tiêu: 5 đòn + nổ 60%")
	check(absf((1e9 - e5b.hp) - 0.6 * d5) < 0.01 and e5c.hp == 1e9, "Nổ bán kính 1: yêu cách 0,5 trúng, yêu cách 1,7 không")
```

Khối `== Hiệu ứng: lan sét`:

```gdscript
	print("== Hiệu ứng: lan sét (Ngũ Lôi Chính Pháp Lv3)")
	var a6 := arena([["loi", {"loi.b": 3}, 3.0, 1.0]])
	var e6b = add_dummy(a6[0], 4.0, 1.0)
	a6[0].step()
	check(absf((1e9 - e6b.hp) - 0.3 * a6[0].units[0].dmg) < 0.01, "Lan ×1 sang yêu gần mục tiêu, 30% sát thương")
```

- [ ] **Step 3: Chạy passive_test và sim_test**

Run: lệnh `passive_test` và `sim_test` ở phần đầu.
Expected: `== Kết quả: 0 FAIL` cho cả hai. Nếu `sim_test` FAIL ở một kỳ vọng ghi cứng chỉ số Kiếm/Lôi/Thể cũ (vd máu Kiếm 24, công Lôi 5, tốc Thể 1,0), sửa kỳ vọng đó sang đọc `VK.SECT[...]` thay vì số cứng. Không sửa luật để test qua.

- [ ] **Step 4: Commit**

```bash
git add godot/scripts/data.gd godot/tests/passive_test.gd godot/tests/sim_test.gd
git commit -m "feat: chỉ số gốc theo vai môn (Thể tốc cao, Kiếm công cao máu mỏng, Lôi tốc cao)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Lôi bạo — nổ lan bẩm sinh

**Files:**
- Modify: `godot/scripts/data.gd` (sau `const DAN_REVIVE_INV`, ~dòng 22; `FX_CAPS` ~dòng 74)
- Modify: `godot/scripts/passive_fx.gd` (thêm `splash_bonus` sau `slow_amount`, ~dòng 115)
- Modify: `godot/scripts/battle.gd:380-382` và thêm hàm `_loi_splash` trước `_cast_active` (~dòng 539)
- Test: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test hỏng**

Trong `godot/tests/passive_test.gd`, thêm `test_innate()` vào `_init()` ngay trước `print("== Kết quả...`:

```gdscript
	test_innate()
```

Thêm hàm cuối file:

```gdscript
func test_innate() -> void:
	print("== Bẩm sinh: Lôi bạo (nổ lan)")
	var a := arena([["loi", {}, 3.0, 1.0]])
	var b = a[0]
	var e1 = a[1] # mục tiêu ở (3,5; 1)
	var e2 = add_dummy(b, 4.0, 1.0)  # cách mục tiêu 0,5 → trúng lan
	var e3 = add_dummy(b, 3.5, 1.7)  # cách 0,7 → trúng lan
	var e4 = add_dummy(b, 4.5, 1.0)  # cách 1,0 → ngoài bán kính 0,8
	var u = b.units[0]
	b.step()
	var d: float = u.dmg
	check(absf((1e9 - e1.hp) - d) < 0.01, "Mục tiêu nhận đủ 1 đòn")
	check(absf((1e9 - e2.hp) - VK.LOI_SPLASH_PCT * d) < 0.01 and absf((1e9 - e3.hp) - VK.LOI_SPLASH_PCT * d) < 0.01, "Yêu trong 0,8 nhận 40%")
	check(e4.hp == 1e9, "Yêu ngoài 0,8 không trúng lan")
	check(e2.slow_t > 0.0 and is_equal_approx(e2.slow_amt, e1.slow_amt), "Yêu bị lan cũng bị chậm như mục tiêu")
	check(e4.slow_t == 0.0, "Yêu ngoài bán kính không bị chậm")
	check(vfx_count(b, "sk_thunder_blast") == 1, "Có lan thì phát 1 vfx sét")
	var a2 := arena([["loi", {}, 3.0, 1.0]])
	a2[0].step()
	check(vfx_count(a2[0], "sk_thunder_blast") == 0, "Không có yêu để lan thì không phát vfx")
	var a3 := arena([["kiem", {}, 3.0, 1.0]])
	var k2 = add_dummy(a3[0], 4.0, 1.0)
	a3[0].step()
	check(k2.hp == 1e9, "Môn khác không có nổ lan")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: lệnh `passive_test`.
Expected: lỗi parse/runtime vì `VK.LOI_SPLASH_PCT` chưa có (Godot báo `Invalid access to property or key 'LOI_SPLASH_PCT'`), hoặc FAIL ở "Yêu trong 0,8 nhận 40%".

- [ ] **Step 3: Thêm núm và trần trong `data.gd`**

Sau dòng `const DAN_REVIVE_INV := 1.5 ...`:

```gdscript
## Đặc tính bẩm sinh theo môn (static var để test/bot cân bằng chỉnh thử; spec 2026-12-07-vai-mon-phai-design.md).
static var LOI_SPLASH_PCT := 0.40 # Lôi bạo: % sát thương đòn thường lan ra yêu quanh mục tiêu
static var LOI_SPLASH_R := 0.8    # bán kính lan quanh mục tiêu
static var DAN_POISON_PS := 1.5   # Độc đan: độc mỗi giây của đòn thường Đan sư (nhân hệ số tu vi pm)
static var DAN_POISON_DUR := 3.0
```

Trong `FX_CAPS`, thêm hai khoá:

```gdscript
const FX_CAPS := {
	"crit": 0.75, "extra_strike": 0.6, "stun_on_hit": 0.5, "dodge": 0.5, "heal_crit": 0.75,
	"dr": 0.5, "slow": 0.9, "aspd_pct": 100.0, "weaken": 0.3,
	"splash_pct": 0.9, "splash_r": 1.5, "lo_power": 0.4,
}
```

- [ ] **Step 4: Thêm `splash_bonus` trong `passive_fx.gd`**

Sau hàm `slow_amount`:

```gdscript
## Tổng cộng thêm vào nổ lan bẩm sinh của Lôi phù sư từ Chưởng Tâm Lôi (splash_up): key = "r" (bán kính) hoặc "pct" (% sát thương).
static func splash_bonus(u, key: String) -> float:
	var s := 0.0
	for e in fx(u, "splash_up"):
		s += float(e.get(key, 0.0))
	return s
```

- [ ] **Step 5: Cài nổ lan trong `battle.gd`**

Thay khối (dòng ~380):

```gdscript
			if u.sect == "loi":
				in_r[0].slow_t = 1.0
				in_r[0].slow_amt = minf(float(VK.FX_CAPS.slow), PassiveFx.slow_amount(u) + g.sect_stat(u.u, "slow"))
```

bằng:

```gdscript
			if u.sect == "loi":
				var sa: float = minf(float(VK.FX_CAPS.slow), PassiveFx.slow_amount(u) + g.sect_stat(u.u, "slow"))
				in_r[0].slow_t = 1.0
				in_r[0].slow_amt = sa
				_loi_splash(u, in_r[0], sa, ev)
```

Thêm hàm ngay trước `## Kĩ năng chủ động (từ Trúc Cơ)...`:

```gdscript
## Lôi bạo (bẩm sinh): đòn thường của Lôi phù sư nổ lan lên yêu khác quanh mục tiêu; yêu bị lan cũng chậm.
## Bán kính / % cộng thêm từ Chưởng Tâm Lôi (splash_up), trần FX_CAPS. Đòn lan không gọi after_attack (không dây chuyền).
func _loi_splash(u, tg, slow_amt: float, ev: Array) -> void:
	var r: float = minf(float(VK.FX_CAPS.splash_r), VK.LOI_SPLASH_R + PassiveFx.splash_bonus(u, "r"))
	var pct: float = minf(float(VK.FX_CAPS.splash_pct), VK.LOI_SPLASH_PCT + PassiveFx.splash_bonus(u, "pct"))
	if pct <= 0.0:
		return
	var any := false
	for o in enemies:
		if o.alive and o != tg and dist(o, tg) <= r + EPS:
			ev.append([u, o, PassiveFx.strike(self, u, o, u.dmg * pct)[0]])
			o.slow_t = 1.0
			o.slow_amt = slow_amt
			any = true
	if any:
		PassiveFx.emit(self, "blast", u, tg, 0.5)
```

(`"blast"` → `sk_thunder_blast` trong `FX_VFX`, có sẵn sheet 5 hành; `cd 0.5` để tốc 1,5 đòn/giây không chồng vfx.)

- [ ] **Step 6: Tắt nổ lan trong các test bị động cũ của Lôi**

Các test sét nổ, lan sét, choáng, làm chậm trong `test_fx_attack` đặt yêu phụ cạnh mục tiêu; nổ lan sẽ cộng thêm sát thương. Ở đầu `func test_fx_attack() -> void:` thêm:

```gdscript
	var splash0: float = VK.LOI_SPLASH_PCT
	VK.LOI_SPLASH_PCT = 0.0 # test riêng từng bị động: tắt nổ lan bẩm sinh (test ở test_innate)
```

và ở cuối hàm `test_fx_attack`:

```gdscript
	VK.LOI_SPLASH_PCT = splash0
```

- [ ] **Step 7: Chạy test, xác nhận qua**

Run: lệnh `passive_test`.
Expected: `== Kết quả: 0 FAIL`. Nếu còn FAIL ở test Lôi ngoài `test_fx_attack` (vd khối Aura dùng 3 Lôi, `test_fx_review`), xem test đó có yêu phụ trong 0,8 quanh mục tiêu không. Nếu có, bọc đúng khối đó bằng cặp lưu/đặt 0/khôi phục `VK.LOI_SPLASH_PCT` như Step 6.

- [ ] **Step 8: Chạy sim_test**

Run: lệnh `sim_test`. Expected: `== Kết quả: 0 FAIL`.

- [ ] **Step 9: Commit**

```bash
git add godot/scripts/data.gd godot/scripts/passive_fx.gd godot/scripts/battle.gd godot/tests/passive_test.gd
git commit -m "feat: Lôi bạo — đòn thường Lôi phù sư nổ lan 40% bán kính 0,8, kèm chậm

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Độc đan — độc bẩm sinh của Đan sư

**Files:**
- Modify: `godot/scripts/passive_fx.gd:182-190` (vòng `poison_on_hit` trong `after_attack`) + thêm `apply_poison`
- Test: `godot/tests/passive_test.gd` (khối `== Đan sư: độc` ~dòng 815; `test_innate`)

- [ ] **Step 1: Viết test hỏng**

Cuối `test_innate()` thêm:

```gdscript
	print("== Bẩm sinh: Độc đan")
	var ad := arena([["dan", {}, 3.0, 1.0]])
	var du = at(ad[0], "dan", 3.0, 1.0)
	PassiveFx.after_attack(ad[0], du, [ad[1]], [])
	check(is_equal_approx(ad[1].psn, VK.DAN_POISON_PS * du.pm) and is_equal_approx(ad[1].psn_t, VK.DAN_POISON_DUR), "Đan không bị động: đòn đánh gây độc 1,5/giây trong 3s")
	check(ad[1].psn_src == du, "Độc ghi công cho Đan sư")
	var ad5 := arena([["dan", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var du5 = at(ad5[0], "dan", 3.0, 1.0)
	PassiveFx.after_attack(ad5[0], du5, [ad5[1]], [])
	check(is_equal_approx(ad5[1].psn, (VK.DAN_POISON_PS + 4.0) * du5.pm), "Có Mộc Linh Độc Đan Lv5: độc = 1,5 + 4")
	var ak := arena([["kiem", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var ku = at(ak[0], "kiem", 3.0, 1.0)
	PassiveFx.after_attack(ak[0], ku, [ak[1]], [])
	check(is_equal_approx(ak[1].psn, 4.0 * ku.pm), "Kiếm kế thừa Mộc Linh Độc Đan: chỉ phần bị động (4), không có bẩm sinh")
	var ak0 := arena([["kiem", {}, 3.0, 1.0]])
	PassiveFx.after_attack(ak0[0], ak0[0].units[0], [ak0[1]], [])
	check(float(ak0[1].get("psn_t", 0.0)) == 0.0, "Kiếm không bị động: không gây độc")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: lệnh `passive_test`.
Expected: FAIL "Đan không bị động: đòn đánh gây độc 1,5/giây trong 3s" và "Có Mộc Linh Độc Đan Lv5: độc = 1,5 + 4".

- [ ] **Step 3: Cài `apply_poison` và độc bẩm sinh**

Trong `godot/scripts/passive_fx.gd`, thay vòng:

```gdscript
	for e in fx(u, "poison_on_hit"):
		# độc: làm mới thời gian, lấy mức mạnh hơn (mức cũ đã hết hạn thì bỏ), không cộng dồn
		var cur: float = float(tg.get("psn", 0.0)) if float(tg.get("psn_t", 0.0)) > 0.0 else 0.0
		var new_psn: float = float(e.per_sec) * float(u.pm)
		if new_psn >= cur:
			tg["psn_src"] = u # thống kê: độc mạnh hơn thì ghi cho người gây
		tg["psn"] = maxf(cur, new_psn)
		tg["psn_t"] = maxf(float(tg.get("psn_t", 0.0)), float(e.dur))
		emit(b, "poison_on_hit", u, tg, 1.0)
```

bằng:

```gdscript
	# độc: Đan sư có độc bẩm sinh (VK.DAN_POISON_PS); Mộc Linh Độc Đan cộng thêm (kế thừa sang môn khác: chỉ phần bị động)
	var psn := 0.0
	var pdur := 0.0
	if u.sect == "dan":
		psn = VK.DAN_POISON_PS
		pdur = VK.DAN_POISON_DUR
	for e in fx(u, "poison_on_hit"):
		psn += float(e.per_sec)
		pdur = maxf(pdur, float(e.dur))
	if psn > 0.0:
		apply_poison(tg, u, psn * float(u.pm), pdur)
		emit(b, "poison_on_hit", u, tg, 1.0)
```

Thêm hàm ngay trước `## Độc trên yêu (Mộc Linh Độc Đan)...` (`tick_poison`):

```gdscript
## Gây độc per_sec/giây trong dur giây lên yêu tg: làm mới thời gian, lấy mức mạnh hơn (mức cũ đã hết hạn thì bỏ), không cộng dồn.
## Độc mạnh hơn (hoặc bằng) thì ghi công cho src (thống kê sát thương).
static func apply_poison(tg, src, per_sec: float, dur: float) -> void:
	var cur: float = float(tg.get("psn", 0.0)) if float(tg.get("psn_t", 0.0)) > 0.0 else 0.0
	if per_sec >= cur:
		tg["psn_src"] = src
	tg["psn"] = maxf(cur, per_sec)
	tg["psn_t"] = maxf(float(tg.get("psn_t", 0.0)), dur)
```

Sửa chú thích `tick_poison` thành `## Độc trên yêu (độc đan bẩm sinh + Mộc Linh Độc Đan): ...`.

- [ ] **Step 4: Sửa test độc cũ (giờ có thêm 1,5 bẩm sinh)**

Trong khối `== Đan sư: độc (Mộc Linh Độc Đan)`:

```gdscript
	check(is_equal_approx(pe.psn, (VK.DAN_POISON_PS + 2.0) * pd.pm) and is_equal_approx(pe.psn_t, 3.0), "Lv3: độc bẩm sinh 1,5 + 2/giây trong 3s")
	for i in 30:
		PassiveFx.tick_poison(ap[0], 0.1)
	check(is_equal_approx(pe_hp0 - pe.hp, 3.0 * (VK.DAN_POISON_PS + 2.0) * pd.pm), "3s độc trừ 3 × 3,5 máu (thực tế %.2f)" % (pe_hp0 - pe.hp))
```

(Khối Lv5 "giữ mức 9.0" vẫn đúng vì 9 > 5,5 × pm khi pm = 1. Khối Kiếm kế thừa vẫn đúng.)

- [ ] **Step 5: Chạy test, xác nhận qua**

Run: lệnh `passive_test` rồi `sim_test`.
Expected: `== Kết quả: 0 FAIL` cả hai. Nếu một test hồi máu của Đan FAIL vì yêu giả mất máu do độc, sửa kỳ vọng tính theo `VK.DAN_POISON_PS` (độc là luật mới, không tắt).

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/passive_fx.gd godot/tests/passive_test.gd
git commit -m "feat: Độc đan — đòn thường Đan sư gây độc 1,5/giây 3s, Mộc Linh Độc Đan cộng thêm

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: `splash_up` + Chưởng Tâm Lôi (thay `loi.ho_the`)

**Files:**
- Modify: `godot/scripts/data.gd` (`FX_TYPES` ~dòng 66, `FX_VFX` ~dòng 80, `PASSIVES["loi.ho_the"]` ~dòng 128)
- Modify: `godot/scripts/passives.gd` (`ICON_ROWS` dòng 10, `PRIMARY` ~dòng 57, `fx_text`)
- Test: `godot/tests/passive_test.gd` (khối phản sát thương ~dòng 542, `test_innate`)

- [ ] **Step 1: Viết test hỏng**

Trong khối `== Phòng thủ: phản sát thương`, xoá đoạn `a4b` (`loi.ho_the` Lv5 giật 2 lần) gồm `var a4b ...` tới hết dòng `check(... "Lôi Điện Hộ Thể Lv5 ...")`.

Cuối `test_innate()` thêm:

```gdscript
	print("== Chưởng Tâm Lôi (splash_up)")
	check(VK.PASSIVES["loi.ho_the"].name == "Chưởng Tâm Lôi", "loi.ho_the đổi thành Chưởng Tâm Lôi")
	var fx5: Dictionary = Passives.fx_at("loi.ho_the", 5)[0]
	check(fx5.type == "splash_up" and is_equal_approx(fx5.r, 0.6) and is_equal_approx(fx5.pct, 0.30), "Lv5: +0,6 bán kính, +30%")
	var fx1: Dictionary = Passives.fx_at("loi.ho_the", 1)[0]
	check(is_equal_approx(fx1.pct, 0.05) and is_equal_approx(fx1.r, 0.1), "Lv1: 1/3 của Lv3")
	var ac := arena([["loi", {"loi.ho_the": 5}, 3.0, 1.0]])
	var cf = add_dummy(ac[0], 4.8, 1.0) # cách mục tiêu 1,3: ngoài 0,8 nhưng trong 0,8 + 0,6
	ac[0].step()
	check(absf((1e9 - cf.hp) - (VK.LOI_SPLASH_PCT + 0.30) * ac[0].units[0].dmg) < 0.01, "Lv5: yêu cách 1,3 trúng lan 70%")
	check(Passives.fx_text(fx5) != "", "splash_up có mô tả")
	check(Passives.icon("loi.ho_the") != null, "Chưởng Tâm Lôi có icon")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: lệnh `passive_test`. Expected: FAIL "loi.ho_the đổi thành Chưởng Tâm Lôi" và các check sau.

- [ ] **Step 3: Dữ liệu trong `data.gd`**

`FX_TYPES` thêm ở cuối:

```gdscript
	"poison_on_hit", "weaken_aura", "splash_up", "lo_power",
```

`FX_VFX` thêm ở cuối (dùng kind có sẵn, không tăng số kind):

```gdscript
	"poison_on_hit": "sk_slow", "weaken_aura": "sk_aura",
	"splash_up": "sk_thunder_blast", "lo_power": "sk_aura",
```

Thay mục `loi.ho_the`:

```gdscript
	"loi.ho_the": {"name": "Chưởng Tâm Lôi", "tier": "truc_co_mon", "sect": "loi", "stats": {"aspd_pct": 8, "atk": 1}, "icon_of": "loi.oanh_dinh",
		"fx3": [{"type": "splash_up", "r": 0.3, "pct": 0.15}], "fx5": [{"type": "splash_up", "r": 0.6, "pct": 0.30}]},
```

- [ ] **Step 4: `passives.gd` — thang cấp, mô tả, icon**

`ICON_ROWS` hàng Lôi: ô atlas cũ của `loi.ho_the` vẽ khiên → bỏ để dùng `icon_of`. Giữ đủ 6 phần tử để không lệch cột:

```gdscript
	["loi.a", "loi.b", "loi.tu_tieu", "loi.oanh_dinh", "loi.dan_loi", "-"], # ô 6 (Lôi Điện Hộ Thể cũ) bỏ: Chưởng Tâm Lôi mượn icon_of
```

`PRIMARY` thêm:

```gdscript
	"aura_power": ["pct"], "low_hp_dr": ["pct"], "heal_crit": ["rate"], "heal_dr": ["pct"],
	"splash_up": ["r", "pct"], "lo_power": ["pct"],
```

`fx_text` thêm hai nhánh trước `return ""`:

```gdscript
		"splash_up":
			return "đòn nổ lan của Lôi phù sư rộng thêm %s ô, +%d%% sát thương lan (môn khác không có tác dụng)" % [num(e.r), roundi(e.pct * 100.0)]
		"lo_power":
			return "đồng đội đứng trong lò đan được +%d%% công" % roundi(e.pct * 100.0)
```

- [ ] **Step 5: Chạy test, xác nhận qua**

Run: lệnh `passive_test`.
Expected: `== Kết quả: 0 FAIL`. Check "Có 15 kind vfx khác nhau" vẫn qua vì hai kiểu mới dùng kind có sẵn.

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/data.gd godot/scripts/passives.gd godot/tests/passive_test.gd
git commit -m "feat: Chưởng Tâm Lôi (splash_up) thay Lôi Điện Hộ Thể

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: `lo_power` + Bạo Khí Đan Hương (thay `dan.kim_dan`)

**Files:**
- Modify: `godot/scripts/passive_fx.gd` (`setup`, `power`, `tick`)
- Modify: `godot/scripts/battle.gd` (`_cast_active` nhánh `"dan"`, ~dòng 572)
- Modify: `godot/scripts/data.gd` (`PASSIVES["dan.kim_dan"]` ~dòng 169)
- Modify: `godot/data/skill_tree.json:76`
- Rename: `godot/assets/skills/passives/dan.kim_dan.png` → `dan.kim_dan_cu.png` (và file `.import` đi kèm nếu có)
- Test: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test hỏng**

Cuối `test_innate()` thêm:

```gdscript
	print("== Bạo Khí Đan Hương (lo_power)")
	check(VK.PASSIVES["dan.kim_dan"].name == "Bạo Khí Đan Hương", "dan.kim_dan đổi thành Bạo Khí Đan Hương")
	var al := arena([["dan", {"dan.kim_dan": 5}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0], ["kiem", {}, 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0]])
	var ld = at(al[0], "dan", 3.0, 1.0)
	ld.act = true # bật thần thông (bình thường cần Trúc Cơ), lập lò ngay bước đầu
	ld.act_next = 0.0
	var kin = at(al[0], "kiem", 3.0, 0.0)
	var kout = at(al[0], "kiem", 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0)
	al[0].step() # lập lò ở bước này
	al[0].step() # tick đọc lò đang cháy
	check(is_equal_approx(kin.lo_pow, 0.20), "Lv5: đồng đội trong lò +20% công")
	check(is_equal_approx(kout.lo_pow, 0.0), "Ngoài bán kính lò không nhận")
	check(is_equal_approx(PassiveFx.power(kin), 1.20), "power() cộng lo_pow")
	for i in int(VK.DAN_LO_DUR / 0.1) + 2: # ~4,4s: lò hết hạn, lò kế tiếp mới lập ở giây 8 (cd)
		al[0].step()
	check(is_equal_approx(kin.lo_pow, 0.0), "Hết lò thì mất buff")
	var al0 := arena([["dan", {}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	var ld0 = at(al0[0], "dan", 3.0, 1.0)
	ld0.act = true
	ld0.act_next = 0.0
	al0[0].step()
	al0[0].step()
	check(is_equal_approx(at(al0[0], "kiem", 3.0, 0.0).lo_pow, 0.0), "Lò đan không có Bạo Khí Đan Hương: không buff công")
	check(Passives.icon("dan.kim_dan") != null, "Bạo Khí Đan Hương có icon")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: lệnh `passive_test`.
Expected: FAIL "dan.kim_dan đổi thành Bạo Khí Đan Hương"; truy cập `kin.lo_pow` báo lỗi key không có.

- [ ] **Step 3: Trạng thái lò trên người cast (`battle.gd`)**

Trong `_cast_active`, nhánh `"dan"`, thêm ngay sau dòng chú thích `# Thanh Mộc Đan Lô: ...` (trước vòng `for o in units:`):

```gdscript
				u["lo_t"] = VK.DAN_LO_DUR # lò đang cháy: Bạo Khí Đan Hương (lo_power) đọc vị trí lò
				u["lo_pos"] = u.pos
				u["lo_row"] = u.row
```

- [ ] **Step 4: `passive_fx.gd` — `setup`, `power`, `tick`**

Trong `setup`, sau `f["aura_pow"] = 0.0`:

```gdscript
	f["lo_pow"] = 0.0  # buff công khi đứng trong lò đan có Bạo Khí Đan Hương
	f["lo_t"] = 0.0    # lò đan của chính f còn cháy bao lâu (đặt ở battle._cast_active)
```

Thay `power`:

```gdscript
## Hệ số công/hồi máu: buff đầu đợt (còn hạn) + aura Ly Hỏa + lò đan Bạo Khí Đan Hương.
static func power(f) -> float:
	var buff: float = float(f.get("buff_pct", 0.0)) if float(f.get("buff_t", 0.0)) > 0.0 else 0.0
	return 1.0 + buff + float(f.get("aura_pow", 0.0)) + float(f.get("lo_pow", 0.0))
```

Trong `tick`, đổi vòng đặt lại aura:

```gdscript
	for u in alive:
		u.aura_aspd = 0.0
		u.aura_pow = 0.0
		u.lo_pow = 0.0
```

và thêm vào vòng `for s in alive:` (sau khối `aura_power`):

```gdscript
		if float(s.lo_t) > 0.0:
			s.lo_t = maxf(0.0, float(s.lo_t) - dt)
			var lo := {"pos": s.lo_pos, "row": s.lo_row}
			for e in fx(s, "lo_power"):
				for o in alive:
					if b.dist(lo, o) <= VK.DAN_LO_RADIUS + EPS:
						o.lo_pow = minf(float(VK.FX_CAPS.lo_power), float(o.lo_pow) + float(e.pct))
				emit(b, "lo_power", s, s, 3.0)
```

(Nhiều Đan sư khác nhau thì cộng, trần `FX_CAPS.lo_power`. Một Đan sư chỉ có một lò, nên không tự cộng dồn.)

- [ ] **Step 5: Dữ liệu `dan.kim_dan`, chữ cây, icon**

`data.gd`:

```gdscript
	"dan.kim_dan": {"name": "Bạo Khí Đan Hương", "tier": "truc_co_mon", "sect": "dan", "stats": {"hp": 12, "heal": 1}, "unlock": "cp.dan_tc", "icon_of": "dan.bach_thao",
		"fx3": [{"type": "lo_power", "pct": 0.10}], "fx5": [{"type": "lo_power", "pct": 0.20}]},
```

`godot/data/skill_tree.json` dòng `cp.dan_tc`: chỉ đổi hai chuỗi:

```
"name": "Truyền: Bạo Khí Đan Hương"
"desc": "Mở bị động Trúc Cơ Đan sư: Bạo Khí Đan Hương"
```

Icon cũ là file rời, ưu tiên hơn `icon_of`; đổi tên để icon mượn có hiệu lực:

```bash
git mv godot/assets/skills/passives/dan.kim_dan.png godot/assets/skills/passives/dan.kim_dan_cu.png
[ -f godot/assets/skills/passives/dan.kim_dan.png.import ] && git mv godot/assets/skills/passives/dan.kim_dan.png.import godot/assets/skills/passives/dan.kim_dan_cu.png.import
```

Sửa dòng `dan.kim_dan.png` trong `godot/assets/MANIFEST.md` thành `dan.kim_dan_cu.png` và ghi: "Kim Đan Hộ Thể (cũ) — không dùng; Bạo Khí Đan Hương mượn icon Bách Thảo Quyết".

- [ ] **Step 6: Chạy test, xác nhận qua**

Run: lệnh `passive_test` rồi `sim_test`.
Expected: `== Kết quả: 0 FAIL` cả hai. Test cây v3 (`test_tree_unlock`) vẫn qua: id `dan.kim_dan` và `cp.dan_tc` không đổi, `icon_of` hợp lệ, `Passives.icon` trả về icon mượn. Nếu Godot báo thiếu resource `dan.kim_dan.png` (cache import cũ), chạy `"$GODOT" --headless --path godot --import` một lần rồi chạy lại test.

- [ ] **Step 7: Commit**

```bash
git add -A godot/scripts godot/data/skill_tree.json godot/assets/skills/passives godot/assets/MANIFEST.md godot/tests/passive_test.gd
git commit -m "feat: Bạo Khí Đan Hương (lo_power) — lò đan buff công, thay Kim Đan Hộ Thể

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Lôi Hỏa Phù, Cửu Thiên Lôi Ngục, Vạn Hoa Kiếm Trận

**Files:**
- Modify: `godot/scripts/data.gd` (`PASSIVES` mục `kiem.van_hoa`, `loi.loi_hoa`, `loi.loi_nguc` ~dòng 161-166)
- Test: `godot/tests/passive_test.gd`

- [ ] **Step 1: Viết test hỏng**

Cuối `test_innate()` thêm:

```gdscript
	print("== Bị động đổi vai: Lôi Hỏa, Lôi Ngục, Vạn Hoa")
	var lh: Array = Passives.fx_at("loi.loi_hoa", 5)
	check(lh[0].type == "bonus_vs_status" and is_equal_approx(lh[0].pct, 0.50), "Lôi Hỏa Phù Lv5: +50% lên yêu chậm/choáng")
	check(VK.PASSIVES["loi.loi_hoa"].stats == {"atk": 2, "aspd_pct": 5}, "Lôi Hỏa Phù: +2 công +5% tốc mỗi cấp")
	var ln: Array = Passives.fx_at("loi.loi_nguc", 5)
	check(ln[0].type == "stun_on_hit" and is_equal_approx(ln[0].rate, 0.15) and is_equal_approx(ln[0].dur, 1.2) and is_equal_approx(ln[0].boss_dur, 0.6), "Lôi Ngục Lv5: 15% choáng 1,2s (boss 0,6s)")
	var vh: Array = Passives.fx_at("kiem.van_hoa", 5)
	check(vh[0].type == "crit" and is_equal_approx(vh[0].rate, 0.20) and is_equal_approx(vh[0].mult, 2.5), "Vạn Hoa Lv5: 20% bạo kích ×2,5")
	var av := arena([["kiem", {"kiem.van_hoa": 5}, 3.0, 1.0]])
	var vu = av[0].units[0]
	var tot := 0.0
	for i in 5:
		tot += PassiveFx.strike(av[0], vu, av[1], 10.0)[0]
	check(is_equal_approx(tot, 4 * 10.0 + 25.0), "5 đòn ở 20%: đúng 1 bạo kích ×2,5")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: lệnh `passive_test`. Expected: FAIL ở cả 5 check vừa thêm.

- [ ] **Step 3: Thay dữ liệu**

`godot/scripts/data.gd`:

```gdscript
	"kiem.van_hoa": {"name": "Vạn Hoa Kiếm Trận", "tier": "truc_co_mon", "sect": "kiem", "stats": {"atk": 3, "hp": 8}, "unlock": "cp.kiem_tc", "icon_of": "kiem.thanh_lien",
		"fx3": [{"type": "crit", "rate": 0.10, "mult": 2.5}], "fx5": [{"type": "crit", "rate": 0.20, "mult": 2.5}]},
	"loi.loi_hoa": {"name": "Lôi Hỏa Phù", "tier": "luyen_khi", "sect": "loi", "stats": {"atk": 2, "aspd_pct": 5}, "unlock": "cp.loi_lk", "icon_of": "loi.b",
		"fx3": [{"type": "bonus_vs_status", "pct": 0.25}], "fx5": [{"type": "bonus_vs_status", "pct": 0.50}]},
	"loi.loi_nguc": {"name": "Cửu Thiên Lôi Ngục", "tier": "truc_co_mon", "sect": "loi", "stats": {"atk": 2, "hp": 6}, "unlock": "cp.loi_tc", "icon_of": "loi.oanh_dinh",
		"fx3": [{"type": "stun_on_hit", "rate": 0.10, "dur": 1.0, "boss_dur": 0.5}], "fx5": [{"type": "stun_on_hit", "rate": 0.15, "dur": 1.2, "boss_dur": 0.6}]},
```

(Icon rời `kiem.van_hoa.png`, `loi.loi_hoa.png`, `loi.loi_nguc.png` giữ nguyên: tên không đổi, hình vẫn hợp chủ đề.)

- [ ] **Step 4: Chạy test, xác nhận qua**

Run: lệnh `passive_test` rồi `sim_test`. Expected: `== Kết quả: 0 FAIL` cả hai.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/data.gd godot/tests/passive_test.gd
git commit -m "feat: Lôi Hỏa Phù / Cửu Thiên Lôi Ngục đúng vai khống chế, Vạn Hoa Kiếm Trận bạo kích

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Kiểm tra cú pháp các script đã sửa + fx_test

**Files:** không sửa (chỉ chạy)

- [ ] **Step 1: check-only**

```bash
for f in data battle passive_fx passives; do "$GODOT" --headless --path godot --check-only -s res://scripts/$f.gd || echo "LỖI $f"; done
```

Expected: không in `LỖI`.

- [ ] **Step 2: fx_test**

Run: `"$GODOT" --headless --path godot -s res://tests/fx_test.gd`
Expected: `0 FAIL`.

- [ ] **Step 3: Chạy lại toàn bộ bộ nhanh**

Run: `passive_test`, `sim_test`. Expected: `0 FAIL` cả hai.

---

### Task 8: Tài liệu

**Files:**
- Modify: `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md` (mục 2: `const` → `static var`)
- Modify: `docs/TODO.md`
- Modify: `CLAUDE.md` (danh sách núm)

- [ ] **Step 1: Sửa spec cho khớp code**

Mục 2 của spec: thay khối `const LOI_SPLASH_PCT ...` bằng `static var` (4 dòng như Task 2 Step 3), câu dẫn đổi thành "Núm đặt trong `data.gd` dạng `static var` (test tắt được nổ lan khi kiểm từng bị động)". Mục 2 phần Lôi, câu "Hình ảnh": ghi rõ phát qua `PassiveFx.emit(..., "blast", ..., 0.5)`. Mục "Icon": ghi `loi.ho_the` bỏ ô atlas (thay bằng `"-"`), `dan.kim_dan.png` đổi tên `dan.kim_dan_cu.png`. Câu "Mô tả môn ở màn chọn/Nhân vật... thêm một dòng" đổi thành: "UI hiện không có chỗ hiển thị đặc tính môn (chỉ tên thần thông) → không thêm chữ; ghi TODO nếu cần".

- [ ] **Step 2: TODO**

Thêm vào `docs/TODO.md` (theo định dạng mục sẵn có của file):

```markdown
- Icon mới cho bị động **Chưởng Tâm Lôi** (`loi.ho_the`, đang mượn icon Ngũ Lôi Oanh Đỉnh) và **Bạo Khí Đan Hương** (`dan.kim_dan`, đang mượn icon Bách Thảo Quyết). Spec: `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md`.
```

- [ ] **Step 3: CLAUDE.md**

Trong đoạn "Các núm chỉnh thử là `static var`...", thêm sau `VK.DMG_PER_WAVE` …:

```
`VK.LOI_SPLASH_PCT` / `VK.LOI_SPLASH_R` (Lôi bạo: đòn thường Lôi nổ lan), `VK.DAN_POISON_PS` / `VK.DAN_POISON_DUR` (Độc đan: đòn thường Đan gây độc),
```

- [ ] **Step 4: Commit**

```bash
git add docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md docs/TODO.md CLAUDE.md
git commit -m "docs: núm Lôi bạo / Độc đan, việc sau icon bị động mới

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 5: Báo cân bằng (không tự chạy)**

Báo người dùng: chỉ số gốc, nổ lan, độc và 5 bị động đã đổi → tỉ lệ thắng (17,3% / 61,0%) chắc chắn lệch. Hỏi có chạy `balance.gd` không (đề xuất N nhỏ trước, rồi chỉnh theo skill `balancing-van-kiep` với núm `VK.LOI_SPLASH_PCT`, `VK.DAN_POISON_PS` và chỉ số gốc).
