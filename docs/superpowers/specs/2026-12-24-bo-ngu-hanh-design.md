# Bỏ hệ thống ngũ hành

Ngày: 2026-12-24. Trạng thái: **đã duyệt** (kế hoạch: `docs/superpowers/plans/2026-12-24-bo-ngu-hanh.md`).

## 1. Mục tiêu

Game không còn khái niệm hành ở luật, giao diện, chữ và wiki:

- Mọi đòn đánh có hệ số ×1. Bỏ khắc ×1,3 và bị khắc ×0,8 ở cả hai chiều.
- Đệ tử không còn linh căn, yêu không còn hành.
- Không xoá nội dung người chơi đang có: nút cây, cổ vật, bị động dính ngũ hành được thay hiệu ứng, giữ nguyên id, giá và vị trí.

Ngoài phạm vi: cân bằng lại sức yêu (đo riêng sau khi xong), vẽ tranh mới.

## 2. Luật bỏ hẳn

| Phần | Hiện tại | Sau khi bỏ |
|---|---|---|
| Sát thương (`Battle.hit`) | `VK.mult` theo hành | Bỏ hệ số, bỏ âm `khac_*`, bỏ số "bị khắc" và cờ `last_khac` |
| Bàn chiêu mộ | Rút hành viền 9 cung (`els`), `line_el` quyết định linh căn | Chỉ rút ký hiệu. Viền cung màu vàng, trúng thì sáng theo màu môn |
| Đệ tử | `u.el` | Bỏ. Hợp thành chỉ còn giữ phẩm cao hơn |
| Yêu | Nhóm đợt `[loài, hành, số, pha]` | `[loài, số, pha]`. Giữ nguyên loài, số lượng và pha; cùng đợt không có hai nhóm trùng loài + pha. Khung yêu đếm số con còn lại theo loài + pha (trước là loài + hành) |
| Thống kê | Khắc / bị khắc / thường | Bỏ ô "tỉ lệ đòn khắc" ở màn kết quả và gợi ý "Xếp đội theo ngũ hành" |

## 3. Hiệu ứng thay thế

### Cây kĩ năng

| Nút | Giá | Hiện tại | Đề xuất | Tên |
|---|---|---|---|---|
| `hoa.ngu_hanh_tinh_thong` | 4 | Đòn khắc ×1,35 thay vì ×1,3 | Cả đội gây thêm 2% sát thương | Công Pháp Tinh Thông |
| `hoa.phan_thien` | 6 | Yêu bị hạ bằng đòn khắc nổ 6 sát thương, bán kính 1 ô | Cứ 4 yêu bị hạ thì con thứ 4 nổ, cùng sát thương và bán kính | Phần Thiên (giữ) |
| `moc.can_cot` | 2 | Đệ tử đầu tiên khắc yêu đợt 1 | Đệ tử đầu tiên của ván ít nhất là phẩm Nội môn | Thiên Phú (giữ) |
| `tm.doi_linh_can` | 5 | Mỗi đợt một lần đổi linh căn 1 đệ tử Luyện Khí | Mỗi đợt một lần, rút lại chỉ số bẩm sinh của 1 đệ tử Luyện Khí; được giữ bộ cũ nếu bộ mới kém | Tẩy Tủy |
| `tc.xoay_hang` | 5 | Cải vận đổi cả hành viền | Cải vận không ra Tạp khí | Hoành Chuyển (giữ) |
| `tp.elements` | 6 | Đủ 5 hành trên sân: cả đội +12% sát thương | Đủ 4 môn khác nhau trên sân: cả đội +12% sát thương | Tứ Môn Trận |

### Cổ vật

| Món | Hiện tại | Đề xuất | Tên |
|---|---|---|---|
| `ngu_hanh_chau` (bậc 1) | +12% sát thương khi khắc | +12% sát thương lên yêu còn trên 80% máu | Phá Thế Châu |
| `thai_cuc_do` (bậc 3) | Đủ 5 hành: +15% công và máu | Đủ 4 môn khác nhau: +15% công và máu | Thái Cực Đồ (giữ) |
| Cặp `luan_chuyen` | Thêm 8% khi khắc | Thêm 8% lên yêu còn trên 80% máu | Thái Cực Luân Chuyển |

### Bị động Trúc Cơ `hanh.*` (5 chiêu)

Giữ tên và số liệu. Hiện mỗi đệ tử chỉ được mời đúng chiêu hợp linh căn. Sau khi bỏ, 5 chiêu thành nhóm **chung mọi môn** (`truc_co_chung`): bảng Trúc Cơ gồm 2 chiêu của môn + 1 chiêu chung rút ngẫu nhiên trong các chiêu chưa có. Tên như "Ly Hỏa Thần Công" là tên công pháp, không phải hành.

## 4. Hình ảnh

- Các sheet hiệu ứng `*_kim/moc/thuy/hoa/tho` giữ nguyên file, chỉ còn là **bảng màu**. Trường `el` trong luật bị bỏ; view tra màu bằng hàm mới `VK.tone(sect | loài)`.
- Đệ tử: Thể tu cam đất, Kiếm tu vàng, Lôi phù sư xanh lam, Đan sư xanh lục, Ngự Thú sư đỏ, Trận sư xanh lam, Khôi Lỗi sư vàng.
- Yêu: mỗi loài một màu cố định, khai cạnh dữ liệu loài.
- Vòng Bát Quái: gỡ vòng năm hành và mũi tên ở giữa; giữ Thái Cực, trận đồ, các vành và chuyển động vừa làm. Màu chốt cung và linh khí theo môn.
- Cảnh Thiên kiêu, thẻ đệ tử, tooltip, dock, khung yêu, bảng chọn: bỏ nhãn hành và mũi tên khắc.

## 5. Dữ liệu lưu

- `RunSave.VERSION` tăng một: ván đang dở bị bỏ.
- Hồ sơ `profile.json` không đổi: id và giá nút giữ nguyên nên nút đã mua vẫn còn, Đạo Vận không mất.

## 6. Kiểm thử

- Test luật: mọi cặp đệ tử/yêu gây đúng sát thương gốc; cùng seed cho cùng bàn và cùng trận; từng hiệu ứng ở mục 3 có một bài riêng.
- Test quét: không còn `VK.KHAC`, `VK.mult`, `u.el`, `e.el`, `line_el` trong `scripts/`; không còn "ngũ hành", "linh căn", "tương khắc" trong `vi.po` / `en.po`.
- Chạy `sim_test`, `passive_test`, `active_test`, `ui_test`, `fx_test`, `audio_test`, `locale_test`, `wiki_test`, `stage_test`, `dock_test`, `aim_test`, `resume_test`, `elite_test`; chụp các màn; xuất lại wiki.
- Cân bằng: tỉ lệ thắng sẽ lệch. Hỏi người dùng trước khi chạy `balance.gd`.

## 7. Thứ tự làm

1. Đợi phần yêu mới (Ảnh Báo, Chu Mẫu, U Minh Lộc) xong và được commit; commit phần vòng quay.
2. Luật và dữ liệu, kèm test.
3. Cây, cổ vật, bị động thay thế.
4. Hình ảnh, giao diện, chữ.
5. Wiki, tài liệu (`CLAUDE.md`, đặc tả, `docs/ban-chieu-mo.md`), `RunSave.VERSION`.
