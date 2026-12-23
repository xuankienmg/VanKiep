# Cultivation Slots — Jackpot, Phường Thị và độ khó (ván 6 đợt)

Ngày: 2026-12-02 · Trạng thái: chờ duyệt · Liên quan: `van-kiep-dac-ta.md`, `docs/superpowers/specs/2026-12-02-roguelite-mo-rong-design.md` (bản 30 đợt, để sau)

## Mục tiêu

Ván 6 đợt hiện tại trở nên **khá khó**. Người chơi thắng nhờ một trong ba hướng (hoặc kết hợp):

1. **May mắn**: khai quẻ trúng jackpot ra đệ tử cảnh giới cao.
2. **Tính toán hợp tướng**: đánh đổi giữa quân số (nhiều người yếu) và sức mạnh (ít người mạnh).
3. **Mua item** ở Phường Thị: cổ vật, bùa, đan dược, đệ tử.

**Mục tiêu độ khó** (bot tự chơi 300 ván mỗi cấu hình):

| Cấu hình | Mục tiêu | Đo được (2026-12-03, bot có mua hàng) |
|---|---|---|
| Cây Truyền Thừa trống | ~20% | 19,3% |
| Cây Truyền Thừa đầy | ~60% | 63,3% |

Để đạt mục tiêu phải chỉnh mạnh (chỉ chỉnh yêu thì không đạt cả hai cùng lúc): `Battle.ENEMY_HP_MULT` 3,5; `Game.PTS_BONUS` 1,0 (mỗi tu vi thêm +100% máu/công/hồi, trước là +25%); thưởng đợt cơ bản 20; giá item ≈ 40% giá xuất phát (bảng phần 4). Giá làm mới hàng giữ 3/5/7.

**Ngoài phạm vi (ghi lại, làm sau):**
- **Tứ Tượng**: buff cả đội theo số môn khác nhau trên sân (2 / 3 / 4 môn).
- **Đồng Môn**: buff riêng một môn khi có từ 2 người cùng môn trên sân.
- **Trang bị** đeo riêng cho từng đệ tử.
- Mở rộng 30 đợt (bản thiết kế roguelite riêng).

## Luật hiện hành giữ nguyên

Autobattle hai bên lao vào nhau; 4 chỉ số chính máu / công / tốc đánh / tầm; tông môn 10 máu; thua trận mất 1 máu mỗi yêu còn sống (Ma Quân tính 5), còn máu thì sang đợt kế và vẫn nhận thưởng linh thạch như thắng; vào ván không có đệ tử; khởi đầu 50 linh thạch; giá khai quẻ 10, mỗi lần trả đủ giá sau đó +5, reset về 10 mỗi đợt; thua còn máu nhận thưởng đợt + phụ thu chuỗi thua (+0/+5/+10); linh thạch không giới hạn.

## 1. Kinh tế

Linh thạch là tiền duy nhất, chia cho khai quẻ và Phường Thị.

| Nguồn | Hiện tại | Mới |
|---|---|---|
| Thắng đợt `w` | +4 | **+(20 + 2w)**: đợt 1 là 22, đợt 5 là 30 (thiết kế ban đầu 10 + 2w, nâng khi cân bằng) |
| Tam Tài (≥3 đường trong một bước rơi) | +2 | **+5** |
| Phế bỏ đệ tử | +1 | **+2 × tu vi** |
| Thua trận | 0 | 0 (giữ nguyên) |

Mọi con số là `static var` trong `game.gd` (`WAVE_REWARD_BASE`, `WAVE_REWARD_PER`, `TAM_TAI_STONES`, `DISCARD_PER_PTS`) để bot chỉnh khi cân bằng.

## 2. Jackpot khai quẻ

> **Đã bỏ (2026-12-03):** theo yêu cầu người dùng, quay về luật **mỗi đường trúng (kể cả combo) ra 1 đệ tử tu vi 1** của môn đó. `jackpot_pts` và banner JACKPOT đã xoá; banner chiêu mộ gộp theo môn ("Chiêu mộ 2 Kiếm tu"). Phần dưới chỉ còn giá trị lịch sử.

Trong **một lần khai quẻ**, đếm tổng số đường trúng của từng môn qua mọi bước rơi (combo). Mỗi môn có trúng cho **đúng 1 đệ tử**, tu vi theo bảng:

| Số đường trúng của môn | Đệ tử nhận | Cảnh giới |
|---|---|---|
| 1 | tu vi 1 | Luyện Khí |
| 2 | tu vi 3 | Luyện Khí |
| 3–4 | tu vi 6 | Trúc Cơ |
| ≥5, hoặc cả 9 ô của một bước cùng môn | tu vi 11 | **Kết Đan — JACKPOT** |

- Hai môn cùng trúng thì nhận 2 đệ tử riêng.
- Đệ tử nhận theo cảnh giới được bị động như khi hợp thành lên cảnh giới đó (dùng lại `merged_skills`/`realm_for`), tức Trúc Cơ có bị động môn mình còn thiếu.
- Jackpot Kết Đan hiện banner "JACKPOT!" và âm `ult` (trong `main.gd`, đoạn phát lại bước rơi).
- Khí vận (2 lần trượt thì hàng giữa cùng môn) giữ nguyên.

**Hệ quả với hợp tướng:** đệ tử Trúc Cơ / Kết Đan từ jackpot mạnh ngay, nhưng chỉ là 1 người. Người chơi phải chọn: hợp thêm vào người mạnh hay giữ đông người. Đây là trục "quân số và sức mạnh" — không thêm cơ chế mới, chỉ cân bằng để cả hai lối đều có lúc đúng.

## 3. Phường Thị

- Mở **mỗi pha chuẩn bị** (trước mỗi đợt), **4 ô hàng**.
- Hàng rút theo độ hiếm (thường / hiếm) từ **luồng ngẫu nhiên riêng** của cửa hàng, seed suy từ seed ván, nên cùng seed thì ra cùng hàng và không làm lệch bàn quay.
- **Làm mới**: 3 linh thạch, mỗi lần làm mới trong cùng đợt +2 (3, 5, 7…). Sang đợt mới hàng tự đổi, giá làm mới về 3.
- Mua xong ô đó trống tới đợt sau.
- **Bỏ màn chọn cổ vật** sau đợt 2 và 4; ba cổ vật hiện có (Tụ Linh Trận, Luyện Hư Đỉnh, Bát Quái La Bàn) thành hàng bán.

## 4. Mô hình item

Mọi món là một bản ghi trong `godot/data/items.json`:

```json
{
  "id": "kiem_y_phu",
  "name": "Kiếm Ý Phù",
  "kind": "bua",
  "rarity": "thuong",
  "price": 18,
  "duration": {"type": "forever"},
  "effects": [{"stat": "aspd_pct", "value": 20, "sect": "kiem"}],
  "desc": "+20% tốc đánh Kiếm tu"
}
```

- **kind**: `co_vat` (cổ vật), `bua` (bùa), `dan` (đan dược), `de_tu` (đệ tử).
- **duration.type**:
  - `forever` — vĩnh viễn (cổ vật, bùa xuyên suốt).
  - `waves` + `n` — hiệu lực N trận, trừ 1 sau mỗi trận (bùa theo lượt).
  - `spins` + `n` — hiệu lực N lần khai quẻ, trừ 1 sau mỗi lần quay (bùa bàn quay).
  - `once` — đan dược: vào túi đan (tối đa 3), dùng trong pha chuẩn bị.
- **effects[].stat** (bản đầu):

| stat | Nghĩa | sect |
|---|---|---|
| `atk_pct`, `hp_pct`, `aspd_pct` | +% công / máu / tốc đánh | tuỳ chọn |
| `range_add` | + tầm đánh | tuỳ chọn |
| `heal_pct` | +% lượng hồi của Đan sư | — |
| `sect_weight_pct` | +% tỉ lệ xuất hiện của một môn trên bàn (+100 = ×2); `sect: "*"` = môn gán khi rút hàng | bắt buộc |
| `tap_weight_pct` | +/−% tỉ lệ Tạp khí | — |
| `wave_reward_add` | + linh thạch thưởng đợt | — |
| `spin_discount_pct` | −% giá khai quẻ | — |
| `qi_need_minus` | bớt số lần trượt cần cho khí vận (tối thiểu 1) | — |
| `veins_add` | + máu tông môn ngay khi dùng | — |
| `pts_add` | + tu vi cho 1 đệ tử chọn (đan nhắm mục tiêu) | — |

- Đan buff trận kế có `use_waves: 1` và dùng chỉ số thường (`atk_pct`, `hp_pct`): khi dùng thành món hiệu lực 1 trận.
- Hàng `de_tu` có thêm `pts` (1 hoặc 3); khi rút hàng, cửa hàng gán sẵn môn và linh căn, hiện trên thẻ.
- Món có `sect_pick: true` (Nhất Môn Phù, đệ tử) được gán môn khi rút hàng (vd. "Nhất Môn Phù · Kiếm").

**Hàng bản đầu (19 món; giá đã cân bằng, trong ngoặc là giá xuất phát):**

| Loại | Món | Hiệu ứng | Thời hạn | Giá |
|---|---|---|---|---|
| Cổ vật | Tụ Linh Trận | +3 thưởng đợt | vĩnh viễn | 10 (25) |
| Cổ vật | Luyện Hư Đỉnh | khí vận sau 1 lần trượt | vĩnh viễn | 10 (25) |
| Cổ vật | Bát Quái La Bàn | −30% giá khai quẻ | vĩnh viễn | 12 (30) |
| Cổ vật | Huyền Thiết Lệnh | +10% công cả đội | vĩnh viễn | 10 (25) |
| Cổ vật | Thanh Mộc Tâm | +15% máu cả đội | vĩnh viễn | 10 (25) |
| Bùa | Kiếm Ý Phù | +20% tốc đánh Kiếm tu | vĩnh viễn | 7 (18) |
| Bùa | Kim Cang Phù | +25% máu Thể tu | vĩnh viễn | 7 (18) |
| Bùa | Lôi Ấn | +1 tầm Lôi phù sư | vĩnh viễn | 6 (15) |
| Bùa | Đan Hương Phù | +30% hồi Đan sư | vĩnh viễn | 6 (15) |
| Bùa | Cuồng Phong Phù | +25% tốc đánh cả đội | 2 trận | 5 (12) |
| Bùa | Huyết Chiến Phù | +30% công cả đội | 2 trận | 5 (12) |
| Bùa | Tụ Khí Phù | −50% Tạp khí | 3 lần quay | 4 (10) |
| Bùa | Nhất Môn Phù · X | môn X ×2 tỉ lệ trên bàn | 3 lần quay | 5 (12) |
| Đan | Hồi Linh Đan | +2 máu tông môn | dùng 1 lần | 3 (8) |
| Đan | Tẩy Tủy Đan | +1 tu vi cho 1 đệ tử | dùng 1 lần | 5 (12) |
| Đan | Cuồng Bạo Đan | +30% công trận kế | dùng 1 lần | 2 (6) |
| Đan | Hộ Thể Đan | +30% máu trận kế | dùng 1 lần | 2 (6) |
| Đệ tử | Đệ tử Luyện Khí / tu vi 3 | môn & linh căn thấy trước | — | 6 / 14 (15 / 35) |

Cổ vật và bùa đã mua không xuất hiện lại trong cửa hàng (trừ Nhất Môn Phù với môn khác, và bùa theo lượt khi đã hết hạn).

## 5. Kiến trúc

| File | Thay đổi |
|---|---|
| `data/items.json` (mới) | danh sách item như phần 4 |
| `scripts/shop.gd` (mới) | thuần logic: nạp items.json, rút 4 ô, làm mới, mua, túi đan, trừ thời hạn (`on_wave_end`, `on_spin`), tổng hiệu ứng `eff(stat, sect)` |
| `scripts/game.gd` | giữ một `shop`; `u_dmg`/`u_max_hp`/`u_aspd`/`u_range`/`u_heal` nhân/cộng `eff`; `sym_weights()`/`roll_sym` đọc `sect_weight_pct`/`tap_weight_pct`; `spin_cost` đọc `spin_discount_pct`; jackpot gộp đường theo môn; thưởng đợt / Tam Tài / phế bỏ theo phần 1; bỏ màn chọn cổ vật; `relics` cũ chuyển thành item |
| `scripts/battle.gd` | không đổi logic: buff trận kế đi qua chỉ số `u_*` của `game.gd`, hết hạn trong `shop.on_wave_end()` |
| `scripts/main.gd` | ô Phường Thị dưới bàn quay; thanh hiệu lực (cổ vật, bùa + lượt còn lại); túi đan với nút Dùng; bỏ màn chọn cổ vật |
| `tests/bot.gd` (mới) | bot dùng chung cho `sim_test` và `balance` (mua hàng, khai quẻ, hợp thành) |
| `scripts/meta.gd` / `skill_tree.json` | giữ nguyên; modifier cũ vẫn áp |

Quy ước giữ nguyên: logic luật trong `game.gd` / `shop.gd`, không trong UI; battle tất định; các núm cân bằng là hằng hoặc `static var`.

## 6. Kiểm thử và cân bằng

**Test mới trong `sim_test.gd`:**
- Jackpot: 1 / 2 / 3 / 5 đường cùng môn ra đúng tu vi 1 / 3 / 6 / 11; hai môn ra hai người.
- Kinh tế: thưởng đợt đúng 10 + 2w; Tam Tài +5; phế bỏ +2 × tu vi.
- Cửa hàng: cùng seed cùng hàng; mua trừ đúng linh thạch, thiếu tiền không mua được; làm mới tăng giá 3 → 5 → 7, sang đợt về 3; túi đan tối đa 3.
- Thời hạn: bùa `waves` hết sau đúng N trận; bùa `spins` hết sau đúng N lần quay.
- Hiệu ứng: `atk_pct` / `hp_pct` / `aspd_pct` / `range_add` cộng đúng vào chỉ số; buff trận kế chỉ có trong 1 trận.

**Bot cân bằng (`balance.gd`):** thêm luật mua đơn giản — mỗi pha chuẩn bị: ưu tiên đan hồi máu khi máu tông môn ≤ 4; còn lại mua món hiệu ứng cao nhất trên giá nếu còn đủ tiền cho 1 lần quay; quay khi đủ tiền. Chỉnh giá, thưởng đợt, `ENEMY_HP_MULT`/`ENEMY_DMG_MULT` tới khi đạt ~20% (cây trống) và ~60% (cây đầy).

## 7. Thứ tự làm

1. Kinh tế mới + jackpot (game.gd, test).
2. `items.json` + `shop.gd` + hiệu ứng vào chỉ số (test).
3. Giao diện Phường Thị, thanh hiệu lực, túi đan; bỏ màn chọn cổ vật.
4. Bot mua hàng + cân bằng tới mục tiêu.
