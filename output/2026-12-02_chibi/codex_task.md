Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Task: vẽ lại toàn bộ nhân vật trên sân đấu của Vận Kiếp theo phong cách **chibi**.

Bối cảnh: sân đấu vừa được thu hẹp và tăng chiều sâu; nhân vật hiện tại (tỉ lệ người thật, ảnh đính kèm kiem_tu.png) quá cao so với sân. Cần bản chibi nhỏ gọn, dễ đọc ở cỡ 40–70px trên màn hình. Phong cách chung theo mục 1 của design/codex-asset-brief.md (thủy mặc + game 2D sạch, bảng màu mực tối / giấy cũ / vàng kim, nguồn sáng trên-trái).

Quy cách chibi chung:
- Tỉ lệ đầu : thân khoảng 1 : 1,5 (đầu to, thân ngắn, tay chân gọn), mắt to có hồn nhưng giữ khí chất tu tiên, không quá trẻ con.
- Nhìn nghiêng 3/4. Đệ tử quay mặt sang **phải**. Yêu quay mặt sang **trái**.
- PNG nền trong suốt thật, viền sạch, không quầng trắng, không bóng đổ dưới chân (game tự vẽ bóng), không chữ.
- Nhân vật căn giữa theo chiều ngang, **chân chạm mép dưới cách đáy ~8% chiều cao**, chiếm ~85% chiều cao khung (vũ khí có thể vượt ra hai bên nhưng không ra khỏi khung).
- Giữ đặc điểm nhận diện của bản cũ (trang phục, màu chủ đạo, vũ khí) để người chơi nhận ra ngay. Mở từng ảnh cũ để đối chiếu trước khi vẽ.
- Silhouette 4 đệ tử phải khác nhau rõ khi thu còn 40px.

Đệ tử — ghi vào godot/assets/characters_chibi/ (256×256, cùng tên file với bản cũ trong godot/assets/characters/):
| File | Môn | Nhận diện |
|---|---|---|
| the_tu.png | Thể tu (Kim Cang Môn) | võ tăng cơ bắp, đầu trọc hoặc búi ngắn, áo vàng nâu hở vai, nắm đấm/thế quyền, chắc nịch |
| kiem_tu.png | Kiếm tu | tóc dài buộc cao, áo trắng xanh tay rộng, một thanh kiếm thẳng (jian) bay lơ lửng hoặc cầm tay |
| loi_phu_su.png | Lôi phù sư | áo tím đậm, tay cầm lá bùa vàng có tia sét, vài tia điện nhỏ quanh tay |
| dan_su.png | Đan sư | áo xanh ngọc, ôm lò đan nhỏ hoặc hồ lô, khói linh khí xanh nhạt |

Yêu — ghi vào godot/assets/enemies_chibi/ (giữ đúng kích thước khung và tên file như bản cũ trong godot/assets/enemies/):
| File | Khung | Nhận diện |
|---|---|---|
| yeu_lang.png | 192×192 | sói yêu xám, mắt đỏ, dữ nhưng tròn trịa kiểu chibi |
| phong_ho.png | 160×160 | cáo gió nhỏ, đuôi to cuộn gió |
| thach_quy.png | 224×224 | rùa đá to, mai đá rêu phong |
| huyet_anh_ma_quan.png | 384×384 | boss ma quân áo đen đỏ, hào quang máu, vẫn chibi nhưng uy hiếp, to và nổi bật nhất |
| huyet_anh_phan_than.png | 160×160 | phân thân của boss: cùng thiết kế, nhỏ hơn, nửa trong suốt/khói đỏ |

Tự kiểm tra trước khi xong:
1. Kích thước và tên file đúng như bảng; nền trong suốt (góc ảnh alpha = 0).
2. Ghép 4 đệ tử + 5 yêu lên một ảnh nền màu đá sân (#B9A07F) ở cỡ 64px chiều cao: phân biệt rõ từng loại, không quầng viền, hướng mặt đúng.
3. Chân mọi nhân vật nằm ở ~92% chiều cao khung (sai lệch ≤ 3% khung).

Ghi từng file vào godot/assets/MANIFEST.md (file | kích thước | prompt đã dùng | ghi chú: "chibi, đợt 6").

KHÔNG sửa hay xoá ảnh cũ trong godot/assets/characters/ và godot/assets/enemies/. KHÔNG sửa godot/scripts/, godot/tools/, godot/tests/, godot/main.tscn, project.godot, và không xoá file nào khác.

Khi xong, trả lời ngắn: danh sách file đã tạo kèm kích thước, kết quả 3 bước kiểm tra, điểm nào chưa đạt.
