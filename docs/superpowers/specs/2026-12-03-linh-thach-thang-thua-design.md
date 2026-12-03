# Linh thạch thắng/thua: chuỗi thua gỡ thế và reset giá khai quẻ

Ngày: 2026-12-03 · Trạng thái: đã duyệt thiết kế

## Bối cảnh

Đã áp dụng (2026-12-03): khởi đầu 50 linh thạch (trước 20); thua đợt mà còn máu vẫn nhận `wave_reward()` như thắng.
Hệ quả đo bằng `tests/balance.gd`: thắng 75% (cây trống) / 100% (cây đầy), lệch xa mục tiêu ~20% / ~60%.

Kinh tế hiện tại (`godot/scripts/game.gd`):
- Thưởng cuối đợt `wave_reward() = WAVE_REWARD_BASE (20) + WAVE_REWARD_PER (2) × wave + shop.eff("wave_reward_add")`.
- Giá khai quẻ `SPIN_BASE (10) + SPIN_STEP (5) × paid_spins`, `paid_spins` cộng dồn cả ván (không reset giữa các đợt); giảm theo `spin_discount_pct`; lần quay đầu ván miễn phí nếu cây có `first_spin_free`.

## Mục tiêu

1. Thua đợt có vai trò **gỡ thế**: thua liên tiếp nhận nhiều linh thạch hơn. Chỉ thưởng chuỗi thua, không thưởng chuỗi thắng.
2. Sau mỗi đợt, giá khai quẻ quay về giá khởi đầu (10).
3. Kết thúc mỗi đợt (ván chưa kết thúc) luôn nhận linh thạch, thắng hay thua.
4. Thưởng mỗi đợt tăng dốc về các đợt cuối (đợt 5 nhận khoảng 2,5× đợt 1), thay cho công thức gần phẳng hiện tại (22 → 30).
5. Giữ khởi đầu 50 linh thạch; cân bằng lại về ~20% thắng (cây trống) / ~60% (cây đầy).

## Luật

### Thưởng theo đợt (tuyến tính dốc hơn)
- Giữ dạng `wave_reward() = WAVE_REWARD_BASE + WAVE_REWARD_PER × wave + shop.eff("wave_reward_add")`, đổi giá trị khởi điểm từ `20 + 2 × đợt` sang **`6 + 4 × đợt`**:

  | Đợt | 1 | 2 | 3 | 4 | 5 |
  |---|---|---|---|---|---|
  | Cũ | 22 | 24 | 26 | 28 | 30 |
  | Mới (khởi điểm) | 10 | 14 | 18 | 22 | 26 |

- Đợt 6 là đợt cuối nên không có thưởng thực nhận.
- Con số cuối cùng do bước cân bằng quyết định (xem dưới).

### Chuỗi thua
- `Game` có thêm `var loss_streak := 0` (số đợt thua liên tiếp, 0 khi bắt đầu ván).
- Núm chỉnh: `static var LOSS_STREAK_BONUS := [0, 5, 10]` — phụ thu cho lần thua thứ 1, 2, 3+ liên tiếp. Chuỗi vượt cuối bảng dùng phần tử cuối.
- Hàm `func loss_streak_bonus(k: int) -> int`: `0` nếu `k <= 0`, ngược lại `LOSS_STREAK_BONUS[min(k, size) - 1]`.
- Trong `finish_wave(res)`, khi ván **chưa** kết thúc:
  - `res == "win"`: `loss_streak = 0`; nhận `wave_reward()`.
  - `res == "lose"` (còn máu, không phải đợt 6): `loss_streak += 1`; nhận `wave_reward() + loss_streak_bonus(loss_streak)`.
- Ván kết thúc (thua Ma Quân / hết máu / thắng đợt 6): giữ nguyên như cũ, không cộng linh thạch.

Ví dụ với số khởi điểm `6 + 4 × đợt` (trước khi cân bằng): đợt 2 thắng 14; thua lần 1 ở đợt 3 nhận 18; thua tiếp ở đợt 4 nhận 22 + 5 = 27; thua tiếp ở đợt 5 nhận 26 + 10 = 36.

### Reset giá khai quẻ
- Trong `finish_wave(res)`, khi ván chưa kết thúc (thắng hay thua), đặt `paid_spins = 0`. Pha chuẩn bị kế tiếp khai quẻ lại từ 10, 15, 20…
- `first_spin_free` không đổi: chỉ miễn phí lần quay đầu tiên của cả ván (`stats.spins == 0`).
- Giảm giá Phường Thị (`spin_discount_pct`) áp lên giá đã reset như bình thường.

## Hiển thị

- Log khi thắng: `"Vượt đợt %d: +%d linh thạch."` (giữ nguyên).
- Log khi thua còn máu: `"Thua đợt %d (chuỗi thua %d), còn %d máu: +%d linh thạch."`, thêm `" (gồm +%d gỡ thế)"` khi phụ thu > 0.
- Thanh dưới khi trận kết thúc (`main.gd::_render_bar_battle`) và ván chưa kết thúc: thêm dòng `+N linh thạch` (thắng và thua). Số N lấy từ một hàm thuần `Game.wave_end_reward(res) -> int` (dùng chung cho `finish_wave` và UI, tính trước khi `finish_wave` đổi `loss_streak`).

## Cân bằng

- Bot (`tests/bot.gd`) không cần đổi; `tests/balance.gd` in thêm cột "Thua/ván" (số đợt thua còn máu trung bình mỗi ván).
- Quy trình: giữ khởi đầu 50 và `LOSS_STREAK_BONUS`; bắt đầu từ `6 + 4 × đợt`, dò `WAVE_REWARD_BASE` / `WAVE_REWARD_PER` với hai ràng buộc:
  - **Sàn**: thưởng đợt 1 ≥ 10 (đủ một lần khai quẻ giá gốc).
  - **Độ dốc**: thưởng đợt 5 ≥ 2,5 × thưởng đợt 1.
- Nếu ở mức thấp nhất thoả hai ràng buộc mà tỉ lệ thắng vẫn trên mục tiêu thì tăng `Battle.ENEMY_HP_MULT` (và nếu cần `ENEMY_DMG_MULT`) cho tới ~20% / ~60%.
- Ghi giá trị cuối cùng vào code và cập nhật dòng "Giá trị mặc định … ~20% / ~60%" trong `CLAUDE.md` nếu núm đổi.

## Test (`tests/sim_test.gd`)

- `wave_reward()` tăng ngặt theo đợt và đợt 5 ≥ 2,5 × đợt 1; đợt 1 ≥ 10 (không có item).

- Thua lần 1 (còn máu): `stones` tăng đúng `wave_reward()`; `loss_streak == 1`.
- Thua lần 2 liên tiếp: tăng `wave_reward() + LOSS_STREAK_BONUS[1]`; lần 3 và 4 dùng `LOSS_STREAK_BONUS[2]`.
- Thắng sau chuỗi thua: `loss_streak == 0`, chỉ nhận `wave_reward()`.
- Thua đợt 6 hoặc hết máu: ván kết thúc, `stones` không đổi.
- Sau `finish_wave` (thắng và thua): `paid_spins == 0` và `spin_cost() == SPIN_BASE` (không có giảm giá).
- `wave_end_reward(res)` bằng đúng số `finish_wave` cộng.
- Sửa test cũ phụ thuộc vào việc giá khai quẻ không reset (nếu có).

## Tài liệu

- `docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md`: bỏ "không reset giữa các đợt", ghi reset mỗi đợt và chuỗi thua.
- `CLAUDE.md`: thêm `Game.LOSS_STREAK_BONUS` vào danh sách núm chỉnh.

## Ngoài phạm vi

- Thưởng chuỗi thắng, thưởng theo thành tích trận (số yêu diệt, máu mất).
- Lãi suất trên linh thạch tích luỹ.
