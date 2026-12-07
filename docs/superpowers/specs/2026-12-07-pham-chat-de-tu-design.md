# Phẩm chất đệ tử chiêu mộ — thiết kế

Ngày: 2026-12-07 · Trạng thái: đã duyệt hướng, chờ duyệt spec

## Mục tiêu

Đệ tử chiêu mộ trên vòng Bát Quái không còn giống hệt nhau: mỗi người ra đời mang một **phẩm chất** nhân chỉ số. Bàn càng "đồng màu" (nhiều cung cùng môn với đường trúng) thì càng dễ ra phẩm cao; cả 9 cung một môn thì chắc chắn ra Thiên kiêu.

## Bậc phẩm

| `q` | Phẩm | Hệ số (công, máu, hồi) | Màu |
|---|---|---|---|
| 0 | Ngoại môn | ×1,00 | xám `#9aa0a6` |
| 1 | Nội môn | ×1,15 | lam `#4fa3ff` |
| 2 | Chân truyền | ×1,35 | tím `#b46cff` |
| 3 | Thiên kiêu | ×1,70 | vàng `#ffc83d` |

Hệ số áp **riêng một thừa số** trong `u_max_hp`, `u_dmg`, `u_heal` (không gộp vào `pts_mult`). Không đổi tốc đánh, tầm.

## Rút phẩm khi chiêu mộ

- `n` = số cung trên bàn (ở bước rơi của đường đó, `st.grid`) mang **cùng biểu tượng môn** với đường trúng. Tạp khí không tính. Một đường trúng luôn có `n ≥ 3`.
- Bảng trọng số theo `n` (Ngoại môn / Nội môn / Chân truyền / Thiên kiêu, đơn vị %):

| n | Ngoại môn | Nội môn | Chân truyền | Thiên kiêu |
|---|---|---|---|---|
| 3 | 70 | 24 | 5 | 1 |
| 4 | 50 | 35 | 12 | 3 |
| 5 | 30 | 42 | 22 | 6 |
| 6–8 | 10 | 45 | 33 | 12 |
| 9 | 0 | 0 | 0 | 100 |

- Mọi đệ tử của cùng một bước rơi dùng cùng `n` của môn mình (hai đường cùng môn cùng bước → cùng `n`, mỗi đường rút phẩm riêng).
- Rút trên **`q_rng` riêng** (`seed ^ 0x9A11`), không dùng `rng` của bàn ⇒ thứ tự rút bàn, linh căn, bị động giữ y hệt hiện nay; test/bot cũ không lệch luồng.
- Số trong bảng là núm thử (`static var` trong `game.gd`: `Game.Q_MULT`, `Game.Q_WEIGHTS`) để bot/test đổi được; con số cuối do lượt cân bằng chốt.

## Nguồn khác

- Đệ tử khởi đầu, Thu Đồ, đệ tử mua ở Phường Thị: luôn **Ngoại môn** (`q = 0`).
- Đệ tử không có khoá `q` (dữ liệu cũ) coi là Ngoại môn: đọc bằng `int(u.get("q", 0))`.

## Hợp thành

Người nhận **giữ phẩm của mình** (như môn phái, linh căn). `merge_preview` không đổi hệ số phẩm; `sim` trong preview chép `q` của người nhận để chỉ số dự kiến đúng.

## Thay đổi code

- `game.gd`
  - `static var Q_MULT := [1.0, 1.15, 1.35, 1.7]`, `static var Q_WEIGHTS := {3: [...], 4: [...], 5: [...], 6: [...], 9: [...]}` (6 dùng cho 6–8).
  - `var q_rng` seed `s ^ 0x9A11` trong `_init`.
  - `func roll_quality(n: int) -> int` (trọng số theo `n`, `n ≥ 9` → 3 không cần rút).
  - `func q_mult(u) -> float` → `Q_MULT[int(u.get("q", 0))]`.
  - `make_unit` thêm `"q": 0`. `recruit(..., q := 0)` thêm tham số; `_resolve` đếm `n` trên `st.grid` và truyền `roll_quality(n)`.
  - Log: "Chiêu mộ Nội môn Kiếm tu linh căn …" (Ngoại môn không ghi bậc cho gọn).
  - `merge_preview`: `sim` mang `q` của người nhận.
- `data.gd`: `VK.QUALITY` = mảng `{name, short, color}` cho UI (chỉ dữ liệu hiển thị; hệ số ở `Game.Q_MULT`).
- UI (chỉ hiển thị)
  - Panel Nhân vật / tooltip (`play_ui.gd`, `ui_play.gd`): tên phẩm tô màu phẩm cạnh tên môn; dòng chỉ số giữ nguyên (đã nhân sẵn).
  - Sân (`battle_view.gd`): vòng/chấm nhỏ màu phẩm dưới chân đệ tử phẩm ≥ Linh.
  - Hiệu ứng chiêu mộ (`ui_board.gd`): đệ tử Chân truyền/Thiên kiêu có chớp sáng màu phẩm; Thiên kiêu thêm âm (dùng lại âm có sẵn, không thêm file).
- Bot (`tests/bot.gd`): không đổi logic; phẩm chỉ làm đội mạnh hơn.

## Kiểm thử (`sim_test.gd`, khối mới "== Phẩm chất")

- Đệ tử khởi đầu và đệ tử mua ở Phường Thị có `q == 0`.
- `roll_quality(9) == 3`; với `Q_WEIGHTS` ép (vd n=3 → 100% Linh) thì chiêu mộ ra `q == 1`.
- `u_dmg`/`u_max_hp`/`u_heal` của đệ tử `q = k` bằng đệ tử `q = 0` × `Q_MULT[k]`.
- Hợp thành: người nhận giữ `q`; `merge_preview` cho chỉ số khớp sau khi hợp.
- Cùng seed: dãy `grid`/`els`/linh căn sau N lần chiêu mộ giống hệt khi đặt `Q_WEIGHTS` = toàn Ngoại môn (phẩm không làm lệch `rng` bàn).
- Đếm `n`: bàn dựng tay 9 cung cùng môn → mọi đệ tử ra Thiên kiêu.
- `ui_test.gd`: tooltip có tên phẩm khi `q > 0`.

## Cân bằng

Phẩm là **phần thưởng may mắn**, không bị cân bằng bù trừ hết: người chơi roll được đệ tử xịn được phép thắng nhiều hơn mục tiêu.

- **Mốc nền** đo với phẩm tắt (`Q_WEIGHTS` ép toàn Ngoại môn): vẫn phải ~20% (cây trống) / ~60% (cây đầy) như hiện nay. Không tăng sức yêu (`Battle.ENEMY_*`, `VK.*_PER_WAVE`) để bù phẩm.
- **Có phẩm** (luật thật): tỉ lệ thắng được phép lệch lên trên mốc nền. Ban đầu đề xuất trần 28% / 70%; sau khi đo (cây trống có phẩm 32,3%), **người dùng chọn giữ nguyên số, bỏ trần** (2026-12-07) — xem `docs/balance.md`.
- **Đo độ lệch do may mắn:** `balance.gd` in thêm tỉ lệ thắng tách theo ván — ván có ≥1 Thiên kiêu / ván có ≥1 Chân truyền (không Thiên kiêu) / ván toàn Ngoại–Nội môn. Kỳ vọng: ván có Thiên kiêu thắng rõ hơn (cảm giác "trúng lớn"), ván xui không tụt dưới mốc nền quá ~3 điểm %.
- Chỉnh theo skill `balancing-van-kiep`, đưa số cho người dùng duyệt, ghi `docs/balance.md` (cả mốc nền lẫn số có phẩm). Không sửa cây kĩ năng.

## Tài liệu

- `van-kiep-dac-ta.md`: mục phẩm chất.
- `docs/ban-chieu-mo.md`: dòng về rút phẩm theo `n`.
- `CLAUDE.md`: thêm núm `Game.Q_MULT`, `Game.Q_WEIGHTS` vào danh sách núm.

## Ngoài phạm vi

Phẩm ảnh hưởng bị động, nâng phẩm khi hợp thành, item/nút cây tăng tỉ lệ phẩm (có thể bàn sau).
