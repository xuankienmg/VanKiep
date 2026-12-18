---
name: godot-shader-vfx
description: Tạo, chỉnh và kiểm tra hiệu ứng kỹ năng 2D realtime trong Godot 4 bằng canvas_item shader, GPUParticles2D, mesh, ribbon trail và GDScript. Dùng khi người dùng muốn effect bằng shader, đạn phép, luồng sáng, chiêu tu tiên, hiệu ứng như video mẫu, chuyển động mềm không dùng sprite sheet, kiếm khí, tia liên tục, khiên, buff hoặc vùng tác động. Không áp dụng cho yêu cầu chỉ vẽ sprite sheet hay hoạt ảnh nhân vật.
---

# Hiệu ứng realtime trong Godot 4

Tôn trọng lựa chọn mới nhất của người dùng. Khi sửa một phần, giữ nguyên các phần, nhịp và mốc đã được duyệt. Nếu họ yêu cầu shader realtime, dùng hình học và thời gian lúc chạy. Không lấy atlas, chuỗi ảnh hay video làm nguồn chuyển động. MP4 chỉ dùng xem thử.

## Tài liệu theo công việc

- Khi thiết kế hiệu ứng mới, trạng thái bị động hoặc bản nâng cấp, đọc [Mẫu hiệu ứng theo cơ chế](references/effect-design-patterns.md).
- Khi đưa demo vào game, sửa điểm neo, camera hoặc nhịp đánh, đọc [Tích hợp với gameplay](references/gameplay-integration.md). Nếu dự án có `docs/godot-vfx.md`, đọc thêm quy ước tại đó.
- Khi kiểm tra và bàn giao, chọn các tình huống phù hợp trong [Danh sách kiểm thử](references/testing-checklist.md).

## Quy tắc tạo hình bằng linh khí

Mặc định mọi chiêu thức đều do linh khí ngưng tụ. Áp dụng cho tất cả chủ thể do chiêu tạo ra, kể cả kiếm, linh thú, xiềng xích, hộ thuẫn, băng và trận pháp. Giữ nhân vật thật và cảnh nền riêng. Chọn màu theo thuộc tính hoặc chỉ dẫn riêng từng chiêu.

- Tụ khí từ các hạt và dòng sáng có hướng. Cho đường viền và điểm sáng đặc trưng xuất hiện trước, rồi mới lấp dần bằng các lớp khí bán trong suốt.
- Khi thành hình, giữ dòng năng lượng chuyển động bên trong, mép sáng biến thiên và khoảng hở nhìn xuyên được. Dùng tranh đơn làm mặt nạ đường nét nếu cần. Tránh hiện vật thể đặc, kim loại hoặc nguyên ảnh chỉ thay độ mờ.
- Khi phát chiêu, dẫn luồng khí theo hướng tác động. Khi kết thúc, cho hình vỡ thành vệt và hạt tan dần. Kiểm tra riêng khung tụ khí, thành hình và tản khí.
- Với hiệu ứng tức thì, rút ngắn các pha theo mốc gameplay. Giữ thời gian và phạm vi tác động đã định.

## Chọn phạm vi

- Kiểm tra cấu trúc dự án, phiên bản Godot, renderer và bản hiệu ứng gần nhất. Nếu đã có cảnh phù hợp, phát triển tiếp trên bản sao mới. Mặc định tạo demo riêng tại `output/<ten-chieu>-demo-vN/`, không ghi đè phiên bản trước. Chỉ tích hợp vào game khi được yêu cầu.
- Nếu có ảnh hoặc video mẫu, xem trực tiếp. Tách các đặc tính quan sát được như dáng đầu chiêu, nhịp uốn, hướng hạt, độ sáng, màu và thời điểm va chạm. Không suy diễn công nghệ gốc từ video. Dùng mẫu làm định hướng cho thiết kế riêng.
- Với hiệu ứng mới, chọn hình dáng và chuyển động đúng chủ đề. Hỏa dùng dải xé và tàn lửa, lôi dùng nhánh lóe ngắn, độc dùng cuộn khói chậm. Không mặc định gắn hoa, bướm hoặc trận pháp cho mọi chiêu.

## Thiết kế riêng cho từng chiêu

Xác định chủ thể, cách thi triển, thuộc tính, điểm neo, hướng, kích thước, thời lượng và mốc tác động. Ưu tiên dữ liệu game và yêu cầu người dùng. Với thông tin còn thiếu, tự chọn phương án phù hợp và nói ngắn gọn giả định. Khi chỉ có tên chiêu, suy ra dáng đặc trưng từ tên. Dựng cảnh mới từ ý tưởng đó. Skill này không phụ thuộc vào bất kỳ project mẫu nào.

| Loại | Cách dựng | Điểm cần kiểm tra |
|---|---|---|
| Kiếm khí, phi kiếm | Mesh hoặc trường khoảng cách có mũi, sống và cạnh sáng. Xoay theo tiếp tuyến. Vệt kéo từ chuôi, lóe tại điểm trúng | Đọc rõ hình kiếm trong chuyển động nhanh, mũi chạm đúng đích |
| Đạn phép | Lõi, vệt theo quỹ đạo, hạt rơi lại và xung khi trúng | Tách chuyển động nội tại và đường bay |
| Chém, quét | Cung theo góc, mép trước sáng, mép sau thu dần | Tâm quay và tầm quét đúng, không hóa thành đạn |
| Tia, luồng liên tục | Dải nối hai điểm với nhiễu trượt theo chiều dài | Cập nhật cả hai đầu khi mục tiêu di chuyển |
| Mưa kiếm, sét, giáng từ trời | Nhiều nhánh hoặc vật thể có lịch rơi riêng, nổ tại vị trí tiếp đất | Đếm đúng từng lần trúng, tránh chớp đồng loạt |
| Vùng tác động, triệu hồi | Báo vùng, phát sáng theo bán kính, dựng hình từ mặt đất, tàn dư | Biên vùng khớp gameplay, xử lý phối cảnh mặt đất |
| Khiên, hồi phục, buff, debuff | Bám chủ thể, vòng đời vào, duy trì, kết thúc. Dùng viền, sóng, hạt theo ý nghĩa | Không che nhân vật, không tự thêm pha gây sát thương |

Chọn kỹ thuật theo hình cần vẽ. Dùng canvas_item với hàm khoảng cách cho cạnh sắc, gradient cho quầng, ArrayMesh hoặc đường cong cho lụa, GPUParticles2D cho hạt rời. Phối hợp khi có lợi. Không ép mọi chiêu có cùng cấu trúc, thời lượng hay bảng màu. Các cấp khác nhau nên đổi cả hình thái và nhịp.

Trong Godot 4, tạo project.godot và cảnh Node2D chạy độc lập nếu chưa có project. Đặt shader trong file .gdshader, điều phối bằng GDScript. Cung cấp cách chạy lại. Với chiêu bay, có thể thêm chế độ giữ đầu chiêu tại chỗ để kiểm tra vệt. Dùng phím tắt hoặc tham số tùy thiết kế, ghi rõ cách dùng.

## Dựng chuyển động

1. Dùng một đồng hồ theo giây, cập nhật bằng delta, truyền thời gian và vị trí cho từng ShaderMaterial. Tránh dùng TIME độc lập nếu cần dừng hoặc tua. Tách material giữa các lần thi triển để uniform không ảnh hưởng lẫn nhau.
2. Với chiêu bay, giữ đầu chiêu dễ nhận ra. Với đạn di chuyển, cho đuôi bám quỹ đạo vừa đi qua. Với đạn đứng yên, cho pha sóng chạy từ đầu về đuôi. Thay đổi độc lập tốc độ, độ dài, độ dày và biên độ giữa các dải. Vuốt mảnh ở cuối. Tránh cho mọi dải dao động cùng nhịp.
3. Khi có hạt, dùng GPUParticles2D cho bụi, tàn lửa và tia nhỏ. Đặt local_coords=false khi muốn hạt lưu lại sau đầu đạn. Chỉnh lifetime, vận tốc, hướng, gradient màu và vùng visibility_rect. Khi trúng, ngừng phát đuôi, kích hoạt burst một lần, để hạt cũ tắt tự nhiên.
4. Nếu chiêu có hình nở, neo hình nở ở điểm chạm. Dùng các đường cong có độ dài, độ trễ, góc mở và độ cong riêng. Xếp lớp sau trước, giữ khoảng trống giữa các nét, thêm quầng sáng vừa đủ thấy lõi. Tránh phóng to đồng loạt.
5. Khi tích hợp, dùng tọa độ cục bộ của cảnh chiến đấu. Thay vòng lặp demo bằng phát một lần, nối sự kiện trúng với lịch chiến đấu hiện có, dọn node sau khi hạt tắt. Không tự sửa sát thương hay khóa lượt. Với nhiều chiêu đồng thời, giới hạn vùng phủ shader, kiểm tra overdraw và số hạt trên thiết bị đích.

## Chiều sâu, chất liệu và sức nặng

Khi tạo mới hoặc làm đẹp một chiêu, xác định hình ảnh người chơi cần nhận ra ngay ở kích thước trong trận. Dừng tại khung mạnh nhất và thử bỏ lớp sáng cộng. Nếu chỉ còn các nét hoặc vòng tròn khó phân biệt, sửa hình khối, hướng và độ dày trước khi thêm quầng sáng.

- **Tạo hình theo chất liệu.** Chọn một hình chính. Dùng mesh hoặc trường khoảng cách cho mặt tối, mặt hứng sáng và cạnh sắc. Dùng nhiễu ở tỉ lệ nhỏ hơn để phá đều ở mép. Giữ cấu trúc lớn ổn định theo tọa độ cục bộ, chỉ cho dòng khí, độ sáng hoặc mép tan thay đổi. Ví dụ, băng có mặt cắt và vân sáng trong lõi, gió có bản cong mỏng dần, sét có trục sáng và nhánh tắt lệch nhịp.
- **Phân lớp có chủ đích.** Đặt bóng, vết tích và ánh hắt dưới chân. Đặt chủ thể tại đúng độ sâu. Chỉ đưa phần văng ra trước máy quay lên lớp trên. Giữ khoảng trống quanh mặt, động tác và mục tiêu. Dùng màu tối hoặc bán trong suốt để tách khối, dành blend_add cho phần phát sáng. Chỉ dùng các lớp phù hợp với chiêu.
- **Cho thấy nguyên nhân và phản ứng.** Neo điểm phát theo bàn tay, miệng, chân hoặc đầu chiêu. Chuyển từ tụ lực sang phát lực nhanh, rồi cho các lớp tắt lệch nhau. Đòn nặng có thể dùng chuyển trọng tâm, vật chất bật lên và rơi theo quỹ đạo, dư chấn tắt chậm. Đòn thường giữ gọn. Hồi phục có thể dẫn khí từ nguồn tới từng đồng minh rồi thấm vào thân. Với khiên, cho ánh sáng chạy trên bề mặt quanh điểm chạm. Giữ tư thế đã duyệt nếu người dùng yêu cầu.
- **Đồng bộ theo không gian.** Với sóng lan, dùng thời gian cục bộ `local_t = elapsed - distance / speed` cùng đơn vị cho shader, hạt và phản ứng minh họa. Chưa tới nơi thì ẩn lớp va chạm. Chặn thời gian âm trước khi gọi hàm phát hạt, tránh ép về 0 khiến tia xuất hiện khi đứng chờ. Với đòn tức thời, giữ mốc trúng gốc và chỉ cho dư ảnh lan sau đó. Không tự thêm hất tung, choáng, đổi sát thương hay trì hoãn sự kiện chiến đấu.
- **Kiểm tra độ rõ.** Xem ở tốc độ thật và dừng ngay trước, đúng lúc, ngay sau va chạm, lúc tan. Kiểm tra trên nền sáng và tối khi có thể. Nếu bị lóa, giảm diện tích lõi trắng và độ chồng sáng. Nếu chuyển động cứng, kiểm tra điểm neo, nhịp và độ trễ giữa các lớp trước khi tăng số hạt. Khi sửa bản đã duyệt, so sánh cùng góc máy và cùng mốc thời gian.

### Mẫu tùy chọn cho chiêu làm biến dạng mặt đất

Khi cần nứt đất, sóng địa lực hoặc vùng dung nham, xem [shader mặt đất Địa Chấn V3](assets/fault.gdshader). Sao chép vào project đích trước khi chỉnh. Đây là lớp nền, kết hợp riêng với đá trồi, bụi và mảnh vỡ nếu cần.

- Mẫu dùng ColorRect 960 × 340 dưới nhân vật, điểm dậm tại (720, 170) trong rect, lan về bên trái. Đặt góc trên trái bằng điểm dậm trừ điểm neo. Truyền uniform `age` theo giây so với lúc dậm, âm khi tụ lực. Ví dụ V3 dùng từ −0,7 tới 2,6 giây. Khi đổi hướng, tầm hoặc phối cảnh, chỉnh cả mặt nạ, điểm neo và tọa độ đo khoảng cách theo sân thực tế.
- Khoảng cách tới hai tâm Voronoi gần nhất tạo biên khe nứt. Tách nền đá tối, mép nóng và lõi sáng. Mẫu dùng `length(p * vec2(1.0, 3.1)) * 0.00069` giây trễ. Dùng cùng công thức cho các điểm ở xa trục. Giữ hạt giống cố định để đá không đổi chỗ qua từng khung. Giảm chiều cao đá phía trước nếu che nhân vật.
- Giới hạn vùng chạy shader theo tầm nhìn. Khi nhiều chiêu chồng nhau, đo chi phí trên renderer đích trước khi nhân thêm lớp nhiễu hoặc ô Voronoi.

## Kiểm tra và bàn giao

Chạy các lệnh sau trên bản sao, thay godot bằng tên executable tại máy. Đặt đường dẫn xuất bên ngoài thư mục dự án và dùng tên mới cho từng phiên bản.

~~~sh
godot --headless --path <demo> --quit-after 3
godot --path <demo> --fixed-fps 60 --write-movie <preview.avi> --quit-after 180
godot --path <demo> --fixed-fps 60 --write-movie <hold.avi> --quit-after 180 -- --hold
ffmpeg -i <preview.avi> -an -c:v libx264 -crf 15 -pix_fmt yuv420p -movflags +faststart <preview.mp4>
~~~

- Thay 180 bằng số khung tương ứng thời lượng và FPS đã chọn. Chỉ kiểm tra hold khi chiêu có chế độ này. Headless giúp phát hiện lỗi script. Xác nhận biên dịch shader và hình ảnh bằng renderer thật. Đọc log kể cả khi mã thoát bằng 0.
- Xem các khung liên tiếp quanh mốc đánh, lúc mở hết và lúc tan. Kiểm tra viền bị cắt, nhảy vị trí, cháy trắng, hạt còn sót, vòng lặp và thao tác tạm dừng. Chỉnh lỗi thấy được rồi quay lại. Khi báo hiệu năng, phân biệt thời gian GPU, tốc độ ghi phim và FPS thực tế.
- Gửi MP4, đường dẫn project.godot và ZIP chứa mã nguồn cùng mọi phụ thuộc cần thiết. Loại cache .godot, log và file quay thô. Nêu chế độ điều khiển, phần đã thử, giới hạn và trạng thái tích hợp. Nếu thiếu renderer, nói rõ chưa kiểm tra hình ảnh.
