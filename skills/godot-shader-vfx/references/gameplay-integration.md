# Tích hợp với gameplay Godot 4

## Từ demo đến trận thật

1. Đọc cấu hình chiêu, nơi chọn đích, xử lý sát thương, tạo sự kiện và lớp vẽ. Kiểm tra các chiêu khác dùng chung loại xử lý. Ghi rõ số đòn tổng cộng, đòn phụ, bán kính hiệu lực và điều kiện kết thúc.
2. Khi chỉ đổi VFX, bảo toàn sát thương, thứ tự chọn đích, hồi chiêu và luật chiến đấu. Dùng sự kiện thật để phát hình. Loại bỏ lần phát tạm bị thay thế, giữ đường chạy của bản thường.
3. Phân biệt thời gian mô phỏng, thời gian trình diễn và thời gian thực. Truyền tuổi hiệu ứng từ đồng hồ phù hợp vào shader để đồng bộ pause, tốc độ trận và hit-stop. Tránh dùng TIME cho nhịp phải dừng theo trận.
4. Với chuỗi đòn cùng cảnh, tính `age = clock - first_impact - index * gap`. Ví dụ 10 khung ở 60 FPS tương ứng 1/6 giây dù bản ghi chạy 30 FPS. Giá trị âm dành cho pha báo trước. Đồng bộ âm thanh, chớp và phản ứng từng đích. Nếu đích lặp, tránh ghi đè thời điểm trúng đầu tiên bằng lần cuối.
5. Với trạng thái có thể vỡ sớm, dùng một sự kiện kết thúc duy nhất. Thử cả hết hạn, bị phá, người giữ chết và khởi động lại trận. Tách điều kiện hiển thị khỏi điều kiện gây sát thương theo thiết kế.

## Điểm neo và hệ tọa độ

- Giữ định danh người tung chiêu và đích. Nhiều nhân vật có thể trùng tọa độ. Bám tay khi tụ lực, thân khi đích bị đẩy, chân khi vẽ vùng. Chốt điểm va chạm nếu dư âm phải ở lại sau khi đích đi khỏi.
- Với vùng cố định, lưu tâm lúc đặt. Chỉ cập nhật tâm mỗi khung khi cơ chế thật sự bám đích. Lấy bán kính sau nâng cấp và buff từ sự kiện của trận. Nếu mỗi ô tương ứng sx, sy pixel và shader vẽ viền tại tỷ lệ q của bán kính hình, dùng hai bán trục `r * sx / q` và `r * sy / q`. Kiểm tra mép bằng một đích phía trong và một đích phía ngoài.
- Với hiệu ứng từ trời, đổi mép trên vùng sân nhìn thấy về tọa độ lớp vẽ bằng phép biến đổi nghịch. Tính cả vùng cắt của Control cha, zoom và chỗ cho quầng sáng, rung. Cho mây và gốc tia dùng chung điểm neo. Chỉ đổi điểm xuất phát khi nâng mây.
- Với UI, đọc vị trí thanh sau khi bố trí, kiểm tra thanh bị ẩn, đầy hoặc chồng lên nhãn khác. Tránh áp dụng camera hai lần.

## Chi phí và vòng đời

Dùng chung Shader, tách ShaderMaterial khi thông số khác nhau. Giới hạn vùng vẽ theo diện tích tác động. Với hiệu ứng thường xuyên, tái sử dụng node và đặt lại tuổi, biến shader, độ sáng, đích và trạng thái ẩn khi tái dùng. Giảm ánh cộng dồn khi nhiều chiêu chồng nhau. Dọn node, callback và tham chiếu khi đổi cảnh, hủy chiêu hoặc kết thúc trận.
