# Hợp thành: giữ phẩm, bị động lên cấp khi trùng, bình cảnh — thiết kế

Ngày: 2026-12-11 · Nhánh: `feat/hop-thanh-trang-thai-yeu`

## Vấn đề

Luật hợp thành hiện tại (`game.gd`, `can_merge` / `merge_gain` / `merged_skills` / `merge`):

1. **Mất phẩm/linh căn.** Người nhận giữ `q` và `el` của mình; phẩm và linh căn người bị hợp mất hẳn, UI không cảnh báo. Hợp Thiên kiêu vào Ngoại môn là bẫy.
2. **Bị động lên cấp quá dễ.** Cùng môn: mọi bị động người nhận +1 cấp, bất kể người bị hợp tu vi 1 hay 10. Tới tu vi 5 mọi bị động đã Lv5.
3. **Dồn hết vào một người.** Hợp không có điều kiện; tối ưu là mỗi đợt nhét tân binh tu vi 1 vào một trụ cột.

Không đổi: tu vi cộng `merge_gain(d)` (= `d.pts` + Ngộ Tính lần đầu), mốc cảnh giới `TRUC_CO_PTS`/`KET_DAN_PTS`, hãm hệ số tu vi, hợp khác môn (học 1 bị động, Song Truyền 2, không cộng chỉ số), trần `MAX_PASSIVES` + hàng chờ `swap`, bảng chọn Trúc Cơ, chuyển sát thương thống kê, người nhận đứng vào chỗ người bị hợp.

## Luật mới

### 1. Phẩm và linh căn

Sau khi hợp, người nhận `t` (giữ môn, id, vị trí):

- `t.q = max(q_t, q_d)`.
- `t.el` = linh căn của người phẩm cao hơn; cùng phẩm thì giữ `el` của `t`.

Áp dụng cho cả cùng môn và khác môn. `q` thiếu khoá coi là 0 (`u.get("q", 0)`).

### 2. Bị động (`merged_skills`, nhánh cùng môn)

| Bị động | Cấp sau khi hợp |
|---|---|
| Có ở cả `t` và `d` | `min(MAX_LV, max(lv_t, lv_d) + 1)` |
| Chỉ `d` có | `lv_d` (học mới, như cũ) |
| Chỉ `t` có | `lv_t` (giữ nguyên — trước đây +1) |

Nhánh khác môn giữ nguyên. Sau đó vẫn qua `cap_skills` như cũ.

Ví dụ: `t` {a: 2, b: 1}, `d` {a: 1, c: 1} → {a: 3, b: 1, c: 1}.

### 3. Bình cảnh (`can_merge`)

Gọi `hi` là người tu vi cao hơn trong cặp (bằng nhau: người nhận), `lo` là người còn lại. Hợp được khi `lo.pts ≥ ngưỡng(realm của hi)`:

| Cảnh giới của `hi` | Ngưỡng `lo.pts` | Núm |
|---|---|---|
| Luyện Khí | 0 (không giới hạn) | — |
| Trúc Cơ | 3 | `static var MERGE_MIN_TRUC_CO := 3` |
| Kết Đan | 6 | `static var MERGE_MIN_KET_DAN := 6` |

Luật **đối xứng theo tu vi, không theo vai nhận/bị hợp** — chặn cách lách "lấy tân binh tu vi 1 làm người nhận rồi hợp trụ cột vào nó". Đặt ngưỡng = 0 là tắt bình cảnh.

Hàm mới `merge_block_reason(target_id, donor_id) -> String`: rỗng nếu hợp được; ngược lại một câu ngắn, ví dụ `"Kết Đan chỉ hợp với người tu vi ≥ 6"` (cảnh giới tính bằng `realm_for(pts)` của người tu vi cao hơn, không dùng `u.realm` lưu sẵn). `can_merge` = cả hai tồn tại, khác id, và `merge_block_reason` rỗng. Lý do rỗng khi thiếu người/cùng id (do `can_merge` lo).

Ghi chú: tổng tu vi bảo toàn nên số đệ tử cần để lên Kết Đan không đổi; bình cảnh buộc nuôi người trung gian (chiếm chỗ giới hạn đệ tử, cùng đánh trong trận) thay vì nhét dần từng tân binh.

### 4. Xem trước (`merge_preview` / `merge_preview_lines`)

- `merge_preview` thêm `q_from`, `q_to`, `el_from`, `el_to`; chỉ số `hp_to`/`atk_to` tính với `q_to` (khoá `"q"` trong `sim`).
- `merge_preview_lines` thêm dòng `"Phẩm %s · linh căn %s"` (tên phẩm `VK.QUALITY[q].name`) khi phẩm hoặc linh căn đổi.
- `merge_preview` vẫn trả `{}` khi không hợp được.

## Giao diện (`battle_view.gd`)

- `merge_candidate`: hiện bỏ qua người không hợp được. Đổi thành: người nằm dưới điểm thả mà bị bình cảnh chặn vẫn được trả về để vẽ, nhưng đánh dấu bị chặn (ví dụ trả thêm cờ hoặc hàm riêng `blocked_candidate`).
- Khi rê lên người bị chặn: vẽ bảng xem trước viền/chữ đỏ với một dòng `merge_block_reason`; thả xuống không làm gì — đệ tử đang kéo về chỗ cũ (không hợp, không đổi chỗ), để người chơi thấy rõ là bị chặn.
- Không đổi phím Shift / ô "Hợp" khác.

## Tự sắp xếp và bot

- `fit_cap_plan`: bản giả lập `left` thêm `realm` tính từ `pts` (dùng `realm_for`); chọn cặp cùng môn thì kiểm tra bình cảnh trên số giả lập (hàm tĩnh dùng chung với `merge_block_reason`, ví dụ `static func merge_ok(pts_a, pts_b) -> bool`). Không còn cặp hợp lệ → tán công người yếu nhất như cũ.
- `tests/bot.gd` `merge_all`: không đổi (đã gọi `can_merge`). Lưu ý bot vẫn hợp khác môn — giữ nguyên hành vi.

## Test (`tests/sim_test.gd`, + `passive_test.gd` nếu có test hợp)

Thêm:
- Kế thừa phẩm: hợp `q=3` vào `q=0` → người nhận `q=3`, `el` của người bị hợp; cùng phẩm giữ `el` người nhận; khác môn cũng kế thừa.
- Bị động cùng môn: bảng ví dụ mục 2; bị động chỉ người nhận có không lên cấp; trùng cả hai đã Lv5 giữ Lv5.
- Bình cảnh: Trúc Cơ (6) + tu vi 2 → chặn, + tu vi 3 → được; Kết Đan (11) + 5 → chặn, + 6 → được; **chiều ngược** (tân binh tu vi 1 làm người nhận, Kết Đan làm người bị hợp) → chặn; `merge_block_reason` khác rỗng khi chặn; ngưỡng = 0 thì không chặn.
- `merge_preview`: `q_to`/`el_to` đúng; trả `{}` khi bị chặn.
- `fit_cap_plan`: không sinh bước hợp vi phạm bình cảnh; khi hết cặp hợp lệ thì có bước `tan`.

Sửa: các test hiện có mong đợi "cùng môn mọi bị động +1" (sim_test, passive_test) cho khớp luật mục 2.

Chạy: `sim_test`, `passive_test`, `ui_test` (nếu đụng `play_ui`), `--check-only` cho `battle_view.gd`.

## Cân bằng

Bị động lên cấp chậm hơn và có bình cảnh → tỉ lệ thắng bot dự kiến **giảm** so với 20,7% / 59,3%. Sau khi làm xong: báo người dùng, hỏi trước rồi mới đo lại `balance.gd` (theo skill `balancing-van-kiep`); cập nhật `docs/balance.md` (mục 4 + lịch sử) và CLAUDE.md (núm mới `MERGE_MIN_*`).

## Ngoài phạm vi

- Hợp tốn linh thạch (hướng C), đổi hợp khác môn, đổi mốc cảnh giới hay hệ số tu vi.
- Cây kĩ năng (ticket khác).
