# Kĩ năng mới: tình trạng hiệu ứng

Cập nhật 2026-12-17. Thẻ đột phá giai đoạn 2–4 (spec `docs/superpowers/specs/2026-12-16-bi-dong-ba-canh-gioi-v2-design.md`). Luật trong trận đã chạy đủ. File này ghi phần **hình ảnh**: kĩ năng nào đã có hình riêng, kĩ năng nào còn dùng lại hình của kĩ năng khác.

Cách làm hình riêng (port từ gói demo `output/<tên>-demo-v*`):
- Sim chỉ gọi `Battle.show_fx(kind, nguồn, đích, cd, dur)` (chỉ hiển thị, có nhịp chặn lặp theo cặp nguồn–đích) và gắn `ent` vào vfx.
- `battle_view.gd` vẽ mỗi kind bằng một hàm `_xx_update` (pool ColorRect shader trong `_atk_sh`, gọi đầu `_draw_battle`). Shader nằm ở `assets/fx/shader/`.
- **Không vẽ dây nối giữa đồng đội** (Phục Ma, Vạn Hoa, Lôi Ngục, Hộ Giáo…): mỗi người tự hiện dấu riêng.
- Chống rối hình: trần số hình mỗi loại `FX_CAP`, giảm sáng khi nhiều hình cùng lúc, giảm mạnh khi đang trình diễn tuyệt kĩ (`_fx_mark` / `_fx_dim`, biến shader toàn cục `vk_fx_k`). Shader mới phải khai `global uniform float vk_fx_k;` và nhân vào cuối `fragment()`.

**2026-12-21: hình bị động đã tắt** (`battle_view.PASSIVE_FX = false`): mục 2 bên dưới và mọi sprite `sk_*`, trận đồ bị động Trận tu không còn hiện trên sân (vẫn giữ tên bị động nét bút). Bật lại: đặt `PASSIVE_FX = true`.

Cách đọc cột "Hình": **Riêng** = đã có hình riêng (tên hàm vẽ, gói nguồn); **Dùng lại `x`** = vẫn phát sprite/vfx của kĩ năng khác.

## 1. Thần thông Kết Đan mới (8)

| Thần thông | Môn | Cơ chế | Hình | Còn thiếu |
|---|---|---|---|---|
| Bàn Thạch Trấn Địa | Thể | Mỗi 8s giẫm đất, choáng yêu trong bán kính 1,2 và gây sát thương bằng 8% máu tối đa | **Riêng:** đất nứt + bụi + đá văng (`_bt_*`, `ban-thach-tran-dia-demo-v1`) | — |
| Hộ Giáo Pháp Tướng | Thể | Đồng đội trong bán kính 1,5 chuyển 25% sát thương sang Thể tu; bản thân giảm 30% sát thương nhận | **Riêng:** pháp tướng/quầng thường trực + khiên trên người được che (`_hg_update`, `ho-giao-demo-v2`) | — |
| Nhất Kiếm Đoạn Hồn | Kiếm | Mỗi 6s chém yêu nhiều máu nhất trong tầm, ×4 công | **Riêng:** nhát chém cong trên yêu (`_dh_update`, `nhat-kiem-doan-hon-demo-v1`) | — |
| Kiếm Vực | Kiếm | Yêu trong tầm của Kiếm tu bị suy yếu: chịu thêm 20% sát thương (`e.kv`) | **Riêng:** vùng kiếm khí quanh Kiếm tu (`_kv_update`, `kiem-vuc-demo-v2`) | — |
| Lôi Kiếp | Lôi | Mỗi 8s sét đánh 3 yêu nhiều máu nhất toàn sân | **Riêng:** mây giông + sét giáng (`_lk_*`, `loi-kiep-demo-v1`) | — |
| Lôi Bạo Thể | Lôi | Nổ lan Lôi bạo rộng gấp đôi; +40% tốc đánh | **Riêng:** hào quang sét thường trực (`_lb_aura`) + vòng nổ đúng bán kính (`_lb_update`, `loi-bao-the-demo-v2`) | — |
| Vạn Linh Đan Hải | Đan | Mỗi 10s hồi 20% máu tối đa cho cả đội | **Riêng:** sóng ngọc lan từ chân Đan sư + vòng ngọc trên người được hồi (`_vl_update`, `van-linh-dan-hai-demo-v1`) | — |
| Độc Kinh | Đan | Độc cộng dồn tối đa 3 lớp; yêu chết khi còn lớp độc thì hồi 3% máu cho đồng đội trong bán kính 1,5 | **Riêng:** số lớp độc trên yêu (`_dk_stacks`) + vòng hồi, khói độc lúc yêu gục (`_dk_update`, `doc-kinh-demo-v2`) | — |

## 2. Công pháp Trúc Cơ làm lại (10)

| Công pháp | Môn | Cơ chế | Hình | Còn thiếu |
|---|---|---|---|---|
| Long Tượng Bát Nhã Công | Thể | Đồng đội đứng sau lưng giảm 15–25% sát thương nhận | **Riêng:** khiên trên người được che (`_lt_update`, `long-tuong-demo-v2`) | — |
| Dịch Cân Kinh | Thể | Ra tuyệt kĩ thì hồi máu và nhận giáp cùng lượng | **Riêng:** vòng hồi + giáp vàng tới khi giáp hết (`_dc_update`, `dich-can-kinh-demo-v1`) | — |
| Kim Cang Phục Ma Công | Thể | Mỗi Thể tu khác ở gần: thêm công và giảm sát thương nhận | **Riêng:** ấn trên từng Thể tu đang cộng hưởng (`_pm_update`, `phuc-ma-demo-v2`) | — |
| Hộ Pháp Kim Thân | Thể | Mỗi lần mất 10% máu, hồi chiêu tuyệt kĩ giảm | **Riêng:** vệt sáng chạy dọc thanh hồi chiêu tới đầu thanh + tia toé, vòng vàng loang ở chân (`_hpk_update`, `ho-phap-kim-than-demo-v1`) | — |
| Lăng Ba Vi Bộ | Kiếm | Đứng một mình: thêm né và tốc đánh | **Riêng:** tàn ảnh thường trực khi đứng một mình, lướt mạnh khi né (`_lv_update`, `lang-ba-demo-v2`) | — |
| Tru Tiên Kiếm Ý | Kiếm | Tuyệt kĩ hạ ngay yêu dưới ngưỡng máu; hoàn hồi chiêu | **Riêng:** kiếm đỏ cắm xuống yêu bị kết liễu (`tru_tien_cut`) + hiệu ứng hoàn hồi chiêu trên Kiếm tu (`_tt_update`, `tru-tien-demo-v2`) | — |
| Vạn Hoa Kiếm Trận | Kiếm | Bạo kích tăng theo số Kiếm tu đứng gần | **Riêng:** ấn kiếm thường trực trên thanh máu Kiếm tu cộng hưởng (`_vh_update`, `van-hoa-kiem-tran-demo-v1`); bạo kích vẫn `sk_crit_hit` | — |
| Chưởng Tâm Lôi | Lôi | Đòn thường nạp lôi ấn (tối đa 10); tuyệt kĩ dùng hết ấn để tăng sát thương | **Riêng:** chữ "Lôi ấn ×N" thường trực trên thanh máu (`_ct_stacks`, v3) + cánh sét lúc tiêu ấn (`_ct_update`, `chuong-tam-loi-demo-v1`) | — |
| Cửu Thiên Lôi Ngục | Lôi | Mỗi 1s sét nối giữa hai Lôi phù sư, đánh yêu trên đường nối | **Riêng:** ấn sét ở hai Lôi phù sư + sét giáng yêu bị đánh, không vẽ dây nối (`_ln_update`, `cuu-thien-loi-nguc-demo-v1`) | — |
| Bạo Khí Đan Hương | Đan | Ra tuyệt kĩ thì đồng đội trong bán kính 2,0 giảm hồi chiêu tuyệt kĩ | **Riêng:** khói hương dưới chân Đan sư (`_bk_update`, `bao-khi-dan-huong-demo-v1`) + chữ "−X giây hồi chiêu" trên đồng đội | — |

## 3. Hoá tuyệt kĩ (12): nhịp phụ / cơ chế mới

Nhịp phụ (`extra`, đánh dấu `_extra(...)` trong `scripts/actives.gd`) phát qua pixelfx / vẽ tay cũ, không ghép vào cảnh `tk_scene` và không làm trận đứng hình. Các hình riêng mới ở đây cũng qua `show_fx`.

| Hoá | Cơ chế mới | Hình | Còn thiếu |
|---|---|---|---|
| Hống Chấn Tam Giới (Sư Tử Hống) | Tiếng gầm thứ hai sau 0,6s | Dùng lại `su_tu_hong` | Gầm vang lần hai nhỏ hơn / màu khác. **Có gói `hong-chan-tam-gioi-demo-v1`, chưa port** |
| Minh Vương Phản Chấn | Nổ khi giáp vỡ / hết hạn | Dùng lại `su_tu_hong` | Chuông vỡ, mảnh văng. **Có gói `minh-vuong-phan-chan-demo-v1`, chưa port** |
| Long Trảo (Hoá) | Nổ quanh mục tiêu sau cú lao | Dùng lại `khang_long_hit` | Vụ nổ móng rồng riêng (chưa có gói) |
| Lưu Tinh Vũ | 3 kiếm rơi thêm | Dùng lại `luu_tinh`, 3 kiếm rơi cùng lúc | Lệch nhịp từng kiếm. **Có gói `luu-tinh-vu-demo-v1`, chưa port** |
| Kiếm Trận Di Hình (Đại Canh) | Trận bám theo yêu bị nhắm | Cảnh Đại Canh đọc lại tâm trận mỗi khung | Kiểm lại với yêu đang di chuyển. **Có gói `kiem-tran-di-hinh-demo-v1`, chưa port** |
| Lục Mạch Quy Nhất (Hoá) | Dồn đạo vào yêu nhiều máu, đạo cuối ×2 | **Riêng:** nổ chí mạng ở đích đạo cuối (`luc_mach_crit` → `_lmc_update`, `luc-mach-quy-nhat-demo-v1`) | — |
| Tịch Tà (Hoá) | Lưới lan sang yêu gần khi yêu bị trói chết | Dùng lại `ngu_loi_lan` + `tich_ta` | Lưới lan riêng (chưa có gói) |
| Lôi Trận Hấp Dẫn (Hoá) | Mỗi nhịp hút yêu vào tâm | **Riêng:** tia sét kéo bám hai đầu (`loi_tran_pull` → `_ltp_update`, `loi-tran-hap-dan-demo-v1`) | — |
| Ngự Lôi (Hoá) | Tia sét thứ hai | Dùng lại `ngu_loi` | Tạm được |
| Đại Hoàn Lưu Chuyển | Hồi máu theo giây, lan một lần khi hết hạn | Dùng lại `dai_hoan` trên người được lan | Hiệu ứng lan riêng (chưa có gói) |
| Tụ Linh Phản Sát (Hoá) | Trận hút máu yêu để hồi | **Riêng:** hoa máu xoáy vào yêu bị hút (`tu_linh_drain` → `_tld_update`, `tu-linh-phan-sat-demo-v1`) | — |
| Nhuyễn Cân Thực Cốt | Yêu nhận thêm sát thương | **Riêng:** dấu dễ vỡ bám theo yêu (`nhuyen_can_mark` → `_ncm_update`, `nhuyen-can-thuc-cot-demo-v1`) | — |

## Việc còn lại

1. **Có gói demo, chỉ cần port:** Hống Chấn Tam Giới, Minh Vương Phản Chấn, Lưu Tinh Vũ, Kiếm Trận Di Hình.
2. **Chưa có gói:** Long Trảo (Hoá), Tịch Tà (Hoá), Đại Hoàn Lưu Chuyển. Ngự Lôi (Hoá) tạm được.
3. **Lỗi hiển thị đã biết:** `_draw_hover_tip` (`battle_view.gd`) đọc `sizes[i]` với mảng 4 phần tử, tooltip quá 4 dòng sẽ lỗi vượt chỉ số (PR #18 chỉ đổi kiểu tooltip, chưa sửa chỗ này).
