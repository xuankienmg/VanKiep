# Cây truyền thừa: danh sách để review

Mỗi nút có mã (TC1, PT3…) để ghi nhận xét. Giá tính bằng Đạo Vận. Cột "Cần trước": dấu "/" là chỉ cần một trong các nút, dấu "+" là cần đủ. Trong mỗi nhánh, nút xếp từ gốc ra ngoài. Lấy từ `godot/data/skill_tree.json` và `godot/locale/vi.po` ngày 2026-12-26.

| Nhánh | Nội dung | Số nút | Tổng giá |
|---|---|---|---|
| TC · Thiên Cơ | bàn chiêu mộ | 18 | 106 |
| PT · Phường Thị | hàng hoá, túi đan | 16 (3 chưa mở bán) | 90 |
| CC · Căn Cốt | chỉ số theo môn | 19 | 82 |
| CP · Công Pháp | bị động, sát thương | 16 (1 chưa mở bán) | 86 |
| TM · Tông Môn | đệ tử khởi đầu, nhân vật | 18 | 130 |
| TP · Trận Pháp | thế trận | 9 | 50 |
| HS · Hộ Sơn | tài nguyên, sống còn | 15 | 69 |
| KN · Kiếp Nạn | tăng độ khó, thưởng Đạo Vận | 8 | 38 |
| **Tổng** | | **119** | **651** |

## TC · Thiên Cơ (bàn chiêu mộ)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| TC1 | **Tịnh Khí** | Tiểu | 4 | Nhập Môn | Ô Tạp khí (ô trống) xuất hiện ít hơn trên bàn chiêu mộ. |
| TC2 | **Tam Tài Linh Ứng** | Tiểu | 3 | TC1 | Khi trúng từ 3 đường cùng lúc (Tam Tài), nhận 8 linh thạch thay vì 5. |
| TC3 | **Hoàn Khí** | Tiểu | 3 | TC1 | Khi chiêu mộ trượt, được hoàn lại 2 linh thạch. |
| TC4 | **Tái Chuyển** | Trung | 5 | TC2 | Mỗi đợt có thêm 1 lượt Cải vận (đổi lại một ô trên bàn). |
| TC5 | **Đại Diễn** | Trung | 6 | TC2 / TC3 | Lần chiêu mộ trả phí đầu tiên mỗi đợt rẻ hơn 20%. |
| TC6 | **Khí Vận Hanh Thông** | Trung | 5 | TC3 | Khí vận đầy sớm hơn: chỉ cần trượt 1 lần (thay vì 2 lần liên tiếp) là lần chiêu mộ sau chắc trúng. |
| TC7 | **Nghịch Thiên Cải Mệnh** | Trung | 5 | TC4 | Khi trượt mà chỉ thiếu một ô là trúng, nhận 1 linh lực. Dùng linh lực để quay lại một ô viền xanh. Không tốn lượt Cải vận. |
| TC8 | **Hoành Chuyển** | Trung | 5 | TC4 | Cải vận không ra Tạp khí. |
| TC9 | **Tịnh Khí II** | Trung | 5 | TC5 | Ô Tạp khí xuất hiện ít hơn nữa. Cộng dồn với Tịnh Khí. |
| TC10 | **Tiên Tri** | Trung | 5 | TC6 | Cho biết trước ô giữa của lần chiêu mộ sau là môn nào. |
| TC11 | **Tụ Linh** | Trung | 5 | TC6 | Sau khi trượt đủ 3 lần (cộng dồn qua các đợt), lần chiêu mộ sau miễn phí và chắc trúng hàng giữa. Nếu giữ ô giữa thì vẫn trả phí giữ. |
| TC12 | **Chủ Môn** | Trung | 8 | TC8 / TC9 | Mỗi đợt, trước lần chiêu mộ đầu tiên, chọn 1 môn ưu tiên. Môn đó xuất hiện nhiều hơn 30% trên bàn. |
| TC13 | **Thiên Cơ** | Trung | 7 | TC9 | Mỗi lần chiêu mộ có 30% cơ hội xuất hiện ô sao vàng. Đường trúng đầu tiên đi qua ô này cho đệ tử cao hơn một phẩm, tối đa Thiên kiêu. |
| TC14 | **Liên Hoàn** | Trung | 8 | TC9 / TC10 | Mỗi lần chiêu mộ có thể rơi ô liên hoàn tối đa 3 lần thay vì 2. |
| TC15 | **Thiên Đạo Luân Hồi** | Đại | 7 | TC4 + HS5 | Sau khi hạ boss, đợt kế tiếp có thêm 1 lượt Cải vận. |
| TC16 | **Thiên Cơ Thương Đạo** | Đại | 7 | TC3 + PT6 | Mỗi lần chiêu mộ trượt, món mua tiếp theo rẻ hơn 1 linh thạch. Cộng dồn tối đa 3, giá thấp nhất là 1. |
| TC17 | **Cơ Duyên** | Trung | 8 | TC12 | Khi chiêu mộ trúng, có 20% cơ hội được chọn 1 trong 2 tuyệt kĩ cho đệ tử có phẩm cao nhất vừa nhận. |
| TC18 | **Hoán Cung** | Đại | 10 | TC12 + TC14 | Mỗi đợt 1 lần, đổi chỗ 2 ô liền nhau trên bàn chiêu mộ, miễn phí. Thành hàng thì nhận đệ tử ngay. |

## PT · Phường Thị (hàng hoá, túi đan)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| PT1 | **Thương Lộ** | Tiểu | 3 | Nhập Môn | Giá làm mới Phường Thị giảm 1 linh thạch. |
| PT2 | **Càn Khôn Đại** | Tiểu | 3 | PT1 | Túi trữ vật chứa thêm 1 viên đan. |
| PT3 | **Đan Thương** | Tiểu | 3 | PT1 | Có thể bán đan trong túi để lấy lại một nửa giá mua. |
| PT4 | **Song Tu** | Trung | 6 | PT2 | Bắt đầu ván với 1 Tẩy Tủy Đan trong túi. Viên đan này tăng 1 tu vi cho một đệ tử. |
| PT5 | **Tân Hoá** | Trung | 5 | PT2 / PT3 | Lần làm mới Phường Thị đầu tiên mỗi đợt miễn phí. |
| PT6 | **Khách Quen** | Trung | 5 | PT3 | Món mua đầu tiên mỗi đợt rẻ hơn 2 linh thạch. |
| PT7 | **Ký Gửi** | Trung | 5 | PT4 | Có thể ghim 1 món chưa mua để giữ lại sang đợt sau. |
| PT8 | **Bảo Các** | Trung | 5 | PT5 | Thương Nhân Thần Bí bày cổ vật Tiên khí và Thần khí thường xuyên hơn. |
| PT9 | **Thương Hội** | Trung | 5 | PT6 | Cuối mỗi đợt nhận thêm 1 linh thạch. |
| PT10 | **Đại Thị** | Trung | 8 | PT7 / PT8 | Quầy Đan bày thêm 1 món hàng. |
| PT11 | **Pháp Bảo Các** | Trung | 8 | PT8 | *(chưa mở bán)* Thêm các món có tác dụng vĩnh viễn vào Phường Thị. |
| PT12 | **Tuyển Tú** | Trung | 5 | PT8 / PT9 | Phường Thị không bày cổ vật riêng của môn mà đội chưa có. Thương Nhân Thần Bí luôn có ít nhất 1 cổ vật của môn trong đội, nếu còn. |
| PT13 | **Kim Đan Đại Đạo** | Đại | 7 | PT4 + CC9 | Mỗi lần dùng đan, cả đội tăng 1% máu tối đa đến hết ván, tối đa 5%. |
| PT14 | **Phù Lục Đường** | Trung | 6 | PT10 | *(chưa mở bán)* Thêm bùa hiếm vào Phường Thị. |
| PT15 | **Vạn Bảo Lâu** | Đại | 10 | PT10 + PT12 | Khi hạ boss, được chọn cổ vật từ 4 món thay vì 3. |
| PT16 | **Đan Đỉnh Phòng** | Trung | 6 | PT12 | *(chưa mở bán)* Thêm đan hiếm vào Phường Thị. |

## CC · Căn Cốt (chỉ số theo môn)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| CC1 | **Luyện Thể** | Tiểu | 2 | Nhập Môn | Mọi đệ tử tăng 3 máu tối đa. |
| CC2 | **Bàn Thạch** | Tiểu | 3 | CC1 | Thể tu tăng 8 máu tối đa. Khi còn dưới 30% máu, Thể tu nhận ít hơn 10% sát thương. |
| CC3 | **Phong Nhận** | Tiểu | 2 | CC1 | Kiếm tu tăng 1 công. |
| CC4 | **Lôi Động** | Tiểu | 3 | CC1 | Đòn đánh thường của Lôi phù sư làm chậm yêu thêm 10%. |
| CC5 | **Thanh Tâm** | Tiểu | 2 | CC1 | Đan sư tăng 1 điểm hồi máu. |
| CC6 | **Thiết Quyền** | Tiểu | 3 | CC2 | Thể tu tăng 1 công. Cứ 5 lần mất máu vì bị yêu đánh, Thể tu phản đòn một lần, gây sát thương bằng 100% công. |
| CC7 | **Kiếm Cốt** | Tiểu | 3 | CC3 | Kiếm tu tăng 6 máu tối đa. Mỗi khi hạ một yêu, Kiếm tu hồi 3% máu tối đa. |
| CC8 | **Lôi Ấn Tâm** | Tiểu | 3 | CC4 | Lôi phù sư tăng 1 công. Lôi phù sư gây thêm 10% sát thương lên yêu đang bị làm chậm. |
| CC9 | **Ngọc Dịch** | Tiểu | 3 | CC5 | Đan sư tăng 2 điểm hồi máu. Lượng máu hồi dư biến thành khiên, tối đa bằng 15% máu tối đa của người được hồi. |
| CC10 | **Đồng Bì** | Trung | 5 | CC6 | Thể tu tăng 8 máu tối đa. |
| CC11 | **Tật Phong** | Trung | 5 | CC7 | Kiếm tu tăng 8% tốc đánh. Khi đánh thường liên tiếp cùng một yêu, mỗi đòn tăng thêm 3% tốc đánh, tối đa 12%. |
| CC12 | **Lôi Thân** | Tiểu | 3 | CC8 | Lôi phù sư tăng 6 máu tối đa. |
| CC13 | **Dược Thể** | Tiểu | 3 | CC9 | Đan sư tăng 6 máu tối đa. |
| CC14 | **Thể Pháp Song Tu** | Đại | 7 | CC15 + CP8 | Mỗi đệ tử tăng 3% máu tối đa cho mỗi bị động đã học. |
| CC15 | **Kim Cốt** | Trung | 5 | CC10 | Thể tu nhận ít hơn 5% sát thương. |
| CC16 | **Kiếm Khí Tung Hoành** | Trung | 5 | CC11 | Kiếm tu đánh xa thêm 0,5 ô. |
| CC17 | **Lôi Vực** | Trung | 5 | CC12 | Lôi phù sư đánh xa thêm 0,5 ô. |
| CC18 | **Tông Môn Hộ Thể** | Đại | 10 | CC15 + CC13 | Mọi đệ tử tăng 5% máu tối đa. Đầu mỗi trận, mỗi người nhận khiên bằng 5% máu tối đa. |
| CC19 | **Tông Môn Sát Khí** | Đại | 10 | CC16 + CC17 | Cả đội gây thêm 2% sát thương cho mỗi môn khác nhau trên sân, tối đa 8%. |

## CP · Công Pháp (bị động, sát thương)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| CP1 | **Ngộ Tính** | Tiểu | 3 | Nhập Môn | Lần hợp thành đầu tiên trong ván cho thêm 1 tu vi. |
| CP2 | **Bác Lãm** | Trung | 5 | CP1 | Khi đệ tử lên Trúc Cơ, bảng chọn có thêm 1 bị động. |
| CP3 | **Công Pháp Tinh Thông** | Trung | 4 | CP1 | Cả đội gây thêm 2% sát thương. |
| CP4 | **Truyền: Thiết Sơn Kháo** | Trung | 4 | CP2 | Thể tu mới chiêu mộ có thể mang bị động Thiết Sơn Kháo. |
| CP5 | **Truyền: Phá Giáp Kiếm** | Trung | 4 | CP2 | Kiếm tu mới chiêu mộ có thể mang bị động Phá Giáp Kiếm. |
| CP6 | **Truyền: Lôi Hỏa Phù** | Trung | 4 | CP3 | Lôi phù sư mới chiêu mộ có thể mang bị động Lôi Hỏa Phù. |
| CP7 | **Truyền: Diệu Đan Bạo Phát** | Trung | 4 | CP3 | Đan sư mới chiêu mộ có thể mang bị động Diệu Đan Bạo Phát. |
| CP8 | **Truyền: Hộ Pháp Kim Thân** | Trung | 6 | CP4 | Khi Thể tu lên Trúc Cơ, bảng chọn có thể xuất hiện bị động Hộ Pháp Kim Thân. |
| CP9 | **Truyền: Vạn Hoa Kiếm Trận** | Trung | 6 | CP5 | Khi Kiếm tu lên Trúc Cơ, bảng chọn có thể xuất hiện bị động Vạn Hoa Kiếm Trận. |
| CP10 | **Truyền: Cửu Thiên Lôi Ngục** | Trung | 6 | CP6 | Khi Lôi phù sư lên Trúc Cơ, bảng chọn có thể xuất hiện bị động Cửu Thiên Lôi Ngục. |
| CP11 | **Truyền: Bạo Khí Đan Hương** | Trung | 6 | CP7 | Khi Đan sư lên Trúc Cơ, bảng chọn có thể xuất hiện bị động Bạo Khí Đan Hương. |
| CP12 | **Vạn Pháp Truyền Thừa** | Đại | 7 | CP2 + TM4 | Cứ 3 đệ tử gia nhập, người thứ 3 học thêm một bị động của đồng môn trong đội, nếu có. |
| CP13 | **Tái Ngộ** | Trung | 5 | CP8 / CP9 | Mỗi ván một lần, có thể đổi các lựa chọn trong bảng chọn Trúc Cơ. |
| CP14 | **Công Pháp Tiến Hóa** | Đại | 8 | CP9 + CP10 | Mỗi đệ tử từ Trúc Cơ trở lên được chọn 1 bị động để tiến hóa đến hết ván. Bị động đó mạnh thêm 25% và đệ tử nhận thêm một đặc tính của môn. |
| CP15 | **Phần Thiên** | Trung | 6 | CP10 / CP11 | Cứ 4 yêu bị hạ thì con thứ 4 nổ, gây 6 sát thương cho các yêu trong 1 ô xung quanh. |
| CP16 | **Song Truyền** | Đại | 8 | CP13 + CP15 | *(chưa mở bán)* Khi hợp thành hai đệ tử khác môn, người nhận học 2 bị động. |

## TM · Tông Môn (đệ tử khởi đầu, nhân vật)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| TM1 | **Thu Đồ** | Trung | 5 | Nhập Môn | Bắt đầu ván với thêm 1 đệ tử Luyện Khí. |
| TM2 | **Thiên Phú** | Tiểu | 2 | TM1 | Đệ tử đầu tiên của ván ít nhất là Nội môn. |
| TM3 | **Chọn Truyền Nhân** | Trung | 5 | TM1 | Có thể chọn môn của đệ tử khởi đầu ở màn hình chính. |
| TM4 | **Tiên Thiên** | Trung | 5 | TM2 | Đệ tử khởi đầu có thêm 1 tu vi. |
| TM5 | **Khuếch Sơn Môn** | Trung | 5 | TM2 / TM3 | Được đưa thêm 1 đệ tử vào trận. |
| TM6 | **Hoàn Nguyên** | Tiểu | 3 | TM3 | Khi giải tán đệ tử, nhận 3 linh thạch cho mỗi tu vi thay vì 2. Đệ tử phẩm cao vẫn được nhiều hơn. |
| TM7 | **Kết Đan Đạo Quả** | Trung | 5 | TM4 | Cuối ván, mỗi đệ tử đã lên Kết Đan cho 2 Đạo Vận thay vì 1. |
| TM8 | **Truyền Công** | Trung | 8 | TM6 | Khi giải tán đệ tử có từ 3 tu vi, có thể truyền một phần ba tu vi cho đồng môn mạnh nhất trên sân thay vì nhận linh thạch. |
| TM9 | **Tẩy Tủy** | Trung | 5 | TM6 | Mỗi đợt một lần, rút lại chỉ số bẩm sinh của 1 đệ tử Luyện Khí. Có thể giữ bộ cũ. |
| TM10 | **Chân Truyền Đệ Tử** | Trung | 6 | TM3 | Khi chuẩn bị, chọn 1 đệ tử làm Chân Truyền. Người đó tăng 15% máu tối đa và công. |
| TM11 | **Song Môn Khai Sơn** | Đại | 10 | TM7 + TM9 | Bắt đầu ván với thêm 1 đệ tử Luyện Khí. Cộng dồn với Thu Đồ. |
| TM12 | **Vạn Đồ Phong** | Trung | 8 | TM8 / TM9 | Được đưa thêm 1 đệ tử vào trận. Cộng dồn với Khuếch Sơn Môn. |
| TM13 | **Tông Môn Tinh Nhuệ** | Đại | 8 | TM10 | Nếu ra trận với tối đa 6 đệ tử, cả đội tăng 20% máu tối đa và công. |
| TM14 | **Tông Môn Đại Trận** | Đại | 7 | TM10 + TP2 | Thế trận có Chân Truyền tham gia tăng 20% hiệu quả. |
| TM15 | **Ngự Thú Tông** | Đại | 12 | TM11 | Mở môn Ngự Thú sư. Ngự Thú sư có một linh hồ chặn yêu, bị hạ thì trở lại sau 5 giây. Phần lớn tuyệt kĩ của môn gọi thêm một linh hồ trong 5 giây. |
| TM16 | **Trận Đạo Tông** | Đại | 12 | TM11 | Mở môn Trận sư. Trận sư tăng 12% tốc đánh cho bản thân và đồng đội trong 2 ô. Mỗi lần dùng tuyệt kĩ, họ nhận khiên bằng 6% máu tối đa. |
| TM17 | **Khôi Lỗi Tông** | Đại | 12 | TM11 | Mở môn Khôi Lỗi sư. Khôi Lỗi sư điều khiển một mộc ngẫu bắn yêu từ xa. Tuyệt kĩ của môn chế tạo hoặc cường hóa khôi lỗi. |
| TM18 | **Thiên Môn Vạn Đệ** | Đại | 12 | TM12 | Được đưa thêm 1 đệ tử vào trận. Cộng dồn với các nút trước, tối đa 10 người. |

## TP · Trận Pháp (thế trận)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| TP1 | **Nhất Tự Trường Xà** | Tiểu | 3 | Nhập Môn | Khi 3 người đứng cùng hàng, hai người kề nhau cách tối đa 1,3 ô, cả 3 người tăng 10% tốc đánh. |
| TP2 | **Tam Tài Trận** | Trung | 4 | TP1 | Khi 3 người đứng thành tam giác, mỗi cạnh dài 0,6 đến 1,6 ô, cả 3 người nhận ít hơn 10% sát thương. |
| TP3 | **Tứ Tượng Trận** | Trung | 4 | TP1 | Khi 4 người đứng ở 4 góc hình chữ nhật, mỗi cạnh dài 0,6 đến 1,6 ô, mỗi người nhận khiên bằng 12% máu tối đa lúc đầu trận. |
| TP4 | **Tứ Môn Trận** | Trung | 6 | TP2 | Khi trên sân có đủ 4 môn khác nhau, cả đội gây thêm 12% sát thương. |
| TP5 | **Hộ Tâm Trận** | Trung | 5 | TP2 + TP3 | Khi một người có đồng đội ở cả 4 phía trong 1,3 ô, người ở giữa nhận ít hơn 20% sát thương. |
| TP6 | **Phong Lôi Trận** | Trung | 5 | TP3 | Khi Lôi phù sư đứng sau Thể tu, cùng hàng và cách tối đa 1,6 ô, đòn đánh thường của Lôi phù sư làm chậm yêu thêm 10%. |
| TP7 | **Kiếm Trận** | Trung | 6 | TP5 | Khi 3 Kiếm tu đứng gần nhau, cách tối đa 1,3 ô, cứ 4 giây mỗi người phóng kiếm khí vào yêu gần nhất, gây sát thương bằng 60% công. |
| TP8 | **Bát Quái Đại Trận** | Đại | 10 | TP7 + TP6 + TP4 | Ở tab Đội hình, chọn một thế trận đang hoạt động để tăng 50% hiệu quả của thế trận đó. |
| TP9 | **Bất Phá Sơn Hà** | Đại | 7 | TP3 + HS5 | Đầu trận, mỗi thế trận đang hoạt động cho cả đội khiên bằng 2% máu tối đa, tổng cộng tối đa 8%. |

## HS · Hộ Sơn (tài nguyên, sống còn)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| HS1 | **Tụ Bảo** | Tiểu | 2 | Nhập Môn | Bắt đầu ván với thêm 1 linh thạch. |
| HS2 | **Địa Mạch** | Tiểu | 2 | HS1 | Tăng 1 linh mạch đầu ván và 1 linh mạch tối đa. Linh mạch là máu của tông môn. |
| HS3 | **Linh Khố** | Trung | 3 | HS1 | Cuối mỗi đợt nhận thêm 1 linh thạch. Cộng dồn với Thương Hội. |
| HS4 | **Thanh Mộc Hộ Mạch** | Trung | 3 | HS2 | Tăng 1 linh mạch đầu ván và 1 linh mạch tối đa. Cộng dồn với Địa Mạch. |
| HS5 | **Hộ Sơn Trận** | Trung | 3 | HS2 | Lần thua đợt đầu tiên trong ván chỉ mất một nửa số linh mạch. |
| HS6 | **Tụ Bảo II** | Tiểu | 3 | HS3 | Bắt đầu ván với thêm 5 linh thạch. Cộng dồn với Tụ Bảo. |
| HS7 | **Bại Trung Cầu Thắng** | Tiểu | 3 | HS3 | Mỗi lần thua đợt, nhận thêm 3 linh thạch bù. |
| HS8 | **Hồi Nguyên** | Trung | 3 | HS4 | Đan sư hồi gấp đôi máu cho đồng đội còn dưới 30% máu. |
| HS9 | **Hộ Sơn Đại Trận** | Trung | 8 | HS5 | Sau khi thắng đợt 10 và đợt 20, Hộ Sơn Trận có thể kích hoạt thêm một lần. |
| HS10 | **Sinh Lợi** | Trung | 5 | HS6 | Cuối mỗi đợt, nhận thêm 1 linh thạch cho mỗi 20 linh thạch đang giữ, tối đa 2. |
| HS11 | **Trảm Yêu Hồi Mạch** | Trung | 5 | HS7 | Khi thắng đợt boss, hồi 2 linh mạch. |
| HS12 | **Bất Diệt Đan** | Trung | 6 | HS8 + HS9 | Mỗi trận, đệ tử đầu tiên bị hạ sẽ sống lại với 30% máu. |
| HS13 | **Trấn Sơn Chi Bảo** | Trung | 6 | HS10 + HS11 | Bắt đầu ván với 1 cổ vật Linh khí ngẫu nhiên. |
| HS14 | **Nghịch Thiên Tục Mạch** | Đại | 7 | HS11 + TC6 | Mỗi lần hạ một trong 2 boss đầu tiên, tăng 1 linh mạch tối đa và hồi 1 linh mạch. |
| HS15 | **Đạo Tâm** | Đại | 10 | HS12 + HS13 | Mỗi boss trong 2 boss đầu tiên bị hạ cho thêm 1 Đạo Vận. Thắng ván cho thêm 2 Đạo Vận. |

## KN · Kiếp Nạn (tăng độ khó, thưởng Đạo Vận)

| Mã | Nút | Bậc | Giá | Cần trước | Tác dụng |
|---|---|---|---|---|---|
| KN1 | **Huyết Kiếp** | Trung | 3 | Nhập Môn | Yêu có thêm 25% máu. Bật trước ván để nhận thêm 15% Đạo Vận. |
| KN2 | **Sát Kiếp** | Trung | 3 | KN1 | Yêu gây thêm 20% sát thương. Bật trước ván để nhận thêm 15% Đạo Vận. |
| KN3 | **Bần Kiếp** | Trung | 4 | KN1 | Linh thạch thưởng cuối đợt và tiền lãi giảm 20%. Bật trước ván để nhận thêm 20% Đạo Vận. |
| KN4 | **Thiên Lôi Kiếp** | Trung | 5 | KN2 + KN3 | Cứ 6 giây, sét giáng xuống vùng được báo trước 1 giây, gây mất 12% máu tối đa. Bật trước ván để nhận thêm 25% Đạo Vận. |
| KN5 | **Vô Đan Kiếp** | Trung | 5 | KN3 | Không dùng được đan. Đệ tử đủ tu vi đột phá mà không cần đan. Bật trước ván để nhận thêm 25% Đạo Vận. |
| KN6 | **Tán Linh Kiếp** | Trung | 4 | KN2 | Linh mạch đầu ván và linh mạch tối đa giảm 30%. Bật trước ván để nhận thêm 20% Đạo Vận. |
| KN7 | **Cô Đạo Kiếp** | Đại | 6 | KN4 | Chỉ được đưa tối đa 5 đệ tử vào trận. Bật trước ván để nhận thêm 35% Đạo Vận. |
| KN8 | **Vạn Kiếp** | Đại | 8 | KN6 + KN7 + KN5 | Boss có biến thể và chiêu mới. Cần đạt Hóa Thần. Bật trước ván để nhận thêm 50% Đạo Vận. |
