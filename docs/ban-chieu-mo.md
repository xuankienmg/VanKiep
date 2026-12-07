# Bàn chiêu mộ (vòng Bát Quái) — chi tiết luật trong `game.gd`

- Bàn 3×3, 12 đường `LINES` (từ 2026-12-07): 3 hàng, 3 cột, 2 chéo + 4 cung tròn quanh ô góc (`[1,2,5]`, `[5,8,7]`, `[7,6,3]`, `[3,0,1]`), tức mọi bộ ba cung liền nhau trên vòng đều trúng. Phần tử giữa mỗi đường là cung giữa (dùng cho `line_el`, hiệu ứng triệu hồi). Rơi/combo, khí vận (trước gọi là "khai quẻ").
- Trung cung ô `CENTER` = 4, rút như mọi cung, có thể ra Tạp khí (từ 2026-12-06; Định Quẻ không giữ được Tạp khí) — `roll_cell`.
- `els` = hành viền 9 cung, rút mỗi lần chiêu mộ. Đệ tử của đường trúng mang linh căn `line_el`: hành có ≥2/3 cung; ba hành khác nhau → hành cung giữa.
- **Cải vận** `reroll_cell(i)`: rút lại riêng cung i (0–8, cả trung cung) trên `rng`, miễn phí `reroll_max()` lần/đợt (`can_reroll(i)`; thay xoay vòng 45° từ 2026-12-05). Ký hiệu mới luôn khác cũ, 8 cung kia giữ nguyên, rồi `_resolve` như chiêu mộ (không tính Khí vận / lần chiêu mộ).
  - UI: bấm cung để chọn (`reroll_sel`, vòng vàng `bat_quai_dial.sel_cell`) rồi nút "Cải vận" (`do_reroll`).
- Nút nhánh Thiên Cơ của cây: Tái Chuyển = thêm lượt Cải vận; Hoành Chuyển (cờ `respin_row`) = Cải vận rút cả hành viền `els[i]` của cung đó (khác hành cũ); Tiên Tri = `preview_center()`; Định Quẻ = `toggle_hold_center()`.
- Rút bàn chung ở `_draw_grid()`; cây trống thì thứ tự rút y hệt luật gốc. Có `rng` riêng (seed) cho bàn.
- **Phẩm chất** (2026-12-07): mỗi đệ tử của đường trúng rút phẩm (Ngoại môn/Nội môn/Chân truyền/Thiên kiêu, khoá `u.q`) trên `q_rng` riêng (seed `s ^ 0x9A11`, không làm lệch `rng` bàn) theo n = số cung cùng môn ở bước rơi đó (`roll_quality(n)`, bảng `Game.Q_WEIGHTS`); 9 cung một môn → Thiên kiêu. Đệ tử khởi đầu, Thu Đồ, Phường Thị luôn Ngoại môn. Spec: `docs/superpowers/specs/2026-12-07-pham-chat-de-tu-design.md`.
