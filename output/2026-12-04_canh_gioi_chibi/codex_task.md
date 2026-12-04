Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: vẽ **8 sprite chibi theo cảnh giới** cho 4 môn phái đệ tử của Vận Kiếp: mỗi môn một bản **Trúc Cơ** (cảnh giới 2) và một bản **Kết Đan** (cảnh giới 3). Bản hiện có trong `godot/assets/characters_chibi/` là **Luyện Khí** (cảnh giới 1) và giữ nguyên.

Mở trước để đối chiếu:
- `godot/assets/characters_chibi/the_tu.png`, `kiem_tu.png`, `loi_phu_su.png`, `dan_su.png`: bản Luyện Khí, là tham chiếu chính cho từng file mới.
- `godot/assets/characters/portrait_*.png`: chân dung cùng nhân vật, dùng để giữ nhận diện.
- `output/2026-12-02_chibi/codex_task.md` và các dòng `characters_chibi/*.png` trong `godot/assets/MANIFEST.md`: prompt gốc của 4 sprite Luyện Khí.
- Phong cách chung theo mục 1 của `design/codex-asset-brief.md`: thủy mặc kết hợp game 2D sạch, bảng màu mực tối / giấy cũ / vàng kim, nguồn sáng trên-trái.

## Mục tiêu

Khi đệ tử đột phá, người chơi phải nhận ra ngay **cùng một người nhưng đã mạnh lên**: giữ nguyên mặt, kiểu tóc, màu chủ đạo và vũ khí đặc trưng của bản Luyện Khí. Chỉ nâng cấp trang phục, trang sức và vũ khí. Mỗi cấp phải khác rõ ở cỡ thumbnail 80–120 px:

- **Trúc Cơ:** trang phục chỉnh tề và cầu kỳ hơn, thêm viền/hoa văn bạc hoặc ngọc, vũ khí đẹp hơn, khí thế tự tin hơn. Hiệu ứng khí rất nhẹ.
- **Kết Đan:** trang phục lộng lẫy, nhiều vàng kim, có một yếu tố "đan khí" đặc trưng của môn bám sát thân (xem bảng), dáng uy nghi.

| File (godot/assets/characters_chibi/) | Khung | Môn · cảnh giới | Nâng cấp so với bản Luyện Khí |
|---|---|---|---|
| the_tu_truc_co.png | 256×256 | Thể tu · Trúc Cơ | Vòng tay đồng thành băng tay vàng đồng chạm hoa văn; chuỗi hạt to hơn, hạt giữa màu hổ phách; khăn quấn vai màu đất son có viền vàng; nắm đấm có ánh kim nhạt |
| the_tu_ket_dan.png | 256×256 | Thể tu · Kết Đan | "Kim cang thân": da có ánh vàng kim nhạt ở cơ vai và nắm đấm; đai lưng và băng tay vàng cổ khắc chày kim cang; chuỗi hạt vàng lớn; một vòng pháp luân vàng nhỏ, mảnh ngay sau đầu (sát đầu, không vượt quá vai) |
| kiem_tu_truc_co.png | 256×256 | Kiếm tu · Trúc Cơ | Kiếm bạc có tua ngọc bích và ánh lam mảnh dọc lưỡi; áo ngà thêm hoa văn mây thêu xanh thép; trâm bạc trên búi tóc |
| kiem_tu_ket_dan.png | 256×256 | Kiếm tu · Kết Đan | Hai thanh phi kiếm lơ lửng (thanh chính lớn hơn, thanh phụ nhỏ phía sau) với kiếm khí lam nhạt; phát quan vàng; áo choàng ngoài nhiều lớp viền vàng bay về bên trái |
| loi_phu_su_truc_co.png | 256×256 | Lôi phù sư · Trúc Cơ | Hai lá bùa vàng (một trên tay giơ cao, một lơ lửng cạnh tay kia); tia sét hổ phách rõ hơn; dải buộc trán viền vàng; áo tím viền vàng dày hơn |
| loi_phu_su_ket_dan.png | 256×256 | Lôi phù sư · Kết Đan | Ba lá bùa lơ lửng xếp vòng cung sát quanh vai và đầu, nối bằng tia sét tím nhạt; đạo quan vàng chạm trổ; ống tay áo có mây sấm nhỏ màu tím tối |
| dan_su_truc_co.png | 256×256 | Đan sư · Trúc Cơ | Đỉnh luyện đan khảm ngọc bích; làn khói ngọc tách thành hai cuộn; túi thảo dược bên hông cạnh hồ lô vàng; trâm ngọc trên tóc |
| dan_su_ket_dan.png | 256×256 | Đan sư · Kết Đan | Đỉnh luyện đan bằng vàng, phía trên lơ lửng một viên kim đan nhỏ phát sáng; ngọc quan trên đầu; áo choàng ngoài màu ngọc bích có thêu hoa sen vàng |

## Quy cách (giống bản Luyện Khí để game thay thẳng)

- PNG 256×256, nền trong suốt thật (góc ảnh alpha = 0), viền sạch, không quầng trắng, không bóng đổ dưới chân, không nền, không khung.
- Nhìn nghiêng 3/4, **quay mặt sang PHẢI** như bản Luyện Khí.
- Căn giữa theo chiều ngang, **chân ở ~92% chiều cao khung** (sai lệch ≤ 3%), toàn thân chiếm ~85% khung như bản Luyện Khí. **Không vẽ người to hơn trong khung**: game đã tự phóng Trúc Cơ ×1,1 và Kết Đan ×1,2.
- **Không vẽ vòng hào quang dưới chân hay quả cầu sáng lớn sau lưng**: game đã tự vẽ vòng khí và quả đan phía sau (`characters/aura_truc_co.png`, `aura_ket_dan.png`). Các hiệu ứng trong bảng (pháp luân, phi kiếm, lá bùa, kim đan) phải nhỏ và bám sát thân, nằm trọn trong khung.
- **Không chữ** ở bất kỳ đâu, kể cả trên lá bùa (dùng ký hiệu tia sét đồ hoạ như bản Luyện Khí đã chỉnh), không watermark.
- Tỉ lệ chibi như cũ: đầu ~40% chiều cao, tay chân ngắn gọn, mắt lớn biểu cảm người lớn.

## Tự kiểm tra trước khi xong

1. Đúng 8 tên file, đúng 256×256, góc alpha = 0, mặt quay phải.
2. Ghép ảnh kiểm tra: 4 hàng (Thể tu, Kiếm tu, Lôi phù sư, Đan sư) × 3 cột (Luyện Khí, Trúc Cơ, Kết Đan) trên nền màu sân #B9A07F, mỗi nhân vật cao 100 px, cùng đường chân. Phải nhận ra ngay từng hàng là cùng một người và từng cột là cấp cao hơn, không quầng viền. Lưu vào `output/2026-12-04_canh_gioi_chibi/contact_sheet.png`.
3. Chân mọi sprite ở ~92% chiều cao khung, thân ~85% (ghi số đo của từng file).

Ghi từng file vào `godot/assets/MANIFEST.md`, mục "Sprite sân đấu chibi" (file | kích thước | prompt đã dùng | ghi chú: "chibi, cảnh giới Trúc Cơ" hoặc "chibi, cảnh giới Kết Đan").

KHÔNG sửa hay xoá ảnh khác (kể cả 4 sprite Luyện Khí). KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `godot/main.tscn`, `project.godot`. Game tự nhận file theo tên `<môn>_truc_co.png` / `<môn>_ket_dan.png` (hàm `unit_sprite` trong `godot/scripts/battle_view.gd`), không cần sửa code. Chỉ tạo 8 file trên, sửa MANIFEST.md và ghi vào `output/2026-12-04_canh_gioi_chibi/`.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-04_canh_gioi_chibi/codex_report.md`: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
