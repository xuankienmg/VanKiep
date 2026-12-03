# Boss yêu thú chibi Vận Kiếp

Ba sprite được tạo bằng ImageGen với ảnh yêu thường cùng loài và Huyết Ảnh Ma Quân làm tham chiếu. Bản Hồ Vương được chỉnh thêm để chín chóp đuôi tách rõ.

- `godot/assets/enemies_chibi/lang_vuong.png` — 384 × 384 px, đợt 10, hành Mộc.
- `godot/assets/enemies_chibi/ho_vuong.png` — 384 × 384 px, đợt 20, hành Hỏa.
- `godot/assets/enemies_chibi/huyen_quy.png` — 384 × 384 px, đợt 30, hành Thổ.

## Kết quả kiểm tra

1. Cả ba PNG đúng tên, đúng kích thước và có alpha bằng 0 ở cả bốn góc. Kiểm tra bằng mắt xác nhận cả ba đều nhìn nghiêng 3/4, quay mặt sang trái.
2. [Ảnh ghép](contact_sheet.png) có kích thước 636 × 160 px, nền `#B9A07F`. Boss cao 120 px, yêu thường cao 60 px, cùng đường chân. Kiểm tra bằng mắt thấy rõ từng cặp sói, cáo và rùa đá, không thấy quầng trắng hay bóng đổ. Đếm được chín chóp đuôi lửa của Hồ Vương trên sprite.
3. Mốc dưới của vùng ảnh thấy rõ trùng với bàn chân ở 353/384 px (91,9%) cho cả ba. Vùng ảnh thấy rõ cao 326 px (84,9%) và được căn giữa theo chiều ngang.

Đã ghi kích thước và prompt ImageGen vào `godot/assets/MANIFEST.md`. Không phát hiện điểm chưa đạt trong ba bước kiểm tra.
