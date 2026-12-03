Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng ImageGen như đợt trước, rồi script tạm (ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra.

Task: **vẽ lại** `godot/assets/enemies_chibi/ho_vuong.png` (Hồ Vương, boss đợt 20, hành Hỏa) theo hướng **quái thú cửu vĩ hung dữ**. Bản hiện tại (mở để đối chiếu) quá kiêu kỳ, thanh mảnh.

Thiết kế mới (thiết kế RIÊNG của Vận Kiếp, dựa trên yêu hồ chín đuôi trong truyền thuyết dân gian — KHÔNG mô phỏng nhân vật của bất kỳ anime/manga/game nào, đặc biệt không giống Cửu Vĩ/Kurama của Naruto: không dùng hoa văn quanh mắt, dáng tai, khuôn mặt hay tư thế đặc trưng của nhân vật đó):
- Quái thú to lớn, nặng nề, cơ bắp, dáng chồm tới đầy đe doạ; vẫn tỉ lệ chibi (đầu to, tròn trịa) như các yêu khác.
- Lông cam đỏ rực, sẫm dần về lưng; **chín đuôi to dày** xoè ra phía sau như ngọn lửa cuộn (đếm được đủ 9).
- Mắt đỏ rực, nhe nanh, khí lửa/khói đỏ toả quanh thân.
- Nét riêng Vận Kiếp: ấn chú vàng hình lá bùa trên trán, **xích phong ấn bằng đồng đứt gãy** quấn ở cổ chân/cổ (yêu hồ vừa phá phong ấn), hoa văn mây thủy mặc trên lông.
- Phong cách theo mục 1 design/codex-asset-brief.md và đồng bộ với lang_vuong.png, huyen_quy.png cùng thư mục.

Quy cách: 384×384, PNG nền trong suốt thật (góc alpha = 0), quay mặt sang TRÁI, nhìn nghiêng 3/4, căn giữa ngang, chân ở ~92% chiều cao (sai lệch ≤ 3%), thân ~85% chiều cao, không chữ, không bóng đổ, không quầng trắng. Ghi đè file ho_vuong.png cũ.

Kiểm tra: (1) kích thước, alpha góc, hướng mặt; (2) ghép lại 3 boss cạnh yêu thường cùng loài như contact sheet cũ, lưu đè output/2026-12-03_boss_chibi/contact_sheet.png; (3) chân ~92%.

Cập nhật dòng ho_vuong.png trong godot/assets/MANIFEST.md (prompt mới, ghi chú: "boss chibi, 30 đợt, v2 hung dữ"). KHÔNG sửa file nào khác ngoài ho_vuong.png, MANIFEST.md và thư mục output/2026-12-03_boss_chibi/. Báo cáo ngắn vào output/2026-12-03_boss_chibi/codex_report_ho_vuong_v2.md.
