# pixelfx cho đòn đánh

Ngày: 2026-12-03 · Trạng thái: đã duyệt thiết kế

## Mục tiêu

Mọi đòn trong trận (đánh thường 4 môn, hồi máu Đan sư, thần thông, Vạn Kiếm / Thiên Lôi, yêu cào) hiển thị bằng hoạt ảnh pixelfx thay cho nét vẽ tay, đồng bộ phong cách với hiệu ứng bị động (`skill_*`) và triệu hồi (`summon_*`).

Ngoài phạm vi: `leak`, `unit_die`, `enemy_die`, hiệu ứng bị động `sk_*` (giữ nguyên).

## Bảng ánh xạ

| vfx kind (battle.gd) | Đòn | pixelfx id | Neo | Màu theo | Lật ngang |
|---|---|---|---|---|---|
| `the` | Thể tu đánh thường | `impacts/blunt-hit` | yêu (to) | hành đệ tử | không |
| `kiem` | Kiếm tu đánh thường | `melee/sword-slash` | yêu (to) | hành đệ tử | không |
| `dan` (mới) | Đan sư đánh thường | `arcane/mana-burst` | yêu (to) | hành đệ tử | không |
| `loi` | Lôi phù sư đánh thường | `lightning/zap-hit` | yêu (to) | hành đệ tử | không |
| `heal` | Đan sư hồi máu | `holy/heal` | đệ tử (to) | hành Đan sư | không |
| `claw` | Yêu cào | `melee/claw-swipe` | đệ tử (to) | hành yêu | có |
| `act_the` | Kim Cương Chấn | `impacts/ground-slam` | đệ tử (from) | hành đệ tử | không |
| `act_kiem` | Ngự Kiếm Phi Hành | `melee/heavy-cleave` | yêu (to) | hành đệ tử | không |
| `act_loi` | Lôi Võng | `lightning/lightning-strike` | yêu (to) | hành đệ tử | không |
| `act_dan` | Linh Đan Phổ Tế | `holy/blessing` | đệ tử (from) | hành đệ tử | không |
| `van_kiem` | Vạn Kiếm | `melee/dagger-flurry` | yêu (to) | hành đệ tử | không |
| `thien_loi` | Thiên Lôi | `lightning/storm-cloud` | yêu (to) | hành đệ tử | không |

"yêu" = toạ độ `ex(pos)`, "đệ tử" = `ux(pos)`; hàng (`row`) lấy từ `tr` (neo to) hoặc `fr` (neo from).

## Thành phần

### Xuất asset
- `tools/attack_fx_config.json`: `{ "<kind>": "<pixelfx id>" }` theo bảng trên (kind = cột 1).
- `tools/export_skill_fx.mjs` nhận tham số tuỳ chọn `--config <file>` và `--prefix <tiền tố>` (mặc định `tools/skill_fx_config.json` và `skill`), xuất `godot/assets/fx/<prefix>_<kind>_<hành>.png/.json` với 5 bảng màu `fx_palettes.mjs`. Lệnh: `node tools/export_skill_fx.mjs D:\projects\pixelfx --config tools/attack_fx_config.json --prefix atk`.
- Giấy phép: `assets/fx/LICENSE-pixelfx.txt` liệt kê thêm các effect `atk_*`; `assets/MANIFEST.md` thêm mục `fx/atk_*` với bảng kind → effect → dùng cho.
- Repo pixelfx clone ở `D:\projects\pixelfx` (ngoài dự án, không commit).

### battle.gd (chỉ dữ liệu hình ảnh, giữ tất định)
- `add_vfx(kind, from, to, col, dur, fr, tr, el := "")`: thêm khoá `el` vào bản ghi vfx.
- Mọi lời gọi `add_vfx` cho các kind trong bảng truyền `el` (hành đệ tử ra đòn; với `claw` là hành yêu).
- Đan sư đánh thường phát kind `dan` thay vì `kiem`.

### skill_vfx.gd → lớp phát pixelfx chung
- `sheet(kind, el, prefix := "skill")`: đọc `res://assets/fx/<prefix>_<kind bỏ sk_>_<hành>.png/.json`, cache theo `prefix_kind_hành`.
- `play(v, prefix := "skill", anchor_from := false, flip := false)`: thêm item; vẽ với `flip` = scale x âm quanh tâm neo.
- `MAX_ITEMS` 12 → 40.

### battle_view.gd
- Bảng `ATTACK_FX := { kind: {"anchor": "to"|"from", "enemy": bool, "flip": bool} }` theo bảng trên.
- Khi xử lý vfx mới: nếu `kind` có trong `ATTACK_FX` **và** `SkillVfx.sheet(kind, el, "atk")` không rỗng → gọi `skill_vfx.play(...)` và đánh dấu vfx đó để `_draw_vfx` bỏ qua nét vẽ tay; ngược lại vẽ tay như cũ (dự phòng khi thiếu asset).
- Âm thanh (`_vfx_sound`) giữ nguyên.

## Bổ sung (2026-12-03): đạn bay từ nhân vật

Đòn xa phải thấy xuất phát từ nhân vật: sprite đạn pixelfx di chuyển từ tay người ra đòn tới đích trong ~0,2 s, xoay theo hướng bay; tới đích mới phát hiệu ứng nổ ở bảng trên. Sim không đổi (sát thương vẫn tính ngay lúc ra đòn; nổ trễ ~0,2 s là chấp nhận được).

| vfx kind | Đạn (pixelfx, xuất `proj_<tên>_<hành>`) | Nổ khi tới |
|---|---|---|
| `kiem`, `act_kiem`, `van_kiem` | phi kiếm: ảnh tĩnh `assets/fx/proj_sword.png` (mũi quay phải, vệt sáng màu hành phía sau, ~0,16 s); thiếu ảnh thì dùng `projectiles/arrow` (`proj_arrow_<hành>`). Ngự Kiếm / Vạn Kiếm ×1,4 | như bảng trên |
| `dan`, `heal` | `projectiles/magic-missile` (`proj_missile_<hành>`, **one-shot** tụ → bay → nổ: kéo giãn dọc trục bay để điểm nổ rơi đúng đích, phát ×3,2 nên nổ sau ~0,26 s, hết sau ~0,6 s; heal bay tới đồng đội) | `dan`: không phát `mana-burst` (nổ có sẵn); `heal`: vẫn phát `holy/heal` lúc nổ |
| `loi`, `act_loi` | `lightning/ball-lightning` (`proj_ball_<hành>`; cầu đi vòng trong khung nên lấy đoạn khung 98–112, đặt tâm cầu lên đường bay, cắt quanh cầu và xoay bù hướng cầu chạy; Lôi Võng ×1,25) | `zap-hit` / `lightning-strike` |

Giữ nguyên (không đạn): `the`, `claw` (cận chiến), `act_the`, `act_dan` (quanh người tung), `thien_loi` (sét từ trời).
Nếu sprite đạn không phải loại lặp hoặc hướng đầu đạn không quay sang phải, chọn loại lặp gần nhất cùng nhóm và ghi lại. Ngoại lệ có chủ ý: magic-missile là one-shot (xử lý như trên). Không dùng `energy-disc` / `flare` nữa.

Xuất: `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/projectile_fx_config.json --prefix proj`. Kiểm thử (`tests/fx_test.gd`): đúng 7 kind có `proj`; mọi đạn đủ 5 hành, trừ missile đều phải lặp; ảnh kiếm là tuỳ chọn (dự phòng `proj_arrow` bắt buộc).

## Kiểm thử

- `tests/ui_test.gd` (hoặc test mới `tests/fx_test.gd`): với mọi kind trong `ATTACK_FX` và mọi hành, `SkillVfx.sheet(kind, el, "atk")` không rỗng, `frames > 0`.
- `tests/sim_test.gd`: Đan sư đánh thường phát vfx kind `dan`; vfx của đòn thường có `el` bằng hành đệ tử; `claw` có `el` bằng hành yêu.
- Chụp `shot.gd` / `ui_shot.gd`: xem `shot_battle.png`, `shot_hit.png` — hiệu ứng đúng chỗ, cỡ hợp lý so với chibi, `claw` lật đúng hướng.
- 4 bộ test hiện có 0 FAIL.
