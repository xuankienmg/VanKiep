# Cân bằng Cultivation Slots

Cập nhật: 2026-12-22 (mốc hiện hành ở cuối mục lịch sử; bảng mục 2 là mốc 2026-12-05). Tài liệu này ghi trạng thái cân bằng hiện hành, các núm chỉnh, công cụ đo và lịch sử các lần chỉnh. Khi số trong đây lệch với code, code (và `tests/sim_test.gd`) là luật hiện hành.

## 1. Mục tiêu

| Chỉ số (bot, `balance.gd`, N = 300) | Mục tiêu dài hạn | Chấp nhận |
|---|---|---|
| Thắng ván, cây kĩ năng trống | ~0% (đổi 2026-12-24, trước là ~20%) | 0–5% |
| Thắng ván, cây kĩ năng đầy | ~60% | 55–65% |

Hai con số là **hai ràng buộc riêng**:
- Khoảng cách giữa cây trống và cây đầy (~60 điểm) do **cây kĩ năng** quyết định.
- Mức chung do **kinh tế** và **sức yêu** quyết định.

Bản demo hiện cố ý để dễ hơn mục tiêu; người dùng đã chấp nhận điều này.

## 2. Trạng thái hiện tại

Chốt 2026-12-05 (sau cây truyền thừa v3, luật bị động kế thừa, yêu đông dần theo đợt); đo lại 2026-12-06 sau khi trung cung ra lại Tạp khí. Số từ `balance.gd`, N = 300.

| Phương án | Thắng | Hợp/ván | Đợt TB | Thua/ván |
|---|---|---|---|---|
| **Mặc định (yêu ×3,25 / ×1, số yêu +12%/đợt), cây trống** | **17,3%** | 34,0 | 10,6 | 1,89 |
| **Mặc định, cây đầy** | **61,0%** | 132,5 | 26,7 | 0,45 |
| Yêu ×3 / ×1, cây trống | 21,0% | 35,7 | 11,0 | 1,93 |
| Yêu ×3 / ×1, cây đầy | 63,0% | 134,0 | 26,9 | 0,42 |
| Yêu ×3,5 / ×1, cây trống | 16,3% | 31,3 | 10,0 | 1,92 |
| Yêu ×3,5 / ×1, cây đầy | 60,0% | 131,8 | 26,6 | 0,51 |

Đánh giá:
- **Đạt cả hai mục tiêu lúc đó** (15–25% / 55–65%), khoảng cách trống/đầy 42 điểm.
- Cây trống thua sớm: đợt TB ~11, phần lớn ván không qua boss đầu (đợt 10). Nếu chơi thử thấy đầu ván quá gắt, núm đầu tiên nên xét là kinh tế đầu ván hoặc `ENEMY_HP_MULT`, không phải số yêu (số yêu không đổi ở đợt 1).
- Cây kĩ năng (`data/skill_tree.json`) không sửa trong đợt này.

## Ngã rẽ đợt 3–9 (chưa đo, 2026-12-24)

Mỗi ván đi 1 trong 2 đường ở đợt 3–5 và 1 trong 2 ở đợt 6–9, thắng đợt cuối chặng thì có thưởng. Các tỉ lệ thắng trong tài liệu này đo **trước** khi có ngã rẽ. Khi đo, đặt `Bot.ROUTE_PICK` = `[0, 0]`, `[1, 0]`, `[0, 1]`, `[1, 1]` và so tỉ lệ qua đợt 10, linh mạch còn lại; đối chứng là `Game.ROUTES_ON = false`.

Tổng máu gốc / số yêu, yêu triều 1,0, chưa nhân `wave_scale` và `ENEMY_HP_MULT`:

| Đợt | Hiện tại | Đường thứ nhất | Đường thứ hai |
|---|---|---|---|
| 3 | 113 / 8 | Phong Lâm 107 / 8 | Thạch Cốc 112 / 4 |
| 4 | 148 / 10 | 141 / 12 | 144 / 6 |
| 5 | 189 / 10 | 172 / 13 | 192 / 7 |
| 6 | 176 / 13 | Hắc Nha Lĩnh 168 / 14 | U Minh Đàm 172 / 6 |
| 7 | 336 / 11 | 318 / 22 | 324 / 9 |
| 8 | 290 / 18 | 288 / 22 | 292 / 7 |
| 9 | 334 / 22 | 332 / 21 | 345 / 8 |

## 3. Núm chỉnh

Tất cả là `static var`, nên test và bot đổi được. Giá trị dưới đây là mặc định hiện hành.

| Núm | Giá trị | Ý nghĩa |
|---|---|---|
| `Game.PTS_BONUS` | 0,25 | Mỗi tu vi thêm cộng 25% máu/công/hồi máu, mọi cảnh giới (bỏ hãm `PTS_SOFT*` 2026-12-24; trước 2026-12-04 là 1,0) |
| `Game.MAX_PASSIVES` | 5 | Số bị động tối đa mỗi đệ tử; dư thì hiện bảng giữ/thay |
| `Game.MAX_UNITS_BASE` / `MAX_UNITS_CAP` | 7 / 10 | Giới hạn đệ tử vào trận: 7 cố định cả ván, + 3 nút cây (+1 mỗi nút) → tối đa 10; vượt thì phải hợp/tán (bot: `fit_cap`). Thêm 2026-12-07; bỏ +1 mỗi 6 đợt 2026-12-11, chưa đo lại |
| `Game.TRUC_CO_PTS` / `KET_DAN_PTS` / `NGUYEN_ANH_PTS` / `VIEN_MAN_PTS` | 5 / 10 / 18 / 28 | Tu vi đủ để đột phá Trúc Cơ / Kết Đan / Nguyên Anh; 28 là trần |
| `Game.WAVE_REWARD_BASE` / `PER` | 15 / 4 | Thưởng đợt = 15 + 4 × đợt |
| `Game.LOSS_STREAK_BONUS` | [0, 5, 10] | Phụ thu khi thua liên tiếp |
| `Game.TAM_TAI_STONES` | 5 | |
| `Game.DISCARD_PER_PTS` | 2 | Linh thạch nhận lại khi phế bỏ, mỗi tu vi |
| `Battle.ENEMY_HP_MULT` / `DMG_MULT` | 3,25 / 1,0 | Hệ số máu / công yêu chung (trước 2026-12-05: 3,5) |
| `Battle.BOSS_HP_MULT` / `BOSS_DMG_MULT` | 2,0 / 1,5 | Hệ số riêng cho boss, nhân thêm sau hệ số chung (`Battle.enemy_stats`). Thêm 2026-12-07 vì boss không được nhân số lượng nên đợt boss nhẹ hơn đợt liền trước (đợt 20: 3 440 máu tổng vs đợt 19: 5 519). Chưa đo lại |
| `VK.HP_PER_WAVE` / `DMG_PER_WAVE` | 0,08 / 0,05 | Máu / công yêu tăng mỗi đợt (`VK.wave_scale`) |
| `VK.LATE_WAVE` / `LATE_HP` / `LATE_DMG` | 15 / 0,06 / 0,03 | **Tăng thêm cuối ván** (2026-12-11): sau đợt 15, mỗi đợt cộng thêm vào hệ số máu / công (đợt 30: máu ×4,22 thay ×3,32). Cây trống ít khi tới đợt 15 → núm đánh chủ yếu vào cây đầy. 0 = tắt |
| `VK.THI_BOOM` / `VK.VU_HEAL` | 2,0 / 0,12 | Loài mới (2026-12-11): Bạo Thi chết nổ 200% công (bán kính `THI_R` 1); Yêu Vu mỗi `VU_EVERY` 4 s hồi 12% máu tối đa cho yêu trong `VU_R` 2,5, không cộng dồn. Hắc Nha tầm 2,6 nhắm đệ tử ít máu tối đa nhất. Xuất hiện từ đợt 8 (Nha) / 13 (Thi) / 16 (Vu), thay một phần yêu cũ trong `VK.WAVES` |
| `Game.REWARD_SURGE_K` / `REWARD_MULT_MIN` / `MAX` | 1,0 / 0,7 / 1,15 | **Kinh tế co giãn** (2026-12-11): thưởng gốc (15 + 4 × đợt) × (1 − K × (surge − 1)), kẹp [0,7; 1,15], tính theo yêu triều lúc vào trận. Đội thắng dễ (surge 1,3) nhận ×0,7; đội chật vật (0,85) ×1,15. Cộng thêm từ Phường Thị / cây không bị co. K = 0 là tắt |
| `VK.COUNT_PER_WAVE` | 0,15 | Số yêu mỗi nhóm thường × (`COUNT_MULT` + 0,15 × (đợt − 1)), làm tròn; boss giữ 1 (`VK.group_count`). Đợt 10 ×2,35, đợt 30 ×5,35 (trước 2026-12-07: 0,12) |
| `Game.SURGE_STEP` / `SURGE_MIN` / `SURGE_MAX` | 0,05 / 0,85 / 1,3 | **Yêu triều cảm ứng** (`Game.surge`, thêm 2026-12-07): nhân số yêu thường (`VK.group_count`) và máu/công boss (`Battle.enemy_stats`). Sau mỗi đợt (`Game.update_surge`): thắng mà đội còn ≥ `SURGE_EASY` (0,7) máu → +1 nấc; thắng sát (< `SURGE_HARD` 0,3) → −1 nấc; thua → −2 nấc. `SURGE_STEP = 0` là tắt. Làm tỉ lệ thắng co về giữa — phải đo lại |
| `Battle.SPAWN_PACK` / `SPAWN_EVERY` | 3 / 1,5 s | Nhịp ra yêu: mỗi nhóm thả 3 con cùng lúc mỗi 1,5 s (trước 2026-12-07: 1 con mỗi 1 s) |
| `VK.COUNT_MULT` | 1,0 | Hệ số số yêu phẳng (mọi đợt). **Đừng tăng**: thua mất 1 máu mỗi yêu còn sống, ×1,25 đã làm một lần thua ở đợt 3–4 là hết ván (cây trống 5%) |

Hằng (không phải núm):
- Khởi đầu 50 linh thạch, 10 linh mạch.
- Giá chiêu mộ = 10 + 5 × số lần quay đã trả phí trong đợt; reset về 10 mỗi đợt.
- Một ván có `Game.WAVE_COUNT` = 30 đợt; boss ở đợt 10/20/30.

**Giới hạn cứng:** `ENEMY_HP_MULT` không quá ~6, `ENEMY_DMG_MULT` không quá ~2. Vượt mức này trận đấu thành đua chỉ số. Thưởng đợt 1 phải ≥ 10; thưởng đợt 5 phải ≥ 2,5 × thưởng đợt 1.

## 4. Hệ số tu vi (hợp thành)

```
hệ số = 1 + PTS_BONUS × (tu vi − 1)
```

Máu, công và hồi máu của Đan sư đều nhân hệ số này. Máu nhân thêm × 1,25 từ Kết Đan trở lên. Các hiệu ứng có giá trị cố định (độc, khiên, đòn chủ động) cũng nhân theo `pm` (hệ số tu vi của đệ tử trong trận).

| Tu vi | Hệ số | Hệ số trước 2026-12-24 (hãm sau 11, trần 15) |
|---|---|---|
| 5 (đủ lên Trúc Cơ) | ×2 | ×2 |
| 10 (đủ lên Kết Đan) | ×3,25 | ×3,25 |
| 15 | ×4,5 | ×3,6 (trần cũ) |
| 18 (đủ lên Nguyên Anh) | ×5,25 | – |
| 28 (trần) | ×7,75 | – |

Ở Luyện Khí đệ tử vẫn mạnh lên khá nhanh, chủ yếu vì **hợp cùng môn nâng mọi bị động lên +1 cấp**. Đến tu vi 5, bị động gốc đã Lv5. Nếu sau khi chơi thử vẫn thấy quá mạnh, núm kế tiếp nên xét là chỉ số bị động cộng mỗi cấp (`VK.PASSIVES[*].stats`).

Từ 2026-12-11 (spec `docs/superpowers/specs/2026-12-11-hop-thanh-binh-canh-design.md`): hợp cùng môn chỉ nâng bị động **cả hai cùng có** (max cấp + 1), kết quả giữ phẩm/linh căn cao hơn, và có bình cảnh (`Game.MERGE_MIN_TRUC_CO` = 3, `MERGE_MIN_KET_DAN` = 6). Bị động lên cấp chậm hơn → tỉ lệ thắng bot dự kiến giảm; **chưa đo lại**.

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
| 2026-12-05 | Đo lại sau khi gộp cây truyền thừa v3 (79 nút) | 60,7% | 99,7% |
| 2026-12-05 | **Bị động kế thừa từ môn khác: có hiệu ứng, không cộng chỉ số** (trước: chỉ cộng chỉ số, không hiệu ứng) | 36,3% | 88,3% |
| 2026-12-05 | **Chốt:** yêu ×3,25 / ×1, số yêu +12%/đợt (`COUNT_PER_WAVE`) | **19,0%** | **61,3%** |
| 2026-12-06 | Trung cung ra lại Tạp khí (bỏ luật 2026-12-04); Định Quẻ không giữ được Tạp khí (bot không dùng). Chưa chỉnh núm | **17,3%** | **61,0%** |
| 2026-12-07 | Vòng Bát Quái 12 đường: thêm 4 cung tròn quanh ô góc (mọi bộ ba cung liền trên vòng đều trúng). Chưa chỉnh núm (có phẩm) | 27,3% | 64,3% |
| 2026-12-07 | Boss mạnh hơn: máu ×2, công ×1,5 (`BOSS_HP_MULT/DMG_MULT`). Boss đợt 10/20/30: 1 788 / 3 604 / 7 768 máu, công 22 / 26 / 59. Chưa đo | – | – |
| 2026-12-07 | Yêu đông hơn: `COUNT_PER_WAVE` 0,12 → 0,15 (đợt 10/20/30: 15 / 24 / 54 yêu, đợt 29: 89); ra theo bầy 3 con mỗi 1,5 s thay 1 con mỗi giây. Chưa đo | – | – |
| 2026-12-07 | Yêu triều cảm ứng (`Game.surge` ×0,85–×1,3, ±0,05 theo kết quả đợt trước; nhân số yêu thường và sức boss). Đo gộp 3 thay đổi trên (boss ×2/×1,5, số yêu +15%/đợt + ra theo bầy, cảm ứng), N = 300, có phẩm. Tắt phẩm: 6,0% / 33,3%. Lưu ý: đo trên cây làm việc lúc 16:44, trong khi một nhánh khác đang sửa chỉ số môn phái/bị động chưa commit | 14,7% | 56,7% |
| 2026-12-07 | Hồi máu Đan sư: hồi chiêu nền `Battle.HEAL_CD` 1 s → 2 s. Đo HEAL_CD 1 và 2 (`VK_HEAL_CD=1.0`), N = 300: **trùng khít từng số** (tắt phẩm 14,0% / 49,0%; có phẩm 32,7% / 66,0%) — bot dồn đội về ~1 đệ tử nên Đan sư không có đồng đội để hồi (chỉ lò đan chạy). Bot không đo được thay đổi hồi máu | 32,7% | 66,0% |
| 2026-12-11 | **Hợp thành:** bị động cùng môn chỉ lên cấp khi trùng, giữ phẩm/linh căn cao hơn, bình cảnh Trúc Cơ ≥ 3 / Kết Đan ≥ 6 (`MERGE_MIN_*`). Chưa đo | – | – |
| 2026-12-11 | **Bảng đợt mới + pha ra trận:** nhóm có pha 0/1 (pha 1 ra sau khi pha 0 ra hết + `Battle.PHASE_GAP` 2 s); 3 chương dạy loài mới sớm hơn (Hắc Nha 6, Bạo Thi 12, Yêu Vu 14), đợt đơn hành 9 Kim / 15 Hỏa / 24 Thủy, hộ vệ boss đổi (đợt 10: 3 lang + 3 hồ thay 6 lang; Yêu Vu không đi cùng boss). Tổng số yêu gốc mỗi đợt lệch ±1–2. Dò N = 100, có phẩm, **gộp chung với thay đổi hợp thành ở dòng trên** (chưa tách): hợp/ván 34,9 / 128,1 (trước 53,3 / 143,8), đợt TB 11,4 / 25,0, thua/ván 1,97 / 0,64 | 10,0% | 47,0% |
| 2026-12-11 | Yêu mạnh hơn nhẹ: `ENEMY_HP_MULT` 4,0 → 4,2, `ENEMY_DMG_MULT` 1,2 → 1,26 (+5%) theo yêu cầu, trên mốc 10,0% / 47,0% ở dòng trên. Chưa đo | – | – |
| 2026-12-11 | Máu gốc yêu thường: Yêu lang 14 → 16 (+14%), Phong hồ 10 → 13 (+30%, kéo theo hồ con của Hồ Vương), Thạch quy 30 → 32 (+7%). Chưa đo | – | – |
| 2026-12-11 | Cửu Vĩ Hiệu Lệnh: hồ con từ 50% lên **100%** chỉ số Phong Hồ cùng đợt (`Battle.SUMMON_MULT` 0,5 → 1,0; cả tốc chạy, tốc đánh, tầm). Chưa đo | – | – |
| 2026-12-11 | Dò N = 100, có phẩm, sau 3 lần tăng yêu ở trên (×4,2/×1,26, máu gốc lang/hồ/quy, hồ con 100%). **Giữa hai lần dò, một nhánh làm song song đổi `game.gd`** (giới hạn đệ tử cố định 7, tối đa 10, bỏ +1 mỗi 6 đợt; `fit_cap_plan` theo bình cảnh) và thêm nút `tm.khai_son_3` → không so được với 10,0% / 47,0%. Hợp/ván 71,8 / 148,3, tu vi max 28,9 / 59,1, đợt TB 20,9 / 30,0, thua/ván 1,69 / 0,00. Cây đầy bão hoà | 66,0% | 100% |
| 2026-12-11 | **Mốc N = 300, cả 4 dòng** (cùng trạng thái dòng trên, trước khi `passive_fx.gd` của nhánh song song đổi lúc 16:06). Nền tắt phẩm: 49,3% / 100% (hợp/ván 57,6 / 149,4, Kết Đan 50,7% / 100%). Có phẩm: hợp/ván 71,0 / 149,4, đợt TB 20,5 / 30,0, thua/ván 1,57 / 0,00, Kết Đan 64,3% / 100%. Cây trống: mọi bị động Trúc Cơ đều thắng ~100% → hễ có Trúc Cơ là thắng ván; chỉ đầu ván còn lọc. Chỉ Ngoại/Nội môn đợt 1–5: 40,6% | 64,3% | 100% |
| 2026-12-11 | **Chỉ hợp cùng môn**; giới hạn đệ tử 7 cố định (bỏ +1 mỗi 6 đợt), cây thêm nút thứ 3 Thiên Môn Vạn Đệ (+1, 12 Đạo Vận) → tối đa 10 (`MAX_UNITS_CAP`). Chưa đo | – | – |
| 2026-12-21 | **Đo lại mốc N = 300** (main `3c342d2`, chưa đổi núm) sau đột phá bằng đan (mốc 5/10/15, trần tu vi 15), thẻ đột phá, tuyệt kĩ chủ động, thần thông Kết Đan, Đại Thành, bàn chiêu mộ mới. Bot: `BOON_PICK` first, `ULT_PICK` 0. Nền tắt phẩm 0,0% / 0,7%. Có phẩm: hợp/ván 49,2 / 81,3 (trước 65,1 / 148,2), tu vi max 13,2 / 15,0, Kết Đan 82% / 100%, đợt TB 17,6 / 27,6, thua/ván 2,04 / 0,74. Phẩm đợt 1–5 không còn tạo khác biệt (cây đầy: Thiên kiêu 15,9% / Chân truyền 14,9% / Ngoại–Nội 16,3%). Nghi chính: trần tu vi 15 (hệ số ×3,6) trong khi yêu đợt 10→30 máu ×6,6 / công ×4,4 (`LATE_*` 0,4 / 0,2) | **0,0%** | **15,7%** |
| 2026-12-21 | **Truy nguyên** (dò N = 60, hai dòng có phẩm, chạy `balance.gd` trên worktree từng commit): ngay trước `53c67fe` 15,0% / 96,7% → **`53c67fe` "bị động: bỏ công/máu phẳng" (2026-12-14) 0,0% / 0,0%** → 12-15 (thêm tuyệt kĩ) 0,0% / 5,0% → 12-16 (đột phá bằng đan, Boon) 0,0% / 15,0% → main 0,0% / 20,0%. Bị động cũ cộng chỉ số × cấp (vd Thể tu 3 bị động Luyện Khí Lv5: +240 máu / +10 công trên gốc 48 / 3,5; Kiếm tu +30 công trên gốc 9) → bỏ đi làm đệ tử yếu ~3–6 lần, chưa bù. Bot: đợt 1 thua ~84% kể cả không mua gì (quay trúng 38%, ~1,3 đệ tử), có từ trước 12-15 — không phải nguyên nhân; bot còn mua bùa trước khi có người, không làm mới kệ để tìm đan đột phá (cuối ván 3–4 người/đợt kẹt Viên Mãn) | – | – |
| 2026-12-21 | **Sửa bot theo tính năng mới** (`tests/bot.gd`): Cải Mệnh / Cải vận khi quay trượt, mua đan đột phá trước chiêu mộ và làm mới kệ khi thiếu, đội < 3 người không mua bùa. Dò N = 60, có phẩm: hợp/ván 60,9 / 107,6 (bot cũ 46,8 / 77,6), đợt TB 19,4 / 29,3 (17,1 / 27,0), thua/ván 1,60 / 0,18 (2,17 / 0,73). Bot mới đo ra cao hơn bot cũ; nguyên nhân chính vẫn là `53c67fe` | 0,0% | 30,0% |
| 2026-12-21 | **Bị đánh giảm hồi tuyệt kĩ** (chưa đo): luật chung `Battle.HURT_CDR` 4 — mất 10% máu → −0,4 s hồi tuyệt kĩ (sàn `TK_CD_FLOOR`), cộng với Hộ Pháp Kim Thân. Đệ tử đứng trước ra chiêu dày hơn → **cần đo lại** | – | – |
| 2026-12-21 | **Kĩ năng không còn cấp riêng** (chưa đo)
: bậc bị động / tuyệt kĩ theo cảnh giới — Luyện Khí = Lv3 cũ, Trúc Cơ = Lv4, Kết Đan = Lv5 (`VK.SKILL_BASE_LV` 3); hợp thành không còn tăng cấp; bỏ Đại Thành ×1,25 và `LV_CAP`; Thăng Cấp = +1 bậc tuyệt kĩ, một lần (trần bậc 6). Đệ tử mới mạnh hơn trước (bị động Lv1 → Lv3, tuyệt kĩ ×1,0 → ×1,4), stats bị động (heal, aspd_pct) × bậc → **cần đo lại `balance.gd`** | – | – |
| 2026-12-21 | **Chỉ số gốc 7 môn máu/công +20%**
 (`VK.SECT`), yêu `ENEMY_HP_MULT` 4,2 → 3,8, `ENEMY_DMG_MULT` 1,26 → 1,15 (boss giữ hệ số riêng). Dò N = 60, có phẩm; gộp cả thay đổi làm song song: thứ tự ra yêu theo vai trò + trần `KEEP_GAP_STEP`/`SEP_STEP` (mục dưới). Hợp/ván 93,9 / 112,9, đợt TB **27,2 / 30,0**, thua/ván 1,17 / 0,47. Cây trống phần lớn tới đợt 30 rồi thua — **đợt 30 (Huyền Quy, yêu ×11,3 máu / ×6,45 công) là bức tường**, núm kế tiếp nên đánh vào cuối ván (`LATE_*`, boss), không phải sức chung | 0,0% | 33,3% |
| 2026-12-24 | **Nguyên Anh, bỏ thần thông** (đo ở dòng dưới): mốc 5/10/18, trần tu vi 15 → 28, bỏ hãm (`PTS_SOFT*`), 3 ô tăng lực, bậc tuyệt kĩ tối đa 7, bỏ mọi thần thông Kết Đan. Cuối ván mạnh hơn nhiều nếu đội gom đủ tu vi (×7,75 so với ×3,6), giữa ván yếu đi vì mất thần thông | – | – |
| 2026-12-24 | **Dò N = 60** (seed 1–60, nhánh `feat/nguyen-anh`, chưa đổi núm). Nền tắt phẩm 5,0% / 50,0%. Có phẩm (cây trống / đầy): hợp/ván 53,7 / 62,8, tu vi max 23,6 / 25,7, có người Nguyên Anh lúc hết ván 80% / 82%, đợt TB 24,4 / 29,5, thua/ván 1,52 / 0,75. Cây đầy đúng mục tiêu; cây trống cao gấp đôi mục tiêu (sai số khoảng ±12 điểm). Ván thua có phẩm, cây trống: 5 ở đợt 10, 10 ở đợt 20, 13 ở đợt 30; cây đầy 19/22 ván thua ở đợt 30. Mốc cũ 7,3% / 59,3% đo trước cả vài thay đổi khác (boss kháng hiệu ứng, công yêu ×1,2, Huyết Lang Quang rộng hơn…) nên chênh lệch không chỉ do Nguyên Anh | 40,0% | 63,3% |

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

### Dò cân bằng sau cây v3 (2026-12-05)

Đo cây v3 trước khi gộp hãm hợp thành / trần bị động (2026-12-04): cây trống 87,3%, cây đầy 100%; cây đầy còn thắng 64% ở yêu ×200 / ×30 (bỏ nhánh Hộ Sơn → 16%, Tông Môn → 18%, Thiên Cơ → 26%).

Trước khi đổi luật bị động (N = 300 trừ khi ghi khác):
- Cây đầy 100% ngay cả ở trần cứng yêu ×6 / ×2; phải ×15–20 / ×4–5 mới xuống ~30–65% → khoảng cách không sửa được bằng sức yêu/kinh tế.
- Chỉ kinh tế + sức yêu: ×6 / ×1,5, thưởng 10 + 3 → 21,7% / 98,7%; ×6 / ×2, 12 + 3 → 19,3% / 98,7%.
- Tăng `HP_PER_WAVE`/`DMG_PER_WAVE` (0,12/0,08; 0,16/0,10) hầu như không đổi cây trống (bot thua ở đợt đầu).
- Số yêu phẳng ×1,25–×2 (N = 100): cây trống 2–8% bất kể máu yêu (một lần thua là hết 10 máu).
- Số yêu tăng theo đợt là núm đánh vào cuối ván, nơi chỉ cây đầy tới được: ×4 / ×1, 15 + 4, +15%/đợt → 22,3% / 70,3%.

Sau luật bị động kế thừa (mốc 36,3% / 88,3%): N = 100 với ×3,5 / ×1, 15 + 4 và số yêu +3% / +5% / +7% / +10% mỗi đợt → cây trống 33 / 28 / 25 / 18%, cây đầy 84 / 82 / 79 / 73%; chỉ giảm kinh tế (12 + 3, không thêm yêu) → 25% / 87%. Bảng N = 300 ở mục 2 là kết quả chốt.

### Phẩm chất đệ tử (2026-12-07, bàn 12 đường, N = 300)

Phẩm là phần thưởng may mắn, **không bù bằng sức yêu**: người dùng chọn giữ nguyên độ lệch do may mắn (không áp trần 28% / 70% như spec đề xuất ban đầu). Núm: `Game.Q_MULT = [1,0; 1,15; 1,35; 1,7]`, `Game.Q_WEIGHTS` = n3 70/24/5/1, n4 50/35/12/3, n5 30/42/22/6, n6–8 10/45/33/12, n9 Thiên kiêu 100%. Bot hợp thành vào đệ tử phẩm cao hơn (cùng phẩm thì tu vi cao hơn).

| Phương án | Thắng |
|---|---|
| Nền (tắt phẩm), cây trống | 24,3% |
| Nền (tắt phẩm), cây đầy | 64,3% |
| Có phẩm, cây trống | 32,3% |
| Có phẩm, cây đầy | chưa đo (dừng giữa chừng) |

Theo phẩm cao nhất chiêu mộ ở đợt 1–5 (có phẩm, cây trống): Thiên kiêu 55 ván thắng 70,9%; Chân truyền 112 ván 37,5%; chỉ Ngoại/Nội môn 133 ván 12,0%. Mốc nền 24,3% / 64,3% cao hơn số 17,3% / 61,0% trước đó là do bàn đổi sang 12 đường, không do phẩm.

### Tăng sức mạnh Chân truyền / Thiên kiêu (2026-12-07, N = 300)

Người dùng muốn Chân truyền / Thiên kiêu có kĩ năng mạnh hơn và chỉ số nhỉnh hơn. Núm mới / đổi:
- `Game.Q_MULT` (công/máu/hồi) `[1,0; 1,15; 1,35; 1,7]` → `[1,0; 1,15; 1,45; 1,9]`.
- `Game.Q_ASPD` (mới) `[1,0; 1,05; 1,1; 1,2]` — hệ số tốc đánh.
- `Game.Q_RANGE` (mới) `[0; 0; 0,25; 0,5]` — tầm cộng thêm (ô).
- `Passives.Q_SKILL` (mới) `[1,0; 1,0; 1,2; 1,4]` — nhân trường sức mạnh chính (PRIMARY, thorns pct/flat, slow_override amt) của mọi bị động sau khi tính cấp; xác suất ≤ 100%, làm chậm ≤ 90%. Hộ Tâm Đan (số người hồi, số nguyên) không đổi.

| Phương án | Trước | Chỉ số + bị động | + tốc đánh + tầm (chốt) |
|---|---|---|---|
| Nền (tắt phẩm), cây trống | 14,0% | 14,0% | 14,0% |
| Nền (tắt phẩm), cây đầy | 49,0% | 49,0% | 49,0% |
| Có phẩm, cây trống | 32,7% | 39,0% | **41,0%** |
| Có phẩm, cây đầy | 66,0% | 70,0% | **70,7%** |

Theo phẩm cao nhất ở đợt 1–5 (cây trống, trước → chốt): Thiên kiêu 55,7% → 59,0%; Chân truyền 32,5% → 48,4%; chỉ Ngoại/Nội môn 21,0% → 23,9%. Chưa bù bằng sức yêu (cả hai đều trên mục tiêu ~20% / ~60%).

Bù lại bằng **giảm tỉ lệ ra Chân truyền / Thiên kiêu** (người dùng chọn, không đụng sức yêu): nhân trọng số hai phẩm này với f, phần bớt dồn về Ngoại môn hoặc Nội môn. Dò N = 100 (dồn Nội môn): f 1,0 → 39% / 76%; 0,75 → 35% / 75%; 0,6 → 33% / 71%; 0,5 → 32% / 71%; 0,4 → 33% / 72%. N = 300:

| f | Dồn về | Cây trống | Cây đầy |
|---|---|---|---|
| 1,0 (trước khi giảm) | — | 41,0% | 70,7% |
| 0,6 | Nội môn | 37,7% | 70,7% |
| 0,5 | Nội môn | 35,3% | 70,0% |
| **0,5 (chốt)** | **Ngoại môn** | **34,3%** | **70,3%** |

Chốt f = 0,5 dồn về Ngoại môn (tỉ lệ Nội môn giữ nguyên): `Game.Q_WEIGHTS` thang ×10 = n3 730/240/25/5, n4 575/350/60/15, n5 440/420/110/30, n6–8 325/450/165/60, n9 Thiên kiêu 100%. Bảng chốt bằng `balance.gd` (N = 300, cùng trọng số; lệch vài điểm so với dòng dò ở trên do sai số):

| Phương án | Thắng | Hợp/ván | Thua/ván |
|---|---|---|---|
| Có phẩm, cây trống | **34,7%** | 79,0 | 1,55 |
| Có phẩm, cây đầy | **67,7%** | 178,1 | 0,24 |

Theo phẩm cao nhất ở đợt 1–5 (cây trống): Thiên kiêu 53 ván thắng 79,2%; Chân truyền 76 ván 39,5%; chỉ Ngoại/Nội môn 171 ván 18,7%. Cây trống về gần mốc trước khi tăng sức mạnh (32,7%); cây đầy ~68–70% (mốc cũ 66%) — giảm tỉ lệ phẩm thêm không kéo xuống rõ, muốn hạ phải chỉnh cây/kinh tế.

### Tăng độ khó sau bộ 3 chiêu boss (2026-12-08, dò N = 100 — chưa chốt)

Nhánh `feat/hop-thanh-trang-thai-yeu` đổi luật trận: mỗi boss 3 chiêu (Huyết Trảo / Vĩ Phong Quét / Địa Chấn tụ lực 0,7 s trúng cả sân phía trước; chiêu ≤ 50% máu: Huyết Lang Quang, Cửu Vĩ Hiệu Lệnh hú 0,7 s rồi 9 hồ con từ cuối sân, Huyền Giáp hồi 10 s), bỏ Cuồng hoá, yêu giữ khoảng với đệ tử (`UNIT_GAP`, boss có `gap`/`body`). Người dùng yêu cầu tăng độ khó cả yêu thường và boss, đo nhanh N = 100:

- `Battle.ENEMY_HP_MULT` 3,25 → 3,6; `ENEMY_DMG_MULT` 1,0 → 1,1; `BOSS_HP_MULT` 2,0 → 2,2; `BOSS_DMG_MULT` 1,5 → 1,65.

| Phương án | Mốc main (N = 300, luật cũ) | Sau (N = 100) | Hợp/ván | Đợt TB | Thua/ván |
|---|---|---|---|---|---|
| Nền (tắt phẩm), cây trống | 14,0% | 6,0% | 54,2 | 13,5 | 2,00 |
| Nền (tắt phẩm), cây đầy | 49,0% | 43,0% | 164,3 | 26,0 | 0,58 |
| Có phẩm, cây trống | 34,7% | **28,0%** | 66,2 | 15,6 | 1,74 |
| Có phẩm, cây đầy | 67,7% | **66,0%** | 175,7 | 27,4 | 0,35 |

Số "sau" gộp cả đổi luật boss lẫn 4 núm nên không tách được phần của từng thứ. N = 100 sai số ~±5 điểm; chưa đo N = 300 nên chưa cập nhật dòng trạng thái trong `CLAUDE.md`. Có phẩm vẫn trên mục tiêu ~20% / ~60%; khoảng cách cây trống–đầy 38 điểm (đúng ~40).

Bước 2 (người dùng: tăng tiếp): `ENEMY_HP_MULT` 3,6 → 4,0, `ENEMY_DMG_MULT` 1,1 → 1,2 (boss giữ ×2,2 / ×1,65). Dò N = 100 hai dòng có phẩm:

| Phương án | Bước 1 (3,6 / 1,1) | Bước 2 (4,0 / 1,2) | Hợp/ván | Đợt TB | Thua/ván |
|---|---|---|---|---|---|
| Có phẩm, cây trống | 28,0% | **22,0%** | 57,3 | 13,8 | 1,77 |
| Có phẩm, cây đầy | 66,0% | **66,0%** | 171,9 | 27,0 | 0,33 |

Cây trống về gần mục tiêu ~20%; cây đầy đứng yên 66% dù yêu mạnh thêm (đội cây đầy luôn lên Kết Đan, đợt TB ~27) → khoảng cách 44 điểm, lệch quá ~40: theo quy trình phải giảm cây kĩ năng, nhưng cây do ticket khác phụ trách nên chưa đụng. Theo phẩm cao nhất đợt 1–5 (cây trống): Thiên kiêu 57,1%, Chân truyền 28,0%, chỉ Ngoại/Nội môn 11,5%.

### Hướng 1 + 2 + 3: cuối ván, kinh tế co giãn, loài yêu mới (2026-12-11, dò N = 100 — chưa chốt)

Trên mốc bước 2 (yêu ×4,0 / ×1,2, boss ×2,2 / ×1,65), gộp cả ba thay đổi (mục 3: `LATE_*`, `THI_BOOM`/`VU_HEAL`, `REWARD_SURGE_K`). Hắc Nha / Bạo Thi / Yêu Vu thay một phần yêu cũ trong các đợt 8–30 (tổng số con mỗi đợt gần như giữ nguyên). `balance.gd` nhận thêm `VK_N=100` và `VK_ROWS=2,3` để dò nhanh.

| Phương án | Bước 2 | Sau (N = 100) | Hợp/ván | Đợt TB | Thua/ván |
|---|---|---|---|---|---|
| Có phẩm, cây trống | 22,0% | **20,0%** | 54,4 | 14,9 | 1,81 |
| Có phẩm, cây đầy | 66,0% | **63,0%** | 148,7 | 27,2 | 0,45 |

Cả hai về trong khoảng chấp nhận (15–25% / 55–65%), khoảng cách 43 điểm. Số gộp ba thay đổi nên chưa tách được phần của từng cái; sai số N = 100 ~±5 điểm. Theo phẩm (cây trống): Thiên kiêu 46,2%, Chân truyền 25,9%, chỉ Ngoại/Nội môn 11,7%. Chưa đo dòng tắt phẩm, chưa chốt bằng N = 300.

**Chốt N = 300 (2026-12-11)**, `balance.gd` cả 4 dòng:

| Phương án | Thắng | Hợp/ván | Kết Đan | Đợt TB | Thua/ván |
|---|---|---|---|---|---|
| Nền (tắt phẩm), cây trống | 1,3% | 34,4 | 52,3% | 10,9 | 2,01 |
| Nền (tắt phẩm), cây đầy | 11,7% | 126,2 | 100% | 23,7 | 1,21 |
| **Có phẩm, cây trống** | **20,7%** | 53,3 | 63,7% | 14,9 | 1,70 |
| **Có phẩm, cây đầy** | **59,3%** | 143,8 | 100% | 26,8 | 0,45 |

Có phẩm (luật hiện hành) đạt mục tiêu ~20% / ~60%, khoảng cách 39 điểm. Theo phẩm cao nhất đợt 1–5: cây trống Thiên kiêu 47,9% / Chân truyền 26,9% / chỉ Ngoại–Nội môn 10,3%; cây đầy 70,1% / 53,4% / 58,7%. Dòng tắt phẩm (chỉ để so sánh) rơi rất thấp (mốc main 14,0% / 49,0%): toàn Ngoại môn giờ gần như không thể thắng — nếu sau này giảm tỉ lệ phẩm thì phải giảm sức yêu theo.

### Dò làm khó hơn (2026-12-11, sau mốc 64,3% / 100%)

- **Bước 0 — bảng đợt cũ** (N = 100, có phẩm): 62,0% / 100% ≈ bảng mới 66,0% / 100% → bảng đợt mới không phải nguyên nhân game dễ.
- **Kết quả chia hai cực:** ván thua đều thua ở đợt 3–5; ván qua được thì thắng trọn 30 đợt với dư sức lớn. `LATE_WAVE` 10 / `LATE_HP` 0,10 / `LATE_DMG` 0,05 cho số **trùng khít** mốc (không ván nào đổi kết cục).
- Dò nhanh 40 seed (`LATE_DMG` = ½ `LATE_HP`, `LATE_WAVE` = 10), có phẩm, cây trống / cây đầy:

| LATE_HP | SURGE_MAX (bước) | Cây trống | Cây đầy |
|---|---|---|---|
| 0,25 | 1,3 (0,05) | 63% | 100% |
| 0,50 | 1,3 (0,05) | 33% | 98% |
| 0,80 | 1,3 (0,05) | 0% | 75% |
| 0,30 | 1,6 (0,08) | 40% | 100% |
| 0,40 | 1,6 (0,08) | 15% | 95% |
| 0,30 | 2,0 (0,08) | 10% | 93% |
| 0,40 | 2,0 (0,08) | 10% | 80% |

Tăng yêu cuối ván và yêu triều đều kéo cây trống xuống nhanh hơn cây đầy: khoảng cách giãn lên 70–85 điểm (mục tiêu ~40). Không tổ hợp núm yêu nào đạt cùng lúc ~20% / ~60% → khoảng cách là việc của cây kĩ năng (ticket khác) hoặc sức đội giữa ván, không phải sức yêu. Chưa chỉnh `SURGE_*`; `LATE_*` đang để 10 / 0,10 / 0,05 (không đổi tỉ lệ thắng).

**Chốt N = 300 (2026-12-11)** với `LATE_WAVE` 10 / `LATE_HP` 0,4 / `LATE_DMG` 0,2, `SURGE_MAX` 1,6 / `SURGE_STEP` 0,08:

| Phương án | Thắng | Hợp/ván | Tu vi max | Kết Đan | Đợt TB | Thua/ván |
|---|---|---|---|---|---|---|
| Nền (tắt phẩm), cây trống | 0,0% | 37,5 | 16,3 | 51,7% | 13,5 | 1,88 |
| Nền (tắt phẩm), cây đầy | 24,7% | 144,0 | 56,4 | 100% | 29,4 | 0,01 |
| **Có phẩm, cây trống** | **21,7%** | 65,1 | 26,4 | 65,7% | 19,7 | 1,61 |
| **Có phẩm, cây đầy** | **97,3%** | 148,2 | 57,6 | 100% | 30,0 | 0,00 |

Cây trống đạt mục tiêu (~20%); cây đầy vẫn quá dễ (mục tiêu ~60%), khoảng cách 76 điểm — việc của cây kĩ năng. Theo phẩm cao nhất đợt 1–5 (cây trống): Thiên kiêu 41,3% / Chân truyền 28,6% / chỉ Ngoại–Nội môn 12,3%.

### Thứ tự ra yêu theo vai trò (2026-12-21, chưa đo)

Đổi luật ra yêu (`Battle._build_queue`): trước mọi nhóm pha 0 cùng ra từ giây 0, hàng xoay đều; nay nhóm bắt đầu theo vai trò loài (`VK.ENEMY_ROLE`, `Battle.ROLE_DELAY`: khiên 0 / chủ lực 0,8 / Yêu Vu 1,5 / Bạo Thi 2 / nhanh + boss 2,5 / Hắc Nha 3 giây, dời để vai trò sớm nhất ra ở 0), Yêu Vu và boss đứng hàng giữa. Cùng đợt: `keep_gap` / `separate` có trần dịch chuyển mỗi bước (`KEEP_GAP_STEP` 0,3 / `SEP_STEP` 0,2) — hết lỗi boss bị đẩy xuyên hàng đệ tử. Dự kiến khó hơn; **chưa chạy `balance.gd`** — cần đo lại khi người dùng duyệt.

### Phường Thị v2 giai đoạn 1 (2026-12-21, chưa đo)

Phường Thị v2 giai đoạn 1: giá × k theo đợt, thuế sưu tầm 0,15, thương nhân mỗi 3 đợt, Quầy Đan 3 ô, 5 đan mới theo cảnh giới, bot để dành tiền chờ thương nhân. Chưa đo — cần chạy lại `balance.gd`.

2026-12-22: bỏ hệ số giá theo đợt (mọi món về giá gốc, chỉ cổ vật còn thuế sưu tầm); thương nhân chỉ bán cổ vật, Quầy Đan 10% ô ra cổ vật Phàm/Linh; Tuyển Tú thành cổ vật theo môn. Chưa đo. Thắng boss đợt 10/20 chọn 1 trong 3 cổ vật (thay quà miễn phí ở thương nhân).

### Mốc hiện hành (2026-12-22, đã được chấp nhận)

`main` f1b9089, không đổi núm: yêu ×3,8 / ×1,15, boss ×2,2 / ×1,65, `LATE_*` 10 / 0,4 / 0,2. Dùng `tests/bot.gd`, seed 1–300, chia seed chạy song song (cùng bot, núm và cách tính như `balance.gd`).

| Phương án (có phẩm) | Thắng | Hợp/ván | Tu vi max | Kết Đan | Đợt TB | Thua/ván |
|---|---|---|---|---|---|---|
| **Cây trống** | **7,3%** | 56,0 | 14,3 | 91,0% | 26,5 | 1,05 |
| **Cây đầy** | **59,3%** | 63,7 | 14,9 | 97,7% | 29,8 | 0,58 |

Người dùng chấp nhận mốc này dù cây trống dưới mục tiêu 15–25%. Ván thua dồn ở đợt 30: 204/278 (cây trống), 117/122 (cây đầy). Hai dòng tắt phẩm chưa đo.

**Ba nút mở môn làm bot yếu đi:** trên seed 1–100, cây đầy thắng 56%; bỏ `tm.mon_ngu_thu`, `tm.mon_tran`, `tm.mon_khoi_loi` thì thắng 92% và hợp/ván tăng từ ~64 lên 110. Khả năng cao do 7 môn làm loãng bàn chiêu mộ nên khó trúng và khó gom đồng môn. Bot không dùng Chủ Môn, Định Quẻ nên người chơi có thể bị ảnh hưởng ít hơn. Sửa chỗ này thì cây đầy sẽ dễ lên nhiều: phải đo lại.

**Sau mốc này (2026-12-22, chưa đo lại):** khoá nút Song Truyền (vốn không có tác dụng) và không bày / tặng Luyện Hư Đỉnh khi đã có Khí Vận Hanh Thông, trừ khi ghép được cặp với Bát Quái La Bàn (`Shop.relic_useful`). Cây trống không đổi; cây đầy có thể lệch nhẹ.

### Chỉ số bẩm sinh dao động (2026-12-23, không đổi núm)

Mỗi đệ tử rút riêng máu/công ±15%, tốc đánh ±10%, tầm ±0,3 ô (cận chiến ±0,1), `Game.STAT_ROLL`; hợp thành giữ của người nhận. Đo có phẩm, seed 1–300, cùng seed cho hai chế độ, mã `c16f46f` + thay đổi này:

| Phương án (có phẩm) | Thắng | Hợp/ván | Tu vi max | Kết Đan | Đợt TB | Thua/ván |
|---|---|---|---|---|---|---|
| Cây trống, `STAT_ROLL` tắt | 7,3% | 56,0 | 14,3 | 91,0% | 26,5 | 1,05 |
| **Cây trống, `STAT_ROLL` bật** | **9,7%** | 56,3 | 14,3 | 90,3% | 26,5 | 1,15 |
| Cây đầy, `STAT_ROLL` tắt | 63,0% | 63,4 | 14,9 | 99,0% | 29,8 | 0,60 |
| **Cây đầy, `STAT_ROLL` bật** | **61,3%** | 63,1 | 14,9 | 99,3% | 29,7 | 0,57 |

Chênh +2,4 / −1,7 điểm đều trong sai số (so cặp theo seed: p = 0,25 / 0,50). Bot không xét chỉ số bẩm sinh khi chọn người nhận (trung bình cuối ván ≈ gốc), nên phần lợi của người chơi biết chọn chưa được đo.

### Boss kháng 50% hiệu ứng xấu (2026-12-23, chưa đo)

`VK.BOSS_RESIST` = 0,5. Choáng và Nhuyễn Cân lên boss đã giảm nửa từ trước, giữ nguyên. Mới giảm nửa: chậm, độc, tăng sát thương nhận (Ấn Hồn, Kiếm Vực, Thực Cốt), Bách Hoa Mê Hương, thời gian khiêu khích. Boss khó hơn trước, nên đo lại `balance.gd`.

### Tăng nhẹ công yêu (2026-12-23, chưa đo)

`Battle.ENEMY_DMG_MULT` 1,15 → 1,2 (+4,3%) theo yêu cầu, áp cho cả yêu thường và boss (`BOSS_DMG_MULT` giữ ×1,65). Cộng dồn với thay đổi boss kháng hiệu ứng ở trên: cả hai đều làm game khó hơn, cần đo lại `balance.gd`.

### Hạ chỉ số cổ vật (2026-12-23, chưa đo)

Theo yêu cầu, giảm khoảng 20–50% các món cộng chỉ số, giữ thứ bậc theo phẩm (trước → sau):

- **Phàm khí:** Bích Tiêu Kiếm, Hỗn Thiên Nghi 20 → 10% tốc đánh; Bạch Ngọc Hồ 20 → 10% công; Kim Cang Xử, Trận Kỳ 25 → 12% máu; Ngọc Liên Đài 30 → 15% hồi; Lôi Ấn 1 → 0,5 ô; Thiết Giáp Phiến 8 → 5%; Phong Hành Ngọc 10 → 5%.
- **Linh khí:** Huyền Thiết Lệnh 10 → 8%; Thanh Mộc Tâm 15 → 10%; Ngũ Hành Châu 20 → 12%; Tịnh Tâm Hương 15 → 10%.
- **Bậc 2:** Bát Quái La Bàn 30 → 20%; Kết Đan Bảo Lục 20 → 12%; Thiên Lôi Chung 15 → 12%; Thiết Kỳ Lân 12 → 10%.
- **Bậc 3:** Thái Cực Đồ 20 → 15%; Cửu Thiên Tháp 25 → 20%.
- **Cộng hưởng:** `kiem_phong` 15 → 8%; `kim_than` 10 → 6%; `dan_dao` 15 → 10%; `thu_tran` 10 → 6%; `luan_chuyen` 15 → 8%.

Giá, món kinh tế khác và món có cơ chế riêng giữ nguyên.

### Giảm sát thương Lôi phù sư (2026-12-24, chưa đo tỉ lệ thắng)

Theo yêu cầu: `VK.LOI_SPLASH_PCT` 0,40 → 0,30; Lôi Trận 3,0 → 1,8 sát thương mỗi nhịp; Tịch Tà 12 → 10. Ngự Lôi, công, tốc đánh và làm chậm giữ nguyên.

Tỉ trọng sát thương của Lôi phù sư trong đội 7 người (mỗi môn một người, cùng tu vi, Ngoại môn, hành Thổ, không bị động; đợt 3–18, 21 trận mỗi phương án):

| Tuyệt kĩ | Trước | Sau |
|---|---|---|
| Lôi Trận | 38,1% | 31,6% |
| Ngự Lôi | 24,8% | 23,2% |
| Tịch Tà | 23,9% | 21,5% |

Đội yếu đi một chút nên cần đo lại `balance.gd`. Nếu Lôi Trận vẫn lấn át: mức 1,4 mỗi nhịp cho 28,7%. Trận sư cũng cao (19–25%), chưa chỉnh.

### Huyết Lang Quang rộng hơn (2026-12-24, chưa đo tỉ lệ thắng)

Theo yêu cầu: `Battle.BEAM_HALF` 0,6 → 0,9 (nửa bề rộng theo độ sâu; hình phóng cùng tỉ lệ). Giữ dưới 1,0 vì Lang Vương đứng độ sâu 1: từ 1,0 trở lên là trúng cả sân, không né được bằng xếp đội. Boss đợt 10 khó hơn, cần đo lại `balance.gd`.

### Tăng nhẹ máu yêu (2026-12-24)

Theo yêu cầu: `Battle.ENEMY_HP_MULT` 3,8 → 4,0 (khoảng +5% máu mọi yêu, gồm cả boss vì hệ số boss nhân chồng lên). Công yêu và hệ số riêng của boss giữ nguyên. `VARIANTS` trong `balance.gd` đổi theo.

Đo lại N = 60, seed 1–60 (cùng seed với mốc trước):

| Phương án | Thắng trước → sau | Hợp/ván | Đợt TB | Thua/ván |
|---|---|---|---|---|
| Nền tắt phẩm, cây trống | 5,0% → 5,0% | 38,6 | 18,2 | 1,93 |
| Nền tắt phẩm, cây đầy | 50,0% → 50,0% | 64,0 | 28,6 | 1,22 |
| Có phẩm, cây trống | 40,0% → 40,0% | 53,7 → 54,4 | 24,4 → 25,0 | 1,52 → 1,75 |
| Có phẩm, cây đầy | 63,3% → 65,0% | 62,8 → 63,3 | 29,5 → 29,5 | 0,75 → 0,70 |

+5% máu không đổi tỉ lệ thắng trong sai số (khoảng ±12 điểm). So mục tiêu mới ~0% / ~60%: cây đầy đạt, cây trống cao hơn 40 điểm; khoảng cách hiện 25 điểm, cần ~60.

### Yêu mới: Ảnh Báo, Chu Mẫu, U Minh Lộc (2026-12-24, chưa đo)

Thêm ba loài ép người chơi giữ hàng sau và giữa đội (luật và núm ở `scripts/yeu_skills.gd`): Ảnh Báo (máu 14) nhảy ra sau lưng người đứng sau cùng, cú vồ 150% công; Chu Mẫu (130) mỗi 6 s gọi 2 nhện con (máu 5) giữa đội, tối đa 4 con sống; U Minh Lộc (100) lập trận bán kính 1,8, tuyệt kĩ trong trận hồi chậm 40%. Chu Mẫu và U Minh Lộc khai `"fixed"`: số lượng không nhân theo đợt / yêu triều. Thua trận thì nhện con không trừ linh mạch.

Đổi 12 đợt trong `VK.WAVES`: 5, 7, 9, 11, 13, 16, 18, 21, 23, 25, 26, 28. Tổng máu gốc = máu gốc × số con sau `VK.group_count` (yêu triều 1,0; chưa nhân `wave_scale`, `ENEMY_HP_MULT`; chưa tính nhện con):

| Đợt | Trước | Sau | Đổi |
|---|---|---|---|
| 5 (dạy Ảnh Báo) | 174 | 189 | +9% |
| 7 (dạy U Minh Lộc) | 338 | 336 | −1% |
| 11 (dạy Chu Mẫu) | 452 | 446 | −1% |
| 18 | 385 | 461 | +20% |
| 28 (hai Chu Mẫu) | 865 | 945 | +9% |

Bảy đợt còn lại lệch từ −2% đến +5%. Máu gần như giữ nguyên nhưng chiêu mới đánh vào hàng sau và làm chậm tuyệt kĩ, dự kiến khó hơn từ đợt 5; **chưa chạy `balance.gd`** — cần đo lại khi người dùng duyệt.

### Bỏ ngũ hành (2026-12-24, chưa đo)

Bỏ hệ số khắc ×1,3 / ×0,8 ở cả hai chiều. Hiệu ứng dựa vào khắc chế đổi thành: Công Pháp Tinh Thông +2% sát thương cả đội, Phần Thiên nổ ở mỗi yêu thứ 4 bị hạ, Phá Thế Châu +12% (cặp cộng hưởng +8%) lên yêu trên 80% máu, Tứ Môn Trận và Thái Cực Đồ cần đủ 4 môn, Thiên Phú cho đệ tử đầu ít nhất Nội môn, Hoành Chuyển không ra Tạp khí, Tẩy Tủy rút lại chỉ số bẩm sinh. Số đo ở các mốc trước không còn so trực tiếp được; **chưa chạy `balance.gd`**.

### Thương nhân có thể vắng mặt (2026-12-24, chưa đo)

`Shop.MERCHANT_SKIP` = 0,3: ở mỗi đợt chia hết 3, thương nhân có 30% không ghé (trung bình 7/10 lần mỗi ván). Ít cơ hội mua cổ vật hơn nên dự kiến khó hơn; cần đo lại `balance.gd`.

### Dọn nhanh thì yêu sau ra sớm (2026-12-26, chưa đo)

`Battle.RUSH_GAP` = 0,5: sân sạch yêu mà còn yêu chờ thì dời cả hàng đợi lên, bầy kế ra sau 0,5 giây (boss chừa 1,5 giây); < 0 = tắt. Đo mẫu một ván mỗi mức: trước khi sửa, đội mạnh có 5–7 giây trống sân ở đợt 8 / 12, đội yếu 0 giây. Chỉ đội dọn nhanh gặp mật độ yêu cao hơn, dự kiến cây đầy khó lên nhẹ; cần đo lại `balance.gd`.

### Tăng máu gốc yêu +20% (2026-12-26, chưa đo)

Máu gốc mọi loài trong `VK.ENEMY` (cả boss) × 1,2, làm tròn 0,5: Yêu lang 16 → 19, Phong hồ 13 → 15,5, Thạch quy 32 → 38,5, Chu Mẫu 130 → 156, U Minh Lộc 100 → 120, Lang Vương 160 → 192, Hồ Vương 220 → 264, Huyền Quy 360 → 432… `ENEMY_HP_MULT` giữ ×4,0, tức tương đương khoảng ×4,8 theo máu gốc cũ. Dự kiến cả cây trống lẫn cây đầy đều khó hơn; cần đo lại `balance.gd`.
