# Sprite động (idle / walk) — `tools/make_anim.py`

`python tools/make_anim.py auto|split|puppet|pack|import …` (chạy từ thư mục gốc).

**Cách chính: `auto tools/anim/auto/<tên>_idle.json`** = biến dạng lưới toàn thân theo preset `IDLE_AMP` (thở, đầu gật trễ, đung đưa quanh chân, tóc/tà áo hai bên lượn nhịp đôi; chân khoá), chớp mắt từ hộp `eyes` (mắt nhắm vẽ bằng code), mảnh bay tách rời (kiếm) nhấp nhô riêng — đủ 12 ảnh đệ tử (gốc + Trúc Cơ + Kết Đan).

`"preset": "walk", "facing": "left"` = bước đi (chân trước/sau so le, nhún 2 nhịp, đuôi/bờm lượn) → `<tên>_walk` cho cả 8 yêu: `battle_view` phát walk khi yêu đang đi theo đồng hồ bước riêng (`_walk_t`, × tốc độ trận × `e.sp / WALK_REF_SP`), dừng thì đứng khung 0; `VK.anim(path, kind)`.

Thêm nhân vật mới = chép một cấu hình, sửa `src`/`eyes`.

Các lệnh khác:
- `split` — tách mảnh rời theo alpha thành lớp.
- `puppet tools/anim/<tên>_idle.json` — cho từng lớp (`tools/anim/<tên>/`) thở/lắc/nhấp nhô thành N khung lặp.
- `pack` — đóng gói khung vẽ sẵn.
- `import <sheet|thư mục> <tên> [--loop N --fade k]` — nhập hoạt ảnh xuất từ công cụ ngoài (Mfarn…): cắt lưới (đoán từ tên `…_9x14_120f`), tìm đoạn nối vòng ít giật, chuẩn hoá chân 92% / cao 85%, khung rộng thêm nếu hiệu ứng lan ngang (`battle_view` vẽ theo tỉ lệ w/h).

Đầu ra: `godot/assets/anim/<tên file chibi>_idle.png/.json/.tres` (cùng canvas với ảnh chibi) + `output/anim_preview/*.gif`; `VK.idle_anim` / `battle_view.sprite()` tự phát nếu có, thiếu thì vẽ ảnh tĩnh. Sau khi thêm sheet chạy `godot --headless --path godot --import`.

## Yêu mới 2026-12-24 — `tools/anim_tinh_anh.py`

`PYTHONIOENCODING=utf-8 python tools/anim_tinh_anh.py [anh_bao chu_mau u_minh_loc nhen_con]` (từ thư mục gốc, chỉ cần Pillow; bỏ tên = mọi loài đã có ảnh gốc). Trên Windows thiếu `PYTHONIOENCODING=utf-8` thì lỗi khi in chữ tiếng Việt.

- Nguồn `output/2026-12-24_yeu_moi/<tên>_goc_lon.png` (nền trong suốt, mặt quay trái) → ảnh tĩnh `enemies_chibi/<tên>.png` (vừa 88% khung, chân ở 92%) + sheet `anim/<tên>_idle` (24 khung, 12 fps), `_walk` (32 khung, 48 fps), `_strike` (24 khung, 54 fps, không lặp); Ảnh Báo và nhện con thêm `_scratch`.
- Dùng lại biến dạng lưới của `make_anim.py`; vồ/cào là `strike_offset` (lùi lấy đà → vồ → thu về) với biên độ `STRIKE` / `SCRATCH`.
- Chỉnh theo loài: `SPEC` (cạnh khung, tỉ lệ vùng chân, có scratch), `ERASE` (xoá mẩu thừa trên ảnh gốc), `WALK_SPINE` (trục chia chân trước/sau khi trục tự dò rơi trúng bàn chân), `STRIKE_OF` (giảm biên độ khi hình gần kín khung).
- Chạy lại sẽ ghi đè ảnh tĩnh và sheet; xong thì `--import`. Nhện con chưa có ảnh gốc nên đang mượn ảnh Chu Mẫu (`"alt"`).

## Rối xương đệ tử (đang dùng trong trận, 2026-12-23)

Đệ tử 7 môn không còn dùng ảnh tĩnh + shader (`battle_view.D25_IDLE`) hay sheet `*_attack`/`*_step` mà vẽ bằng **rối xương**: `godot/scripts/cutout_rig.gd` + cấu hình `godot/data/rigs/<tên ảnh>.json`.

- Một ảnh `characters_chibi/<tên>.png` → lưới tam giác (ô `cell` px) phủ phần đục; mỗi đỉnh gắn tối đa 4 xương theo trọng số Gauss quanh đoạn xương (`r`, `s`), tỉa trọng số < 4%. Không cắt lớp, không vẽ lại phần bị che → chỉ hợp cử động vừa phải (tay xoay ~30–40°). Mảnh rời theo alpha có tâm ngang ≥ `pieces[].min_cx` (kiếm bay của Kiếm tu) thành mảnh riêng gắn cứng một xương; đạo cụ chỉ chạm nhẹ vào thân thì cắt theo khung `pieces[].rect` [x0, y0, x1, y1] (bát quái Trận sư, viên đan Đan sư), xương của mảnh để `r` = 0.
- Xương `chain` (tóc, tay áo, vạt áo, dây, khói) là lò xo: `k` cứng, `c` cản, `lmax` trần trễ (rad — quá lớn thì lưới gập thành răng cưa), `wa`/`wp` gió. Tên chung `root`, `foot_l`, `foot_r`, `chest`, `head`, `arm1`, `arm2` nhận nhịp thở/bước chung; `idle` thêm nhịp riêng; `attack.keys` là khoá theo giây kể từ `attack_started` (lúc đòn trúng — không có nhịp dồn đà trước).
- **Động tác rảnh** (`acts` trong JSON: `[{name, dur, keys, fx}]`, `keys` như `attack.keys`, đầu/cuối về 0 hoặc bội 2π; `fx` kind `glint`/`wind`/`dust`/`spark`/`ring`/`puff`/`glow` vẽ ở `cutout_rig._draw_act_fx`): `play_act(i)` / `stop_act()`. Lịch lúc xếp quân ở `scripts/idle_acts.gd` (6–14 giây mỗi người, tối đa 2 người cùng lúc); thắng đợt thì cả đội ăn mừng (`battle_view._cheer_start`); đang đánh thì tắt. Đủ 7 môn, mỗi môn 2 động tác; bảng ở `docs/superpowers/specs/2026-12-24-dong-tac-ranh-design.md`. Xem: phím 5/6 trong demo, hoặc `VK_DEMO_SEQ=acts`.
- `battle_view._rig_of(u)` giữ một thể hiện mỗi đệ tử; `_unit_idle` đưa `_rot`/`_sq` (trúng đòn, nhún) vào xương gốc, dời chỗ giữa hai khung truyền quán tính cho lò xo; viền vẽ bằng dời transform (`_xf`). `RIG_ON = false` = về cách cũ. Thiếu file JSON thì môn đó vẽ như cũ.
- Dữ liệu dựng một lần mỗi ảnh (~0,1 s), `main._process` gọi `warm_next()` dựng sẵn lúc chưa giao chiến. Chi phí ~3,5 ms/khung cho 12 đệ tử (CPU).
- Xem / chỉnh: `godot --path godot -s res://tests/cutout_demo.gd` (7 môn; 1–4 đổi trạng thái, D xương/lưới, R viền; `VK_DEMO_CAPTURE=1` + `--fixed-fps 30` quay khung). Thêm nhân vật: vẽ lưới toạ độ lên ảnh, khai xương theo mẫu `kiem_tu.json`, soi bằng D.
- **Hoà vào nền** (`battle_view.BLEND`, 0 = tắt, 1 = mức đang dùng; chỉ hình): bóng dưới chân `_ground_shadow` (đệ tử và yêu), ngả màu ấm trong `haze()`, sương phủ nửa dưới thân (tham số `mist` của `cutout_rig.draw`, trong trận còn một nửa), viền phẩm mảnh hơn. Bàn chân nằm trên đáy ảnh khoảng 6% cỡ ảnh.
