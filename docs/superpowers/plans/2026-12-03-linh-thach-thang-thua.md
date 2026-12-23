# Linh thạch thắng/thua Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thưởng linh thạch mỗi đợt tăng dốc theo đợt, thua còn máu nhận thêm phụ thu chuỗi thua (gỡ thế), giá khai quẻ reset về 10 mỗi đợt, rồi cân bằng lại về ~20% / ~60% thắng.

**Architecture:** Toàn bộ luật nằm trong `godot/scripts/game.gd` (`wave_reward`, hàm mới `loss_streak_bonus`, `wave_end_reward`, và `finish_wave`). UI (`main.gd`) chỉ đọc `wave_end_reward(res)` để hiện số linh thạch trước khi `finish_wave` chạy. Cân bằng bằng `tests/balance.gd` (bot dùng chung `tests/bot.gd`).

**Tech Stack:** Godot 4.7.2 / GDScript; test là `SceneTree` script với `check(cond, name)` in PASS/FAIL.

Spec: `docs/superpowers/specs/2026-12-03-linh-thach-thang-thua-design.md`

**Lệnh Godot** (không có trong PATH):

```
GODOT="C:\Users\KienBui\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
& $GODOT --headless --path godot -s res://tests/sim_test.gd   # in "FAILS: N", exit 1 nếu có FAIL
```

**Nhánh:** đang ở `main` với thay đổi chưa commit (khởi đầu 50, thua vẫn thưởng, tooltip). Trước Task 1: `git switch -c feature/linh-thach-thang-thua` (mang theo thay đổi đang dở).

---

## File Structure

- Modify `godot/scripts/game.gd` — núm `WAVE_REWARD_BASE/PER`, núm mới `LOSS_STREAK_BONUS`, biến `loss_streak`, `stats.lost_waves`, hàm `loss_streak_bonus`, `wave_end_reward`, sửa `finish_wave`.
- Modify `godot/scripts/main.gd` (`_render_bar_battle`, ~dòng 876–879) — dòng "+N linh thạch".
- Modify `godot/tests/sim_test.gd` (khối `== Kinh tế`, ~dòng 222) — test mới.
- Modify `godot/tests/balance.gd` — biến thể theo BASE/PER, cột "Thua/ván".
- Modify `CLAUDE.md`, `docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md` — tài liệu.

---

### Task 1: Thưởng đợt dốc hơn (6 + 4 × đợt)

**Files:**
- Modify: `godot/scripts/game.gd:38-39`
- Test: `godot/tests/sim_test.gd` (khối `== Kinh tế`)

- [ ] **Step 1: Viết test hỏng** — thêm ngay sau dòng `check(ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 5, ...)`:

```gdscript
	var gw = Game.new(52)
	var rws: Array = []
	for w in range(1, 6):
		gw.wave = w
		rws.append(gw.wave_reward())
	var rising := true
	for i in range(1, rws.size()):
		rising = rising and rws[i] > rws[i - 1]
	check(rising, "Thưởng đợt tăng ngặt theo đợt: %s" % str(rws))
	check(rws[0] >= 10, "Thưởng đợt 1 ≥ 10 (đủ một lần khai quẻ)")
	check(float(rws[4]) >= 2.5 * float(rws[0]), "Thưởng đợt 5 ≥ 2,5 × đợt 1")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: `FAIL Thưởng đợt 5 ≥ 2,5 × đợt 1` (22 → 30 chỉ 1,36×).

- [ ] **Step 3: Đổi núm** trong `game.gd`:

```gdscript
static var WAVE_REWARD_BASE := 6
static var WAVE_REWARD_PER := 4
```

- [ ] **Step 4: Chạy lại** — Expected: `FAILS: 0`.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd godot/tests/sim_test.gd
git commit -m "feat(kinh tế): thưởng đợt tăng dốc 6 + 4 × đợt"
```

---

### Task 2: Chuỗi thua, `wave_end_reward`, reset giá khai quẻ

**Files:**
- Modify: `godot/scripts/game.gd` (núm ~dòng 40, `stats` ~dòng 71, khối `wave_reward` ~dòng 485, `finish_wave` ~dòng 711–741)
- Test: `godot/tests/sim_test.gd` (khối `== Kinh tế`)

- [ ] **Step 1: Viết test hỏng** — thêm sau test của Task 1:

```gdscript
	# chuỗi thua gỡ thế
	var gls = Game.new(53)
	gls.veins = 99 # đủ máu để thua nhiều lần
	gls.wave = 1
	var b0: int = gls.stones
	var r1: int = gls.wave_reward()
	check(gls.wave_end_reward("lose") == r1, "Thua lần 1: wave_end_reward = thưởng đợt")
	gls.finish_wave("lose")
	check(gls.loss_streak == 1 and gls.stones == b0 + r1, "Thua lần 1: +thưởng đợt, chuỗi thua 1")
	b0 = gls.stones
	var r2: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[1]
	check(gls.wave_end_reward("lose") == r2, "Thua lần 2: wave_end_reward có phụ thu")
	gls.finish_wave("lose")
	check(gls.loss_streak == 2 and gls.stones == b0 + r2, "Thua lần 2 liên tiếp: + phụ thu LOSS_STREAK_BONUS[1]")
	b0 = gls.stones
	var r3: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[2]
	gls.finish_wave("lose")
	b0 = gls.stones - b0
	check(b0 == r3, "Thua lần 3: + LOSS_STREAK_BONUS[2]")
	check(gls.loss_streak_bonus(7) == Game.LOSS_STREAK_BONUS[-1] and gls.loss_streak_bonus(0) == 0, "Chuỗi vượt bảng dùng phần tử cuối; chuỗi 0 không phụ thu")
	b0 = gls.stones
	var rw: int = gls.wave_reward()
	check(gls.wave_end_reward("win") == rw, "Thắng: wave_end_reward = thưởng đợt")
	gls.finish_wave("win")
	check(gls.loss_streak == 0 and gls.stones == b0 + rw, "Thắng: chuỗi thua về 0, chỉ nhận thưởng đợt")
	check(gls.stats.lost_waves == 3, "Đếm số đợt thua còn máu")
	# ván kết thúc: không thưởng
	var gend = Game.new(54)
	gend.wave = 6
	var be: int = gend.stones
	check(gend.wave_end_reward("lose") == 0 and gend.wave_end_reward("win") == 0, "Đợt cuối: wave_end_reward = 0")
	gend.finish_wave("lose")
	check(gend.phase == "end" and gend.stones == be, "Thua Ma Quân: hết ván, không cộng linh thạch")
	var gdead = Game.new(55)
	gdead.wave = 2
	gdead.veins = 0
	be = gdead.stones
	gdead.finish_wave("lose")
	check(gdead.phase == "end" and gdead.stones == be, "Hết máu: hết ván, không cộng linh thạch")
	# reset giá khai quẻ mỗi đợt
	for res in ["win", "lose"]:
		var gsr = Game.new(56)
		gsr.veins = 99
		gsr.stones = 999
		gsr.spin()
		gsr.spin()
		check(gsr.spin_cost() > Game.SPIN_BASE, "(%s) đã quay thì giá tăng" % res)
		gsr.finish_wave(res)
		check(gsr.paid_spins == 0 and gsr.spin_cost() == Game.SPIN_BASE, "(%s) hết đợt: giá khai quẻ về %d" % [res, Game.SPIN_BASE])
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: SCRIPT ERROR / FAIL vì chưa có `wave_end_reward`, `loss_streak`, `LOSS_STREAK_BONUS`.

- [ ] **Step 3: Cài đặt** trong `game.gd`.

Núm, ngay dưới `static var DISCARD_PER_PTS := 2`:

```gdscript
## Phụ thu gỡ thế cho lần thua thứ 1, 2, 3+ liên tiếp (còn máu). Chuỗi vượt bảng dùng phần tử cuối.
static var LOSS_STREAK_BONUS := [0, 5, 10]
var loss_streak := 0 # số đợt thua liên tiếp (còn máu); thắng thì về 0
```

`stats`: thêm khoá `"lost_waves": 0`:

```gdscript
var stats := {
	"khac": 0, "bi": 0, "neu": 0, "early": 0, "recruited": 0, "spins": 0, "combos": 0,
	"spend": {"boi": 0, "spin": 0}, "ket_dan": [], "merges": 0, "lost_waves": 0,
}
```

Ngay sau `func wave_reward()`:

```gdscript
## Phụ thu gỡ thế khi đang có chuỗi thua k (k ≥ 1).
func loss_streak_bonus(k: int) -> int:
	if k <= 0:
		return 0
	return int(LOSS_STREAK_BONUS[mini(k, LOSS_STREAK_BONUS.size()) - 1])


## Ván có kết thúc sau đợt hiện tại với kết quả res không.
func run_ends(res: String) -> bool:
	return wave == 6 or (res == "lose" and veins <= 0)


## Linh thạch nhận khi kết thúc đợt hiện tại với kết quả res (gọi TRƯỚC finish_wave). Hết ván thì 0.
func wave_end_reward(res: String) -> int:
	if run_ends(res):
		return 0
	if res == "win":
		return wave_reward()
	return wave_reward() + loss_streak_bonus(loss_streak + 1)
```

Thay `finish_wave` (giữ nguyên khối kết thúc ván, chỉ dùng `run_ends`):

```gdscript
## Thua trận mất máu (đã trừ trong trận); còn máu thì sang đợt kế, nhận thưởng đợt + phụ thu chuỗi thua (gỡ thế).
## Hết máu, hoặc kết thúc đợt cuối (Ma Quân), là hết ván. Mỗi đợt mới, giá khai quẻ quay về SPIN_BASE.
func finish_wave(res: String) -> void:
	if run_ends(res):
		var run_lost := res == "lose"
		phase = "end"
		result = "lose" if run_lost else "win"
		var cleared := wave - 1 if res == "lose" else 6
		dao_van_breakdown = [["Vượt %d đợt" % cleared, cleared]]
		if result == "win":
			dao_van_breakdown.append(["Chiến thắng", 4])
		if not stats.ket_dan.is_empty():
			dao_van_breakdown.append(["%d Kết Đan" % stats.ket_dan.size(), stats.ket_dan.size()])
		dao_van_earned = 0
		for b in dao_van_breakdown:
			dao_van_earned += int(b[1])
		return
	var reward := wave_end_reward(res)
	stones += reward
	if res == "win":
		loss_streak = 0
		add_log("Vượt đợt %d: +%d linh thạch." % [wave, reward])
	else:
		loss_streak += 1
		stats.lost_waves += 1
		var bonus := loss_streak_bonus(loss_streak)
		add_log("Thua đợt %d (chuỗi thua %d), còn %d máu: +%d linh thạch%s." % [wave, loss_streak, veins, reward, " (gồm +%d gỡ thế)" % bonus if bonus > 0 else ""])
	paid_spins = 0
	wave += 1
	grid = []
	hits = []
	hit_cells = []
	qi = false
	shop.on_wave_end()
	phase = "prep"
```

Lưu ý: điều kiện cũ `run_lost or (res == "win" and wave == 6)` tương đương `run_ends(res)` (đợt 6 thua cũng là hết ván).

- [ ] **Step 4: Chạy lại** `sim_test.gd` và `passive_test.gd` — Expected: cả hai `0 FAIL`.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd godot/tests/sim_test.gd
git commit -m "feat(kinh tế): chuỗi thua gỡ thế, wave_end_reward, reset giá khai quẻ mỗi đợt"
```

---

### Task 3: Thanh dưới hiện "+N linh thạch"

**Files:**
- Modify: `godot/scripts/main.gd:876-879` (`_render_bar_battle`)

- [ ] **Step 1: Sửa** — thay khối `if b.over != "":` bằng:

```gdscript
	if b.over != "":
		var lose: bool = b.over == "lose"
		var msg: String = ("Tông môn thất thủ!" if G.veins <= 0 or G.wave == 6 else "Đội hình gục ngã, −%d máu." % b.veins_lost) if lose else "Đợt %d đã bị đẩy lùi!" % G.wave
		l.add_child(rich("[color=%s][b]%s[/b][/color]" % [BAD if lose else GOOD, msg], 15))
		var gain: int = G.wave_end_reward(b.over)
		if gain > 0:
			var extra := ""
			if lose and G.loss_streak_bonus(G.loss_streak + 1) > 0:
				extra = " (gồm +%d gỡ thế)" % G.loss_streak_bonus(G.loss_streak + 1)
			l.add_child(rich("[color=%s]+%d linh thạch%s[/color]" % [GOLD, gain, extra], 13))
```

(`_render_bar_battle` chạy trước `_continue_after_battle` → `G.finish_wave`, nên `loss_streak` chưa tăng; dùng `loss_streak + 1` giống `wave_end_reward`. `GOLD` là hằng chuỗi màu `"#d4a64a"` trong `main.gd:26`.)

- [ ] **Step 2: Kiểm tra** — chạy `& $GODOT --path godot -s res://tests/shot.gd`, không có `SCRIPT ERROR`; mở `%APPDATA%\Godot\app_userdata\Cultivation Slots\shot_battle.png` thấy dòng "+N linh thạch" dưới "Đợt 1 đã bị đẩy lùi!".

- [ ] **Step 3: Commit**

```bash
git add godot/scripts/main.gd
git commit -m "feat(ui): hiện linh thạch nhận được khi hết đợt"
```

---

### Task 4: `balance.gd` theo BASE/PER và cột Thua/ván

**Files:**
- Modify: `godot/tests/balance.gd`

- [ ] **Step 1: Sửa** — biến thể có thêm `WAVE_REWARD_PER`, đặt lại núm sau mỗi biến thể, in cột "Thua/ván":

```gdscript
const VARIANTS := [
	# tên, HP yêu, sát thương yêu, thưởng gốc, thưởng mỗi đợt, cây đầy?
	["Mặc định, cây trống", 3.5, 1.0, 6, 4, false],
	["Mặc định, cây đầy", 3.5, 1.0, 6, 4, true],
	["Yêu ×4 / ×1, cây trống", 4.0, 1.0, 6, 4, false],
	["Yêu ×4 / ×1, cây đầy", 4.0, 1.0, 6, 4, true],
	["Yêu ×4,5 / ×1,2, cây trống", 4.5, 1.2, 6, 4, false],
	["Yêu ×4,5 / ×1,2, cây đầy", 4.5, 1.2, 6, 4, true],
]
```

Trong vòng lặp biến thể: thay `Game.WAVE_REWARD_BASE = v[3]` bằng

```gdscript
		Game.WAVE_REWARD_BASE = v[3]
		Game.WAVE_REWARD_PER = v[4]
```

đổi `v[4]` (cây đầy) thành `v[5]` ở hai chỗ (`Bot.play(...)` và `if not v[5]:`), thêm `var lost := 0` và `lost += G.stats.lost_waves` mỗi ván; header và dòng in:

```gdscript
	print("%-36s %7s %8s %9s %9s %8s %9s" % ["Phương án", "Thắng", "Hợp/ván", "Tu vi max", "Kết Đan", "Đợt TB", "Thua/ván"])
	...
		print("%-36s %6.1f%% %8.2f %9.2f %8.1f%% %8.2f %9.2f" % [v[0], 100.0 * wins / N, float(merges) / N, float(maxpts) / N, 100.0 * kd / N, float(waves) / N, float(lost) / N])
```

- [ ] **Step 2: Chạy** `& $GODOT --headless --path godot -s res://tests/balance.gd` (vài phút) — ghi lại bảng.

- [ ] **Step 3: Commit**

```bash
git add godot/tests/balance.gd
git commit -m "test(balance): biến thể theo thưởng gốc/mỗi đợt, cột Thua/ván"
```

---

### Task 5: Cân bằng về ~20% / ~60%

**Files:**
- Modify: `godot/scripts/game.gd` (`WAVE_REWARD_BASE/PER`), `godot/scripts/battle.gd:13-14` (`ENEMY_HP_MULT/DMG_MULT`), `godot/tests/balance.gd` (`VARIANTS`)

- [ ] **Step 1: Dò** — lặp: sửa `VARIANTS` thành các cặp thử, chạy `balance.gd`, đọc cột Thắng. Thứ tự:
  1. Thưởng: ràng buộc `BASE + PER ≥ 10` (sàn đợt 1) và `BASE + 5×PER ≥ 2,5 × (BASE + PER)` (độ dốc). (6,4) = 10…26 đã là mức tổng thấp nhất thoả cả hai, nên **không hạ thêm**; chỉ đổi thưởng nếu game hoá quá khó (khi đó thử (5,5) = 10…30).
  2. Nếu ở (6,4) tỉ lệ thắng cây trống vẫn > 25%: tăng `ENEMY_HP_MULT` theo bước 0,5 (3,5 → 4,0 → 4,5 …), rồi nếu cần `ENEMY_DMG_MULT` theo bước 0,1. Nếu < 15%: giảm theo cùng bước.
  Dừng khi cây trống 15–25% và cây đầy 55–65%.

- [ ] **Step 2: Ghi giá trị chốt** vào `game.gd` (`WAVE_REWARD_BASE`, `WAVE_REWARD_PER`) và `battle.gd` (`ENEMY_HP_MULT`, `ENEMY_DMG_MULT`); đặt dòng "Mặc định" trong `VARIANTS` khớp giá trị chốt.

- [ ] **Step 3: Chạy toàn bộ test** — `sim_test`, `passive_test`, `ui_test`, `audio_test`: Expected `0 FAIL` / `AUDIO OK`. (Test trong `sim_test` dùng `Game.WAVE_REWARD_BASE/PER` và `Battle.ENEMY_*` theo tên núm, nhưng vài test trận có thể phụ thuộc sức yêu — nếu hỏng, đọc tên test, sửa kỳ vọng cho đúng luật mới, không nới điều kiện bừa.)

- [ ] **Step 4: Commit**

```bash
git add godot/scripts/game.gd godot/scripts/battle.gd godot/tests/balance.gd godot/tests/sim_test.gd
git commit -m "balance: chỉnh thưởng đợt và sức yêu về ~20% / ~60% thắng"
```

---

### Task 6: Tài liệu

**Files:**
- Modify: `CLAUDE.md` (mục "Quy ước quan trọng" — danh sách núm)
- Modify: `docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md:30`

- [ ] **Step 1: `CLAUDE.md`** — trong câu liệt kê núm `static var`, thêm `Game.LOSS_STREAK_BONUS` sau `Game.WAVE_REWARD_PER`; cập nhật "đã được `balance.gd` chỉnh tới ~20% thắng (cây trống) / ~60% (cây đầy)" nếu số đo cuối khác.

- [ ] **Step 2: Spec Phường Thị dòng 30** — thay `giá khai quẻ 10, mỗi lần trả đủ giá sau đó +5 (không reset giữa các đợt)` bằng `giá khai quẻ 10, mỗi lần trả đủ giá sau đó +5, reset về 10 mỗi đợt; thua còn máu nhận thưởng đợt + phụ thu chuỗi thua (+0/+5/+10)`.

- [ ] **Step 3: Commit**

```bash
git add CLAUDE.md docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md
git commit -m "docs: luật linh thạch thắng/thua, reset giá khai quẻ, núm LOSS_STREAK_BONUS"
```
