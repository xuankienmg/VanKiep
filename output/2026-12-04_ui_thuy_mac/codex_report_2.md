# Báo cáo UI thuỷ mặc đợt 2

Đã tạo 7 PNG trong `godot/assets/ui/` bằng ImageGen tích hợp và hậu kỳ về đúng kích thước, tông màu, alpha và lề NinePatch. Đã cập nhật 7 dòng trong `godot/assets/MANIFEST.md` với ghi chú “UI thuỷ mặc đợt 2”.

## File bàn giao

- `bg_page.png` — 1920×1080, RGB. Giấy nâu ấm, núi mực trong dải đầu trang và tre ở góc trái dưới.
- `panel_frame.png` — 192×192, RGBA. Giấy nâu, viền kép vàng trầm và hồi văn từ khung đợt 1. Lề 48 px.
- `card_frame.png` — 128×128, RGBA. Giấy nâu sáng hơn panel, bóng trong, góc bo và viền vàng mảnh. Lề 24 px.
- `card_frame_red.png` — 128×128, RGBA. Giấy đỏ nâu, bóng trong và viền đỏ son. Lề 24 px.
- `card_paper.png` — 192×240, RGBA. Giấy ngà, mép ố và núi mực nhạt ở nửa dưới. Lề 28 px.
- `header_line.png` — 1024×24, RGBA. Hai đường vàng mảnh và hồi văn ở mỗi đầu. Lề ngang 64 px.
- `icon_gear.png` — 64×64, RGBA. Bánh răng ngà viền tối, có lỗ tâm trong suốt. Cỡ vẽ dự kiến 32×32.

## Kết quả ba bước kiểm tra

1. Đạt kiểm tra định dạng. Đọc lại từ đĩa và xác nhận đúng tên, kích thước và chế độ màu. Cả bốn pixel góc của từng PNG RGBA có alpha bằng 0. Kiểm tra bằng mắt cho thấy các asset không có chữ hoặc watermark.
2. Đã kiểm tra 10 mẫu trong [ninepatch_check_2.png](ninepatch_check_2.png). Năm NinePatch đều có bản rộng 2× và 5× trên nền mới. Script đối chiếu từng pixel ở bốn góc khung và hai đầu đường header. Các phần cố định giữ hình dạng, đường viền liền nét. Vân ở lòng ô vẫn giãn nhẹ theo chiều ngang ở cỡ 5×, rõ nhất trên ô đỏ.
3. Đã ghép nền, một panel, ba ô và một thẻ ngà cạnh các vùng tương ứng trong ảnh mẫu trong [mock_2.png](mock_2.png). Trung vị RGB ở vùng trống của lòng ô là `(46, 37, 28)` so với `(44, 36, 26)` ở mẫu. Panel được cân theo màu yêu cầu `#261E17` và tối hơn vùng chọn của mẫu khoảng 6 mức ở kênh đỏ và xanh lá. Giấy ngà trong mockup sáng và ít ngả vàng hơn mẫu, với trung vị `(236, 221, 193)` so với `(235, 214, 179)` tại vùng lấy mẫu.

## Điểm còn lệch

Thẻ ngà có vệt núi mềm và ít ố hơn mẫu. Hồi văn panel giữ kiểu hình học đợt 1 nên đường viền nhìn đều hơn nét vẽ của mẫu. Nền ở vùng header sáng hơn nhẹ tại điểm lấy mẫu. Kiểm tra NinePatch và bố cục thực hiện trên ảnh ghép tĩnh. Phiên này chỉ bàn giao asset, manifest và ảnh kiểm tra theo phạm vi yêu cầu. Script tạm đã được xoá.

## Prompt ImageGen

- Nền trang widescreen giấy sợi nâu rất tối, núi thủy mặc mờ trong 10% chiều cao trên cùng, tre ở góc trái dưới và khoảng giữa trống. Dùng ảnh mẫu làm tham chiếu cho bảng màu và cách loang mực.
- Panel giấy nâu `#261E17` vân mịn, viền kép vàng trầm, hồi văn hình học. Giữ lại viền và góc đợt 1 khi hậu kỳ.
- Ô vàng giấy nâu `#2E251C`, viền đồng vàng mảnh và bóng trong. Ô son giấy đỏ nâu mộc, viền son trầm và bóng trong.
- Thẻ giấy ngà 4:5, lòng `#EFE3CB`, mép ngả `#D9C7A4`, viền nâu vàng và vệt núi mờ phía dưới.
- Đường kép ngang màu vàng trầm có hồi văn góc hình chữ nhật ở hai đầu.
- Bánh răng tám răng màu ngà `#E8DCC4`, có lỗ tâm, viền nâu sẫm và dáng phẳng.
- Tất cả dùng phong cách 2D tu tiên thủy mặc, không chữ, không watermark. Yêu cầu nền trong suốt cho sáu asset RGBA.

