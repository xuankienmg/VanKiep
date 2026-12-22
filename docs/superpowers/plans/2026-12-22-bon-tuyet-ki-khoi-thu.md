# Kế hoạch: Thế Mệnh Khôi, Bạo Liệt Khôi, Nhân Thú Hợp Nhất, Phệ Linh

Đặc tả: `docs/superpowers/specs/2026-12-22-bon-tuyet-ki-khoi-thu-design.md` (đã duyệt 2026-12-22). Nhánh: `feat/bon-tuyet-ki-khoi-thu`.

Quy ước: không commit phần cổ vật đang dở (`relics.json`, `ui_play.gd`, `wiki_data.gd`, `items.json`, ảnh `relics*.png`…); không chạy bot cân bằng; không so sánh dict yêu/đệ tử bằng `==`.

- [x] **1. Dữ liệu và luật** — `data.gd` (ACTIVES, TK_HOA, TKB_*), `actives.gd` (`_substitute`, `cheat_death`, `_bomb`, `_explode`, `_merge`, `leech`, `_devour`, vùng `bomb` / `bomb_echo`, mô tả), `battle.gd` (móc), `passive_fx.gd` (`might`). Test trước ở `active_test.gd`: `test_substitute`, `test_bomb`, `test_merge`, `test_devour`.
- [x] **2. Hình** — `tk_scene.gd` (`_s_the_menh`, `_s_bao_liet`, `_s_hop_nhat`, `_s_phe_linh`; POSE, TIMING, OWNS), `battle_view_fx.gd` (`_tm_update` giáp đồng, `_hn_draw` bóng linh hồ, nổ `khoi_no` qua `_bt_*`, chữ "Phệ ×N"), `battle_view.gd` (gọi, vẽ rối nổ), uniform màu ở `dich_can_armor.gdshader`. Kiểm bằng `fx_test` và `tk_demo`.
- [x] **3. Giao diện, tài liệu** — `ui_result.gd`, `ui_test.gd` (`NO_CAST_ART`), `tk_demo.gd`, `docs/TODO.md`, wiki `thu` / `khoi`.
- [x] **4. Kiểm tra cuối** — `sim`, `active`, `passive`, `ui`, `fx`, `audio`, `wiki` chạy song song.
