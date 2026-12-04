Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: **vẽ lại nhân vật Đan sư của Vận Kiếp thành NỮ đan sư.** Tông môn hiện có 4 đệ tử đều là nam (Thể tu, Kiếm tu, Lôi phù sư, Đan sư). Đan sư mới là nữ, để đội hình cân bằng và khác hẳn các môn còn lại. Vai trò trong game giữ nguyên: người luyện đan, hồi máu cho đồng môn, hành Mộc gắn với màu ngọc bích.

Làm task này **trước** task `output/2026-12-04_canh_gioi_chibi/codex_task.md`, vì hai bản Trúc Cơ / Kết Đan của Đan sư phải dựa trên thiết kế nữ mới.

Mở trước để đối chiếu:
- `godot/assets/characters_chibi/dan_su.png` và `godot/assets/characters/portrait_dan_su.png`: bản nam cũ. Chỉ giữ **đạo cụ và bảng màu** (đỉnh luyện đan đồng ba chân, hồ lô vàng, khói ngọc, áo ngọc bích / xanh xám). Không giữ khuôn mặt và dáng người.
- `godot/assets/characters_chibi/kiem_tu.png`, `the_tu.png`, `loi_phu_su.png` và các `portrait_*.png` còn lại: để đồng bộ nét vẽ, tỉ lệ chibi và độ chi tiết.
- Phong cách chung theo mục 1 của `design/codex-asset-brief.md`: thủy mặc kết hợp game 2D sạch, bảng màu mực tối / giấy cũ / vàng kim, nguồn sáng trên-trái.

## Thiết kế nữ đan sư (thiết kế riêng của Vận Kiếp)

- Thiếu nữ tu luyện đan, dáng thanh nhã, điềm tĩnh và hiền hoà, biểu cảm ấm áp. Trưởng thành, không trẻ con, không gợi cảm. Trang phục kín đáo, đúng tinh thần tu tiên cổ phong.
- Tóc đen dài, búi nửa đầu cài trâm ngọc bích nhỏ, hai dải lụa xanh nhạt buộc tóc bay về bên trái.
- Áo giao lĩnh nhiều lớp: lớp ngoài ngọc bích, lớp trong trắng ngà, đai lưng vàng nhạt, ống tay rộng. Gấu áo có thêu nhẹ lá thảo dược hoặc sen màu vàng cũ.
- Đạo cụ: một tay nâng **đỉnh luyện đan đồng ba chân cỡ nhỏ** ngang hông, từ miệng đỉnh bốc lên một cuộn khói ngọc bích nhạt. Tay kia hơi giơ, lòng bàn tay có một viên đan xanh lá phát sáng nhẹ, thể hiện vai trò hồi máu. Hồ lô vàng nhỏ đeo bên hông.
- Hình dáng phải phân biệt ngay với ba đệ tử nam ở cỡ 40–80 px: dáng thon dọc, tà áo xoè nhẹ hình chuông ở dưới, hai dải lụa tóc là nét nhận diện.

## File cần tạo (ghi đè bản cũ, giữ đúng tên)

| File | Khung | Nội dung |
|---|---|---|
| `godot/assets/characters_chibi/dan_su.png` | 256×256 | Sprite chibi toàn thân dùng trên sân, theo đúng quy cách chibi đợt 6 bên dưới |
| `godot/assets/characters/portrait_dan_su.png` | 512×512 | Chân dung nửa người cùng nhân vật, cùng phong cách và độ chi tiết với `portrait_kiem_tu.png`; dùng trên thẻ đội hình (bị cắt phần trên giữa khung) và thẻ chi tiết |
| `godot/assets/characters/dan_su.png` | 256×256 | Sprite toàn thân tỉ lệ thường (không chibi), quy cách như các `characters/*.png` khác; bản dự phòng khi tắt chibi |

## Icon 2 bị động mới của Đan sư

Bộ kĩ năng Đan sư đã đổi (`docs/superpowers/specs/2026-12-04-dan-su-nu-ky-nang-design.md`). Hai ô trong `godot/assets/skills/passive_icons.png` đang mang icon của kĩ năng cũ đã bỏ, cần vẽ icon mới và **dán đè đúng vị trí** trong ảnh gộp đó:

| Ô trong passive_icons.png | Vùng (x, y, rộng, cao) | Kĩ năng mới | Hình |
|---|---|---|---|
| hàng 4, cột 2 (icon khiên + dấu cộng hiện tại) | 219, 753, 202, 202 | **Mộc Linh Độc Đan**: đòn ném đan gây độc | viên đan tròn màu ngọc lục, rỉ ra giọt độc xanh lá chanh và một làn khói độc xoắn |
| hàng 4, cột 5 (icon bàn tay + dấu cộng hiện tại) | 834, 753, 202, 202 | **Bách Hoa Mê Hương**: yêu đứng gần gây ít sát thương hơn | bông hoa sen/mẫu đơn hồng phấn toả làn hương tím nhạt, cạnh đó móng vuốt yêu bị mờ đi, có mũi tên chỉ xuống |

- Theo đúng phong cách các icon còn lại trong `passive_icons.png`: hình phẳng, viền sáng nhẹ, màu bão hoà, đặt trên nền tối `#14111F` giống ảnh gốc (ảnh gộp không có alpha). Hình nằm gọn trong ô, chừa lề như các icon bên cạnh.
- Chỉ ghi đè hai vùng trên. Giữ nguyên mọi pixel khác của `passive_icons.png` và kích thước ảnh 1254×1254.
- Kiểm tra: cắt lại hai vùng trên ra ảnh 202×202 và đặt cạnh 4 icon Đan sư còn lại của hàng 4, lưu vào `output/2026-12-04_dan_su_nu/icons_check.png`.

## Quy cách sprite chibi (giống 3 đệ tử còn lại)

- PNG nền trong suốt thật (góc ảnh alpha = 0), viền sạch, không quầng trắng, không bóng đổ dưới chân, không nền, không khung, không chữ, không watermark.
- Nhìn nghiêng 3/4, **đầu, mũi và mắt quay rõ sang PHẢI**.
- Đầu ~40% chiều cao đầu-chân, tay chân ngắn gọn, mắt lớn biểu cảm người lớn.
- Căn giữa ngang, **chân ở ~92% chiều cao khung** (sai lệch ≤ 3%), toàn thân chiếm ~85% khung. Khói ngọc và dải lụa nằm trọn trong khung.
- Ưu tiên khối sáng tối rõ và khoảng trống âm rõ ở cỡ 40 px. Màu áo đủ đậm để không chìm vào nền sân cỏ vàng xanh #B9A07F.

## Tự kiểm tra trước khi xong

1. Đúng 3 tên file, đúng kích thước, góc alpha = 0, mặt quay phải.
2. Ghép ảnh kiểm tra: 4 sprite chibi đệ tử (the_tu, kiem_tu, loi_phu_su và dan_su mới) đứng cạnh nhau trên nền #B9A07F, mỗi nhân vật cao 100 px, cùng đường chân. Thêm một hàng nhỏ ở 48 px. Đan sư phải nhìn ra ngay là nữ và là người hồi máu, cùng nét vẽ với ba người kia. Thêm chân dung mới cạnh `portrait_kiem_tu.png` ở 160 px. Lưu vào `output/2026-12-04_dan_su_nu/contact_sheet.png`.
3. Chân sprite chibi ở ~92% khung, thân ~85% (ghi số đo).

Cập nhật 3 dòng tương ứng trong `godot/assets/MANIFEST.md` (`characters/dan_su.png`, `characters/portrait_dan_su.png`, `characters_chibi/dan_su.png`): thay prompt mới, ghi chú thêm "v2 nữ đan sư".

KHÔNG sửa hay xoá ảnh khác (ngoài hai ô icon trong passive_icons.png). KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `godot/main.tscn`, `project.godot`. Chỉ ghi đè 3 file trên và hai ô icon trong passive_icons.png, sửa MANIFEST.md và ghi vào `output/2026-12-04_dan_su_nu/`.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-04_dan_su_nu/codex_report.md`: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
