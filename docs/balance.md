# Cân bằng Vận Kiếp

Cập nhật: 2026-12-04. Tài liệu này ghi trạng thái cân bằng hiện hành, các núm chỉnh, công cụ đo và lịch sử các lần chỉnh. Khi số trong đây lệch với code, code (và `tests/sim_test.gd`) là luật hiện hành.

## 1. Mục tiêu

| Chỉ số (bot, `balance.gd`, N = 300) | Mục tiêu dài hạn | Chấp nhận |
|---|---|---|
| Thắng ván, cây kĩ năng trống | ~20% | 15–25% |
| Thắng ván, cây kĩ năng đầy | ~60% | 55–65% |

Hai con số là **hai ràng buộc riêng**:
- Khoảng cách giữa cây trống và cây đầy (~40 điểm) do **cây kĩ năng** quyết định.
- Mức chung do **kinh tế** và **sức yêu** quyết định.

Bản demo hiện cố ý để dễ hơn mục tiêu; người dùng đã chấp nhận điều này.

## 2. Trạng thái hiện tại

| Phương án | Thắng | Hợp/ván | Tu vi max | Kết Đan | Đợt TB | Thua/ván |
|---|---|---|---|---|---|---|
| Mặc định, cây trống | **56,7%** | 68,3 | 80,4 | 57,0% | 18,4 | 1,75 |
| Mặc định, cây đầy | **95,7%** | 121,0 | 142,3 | 96,7% | 29,1 | 1,03 |
| Yêu ×4 / ×1, cây trống | 52,0% | 63,1 | 74,4 | 52,3% | 17,2 | 1,78 |
| Yêu ×4 / ×1, cây đầy | 95,0% | 120,9 | 142,2 | 96,3% | 29,0 | 1,17 |
| Yêu ×4,5 / ×1,2, cây trống | 43,7% | 53,0 | 62,9 | 44,0% | 14,8 | 1,85 |
| Yêu ×4,5 / ×1,2, cây đầy | 89,3% | 115,0 | 135,4 | 91,7% | 27,7 | 1,31 |

Đánh giá:
- **Cây trống** đã giảm đáng kể (87% → 57%) sau khi hãm hợp thành, nhưng vẫn cao hơn mục tiêu ~20%.
- **Cây đầy** gần như luôn thắng (96%). Khoảng cách trống/đầy là 39 điểm, đúng cỡ mục tiêu, nhưng cả hai mức đều quá cao.
- **Việc tiếp theo** (chờ người dùng chơi thử): hạ mức chung bằng kinh tế hoặc sức yêu, theo skill `balancing-van-kiep`.
- **Cây kĩ năng** (`data/skill_tree.json`, khoảng cách trống/đầy) **do ticket khác phụ trách**. Đợt cân bằng này không sửa cây. Số "cây đầy" ở đây chỉ dùng để tham khảo.

## 3. Núm chỉnh

Tất cả là `static var`, nên test và bot đổi được. Giá trị dưới đây là mặc định hiện hành.

| Núm | Giá trị | Ý nghĩa |
|---|---|---|
| `Game.PTS_BONUS` | 0,25 | Mỗi tu vi thêm cộng 25% máu/công/hồi máu (trước 2026-12-04 là 1,0) |
| `Game.PTS_SOFT` | 11 | Từ tu vi này (Kết Đan) trở đi thì hãm hệ số tu vi |
| `Game.PTS_SOFT_RATE` | 0,1 | Sau Kết Đan, mỗi tu vi chỉ cộng 10% của `PTS_BONUS` |
| `Game.MAX_PASSIVES` | 5 | Số bị động tối đa mỗi đệ tử; dư thì hiện bảng giữ/thay |
| `Game.TRUC_CO_PTS` / `KET_DAN_PTS` | 6 / 11 | Tu vi để lên Trúc Cơ / Kết Đan |
| `Game.WAVE_REWARD_BASE` / `PER` | 15 / 4 | Thưởng đợt = 15 + 4 × đợt |
| `Game.LOSS_STREAK_BONUS` | [0, 5, 10] | Phụ thu khi thua liên tiếp |
| `Game.TAM_TAI_STONES` | 5 | |
| `Game.DISCARD_PER_PTS` | 2 | Linh thạch nhận lại khi phế bỏ, mỗi tu vi |
| `Battle.ENEMY_HP_MULT` / `DMG_MULT` | 3,5 / 1,0 | Hệ số máu / công yêu chung |
| `VK.HP_PER_WAVE` / `DMG_PER_WAVE` | 0,08 / 0,05 | Máu / công yêu tăng mỗi đợt (`VK.wave_scale`) |

Hằng (không phải núm):
- Khởi đầu 50 linh thạch, 10 linh mạch.
- Giá chiêu mộ = 10 + 5 × số lần quay đã trả phí trong đợt; reset về 10 mỗi đợt.
- Một ván có `Game.WAVE_COUNT` = 30 đợt; boss ở đợt 10/20/30.

**Giới hạn cứng:** `ENEMY_HP_MULT` không quá ~6, `ENEMY_DMG_MULT` không quá ~2. Vượt mức này trận đấu thành đua chỉ số. Thưởng đợt 1 phải ≥ 10; thưởng đợt 5 phải ≥ 2,5 × thưởng đợt 1.

## 4. Hệ số tu vi (hợp thành)

```
hệ số = 1 + PTS_BONUS × (tu vi − 1)                                        nếu tu vi ≤ 11
hệ số = 1 + PTS_BONUS × (10 + PTS_SOFT_RATE × (tu vi − 11))                nếu tu vi > 11
```

Máu, công và hồi máu của Đan sư đều nhân hệ số này. Máu nhân thêm × 1,25 ở Kết Đan. Các hiệu ứng có giá trị cố định (độc, khiên, đòn chủ động) cũng nhân theo `pm` (hệ số tu vi của đệ tử trong trận).

Ví dụ: Kiếm tu có Nhất Kiếm Phá, cấp bị động = min(5, tu vi).

| Tu vi | Hệ số | Công / máu hiện tại | Công / máu trước 2026-12-04 |
|---|---|---|---|
| 1 | ×1 | 12 / 24 | 12 / 24 |
| 3 | ×1,5 | 30 / 36 | 60 / 72 |
| 5 | ×2 | 56 / 48 | 140 / 120 |
| 11 (Kết Đan) | ×3,5 | 98 / 105 | 308 / 330 |
| 40 | ×4,2 | 118 / 127 | 1120 / 1200 |

Ở Luyện Khí đệ tử vẫn mạnh lên khá nhanh, chủ yếu vì **hợp cùng môn nâng mọi bị động lên +1 cấp**. Đến tu vi 5, bị động gốc đã Lv5. Nếu sau khi chơi thử vẫn thấy quá mạnh, núm kế tiếp nên xét là chỉ số bị động cộng mỗi cấp (`VK.PASSIVES[*].stats`).

## 5. Bị động (Lv5)

Trong ván bot, cuối ván **mọi** bị động trên đệ tử Kết Đan đều đã Lv5 (đo 897/897). Vì vậy chỉ cần cân bằng các bị động ở mức Lv5.

### Cách đo

`tests/passive_power.gd`:
- Đội chuẩn 4 môn ở cùng tu vi; chỉ người cùng môn mang bị động cần đo.
- Mỗi lần đếm số điểm thắng trên lưới 18 mức sức yêu, ở nhiều đợt khác nhau.
- Hai cách tăng sức yêu: tăng máu yêu (đo khả năng gây sát thương) và tăng công yêu (đo khả năng sống sót).
- Điểm cuối cùng là trung bình nhân của hai cách đo.
- Nhiễu khoảng ±15%: một nấc lưới là 14%, và trận tất định nên kết quả có thể nhảy bậc. Chỉ nên dùng để so thứ hạng.

```
godot --headless --path godot -s res://tests/passive_power.gd -- 6 base          # đội không bị động
godot --headless --path godot -s res://tests/passive_power.gd -- 6 kiem.         # theo máu yêu
godot --headless --path godot -s res://tests/passive_power.gd -- 6 kiem. dmg     # theo công yêu
```

Chạy chậm (mỗi môn vài phút), nên chạy song song theo tiền tố id. Kết quả in theo dòng `ROW id điểm_Lv1 điểm_Lv3 điểm_Lv5`; % mạnh hơn = exp(điểm − điểm base) − 1.

### Kết quả sau khi chỉnh (2026-12-04, đo ở hệ số tu vi cũ 1,0, tu vi 6)

% là mức mạnh hơn đội không có bị động. "Trước" là giá trị lúc chưa chỉnh.

| Bị động | Lv5 | Trước | | Bị động | Lv5 | Trước |
|---|---|---|---|---|---|---|
| Ngũ Lôi Chính Pháp `loi.b` | +105% | +148% | | Bất Hoại Thể `the.a` | +50% | |
| Phân Quang Kiếm `kiem.b` | ~+97% | +161% | | Lôi Điện Hộ Thể `loi.ho_the` | +48% | |
| Long Tượng Bát Nhã Công `the.long_tuong` | +82% | | | Bách Thảo Quyết `dan.bach_thao` | +47% | |
| Độc Cô Cửu Kiếm `kiem.doc_co` | ~+82% | +90% | | Bách Hoa Mê Hương `dan.hoa_huong` | +44% | |
| Canh Kim Thần Quang `hanh.kim` | +74% | | | Hồi Xuân Đan `dan.a` | +44% | |
| Tru Tiên Kiếm Ý `kiem.tru_tien` | +74% | | | Ất Mộc Trường Sinh `hanh.moc` | +42% | |
| Thanh Liên Kiếm Ca `kiem.thanh_lien` | +71% | +134% | | Mộc Linh Độc Đan `dan.doc_dan` | +38% | |
| Tử Tiêu Thần Lôi `loi.tu_tieu` | +67% | +107% | | Hộ Tâm Đan `dan.b` | +37% | +22% |
| Ly Hỏa Thần Công `hanh.hoa` | +64% | | | Hậu Thổ Bàn Thạch `hanh.tho` | +37% | |
| Nhất Kiếm Phá `kiem.a` | +62% | | | Kim Chung Tráo `the.b` | +36% | |
| Ngũ Lôi Oanh Đỉnh `loi.oanh_dinh` | +60% | +128% | | Định Thân Phù `loi.a` | +33% | |
| Dịch Cân Kinh `the.dich_can` | +57% | | | Dẫn Lôi Quyết `loi.dan_loi` | +33% | +18% |
| Thiết Bố Sam `the.thiet_bo` | +55% | | | Quý Thủy Huyền Băng `hanh.thuy` | +31% | +20% |
| Kim Cang Phục Ma Công `the.phuc_ma` | +51% | | | Cam Lộ Ngọc Dịch `dan.bo_de` | +31% | |
| | | | | Lăng Ba Vi Bộ `kiem.lang_ba` | +26% | +15% |

Bài học:
- Nguyên nhân chính khiến bị động lệch nhau là **công cộng mỗi cấp nhân 5 ở Lv5**, nặng nhất ở môn có công gốc thấp. Lôi phù sư công gốc 5: +4 công mỗi cấp nghĩa là Lv5 có công gấp 5 lần. Hiệu ứng diện rộng (nảy, lan, nổ, xuyên) đứng thứ hai.
- Lôi phù sư rất nhạy với công và máu: Tử Tiêu chỉ đổi +1 công mỗi cấp là kết quả nhảy từ +37% lên +107%.
- Thêm máu cho Lôi phù sư làm bị động **mạnh hơn** khi đo theo công yêu, vì Lôi phù sư là người chết trước.
- Bảng trên đo ở hệ số tu vi cũ. Hệ số mới làm giá trị tuyệt đối đổi theo; thứ hạng dự kiến không đổi nhiều. Nên đo lại khi chỉnh bị động lần sau.

## 6. Công cụ

| Lệnh (`godot --headless --path godot -s res://tests/…`) | Dùng để |
|---|---|
| `balance.gd` | Tỉ lệ thắng, hợp/ván, tu vi max, Kết Đan, đợt TB, thua/ván cho từng dòng `VARIANTS` (300 ván mỗi dòng, vài phút). Dòng "Mặc định" phải khớp giá trị trong code. |
| `tree_ablation.gd` | Cây đầy bỏ lần lượt từng nút, xem nút nào kéo tỉ lệ thắng lên nhiều nhất. Phải đo ở sức yêu làm cây đầy còn ~50–70%, nếu không thì bão hoà. |
| `passive_power.gd` | Sức mạnh từng bị động ở Lv1/3/5 (mục 5) |
| `sim_test.gd`, `passive_test.gd`, `ui_test.gd`, `fx_test.gd`, `audio_test.gd` | Phải 0 FAIL sau mọi thay đổi |

Quy trình chuẩn nằm ở skill `.claude/skills/balancing-van-kiep`:
1. Đo mốc trước khi đổi.
2. Mỗi lần đo chỉ đổi một thứ.
3. Khoảng cách trống/đầy là việc của cây kĩ năng (hiện do ticket khác làm, không sửa ở đây); dịch mức chung bằng kinh tế trước, sức yêu sau.
4. Dò thô với N = 100, chốt bằng N = 300.
5. Test nào phụ thuộc sức đội thì ghim núm cục bộ trong test (đặt rồi trả lại), không nới điều kiện. Ví dụ test "Thắng trận không mất máu" ghim `PTS_BONUS = 1.0`.

## 7. Lịch sử

| Ngày | Thay đổi | Cây trống | Cây đầy |
|---|---|---|---|
| (bản 6 đợt) | Kinh tế mới, yêu ×3,5 / ×1; cố ý dễ cho demo | ~85% | ~99,7% |
| 2026-12-03 | 30 đợt, thưởng 15 + 4 × đợt, `wave_scale` 0,08 / 0,05 | 87,3% | 99,0% |
| 2026-12-04 | Bộ kĩ năng nữ Đan sư (Đan Lô, độc, mê hương, miễn sát thương sau hồi sinh) | 88,3% | 99,0% |
| 2026-12-04 | Cân bằng bị động Lv5: giảm 6 bị động, tăng 4 (mục 5) | 87,3% | 99,0% |
| 2026-12-04 | Tối đa 5 bị động mỗi đệ tử, bảng giữ/thay (cuối ván từ ~11 bị động xuống 5) | 87,3% | 99,0% |
| 2026-12-04 | **Hãm hợp thành:** hệ số tu vi 1,0 → 0,25, hãm 10% sau Kết Đan (đệ tử mạnh nhất từ ×~120 xuống ×~4,5) | **56,7%** | **95,7%** |
| 2026-12-04 | Vòng Bát Quái: trung cung không ra Tạp khí (trúng ≥1 đường ~21% → ~23,8%), linh căn theo viền (vẫn đều 20%/hành), xoay vòng 45° thay xoay cột (bot không dùng) | 60,7% (đợt TB 19,4) | 96,3% |

### Thử nghiệm hãm hợp thành (N = 100)

| Phương án | Cây trống (đợt TB) | Cây đầy | Hệ số đệ tử mạnh nhất |
|---|---|---|---|
| Hiện trạng cũ (1,0, không hãm) | 85% (26,0) | 98% | ×120 |
| Chỉ hãm sau Kết Đan 25% / 10% / trần cứng | 85% (26,0) | 97–98% | ×37 / ×21 / ×10 |
| 0,5 + hãm 10% | 75% (23,3) | 96% | |
| 0,35 + hãm 10% | 68% (21,4) | 96% | |
| **0,25 + hãm 10% (chốt)** | **59% (18,9)** | **95%** | ×~4,5 |
| 0,15 + hãm 10% | 46% (15,8) | 87% | |

Hãm riêng sau Kết Đan không làm đổi tỉ lệ thắng, vì bot thua ở các đợt đầu khi chưa có ai lên Kết Đan. Muốn ván khó hơn thì phải giảm cả tốc độ tăng sức ở Luyện Khí.

### Những hướng đã thử trước đây (bản 6 đợt)

- Chỉ tăng sức yêu thì không đạt được cả hai mục tiêu: ×10 / ×6 cho ra 23% / 98%.
- Đã giảm 4 nút tài nguyên của cây kĩ năng (Song Tu, Đại Diễn, Thanh Mộc Hộ Mạch, Địa Mạch, Hộ Sơn Trận) theo `tree_ablation.gd`. Ở mức dễ khi đó cả hai phương án đều bão hoà nên chưa thấy khác biệt.
