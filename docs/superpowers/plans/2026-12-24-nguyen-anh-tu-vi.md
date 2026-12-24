# Nguyên Anh, tu vi và bỏ thần thông — Kế hoạch cài đặt

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mỗi tu vi luôn +25% chỉ số gốc, thêm cảnh giới Nguyên Anh (mốc 18, trần 28), mỗi lần đột phá cường hóa tuyệt kĩ, gỡ toàn bộ thần thông.

**Architecture:** Gỡ thần thông trước (Task 1–4) để `realm >= 2` không còn rẽ sang lượt chọn thần thông, rồi mới đổi tu vi và thêm cảnh giới (Task 5–7). Luật ở `game.gd` / `battle.gd`, UI chỉ đọc. Mọi chỗ so cảnh giới cuối dùng `VK.REALM_COUNT - 1`, không ghi cứng số 2.

**Tech Stack:** Godot 4.7 / GDScript, shader canvas_item, gettext `.po`, VitePress (wiki).

**Spec:** `docs/superpowers/specs/2026-12-24-nguyen-anh-tu-vi-design.md`

---

## Điều kiện trước khi bắt đầu

- Cây làm việc đang có thay đổi chưa commit của việc khác trong đúng các file sẽ sửa. **Phải commit hoặc cất chúng trước**, không trộn vào thay đổi này. Không tự commit thay người dùng.
- Sau đó tạo nhánh `feat/nguyen-anh`.
- **Commit chỉ khi người dùng cho phép.** Mỗi task kết thúc bằng một điểm commit; nếu chưa được phép thì bỏ qua bước đó.
- Số dòng bên dưới đo ngày 2026-12-24 và có thể lệch. Tìm theo tên hàm.
- Trong lệnh, `$GODOT` là đường dẫn Godot 4.7. Mỗi lệnh test đặt timeout 180 giây. Không chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd`, `VK_FULL=1`.

Mẫu lệnh:

```
$GODOT --headless --path godot -s res://tests/sim_test.gd
```

## Bản đồ file

| File | Thay đổi |
|---|---|
| `godot/scripts/data.gd` | Xoá `SECT_ULTS`, `ULTS`, `ult_desc`, `ult_name`, `DAN_REVIVE_INV`; `REALM_COUNT` 4, `TK_MAX_LV` 7, `TK_BUFF_SLOTS` 3 |
| `godot/scripts/game.gd` | Bỏ hàm và trường `ult`; mốc mới; `pts_mult`; lượt thẻ; thống kê Kết Đan |
| `godot/scripts/passives.gd` | Xoá `offer_ult`; tooltip gộp dòng trùng bậc |
| `godot/scripts/battle.gd`, `passive_fx.gd` | Gỡ luật thần thông và lớp độc `dk` |
| `godot/scripts/battle_view.gd`, `battle_view_fx.gd`, `skill_vfx.gd`, `tran_fx.gd` | Gỡ hình thần thông; hoa sen 7 nấc; mảng theo cảnh giới 4 phần tử |
| `godot/assets/fx/shader/hoa_sen.gdshader` | Nấc 6 và 7 |
| `godot/scripts/play_ui.gd`, `scripts/ui/ui_{pick,dock,result,stage,admin}.gd` | Gỡ UI thần thông; Nguyên Anh Đan; nút Admin |
| `godot/data/items.json` | `nguyen_anh_dan` |
| `godot/scripts/run_save.gd` | `VERSION` 2 |
| `godot/locale/{vi,en}.po` | Xoá khoá thần thông, thêm khoá Nguyên Anh |
| `godot/tests/*`, `godot/tools/wiki_data.gd`, `wiki/*` | Theo luật mới |

---

### Task 1: Gỡ thần thông khỏi luật ngoài trận

**Files:** Modify `godot/scripts/game.gd`, `passives.gd`; Test `godot/tests/active_test.gd` (`test_boons`)

- [ ] **Step 1: Sửa test cho hành vi mới.** Trong `test_boons`, thay đoạn "Admin/test lên thẳng Kết Đan":

```gdscript
	# ---- Admin/test lên thẳng Kết Đan: công pháp chỉ ở Trúc Cơ, Kết Đan chỉ có lượt tuyệt kĩ ----
	var g2 = Game.new(22)
	var w = g2.make_unit("loi")
	g2.units.append(w)
	g2.set_pts(w, Game.KET_DAN_PTS, true)
	var seq: Array = w.boons.map(func(e): return "%s%d" % [e.kind, int(e.realm)])
	check(w.realm == 2 and seq == ["tk1", "pas1", "tk2"], "Nhảy thẳng Kết Đan: lượt tk1, pas1, tk2")
	check(g2.stats.ket_dan == [VK.sect_name("loi")], "Lên Kết Đan: ghi thống kê theo tên môn")
	check(not w.has("ult"), "Đệ tử không còn trường thần thông")
	g2.auto_choose_all()
	check(w.boons.is_empty() and w.choice.is_empty() and Actives.unit_buffs(w).size() + Actives.unit_up(w) == 2, "auto_choose_all đi hết các lượt (chọn thẻ đầu: 2 Tăng lực)")
```

- [ ] **Step 2: Chạy `active_test`.** Kỳ vọng FAIL ở "lượt tk1, pas1, tk2".

- [ ] **Step 3: Sửa `game.gd`.**

`_raise_realm`, phần cuối:

```gdscript
	if old_realm < 2 and r >= 2:
		stats.ket_dan.append(VK.sect_name(u.sect))
```

`queue_boons`:

```gdscript
## Mỗi lần lên cảnh giới realm: một lượt thẻ tuyệt kĩ; riêng Trúc Cơ thêm lượt công pháp (bị động).
func queue_boons(u: Dictionary, realm: int) -> void:
	if not u.has("boons"):
		u.boons = []
	u.boons.append({"realm": realm, "kind": "tk"})
	if realm == 1:
		u.boons.append({"realm": realm, "kind": "pas"})
	_advance_boons(u)
```

`_draw_boon`:

```gdscript
func _draw_boon(u: Dictionary, head: Dictionary) -> Array:
	if String(head.get("kind", "")) == "tk":
		return Actives.offer_tk(u, boon_rng)
	return Passives.offer(u, skill_rng, mods.get("passives_unlocked", []), int(mods.get("offer_add", 0)))
```

`_advance_boons`, dòng `what`:

```gdscript
		var what := "log.boon_skill" if String(q[0].kind) == "tk" else "log.boon_passive"
```

`can_reroll_offer`: điều kiện đầu còn `u == null or u.choice.is_empty()`.

`skill_name`: còn `return VK.passive_name(id)`.

`u_aspd`: xoá dòng `var ua` và `+ ua`.

Xoá hẳn: `unit_ult`, `merged_ult`; `"ult": ""` trong `make_unit`; dòng `t.ult = merged_ult(t, d)` trong `merge`; khoá `ult` và `ult_lost` trong `merge_preview`; hai nhánh `merge.ult` / `merge.lost_ult` trong `merge_preview_lines`; khối `if skill_id.begins_with("ult:")` trong `choose_passive`; các chú thích nhắc thần thông.

`passives.gd`: xoá `offer_ult`.

- [ ] **Step 4:** Chưa chạy lại test ở đây: `battle.gd` còn gọi `g.unit_ult`. Làm tiếp Task 2.

---

### Task 2: Gỡ thần thông khỏi trận

**Files:** Modify `godot/scripts/battle.gd`, `passive_fx.gd`, `data.gd`; Test `active_test.gd`, `sim_test.gd`, `passive_test.gd`

- [ ] **Step 1: `battle.gd`.** Lần lượt:
  - Khởi tạo `f`: bỏ `"kt_used"`, `"rev_used"`, `"ult"` và dòng `f["next_ult"]`.
  - `enemy_dmg` (khoảng dòng 348): bỏ phần `kv`:

```gdscript
	d *= 1.0 + minf(VK.AMP_CAP, Actives.amp(e) + Actives.mark_amp(e)) * VK.effect_k(e) # Nhuyễn Cân + Ấn Hồn, trần chung
```

  - Xoá `_guardian` và khối `var gd = _guardian(tgt)` trong `hit`; nhánh đó còn `var dd := _unit_take(src, tgt, d)`.
  - `_unit_take`: xoá khối `kim_than`. Tham số `transfer` chỉ Hộ Giáo dùng: bỏ khỏi hàm này, thay `if not transfer:` bằng nội dung bên trong. Tham số tương ứng của `PassiveFx.incoming` cũng bỏ nếu `grep -n "transfer"` không còn người gọi khác.
  - `_enemy_dead`: xoá khối `if not e.get("dk", [])…`.
  - `step`: xoá khối Kiếm Vực (`e.kv = 0.0` và vòng `for u in alive_u` kế đó), hai dòng gọi `_ult_tick`, và vòng hồi sinh `cuu_chuyen`. Giữ nguyên khối `revive_first`.
  - Xoá `_school_ult`, `_ult_tick` cùng chú thích.
  - `_loi_splash` sau khi gỡ nhánh:

```gdscript
func _loi_splash(u, tg, slow_amt: float, ev: Array) -> void:
	var r: float = minf(float(VK.FX_CAPS.splash_r), VK.LOI_SPLASH_R + PassiveFx.splash_bonus(u, "r"))
	var pct: float = minf(float(VK.FX_CAPS.splash_pct), VK.LOI_SPLASH_PCT + PassiveFx.splash_bonus(u, "pct"))
	if pct <= 0.0:
		return
	var any := false
	for o in enemies:
		if o.alive and o != tg and dist(o, tg) <= r + EPS:
			ev.append(PassiveFx.strike_ev(self, u, o, u.dmg * pct))
			PassiveFx.apply_slow(o, slow_amt, 1.0) # không hạ cấp chậm mạnh/lâu hơn đang có (Lôi Võng, Quý Thủy…)
			any = true
	if any:
		PassiveFx.emit(self, "blast", u, tg, 0.5)
```

  - `grep -n "power_until" godot/scripts/*.gd`: nếu chỉ còn chỗ đọc thì xoá luôn trường này.

- [ ] **Step 2: `passive_fx.gd`.**
  - `poison_on_hit`: chỉ còn `apply_poison(tg, u, psn * float(u.pm), pdur)`.
  - `incoming`: xoá nhánh `ho_giao`.
  - Xoá `apply_dk`, `_dk_weaker`; xoá điều kiện `dk` đầu `apply_poison`.
  - `tick_poison` sau khi gỡ:

```gdscript
static func tick_poison(b, dt: float) -> void:
	for en in b.enemies:
		if not en.alive or float(en.get("psn_t", 0.0)) <= 0.0:
			continue
		var step: float = minf(dt, float(en.psn_t))
		var dmg: float = b.enemy_dmg(en, float(en.psn) * step * VK.effect_k(en))
		b.credit(en.get("psn_src"), en, dmg)
		en.hp -= dmg
		en["psn_t"] = maxf(0.0, float(en.psn_t) - dt)
		en["psn_acc"] = float(en.get("psn_acc", 0.0)) + dmg
		en["psn_show"] = float(en.get("psn_show", 0.0)) + dt
		if float(en.psn_show) >= 1.0 - EPS or float(en.psn_t) <= 0.0:
			b.add_fx(en.pos, b.dmg_text(float(en.psn_acc)), C_DMG, 0.0, false, false, en.row)
			en["psn_acc"] = 0.0
			en["psn_show"] = 0.0
```

  Nếu hàm hiện có thêm dòng sau đoạn này (yêu gục vì độc…) thì giữ nguyên các dòng đó.

- [ ] **Step 3: `data.gd`.** Xoá `SECT_ULTS`, `ULTS`, `ult_desc`, `ult_name`, `DAN_REVIVE_INV`. Sửa chú thích `AMP_CAP`.

- [ ] **Step 4: Test.**
  - `active_test.gd`: xoá các bài chỉ kiểm thần thông: vòng `for key in VK.SECT_ULTS.tran` trong `test_tran_phap_v2`; đoạn `bach_ho` trong `test_merge`; `ult_ok` và `unit_ult` trong `test_gd3`; các khối "lượt thần thông Kết Đan + hợp thành", "thần thông trong trận", "Độc Kinh", "bot chọn thần thông"; khối "Tái Ngộ ở bảng thần thông cố định" trong `test_gd4`.
  - Dòng 409 (`tank.ult = "kim_than"`, trong `test_substitute`): bỏ dòng gán và check về thứ tự với Kim Thân, giữ các check của Thế Mệnh Khôi.
  - `sim_test.gd`: bỏ `owner.ult = …`; `_check_school_bonus` xoá từ `b._ult_tick` tới `check(ok, …)`, giữ `shield = u.shield`, `ev.clear()`, `school_cast` và phần sau.
  - `passive_test.gd:935`: bỏ dòng `rd.ult = "cuu_chuyen"` và check hồi sinh đi kèm.
  - `bot.gd`: xoá `ULT_PICK`, nhánh `realm >= 2` trong `_pick`, và chú thích liên quan.

- [ ] **Step 5:** Chạy `sim_test`, `active_test`, `passive_test`. Kỳ vọng 0 FAIL và không có lỗi parse.
- [ ] **Step 6:** Điểm commit: `refactor(luật): bỏ thần thông Kết Đan, đột phá chỉ còn thẻ tuyệt kĩ`

---

### Task 3: Gỡ hình thần thông

**Files:** Modify `battle_view_fx.gd`, `battle_view.gd`, `skill_vfx.gd`, `tran_fx.gd`; Test `fx_test.gd`

**Giữ, vì còn nơi khác dùng:**

| Phần | Nơi còn dùng |
|---|---|
| `_bt_*`, `BT_FAULT`, `BT_DUST` | Bạo Liệt Khôi (`khoi_no`) |
| `_kv_rect` | hàm tạo ColorRect chung |
| `van_linh_heal.gdshader` | Dịch Cân Kinh |
| `loi_bao.gdshader` | cảnh tuyệt kĩ Lôi tu (`tk_scene.gd:2035`) |
| âm `ult_the` | `tk_hong_chan`, `tk_minh_vuong_phan_chan` |
| âm `ult` | `lang_charge` và `audio_test` |

- [ ] **Step 1:** Trong `battle_view_fx.gd` xoá hàm, hằng, biến pool và chú thích của các nhóm:
  - Hộ Giáo: `_hg_*`, `HG_*`
  - Lôi Kiếp: `_lk_*`, `LK_*`
  - Vạn Linh: `_vl_update`, `_vl`, `_vl_heal`
  - Đoạn Hồn: `_dh_update`, `DH_*`, `_dh`
  - Độc Kinh: `_dk_*`, `DK_*`
  - Lôi Bạo: `_lb_*`, `LB_*`
  - Kiếm Vực: `_kv_domain`, `_kv_update`, `_kv_dom`, `_kv_mk`, `_kv`, `KV_*`
- [ ] **Step 2:** `_bt_live`: danh sách còn `["khoi_no"]`; sửa chú thích.
- [ ] **Step 3:** `battle_view.gd`:
  - Xoá các lời gọi `_hg_update`, `_hg_aura`, `_kv_domain`, `_dh_update`, `_vl_update`, `_lb_aura`, `_lk_update`, `_kv_update`, `_lb_update`, `_dk_update`, `_lk_floor`, `_hg_floor`, `_dk_stacks`. Giữ ba lời gọi `_bt_*`.
  - `ATTACK_FX`: xoá `van_kiem`, `thien_loi`; xoá hai nhánh vẽ tay cùng tên (khoảng dòng 4032, 4040).
  - Bảng âm (khoảng 596–609): `"heal", "van_linh"` còn `"heal"`; xoá hai nhánh `van_kiem`/`doan_hon` và `thien_loi`/`loi_kiep`.
  - `FX_CAP`, `FX_BURST`: bỏ mọi khoá thần thông.
- [ ] **Step 4:** `skill_vfx.gd:145` bỏ nhánh `van_kiem` / `thien_loi`. `tran_fx.gd` bỏ ba khoá `thien_can`, `dia_phuc`, `sinh_mon`, **không đánh lại số** các khoá còn lại vì số là chỉ mục trong shader.
- [ ] **Step 5:** `fx_test.gd`: bỏ nhánh `van_kiem` / `thien_loi` (dòng 124); `with_proj` còn `["heal"]`.
- [ ] **Step 6: Tìm file mồ côi.** Với từng file ứng viên (`*_ult_cast.png`, `ho_giao*`, `loi_kiep_*`, `van_linh_sea*`, `doan_hon*`, `doc_kinh*`, `loi_bao_aura*`, `loi_bao_splash*`, `kiem_vuc_*`, `atk_van_kiem_*`, `atk_thien_loi_*`):

```bash
cd godot && for f in <danh sách>; do n=$(basename "$f"); s=${n%.*}; c=$(grep -rlF -- "$s" scripts tests tools data --include=*.gd --include=*.json | wc -l); echo "$c $f"; done | sort -n
```

  Tên ghép động (`"%s_ult_cast"`, `"atk_%s_%s"`) không hiện trong grep: kiểm bằng mắt chỗ ghép tên. Chỉ xoá file có 0 chỗ dùng, kèm `.import` / `.uid`. **`loi_bao_splash.gdshader` đang có sửa đổi của việc khác: báo người dùng trước khi xoá.** Cập nhật `assets/MANIFEST.md`.
- [ ] **Step 7:** Chạy `--check-only -s res://scripts/battle_view.gd`, `battle_view_fx.gd`, `fx_test`, `audio_test`. Kỳ vọng 0 FAIL.
- [ ] **Step 8:** Điểm commit: `refactor(hình ảnh): gỡ hiệu ứng thần thông`

---

### Task 4: Gỡ thần thông khỏi giao diện, chữ, wiki

**Files:** Modify `play_ui.gd`, `ui/ui_pick.gd`, `ui/ui_dock.gd`, `ui/ui_result.gd`, `ui/ui_admin.gd`, `locale/*.po`, `tools/wiki_data.gd`, `wiki/*`; Test `ui_test.gd`, `aim_test.gd`, `locale_test.gd`, `wiki_test.gd`, `ui_shot.gd`, `cast_cards_review.gd`

- [ ] **Step 1: `play_ui.gd`.** Xoá `ult_waiting`. `skill_strip`:

```gdscript
## Các ô kĩ năng của đệ tử trong dock: bị động cùng môn / ngũ hành, bị động kế thừa, rồi ô trống tới
## Game.MAX_PASSIVES. [{id, kind: "own" | "inherit" | "empty"}]
static func skill_strip(u) -> Array:
	var out := []
	for id in passive_order(u):
		out.append({"id": id, "kind": "own" if Passives.stat_active(u, id) else "inherit"})
	for i in Game.MAX_PASSIVES - u.skills.size():
		out.append({"id": "", "kind": "empty"})
	return out
```

`pill_preview`, dòng cuối của nhánh đột phá:

```gdscript
		out.append(Txt.t("ui.aim.then_passive" if int(v.realm) == 1 else "ui.aim.then_tk"))
```

- [ ] **Step 2: UI.**
  - `ui_pick.gd`: xoá `_render_ult_boon`, `_ult_card`; cuối `_render_mid` thành:

```gdscript
	_render_passive_boon(u, not head.is_empty()) # còn lượt tuyệt kĩ đứng trước: đây là bước 2/2
	return true
```

  - `_render_tk_boon`: Kết Đan và Nguyên Anh chỉ có một lượt, nên tiêu đề "bước 1/2" chỉ dùng khi `realm == 1`; cảnh giới khác dùng khoá `ui.pick.step`.
  - `ui_dock.gd`: xoá `"ult"` trong `KIND_COLOR`; dòng 350, 366, 673 bỏ nhánh `"ult"` (số `3 if … else 2` còn `2`); xoá khối thần thông trong `_skill_entries`.
  - `ui_result.gd`: xoá 7 hàng `SKILL_ROWS` sau hàng `crit`, hàng đó còn `["crit"]`; **không đổi các hàng trước** vì vị trí hàng là toạ độ trên ảnh. Xoá khối `VK.ULTS.has(id)` trong `_skill_art`.
  - `ui_admin.gd`: xoá nút "Thần thông kế" và nhánh `"ult_next"`.
- [ ] **Step 3: Chữ.** Trong cả `vi.po` và `en.po` xoá mọi khoá `ult.*`, `name.ult.*`, `ui.pick.ult_title`, `ui.skill.ult*`, `merge.ult`, `merge.lost_ult`, `log.boon_ult`, `log.got_ult`, `ui.aim.then_ult`, và các khoá `fx.*` chỉ `_ult_tick` / Kim Thân / Cửu Chuyển dùng (`fx.ult_*`, `fx.golden_body`, `fx.soul_back`; kiểm `grep` trước). Thêm:

```
#. Xem trước đan đột phá: Kết Đan, Nguyên Anh
msgid "ui.aim.then_tk"
msgstr "Sau đó chọn một thẻ tuyệt kĩ."
```

  Bản `en.po`: `"Then choose one active skill card."` Tìm thêm câu hướng dẫn còn nhắc "thần thông" / tên tiếng Anh tương ứng và viết lại theo luật mới.
- [ ] **Step 4: Wiki.** `wiki_data.gd`: bỏ `"ults"` trong `sects()`, hàm xuất `ults` và khoá `ults` ở dữ liệu tổng. Xoá `wiki/than-thong.md`, `wiki/data/ults.json`. Sửa `config.mts` (import, mục tìm kiếm, thanh bên), `theme/components/vfx.ts`, `mon-phai.md`, `cach-choi.md`, `index.md`. Không sửa `dist/`.
- [ ] **Step 5: Test.**
  - `ui_test.gd:49`: kỳ vọng `["own", "own", "own", "inherit", "inherit"]`; bỏ check dòng 51 và hai vòng `for … in VK.ULTS`.
  - `aim_test.gd:99`: bỏ vòng thêm `_ult_card`.
  - `locale_test.gd:70, 83`: bỏ mục `ult`.
  - `wiki_test.gd:42`: bỏ check `d.ults`.
  - `ui_shot.gd:169`: bỏ ảnh `pick_ult`; `cast_cards_review.gd`: bỏ hàng thần thông.
- [ ] **Step 6:** Chạy `ui_test`, `locale_test`, `wiki_test`, `aim_test`, `dock_test`. Kỳ vọng 0 FAIL. Rồi:

```bash
grep -rnE "ULTS|unit_ult|merged_ult|offer_ult|ult_name|ult_desc|ult_waiting|ULT_PICK|_ult_tick|next_ult|\.ult\b|\"ult:" godot/scripts godot/tests godot/tools --include=*.gd
```

  Kỳ vọng không có dòng nào.
- [ ] **Step 7:** Điểm commit: `refactor(giao diện, wiki): bỏ mục thần thông`

---

### Task 5: Tu vi +25% mỗi điểm, mốc 5 / 10 / 18, trần 28

**Files:** Modify `game.gd`, `data.gd`, `actives.gd`, `play_ui.gd`, `passives.gd`, `data/items.json`, `run_save.gd`, `ui/ui_stage.gd`, `locale/*.po`; Test `sim_test.gd`, `active_test.gd`, `passive_test.gd`, `ui_test.gd`

- [ ] **Step 1: Viết test.** `sim_test.gd` dòng 823–824 thay bằng:

```gdscript
	for row in [[1, 1.0], [5, 2.0], [10, 3.25], [11, 3.5], [18, 5.25], [28, 7.75]]:
		check(is_equal_approx(g8.pts_mult({"pts": row[0]}), row[1]), "Tu vi %d → ×%.2f (mỗi điểm +25%%, không hãm)" % row)
```

Trong `test_hop_thanh_binh_canh`, check đầu:

```gdscript
	check([Game.TRUC_CO_PTS, Game.KET_DAN_PTS, Game.NGUYEN_ANH_PTS, Game.VIEN_MAN_PTS] == [5, 10, 18, 28], "Mốc tuyệt đối 5 / 10 / 18, trần 28")
```

và đoạn từ `a.pts = 14` tới "Kết Đan Viên Mãn là trần" thay bằng:

```gdscript
	a.pts = 14
	var d = g.make_unit("kiem"); d.pts = 4
	g.units.append(d)
	check(g.merge(a.id, d.id) and int(a.pts) == 18 and Game.realm_name(a) == "Kết Đan Viên Mãn", "Kết Đan đủ 18: Viên Mãn")
	check(Game.break_pill(a) == "nguyen_anh_dan" and g.needed_pills() == ["nguyen_anh_dan"], "Kết Đan Viên Mãn cần Nguyên Anh Đan")
	check(g.merge_block_reason(a.id, c.id) == "Kết Đan Viên Mãn: cần Nguyên Anh Đan để đột phá", "Kết Đan Viên Mãn: chặn hợp thành")
	sh.bag = [{"id": "nguyen_anh_dan"}]
	check(sh.use_pill(g, 0, a.id) and int(a.realm) == 3 and Game.realm_name(a) == "Nguyên Anh", "Nguyên Anh Đan: lên Nguyên Anh")
	a.boons = []
	a.choice = []
	a.pts = 26
	var d2 = g.make_unit("kiem"); d2.pts = 4
	g.units.append(d2)
	check(g.merge(a.id, d2.id) and int(a.pts) == 28 and Game.realm_name(a) == "Nguyên Anh Viên Mãn", "Nguyên Anh: tu vi tối đa 28")
	check(Game.break_pill(a) == "" and g.merge_block_reason(a.id, c.id) == "Nguyên Anh Viên Mãn: đã tới trần tu vi", "Nguyên Anh Viên Mãn là trần")
	check(Game.unit_threshold({"realm": 2, "pts": 1, "arts": true}) == 19 and Game.unit_threshold({"realm": 3, "pts": 1, "arts": true}) == 28, "Đường arts: mốc +1, trừ cảnh giới cuối")
```

`active_test.gd`: dòng 79 đổi thành `is_equal_approx(Actives.power(9), 2.2) and VK.TK_MAX_LV == 7`, tên "Bậc tối đa 7 (Nguyên Anh + Thăng Cấp) = ×2,2". Thêm cuối `test_boons`:

```gdscript
	var gn = Game.new(27)
	var na = gn.make_unit("kiem")
	gn.units.append(na)
	gn.set_pts(na, Game.NGUYEN_ANH_PTS, true)
	check(na.realm == 3 and na.boons.map(func(e): return "%s%d" % [e.kind, int(e.realm)]) == ["tk1", "pas1", "tk2", "tk3"], "Lên Nguyên Anh: thêm đúng một lượt tuyệt kĩ")
	check(Actives.unit_lv(na) == 6 and is_equal_approx(Actives.power(6), 2.0), "Nguyên Anh: tuyệt kĩ bậc 6, ×2,0")
	na.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 2}]
	check(not Game.needs_replace(na, "tkb:first_power"), "Có 2 buff: còn ô thứ ba")
	na.tk_buffs.append({"id": "first_power", "realm": 3})
	check(Game.needs_replace(na, "tkb:crit"), "Đủ 3 buff: phải thay")
```

`test_gd4` "thay buff khi đủ ô": thêm một buff vào dữ liệu dựng sẵn cho đủ ba ô, sửa danh sách kỳ vọng theo. `passive_test.gd`: thêm

```gdscript
	check(Passives.realm_lv(3) == VK.MAX_LV and Passives.realm_lv(3) == Passives.realm_lv(2), "Nguyên Anh dùng bị động bậc 5 như Kết Đan")
```

`ui_test.gd:325–326`: Kết Đan còn `Game.NGUYEN_ANH_PTS - Game.KET_DAN_PTS`; "đã tới trần" dùng `{"realm": 3, "pts": Game.VIEN_MAN_PTS}`. Dòng 339 và 360 đổi `realm` thành 3.

- [ ] **Step 2:** Chạy `sim_test`. Kỳ vọng lỗi parse hoặc FAIL vì chưa có `NGUYEN_ANH_PTS`.

- [ ] **Step 3: `game.gd`.**

```gdscript
static var TRUC_CO_PTS := 5
static var KET_DAN_PTS := 10
static var NGUYEN_ANH_PTS := 18
static var VIEN_MAN_PTS := 28
## Đan đột phá theo cảnh giới hiện tại (0 Luyện Khí → Trúc Cơ, 1 → Kết Đan, 2 → Nguyên Anh).
const BREAK_PILL := ["truc_co_dan", "ket_dan_dan", "nguyen_anh_dan"]
```

```gdscript
## Hệ số tu vi: mỗi điểm sau điểm đầu cộng PTS_BONUS, mọi cảnh giới như nhau (cảnh giới cao chỉ cần nhiều điểm hơn).
func pts_mult(u) -> float:
	return 1.0 + PTS_BONUS * float(int(u.pts) - 1)
```

```gdscript
static func realm_cap(realm: int) -> int:
	return [TRUC_CO_PTS, KET_DAN_PTS, NGUYEN_ANH_PTS, VIEN_MAN_PTS][clampi(realm, 0, 3)]


static func realm_floor(realm: int) -> int:
	return [0, TRUC_CO_PTS, KET_DAN_PTS, NGUYEN_ANH_PTS][clampi(realm, 0, 3)]


## Mốc Viên Mãn ở cảnh giới realm; đường arts +1, trừ cảnh giới cuối (trần).
static func threshold(realm: int, arts: bool) -> int:
	return realm_cap(realm) + (1 if arts and realm < VK.REALM_COUNT - 1 else 0)


static func unit_threshold(u) -> int:
	return threshold(int(u.realm), bool(u.get("arts", false)))
```

```gdscript
static func realm_for(pts: int) -> int:
	if pts >= NGUYEN_ANH_PTS:
		return 3
	if pts >= KET_DAN_PTS:
		return 2
	if pts >= TRUC_CO_PTS:
		return 1
	return 0
```

Trong `fit_cap_plan`, điều kiện tu vi thành `int(t.pts) < threshold(int(t.realm), way == "arts")`. Xoá `PTS_SOFT`, `PTS_SOFT_RATE`. Sửa chú thích quanh các mốc.

- [ ] **Step 4: Các file dữ liệu và UI.**
  - `data.gd`: `REALM_COUNT := 4`, `TK_MAX_LV := 7`, `TK_BUFF_SLOTS := 3`.
  - `play_ui.gd`, `next_realm_text`: `u.realm < 2` thành `u.realm < VK.REALM_COUNT - 1`.
  - `items.json`, ngay sau `ket_dan_dan`:

```json
    {"id": "nguyen_anh_dan", "kind": "dan", "rarity": "thuong", "realm": 2, "price": 16, "duration": {"type": "once"}, "effects": [{"stat": "breakthrough", "value": 3}]},
```

  - `run_save.gd`: `const VERSION := 2`.
  - `ui_stage.gd`, `PILL_ART`: `"nguyen_anh_dan": preload("res://assets/shop/nguyen_anh_dan.png")`. Tạo ảnh bằng cách xoay sắc `ket_dan_dan.png` sang tím (Python + Pillow, giữ alpha), chạy Godot `--headless --import` để có `.import`, ghi nguồn vào `assets/MANIFEST.md`.
  - `passives.gd`, `tooltip`: gộp cảnh giới trùng bậc.

```gdscript
	var last := 0 # cảnh giới cuối cùng mà bậc bị động còn tăng (Nguyên Anh dùng chung bậc với Kết Đan)
	for r in VK.REALM_COUNT:
		if r == 0 or realm_lv(r) > realm_lv(r - 1):
			last = r
	for r in last + 1:
```

    và trong thân vòng lặp thay `r == realm` bằng `r == mini(realm, last)`.
  - Chữ (`vi` / `en`):

| Khoá | vi | en |
|---|---|---|
| `name.realm.3`, `name.realm_short.3` | Nguyên Anh | Nascent Soul |
| `name.item.nguyen_anh_dan` | Nguyên Anh Đan | Nascent Soul Pill |
| `item.nguyen_anh_dan` | Giúp đệ tử Kết Đan Viên Mãn đột phá lên Nguyên Anh. | Lets a Peak Core Formation disciple break through to Nascent Soul. |

- [ ] **Step 5:** `grep -rnE "KET_DAN_PTS|VIEN_MAN_PTS|clampi\(.*realm.*0, 2|realm (<|==|>=) 2" godot/scripts --include=*.gd`. Giữ `realm >= 2` ở máu ×1,25 và `_relic_stats` (Nguyên Anh vẫn hưởng). Các chỗ vẽ để Task 6.
- [ ] **Step 6:** Chạy `sim_test`, `active_test`, `passive_test`, `ui_test`, `locale_test`, `wiki_test`, `resume_test`. Kỳ vọng 0 FAIL. Test cũ hỏng vì trần 15 thì sửa theo luật mới; hỏng vì lý do khác thì dừng tìm nguyên nhân.
- [ ] **Step 7:** Điểm commit: `feat(tu vi): thêm cảnh giới Nguyên Anh, mỗi tu vi +25% không hãm`

---

### Task 6: Hình và bảng Admin cho Nguyên Anh

**Files:** Modify `battle_view.gd`, `battle_view_fx.gd`, `hoa_sen.gdshader`, `ui/ui_admin.gd`, `ui/ui_result.gd`

- [ ] **Step 1: Mảng theo cảnh giới.** Thêm phần tử thứ tư: `REALM_SCALE := [1.0, 1.0, 1.0, 1.0]`; `REALM_RIM_W := [1.2, 1.2, 1.2, 1.2]`; `REALM_RIM` thêm `Color(0.08, 0.03, 0.14, 0.6)`. Đổi mọi `clampi(int(….realm), 0, 2)` trong hai file thành `0, 3`. Đọc `draw_unit_body` (dòng 2387) và chắc rằng mọi nhánh theo `rl` nhận `rl == 3` giống Kết Đan.
- [ ] **Step 2: Hoa sen.** `_realm_pips`:

```gdscript
	var rl := clampi(int(u.realm), 0, 3) * 2
	if rl < 6 and Game.bottleneck(u):
		rl += 1 # Viên Mãn: nở thêm một nấc, chờ đột phá
```

Trong `fragment()` của `hoa_sen.gdshader`: `float open = clamp(s.x - 1.0, 0.0, 6.0);` rồi thêm `float base = min(open, 4.0);` và dùng `base` thay `open` ở mọi chỗ còn lại (`stage5` ngoại suy sai khi vượt 4). Ngay sau khối vẽ hoa, trước `vec4 halo`:

```glsl
		float deep = clamp(open - 4.0, 0.0, 1.0); // nấc 6: Kết Đan Viên Mãn, vàng đậm hơn
		float soul = clamp(open - 5.0, 0.0, 1.0); // nấc 7: Nguyên Anh, cánh tím ngọn vàng
		o.rgb = mix(o.rgb, o.rgb * vec3(1.10, 0.96, 0.62) + vec3(0.06, 0.03, 0.0), deep * 0.55);
		float lum = dot(o.rgb, vec3(0.299, 0.587, 0.114));
		float gilt = smoothstep(0.12, 0.42, min(o.r, o.g) - o.b); // phần vàng (nhuỵ, ngọn cánh) giữ nguyên
		o.rgb = mix(o.rgb, mix(vec3(0.30, 0.10, 0.58), vec3(0.94, 0.82, 1.0), lum), soul * (1.0 - gilt));
```

và ngay trước `over(halo, o.rgb, o.a);`:

```glsl
		halo.rgb = mix(halo.rgb, vec3(0.74, 0.52, 1.0), soul * 0.8);
```

Sửa chú thích số nấc ở đầu shader và ở `battle_view.gd`.
- [ ] **Step 3: Admin.** Thêm nút `["→ Nguyên Anh", _adm_unit_op.bind("nguyen_anh", 0)]` cạnh "→ Kết Đan" và nhánh:

```gdscript
		"nguyen_anh":
			G.set_pts(u, maxi(int(u.pts), Game.NGUYEN_ANH_PTS), true)
```

- [ ] **Step 4:** `ui_result.gd:77`: `u.realm == 2` thành `u.realm >= 2`. `realm_reveal.gd` và âm `summon_ket_dan` đã nhận `realm >= 2`, không sửa.
- [ ] **Step 5: Xem bằng mắt.** `--check-only` từng file đã sửa, rồi chạy `ui_shot.gd` ở 1920×1080. Dựng bốn đệ tử cùng môn ở bốn cảnh giới, thêm một Kết Đan Viên Mãn. Kiểm: đủ 7 nấc hoa phân biệt được, thẻ đệ tử không cắt chữ "Nguyên Anh Viên Mãn", thanh tu vi hiện x/10, bảng thẻ tuyệt kĩ ở lượt Nguyên Anh không ghi "bước 1/2".
- [ ] **Step 6:** Chạy `fx_test`, `ui_test`, `aim_test`, `dock_test`, `stage_test`, `hover_test`.
- [ ] **Step 7:** Điểm commit: `feat(hình ảnh): hoa sen và giao diện cho Nguyên Anh`

---

### Task 7: Wiki, tài liệu, kiểm tra cuối

- [ ] **Step 1:** Cập nhật bảng cảnh giới trong `wiki/cach-choi.md`. Chạy `export_wiki.gd` rồi `wiki_test`; dựng thử `cd wiki && npm run build` để chắc không còn liên kết hỏng tới `than-thong`.
- [ ] **Step 2: Tài liệu.**
  - `CLAUDE.md`: mục `game.gd`, `battle.gd`, `battle_view*.gd`, bot, và các núm (`PTS_SOFT*` bỏ, `NGUYEN_ANH_PTS` thêm, `VIEN_MAN_PTS` 28, `ULT_PICK` bỏ).
  - `docs/balance.md`: §2 bảng núm, §4 công thức và bảng hệ số, một dòng lịch sử "2026-12-24, chưa đo".
  - `docs/TODO.md`: tranh riêng cho Nguyên Anh Đan; bỏ nhắc thần thông của ba môn mới.
  - `docs/hieu-ung-chua-co.md` nếu có mục thần thông.
  - Đầu spec 2026-12-16: ghi rằng phần thần thông đã bỏ, trỏ tới spec mới.
- [ ] **Step 3:** Chạy một lượt: `sim_test`, `passive_test`, `active_test`, `ui_test`, `hover_test`, `stage_test`, `aim_test`, `dock_test`, `resume_test`, `locale_test`, `wiki_test`, `audio_test`, `fx_test`. Ghi lại kết quả từng bộ.
- [ ] **Step 4:** Chạy game thật, dùng Admin đưa một đệ tử qua ba lần đột phá rồi đánh một đợt. Không có lỗi trong console.
- [ ] **Step 5:** Hỏi người dùng có chạy `balance.gd` không. Đề nghị N = 60 trước.
- [ ] **Step 6:** Điểm commit: `docs: cập nhật luật tu vi, Nguyên Anh, bỏ thần thông`

---

## Đối chiếu đặc tả

| Đặc tả | Task |
|---|---|
| §2 Tu vi | 5 |
| §3 Đột phá (đan, lượt thẻ, ô buff, bậc) | 1 (lượt thẻ), 5 |
| §4 Bỏ thần thông | 1–4 |
| §5 Giao diện Nguyên Anh | 5 (chữ, tranh đan), 6 |
| §6 Lưu ván | 5 |
| §7 Kiểm thử | mỗi task, 7 |
| §8 Cân bằng | 7 (chỉ hỏi, không tự chạy) |
| §10 Tài liệu | 7 |

Hai điểm đặc tả chưa nêu, chốt ở đây:

- `stats.ket_dan` trước ghi tên thần thông, nay ghi **tên môn**, một lần mỗi người khi lên Kết Đan. Thưởng Đạo Vận theo số người Kết Đan và nút cây `tm.ket_dan` giữ nguyên. Lên Nguyên Anh không có thêm Đạo Vận.
- Hình "đất nứt" của Bàn Thạch được giữ vì tuyệt kĩ Bạo Liệt Khôi đang dùng.
