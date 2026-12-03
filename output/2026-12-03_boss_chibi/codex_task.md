Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: vẽ **3 boss yêu thú khổng lồ** cho Vận Kiếp (thay boss Huyết Ảnh Ma Quân), cùng phong cách **chibi** với đợt 6 (xem output/2026-12-02_chibi/codex_task.md và ảnh trong godot/assets/enemies_chibi/).

Mở trước để đối chiếu: godot/assets/enemies_chibi/yeu_lang.png, phong_ho.png, thach_quy.png (yêu thường cùng loài) và huyet_anh_ma_quan.png (boss cũ — cỡ khung và độ "uy hiếp" tham khảo). Phong cách chung theo mục 1 của design/codex-asset-brief.md (thủy mặc + game 2D sạch, bảng màu mực tối / giấy cũ / vàng kim, nguồn sáng trên-trái).

Mỗi boss phải nhìn ra ngay là **bản vương** của loài yêu thường tương ứng: to lớn, dữ, chi tiết và trang sức hơn, nhưng vẫn chibi (đầu to, tròn trịa), đọc rõ ở cỡ 90–120 px trên màn hình.

| File (godot/assets/enemies_chibi/) | Khung | Boss | Nhận diện |
|---|---|---|---|
| lang_vuong.png | 384×384 | Lang Vương (đợt 10, hành Mộc) | sói xám khổng lồ, bờm đỏ thẫm bờm xù, sẹo ngang mắt, mắt đỏ rực, nanh to, vòng cổ xích/ngọc; gợi "trăng máu" (vệt đỏ mờ sau lưng, không chữ) |
| ho_vuong.png | 384×384 | Hồ Vương (đợt 20, hành Hỏa) | cáo chín đuôi khổng lồ, lông cam đỏ, chín đuôi xoè có đầu đuôi bốc lửa, ấn lửa trên trán, dáng kiêu kỳ |
| huyen_quy.png | 384×384 | Huyền Quy (đợt 30, hành Thổ) | rùa đá khổng lồ, mai núi đá có rune vàng phát sáng, rêu và tinh thể mọc trên mai, chân như cột đá, mắt vàng |

Quy cách (giống đợt chibi):
- PNG nền trong suốt thật (góc ảnh alpha = 0), viền sạch, không quầng trắng, không bóng đổ dưới chân, không chữ.
- Nhìn nghiêng 3/4, **quay mặt sang TRÁI** (yêu tiến từ phải sang trái).
- Căn giữa theo chiều ngang, **chân ở ~92% chiều cao khung** (sai lệch ≤ 3%), thân chiếm ~85% chiều cao khung; đuôi/hiệu ứng có thể vượt sang hai bên nhưng không ra khỏi khung.

Tự kiểm tra trước khi xong:
1. Đúng tên file và 384×384, góc alpha = 0, mặt quay trái.
2. Ghép 3 boss cạnh yêu thường cùng loài (yeu_lang / phong_ho / thach_quy) lên nền màu đá sân #B9A07F, boss ở 120 px chiều cao, yêu thường ở 60 px: nhận ra ngay boss nào là vương của loài nào, không quầng viền. Lưu ảnh ghép vào output/2026-12-03_boss_chibi/contact_sheet.png.
3. Chân mọi boss ở ~92% chiều cao khung.

Ghi từng file vào godot/assets/MANIFEST.md (file | kích thước | prompt đã dùng | ghi chú: "boss chibi, 30 đợt").

KHÔNG sửa hay xoá ảnh khác (kể cả huyet_anh_ma_quan.png). KHÔNG sửa godot/scripts/, godot/tests/, godot/data/, godot/main.tscn, project.godot. Chỉ tạo 3 file trên, sửa MANIFEST.md và ghi vào output/2026-12-03_boss_chibi/.

Khi xong, ghi báo cáo ngắn vào output/2026-12-03_boss_chibi/codex_report.md: file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
