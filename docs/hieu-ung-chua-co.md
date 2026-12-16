# Kĩ năng mới chưa có hiệu ứng riêng

Ngày 2026-12-16. Thẻ đột phá giai đoạn 2–3 (spec `docs/superpowers/specs/2026-12-16-bi-dong-ba-canh-gioi-v2-design.md`). Luật trong trận đã chạy đủ. Phần hình ảnh mới **dùng lại** hiệu ứng có sẵn, hoặc **chưa có hình**.

Cách đọc cột "Hình hiện tại":
- **Không có:** trận không phát hình nào cho cơ chế này, người chơi chỉ thấy con số thay đổi.
- **Dùng lại `x`:** phát sprite hoặc vfx của kĩ năng khác.

**Cập nhật giai đoạn 4 (2026-12-16): hình tạm.** Mọi dòng "Không có" dưới đây đã có hình tạm dùng lại sprite bị động `sk_*`, phát qua `Battle.show_fx(kind, nguồn, đích, cd)` (chỉ hiển thị, có nhịp chặn lặp theo cặp nguồn–đích):

| Cơ chế | Hình tạm |
|---|---|
| Hộ Giáo (chuyển sát thương) | `sk_guard` trên người được che, mỗi 1s |
| Kiếm Vực | `sk_aura` quanh Kiếm tu khi có yêu trong tầm, mỗi 3s |
| Lôi Bạo Thể | `sk_aura` quanh Lôi phù sư khi nổ lan, mỗi 4s |
| Độc Kinh | `sk_bloom` tại chỗ yêu chết (số lớp độc trên yêu: **vẫn chưa có**) |
| Long Tượng | `sk_guard` trên người được che khi đòn bị giảm, mỗi 1s |
| Phục Ma (cộng công) | `sk_aura` + tên nổi khi có đồng môn quanh mình, mỗi 3s |
| Lăng Ba (tốc đánh lúc một mình) | `sk_dodge` + tên nổi, mỗi 4s |
| Tru Tiên (hoàn hồi chiêu) | `sk_aura` trên Kiếm tu lúc được hoàn |
| Chưởng Tâm Lôi | chữ nổi "Lôi ấn ×N" lúc ra chiêu tiêu ấn (ấn đang nạp: vẫn chưa có) |
| Lục Mạch (Hoá) đạo cuối | `sk_crit_hit` trên đích |
| Lôi Trận (Hoá) hút | `sk_chain_bolt` từ người ra chiêu tới yêu bị kéo |
| Tụ Linh (Hoá) hút máu | `sk_bloom` trên yêu bị hút |
| Nhuyễn Cân Thực Cốt | `sk_exec_spark` trên yêu bị đánh dấu dễ vỡ |

Cột "Hình hiện tại" bên dưới giữ mô tả trước khi có hình tạm; cột "Cần thêm" vẫn là việc của hình riêng.

Bảng kiểu → sprite của bị động nằm ở `VK.FX_VFX` (`scripts/data.gd`). Thần thông phát hình trong `Battle._ult_tick` (`scripts/battle.gd`). Nhịp phụ của Hoá được đánh dấu `_extra(...)` trong `scripts/actives.gd`.

## 1. Thần thông Kết Đan mới (8)

| Thần thông | Môn | Cơ chế | Hình hiện tại | Cần thêm |
|---|---|---|---|---|
| Bàn Thạch Trấn Địa | Thể | Mỗi 8s giẫm đất, choáng yêu trong bán kính 1,2 và gây sát thương bằng 8% máu tối đa | Dùng lại `sk_guard` (khiên) quanh người + chữ "Trấn Địa!" | Cú giẫm, sóng đất lan theo bán kính, bụi |
| Hộ Giáo Pháp Tướng | Thể | Đồng đội trong bán kính 1,5 chuyển 25% sát thương sang Thể tu; bản thân giảm 30% sát thương nhận | **Không có**, chỉ thấy số sát thương hiện trên người Thể tu | Pháp tướng / vòng bảo hộ thường trực; dây nối khi chuyển sát thương |
| Nhất Kiếm Đoạn Hồn | Kiếm | Mỗi 6s chém yêu nhiều máu nhất trong tầm, ×4 công | Dùng lại `van_kiem` (một kiếm bay) + chữ "Đoạn Hồn!" | Một nhát chém lớn đơn lẻ, khác Vạn Kiếm |
| Kiếm Vực | Kiếm | Yêu trong tầm của Kiếm tu nhận thêm 20% sát thương (`e.kv`) | **Không có** | Vùng kiếm khí quanh Kiếm tu; dấu trên yêu đang bị khuếch đại |
| Lôi Kiếp | Lôi | Mỗi 8s sét đánh 3 yêu nhiều máu nhất toàn sân | Dùng lại `thien_loi` trên từng yêu + chữ "Lôi Kiếp!" | Mây kiếp / sét giáng từ trời riêng (có thể theo `_draw_loi_sky`) |
| Lôi Bạo Thể | Lôi | Nổ lan Lôi bạo rộng gấp đôi; +40% tốc đánh | **Không có** riêng: nổ lan vẫn phát `sk_thunder_blast` như Lôi bạo thường, cỡ không đổi theo bán kính | Hào quang sét bao người; cho vụ nổ to theo bán kính mới |
| Vạn Linh Đan Hải | Đan | Mỗi 10s hồi 20% máu tối đa cho cả đội | Dùng lại tia `heal` từ Đan sư tới từng người + chữ "Vạn Linh!" | Sóng đan hải lan cả sân |
| Độc Kinh | Đan | Độc cộng dồn tối đa 3 lớp; yêu chết khi còn lớp độc thì hồi 3% máu cho đồng đội trong bán kính 1,5 | **Không có**: yêu vẫn chỉ đổi màu như trúng độc thường; lúc hồi chỉ hiện số | Chỉ báo số lớp độc trên yêu; bùng độc / hoa nở lúc yêu chết |

## 2. Công pháp Trúc Cơ làm lại (10)

| Công pháp | Môn | Cơ chế | Hình hiện tại | Cần thêm |
|---|---|---|---|---|
| Long Tượng Bát Nhã Công | Thể | Đồng đội đứng sau lưng giảm 15–25% sát thương nhận | **Không có** (`guard_dr` không gọi `emit`; khai báo `sk_guard` trong `FX_VFX` nhưng không phát) | Lá chắn mờ trước người được che, hoặc vệt nối khi đòn bị giảm |
| Dịch Cân Kinh | Thể | Ra tuyệt kĩ thì hồi máu và nhận giáp cùng lượng | Dùng lại `sk_heal_ring` | Tạm được; có thể thêm lớp giáp vàng |
| Kim Cang Phục Ma Công | Thể | Mỗi Thể tu khác ở gần: thêm công và giảm sát thương nhận | **Không có** (không gọi `emit`) | Dây liên kết / ấn chung giữa các Thể tu đang cộng hưởng |
| Hộ Pháp Kim Thân | Thể | Mỗi lần mất 10% máu, hồi chiêu tuyệt kĩ giảm | Dùng lại `sk_aura` | Thanh hồi chiêu nháy hoặc tia sáng chạy vào thanh |
| Lăng Ba Vi Bộ | Kiếm | Đứng một mình: thêm né và tốc đánh | Lúc né: dùng lại `sk_dodge` + chữ "né"; thưởng tốc đánh: **không có** | Dấu hiệu đang ở trạng thái "một mình" (bóng mờ / tàn ảnh) |
| Tru Tiên Kiếm Ý | Kiếm | Tuyệt kĩ hạ ngay yêu dưới ngưỡng máu; hoàn hồi chiêu | Dùng lại `sk_exec_spark` + chữ "Tru!"; hoàn hồi chiêu: **không có** | Nhát kết liễu riêng; hiệu ứng hoàn hồi chiêu |
| Vạn Hoa Kiếm Trận | Kiếm | Bạo kích tăng theo số Kiếm tu đứng gần | Bạo kích phát `sk_crit_hit` như bạo kích thường; liên kết: **không có** | Dây kiếm khí giữa các Kiếm tu đang cộng hưởng |
| Chưởng Tâm Lôi | Lôi | Đòn thường nạp lôi ấn (tối đa 10); tuyệt kĩ dùng hết ấn để tăng sát thương | Lúc ra chiêu: dùng lại `sk_thunder_blast`; số ấn đang nạp: **không có** | Chấm / ấn sét đếm số trên người Lôi phù sư |
| Cửu Thiên Lôi Ngục | Lôi | Mỗi 1s sét nối giữa hai Lôi phù sư, đánh yêu trên đường nối | Dùng lại `sk_chain_bolt` (kiểu `link`) từ người này sang người kia | Dải sét dài vẽ tay theo đoạn nối (chưa kiểm hình `sk_chain_bolt` có kéo đủ dài không) |
| Bạo Khí Đan Hương | Đan | Ra tuyệt kĩ thì đồng đội trong bán kính 2,0 giảm hồi chiêu tuyệt kĩ | Dùng lại `sk_aura` trên từng đồng đội | Khói hương lan từ Đan sư (có thể dùng lại `dan_huong` của `tk_scene`) |

## 3. Hoá tuyệt kĩ (12): nhịp phụ / cơ chế mới

Nhịp phụ (`extra`) phát qua pixelfx / vẽ tay cũ, không ghép vào cảnh `tk_scene` và không làm trận đứng hình.

| Hoá | Cơ chế mới | Hình hiện tại | Cần thêm |
|---|---|---|---|
| Hống Chấn Tam Giới (Sư Tử Hống) | Tiếng gầm thứ hai sau 0,6s | Dùng lại `su_tu_hong` | Gầm vang lần hai nhỏ hơn / màu khác |
| Minh Vương Phản Chấn | Nổ khi giáp vỡ / hết hạn | Dùng lại `su_tu_hong` | Chuông vỡ, mảnh văng |
| Long Trảo (Hoá) | Nổ quanh mục tiêu sau cú lao | Dùng lại `khang_long_hit` | Vụ nổ móng rồng riêng |
| Lưu Tinh Vũ | 3 kiếm rơi thêm | Dùng lại `luu_tinh`, 3 kiếm rơi cùng lúc | Lệch nhịp từng kiếm |
| Kiếm Trận Di Hình (Đại Canh) | Trận bám theo yêu bị nhắm | Cảnh Đại Canh đọc lại tâm trận mỗi khung; chưa xác nhận trên hình là trận dời rõ | Kiểm lại với yêu đang di chuyển |
| Lục Mạch (Hoá) | Dồn đạo vào yêu nhiều máu, đạo cuối ×2 | **Không có** khác bản gốc | Đạo cuối to / sáng hơn |
| Tịch Tà (Hoá) | Lưới lan sang yêu gần khi yêu bị trói chết | Dùng lại `ngu_loi_lan` + `tich_ta` | Lưới lan riêng |
| Lôi Trận (Hoá) | Mỗi nhịp hút yêu vào tâm | **Không có** hình hút | Xoáy / tia kéo về tâm |
| Ngự Lôi (Hoá) | Tia sét thứ hai | Dùng lại `ngu_loi` | Tạm được |
| Đại Hoàn Lưu Chuyển | Hồi máu theo giây, lan một lần khi hết hạn | Dùng lại `dai_hoan` trên người được lan | Hiệu ứng lan riêng |
| Tụ Linh (Hoá) | Trận hút máu yêu để hồi | **Không có** hình hút máu | Dòng linh khí từ yêu về trận |
| Nhuyễn Cân Thực Cốt | Yêu nhận thêm sát thương | **Không có** dấu khuếch đại (vẫn hình `nhuyen_can` cũ) | Dấu "dễ vỡ" trên yêu |

## Gợi ý thứ tự làm

1. **Chưa có hình nào, ảnh hưởng đọc trận nhiều nhất:** Hộ Giáo, Kiếm Vực, Độc Kinh (số lớp), Long Tượng, Phục Ma / Vạn Hoa (liên kết), lôi ấn Chưởng Tâm Lôi.
2. **Thần thông theo nhịp đang dùng lại hình của kĩ năng khác:** Bàn Thạch, Đoạn Hồn, Lôi Kiếp, Vạn Linh, Lôi Bạo Thể.
3. **Nhịp phụ Hoá:** làm cuối, theo spec §3.3.
