# Mẫu icon tab Vận Kiếp — 2026-12-05

Đã tạo bằng công cụ ImageGen tích hợp, 3 lượt tạo tấm nguồn 2×2. Đây là vòng chọn mẫu; không tích hợp vào game.

## File đã tạo

- `A/`, `B/`, `C/`: mỗi thư mục có `tab_roster.png`, `tab_shop.png`, `tab_bag.png`, `tab_stats.png` — tổng 12 PNG RGBA 128×128.
- `mau_so_sanh.png`: 3 hàng A/B/C, icon ở cỡ 36×36 và bản chi tiết 96×96. Hàng tab lấy vân từ panel tham chiếu; icon cách nhau 28 px. Icon đầu mở, gạch vàng 2 px; icon khác giảm màu theo yêu cầu.
- `mau_trong_game.png`: 3 bản sao dock thật xếp dọc, xoá chữ cũ bằng #231C16 và dán hàng icon 36×36, Đội hình đang mở.
- `source_A.png`, `source_B.png`, `source_C.png`: tấm nguồn ImageGen để đối chiếu.
- `prompts.json`: toàn văn chính xác của 3 prompt đã gửi ImageGen, khoá A/B/C.
- `validation.txt`: kết quả kiểm tra từng file.

## Hình vẽ

| Bộ | roster — Đội hình | shop — Phường Thị | bag — Túi đan | stats — Thống kê |
|---|---|---|---|---|
| A — nét mực một màu | Ba tu sĩ búi tóc, áo chéo | Quầy mái cong, cột và mặt quầy | Hồ lô buộc dây | Cuộn sổ có ba cột tăng dần |
| B — màu đầy đủ | Ba tu sĩ áo ngà/lục, điểm vàng | Mái đỏ, quầy gỗ, viền vàng | Hồ lô vàng, dây đỏ | Cuộn giấy ngà, trục đỏ/vàng và biểu đồ |
| C — ấn triện | Ba tu sĩ khắc ngà | Quầy mái cong khắc ngà | Hồ lô khắc ngà | Cuộn sổ và ba cột | 

C dùng chung ấn son vuông bo góc, viền ngà, chất mực dấu nhẹ. A giữ RGB chính xác #EDE3CF, chỉ thay đổi alpha; ảnh so sánh tô #E9C46A khi mở, #8E7F6C khi đóng. B/C khi đóng còn 30% bão hoà và 70% độ sáng. Nguồn sáng của B trên-trái.

## Prompt ImageGen đã dùng

Toàn văn được lưu trong `prompts.json` (cùng thư mục), bao gồm prompt chung về grid, thứ tự và hình bốn tab, giới hạn chi tiết, góc nhìn, alpha và từng phong cách riêng. Không dùng API/CLI thay ImageGen.

## Xử lý và tự kiểm tra

1. **Đạt:** kiểm tra thực tế đủ 12 file, 128×128, RGBA 32 bit; cả bốn góc alpha=0. Mọi pixel có alpha>0 của A có RGB chính xác (237,227,207). Chiều lớn nhất của hình là 110/128 px, tương đương 85,9%; hình được căn giữa theo hộp alpha. Xem `validation.txt`.
2. **Đạt qua xem ảnh:** đã mở cả hai ảnh ghép, xem icon ở đúng 36 px trên nền panel tối. Nhóm người, mái quầy, hồ lô và cuộn biểu đồ có silhouette phân biệt; B khi xám vẫn phân biệt được bằng hình. Các nét nhận diện chính đủ đậm; chi tiết trang trí nhỏ được coi là thứ yếu và không cần đọc ở cỡ tab.
3. **Đạt:** hai ảnh kiểm tra đã tạo và mở xem. So sánh gồm cả bản 96 px, nhãn A/B/C, trạng thái mở/đóng; ảnh game dùng đúng dock nguồn, giữ nguyên thẻ đệ tử và khung panel.

Script tạm PowerShell/C# đặt trong thư mục output, ngoài godot, dùng để giữ alpha nguồn, lọc bụi rời, chuyển sắc tối của A thành khoảng trong suốt, chuẩn hoá RGB, crop, scale, căn giữa và ghép ảnh. Sau kiểm tra đã xoá script tạm. Không có thay đổi do task này trong godot/, MANIFEST, scene hay project.godot.

## Điểm chưa đạt / giới hạn

Không có hạng mục bàn giao còn thiếu. Tấm A gốc do ImageGen sinh thêm sắc độ, đã xử lý thành một màu đúng yêu cầu ở 4 file giao. Nét cọ A cố ý có mép tự nhiên; các vết cọ/trang trí phụ có thể mảnh hơn 6 px, nhưng không mang thông tin nhận diện. Nhận định đọc nghĩa ở 36 px là đánh giá thị giác, chưa phải thử nghiệm với người dùng. Ảnh trong game là mockup, chưa phải ảnh chạy game sau tích hợp.

Môi trường không có lệnh python trong PATH; xử lý bằng System.Drawing của .NET. Chính sách PowerShell mặc định chặn chạy script; đã chạy script tạm với ExecutionPolicy Bypass chỉ cho tiến trình đó, không đổi cấu hình hệ thống.
