Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước. Dùng script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, cắt, căn chỉnh và ghép ảnh kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: **vẽ MẪU icon cho 4 tab của dock dưới màn chơi Vận Kiếp**, để người dùng chọn một bộ. Đây là vòng chọn mẫu: **chưa** ghi vào `godot/assets/`, chỉ ghi vào `output/2026-12-05_tab_icons/`.

## Bối cảnh

Dock dưới màn chơi có panel phải với 4 tab, hiện là chữ: **Đội hình · Phường Thị · Túi đan · Thống kê**. Xem `output/2026-12-05_tab_icons/hien_tai_tab.png` (tab Đội hình đang mở) và `hien_tai_thong_ke.png` (tab Thống kê đang mở). Tab đang mở chữ vàng sáng có gạch chân vàng, tab khác chữ nâu mờ. Người dùng muốn **thay chữ bằng icon**. Tên tab sẽ hiện ở tooltip.

Ý nghĩa từng tab (để chọn hình):

| Khoá | Tab | Nội dung tab | Gợi ý hình (không bắt buộc) |
|---|---|---|---|
| `roster` | Đội hình | thẻ chân dung các đệ tử đang có | nhóm người / lá cờ tông môn / ba bóng tu sĩ |
| `shop` | Phường Thị | cửa hàng bán phù, đan, lệnh bài | mái hiên quầy hàng / túi tiền / đồng tiền lỗ vuông |
| `bag` | Túi đan | túi đựng đan dược đã mua, bấm để dùng | hồ lô đan / bình đan / túi gấm buộc dây |
| `stats` | Thống kê | thanh sát thương mỗi đệ tử | cuộn sổ có vạch / thẻ tre ghi chép / ba thanh dọc như biểu đồ cột |

Phong cách chung: mục 1 của `design/codex-asset-brief.md` (thuỷ mặc + game 2D sạch; mực tối `#110E0C`, giấy cũ `#F1E8D8`, vàng kim `#D4A64A`, đỏ son `#C9442F`; nguồn sáng trên-trái). Icon phải hợp với các icon UI đã có: `godot/assets/ui/icon_swords.png`, `icon_gear.png`, `icon_taiji.png`, `godot/assets/icons/resources/linh_thach.png`. Không chữ, không watermark.

## Yêu cầu: 3 bộ mẫu, mỗi bộ 4 icon

Mỗi bộ một phong cách khác hẳn nhau để người dùng có lựa chọn thật:

- **Bộ A — nét mực một màu:** hình bóng/nét cọ một màu **ngà sáng `#EDE3CF`** trên nền trong suốt, không tô màu khác. Game sẽ tô lại bằng `modulate` (vàng khi tab mở, nâu mờ khi không), nên chỉ được dùng một màu và độ trong suốt.
- **Bộ B — vẽ màu đầy đủ:** icon nhỏ có màu và khối như `linh_thach.png` và các icon vật phẩm Phường Thị (`godot/assets/shop/`). Tab không mở thì game làm mờ/giảm bão hoà, nên icon phải vẫn đọc được khi xám.
- **Bộ C — ấn triện:** mỗi icon nằm trong một ấn vuông hoặc tròn bo góc, nền đỏ son hoặc vàng trầm, hình bên trong màu ngà, nét như khắc dấu (giống `godot/assets/ui/seal_sword.png`).

Mọi icon: PNG RGBA **128×128**, nền trong suốt (4 góc alpha = 0), hình chiếm khoảng 80–90% khung và căn giữa. Phải đọc rõ khi thu nhỏ còn **36×36 px** (cỡ hiển thị trên hàng tab): hình đơn giản, ít chi tiết nhỏ, nét không mảnh hơn ~6 px ở cỡ 128. Bốn icon trong cùng một bộ phải đồng bộ: cùng độ dày nét, cùng khối lượng thị giác, cùng góc nhìn.

## File cần tạo

Tất cả trong `output/2026-12-05_tab_icons/`:

- `A/tab_roster.png`, `A/tab_shop.png`, `A/tab_bag.png`, `A/tab_stats.png`
- `B/...` (4 file cùng tên)
- `C/...` (4 file cùng tên)
- `mau_so_sanh.png`: ảnh để người dùng chọn. Với mỗi bộ A/B/C, dựng một hàng tab giả lập trên nền tối `#231C16` có vân như panel trong `hien_tai_tab.png`: 4 icon ở cỡ **36×36**, cách nhau ~28 px. Icon đầu ở trạng thái **đang mở** (bộ A tô `#E9C46A`, có gạch chân vàng `#D4A64A` dày 2 px dưới icon), 3 icon còn lại ở trạng thái **không mở** (bộ A tô `#8E7F6C`; bộ B và C giảm bão hoà ~70% và độ sáng ~70%). Bên cạnh mỗi hàng là cả 4 icon cỡ 96×96 để xem chi tiết. Ghi nhãn **"A"**, **"B"**, **"C"** cạnh mỗi hàng (ảnh kiểm tra nên được phép có chữ, nhưng icon thì không).
- `mau_trong_game.png`: dán hàng tab của từng bộ (cỡ 36, tab Đội hình đang mở) đè lên vùng chữ tab trong một bản sao của `hien_tai_tab.png` (xoá vùng chữ cũ bằng màu nền trước khi dán), xếp 3 bản A/B/C dọc nhau, để xem icon trong khung dock thật.

## Tự kiểm tra trước khi xong

1. Đủ 12 PNG, đúng tên, 128×128, RGBA, 4 góc alpha = 0. Bộ A chỉ có một màu (mọi pixel không trong suốt có RGB gần `#EDE3CF`).
2. Ở cỡ 36×36, mỗi icon vẫn đoán được nghĩa (Đội hình / Phường Thị / Túi đan / Thống kê), 4 icon trong một bộ không lẫn với nhau.
3. Có `mau_so_sanh.png` và `mau_trong_game.png` như mô tả.

KHÔNG sửa `godot/` (scripts, tests, data, assets, MANIFEST.md), `main.tscn`, `project.godot`. Chỉ ghi vào `output/2026-12-05_tab_icons/`. Sau khi người dùng chọn bộ, một task khác sẽ chép vào `godot/assets/ui/` và cập nhật MANIFEST.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-05_tab_icons/codex_report.md`: file đã tạo, mỗi bộ vẽ hình gì cho từng tab, prompt ImageGen đã dùng, kết quả 3 bước kiểm tra, điểm chưa đạt.
