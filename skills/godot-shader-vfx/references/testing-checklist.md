# Kiểm thử hiệu ứng

Chọn các tình huống liên quan. Phân biệt điều đã đo trong mô phỏng, điều đã thấy khi render và phần chưa kiểm tra.

## Mô phỏng

- [ ] So sánh bản thường với bản nâng cấp. Kiểm tra số lần phát, thời điểm, thứ tự đích, sát thương và thời lượng.
- [ ] Thử một đích, nhiều đích, thiếu đích, đích trùng vị trí, nhiều người thi triển cùng lúc.
- [ ] Thử đích di chuyển, chết giữa đòn, giáp vỡ sớm, hết hạn tự nhiên và hủy cảnh. Kiểm tra phát trùng hoặc sót hiệu ứng.
- [ ] Với vùng, ghi tâm, bán kính, khoảng cách đích và số nhịp. Thử qua mép theo cả hai trục, ngay khi hết hạn và khi mục tiêu ban đầu chết.
- [ ] Với tích lũy, thử nhiều đòn nhỏ vừa đủ ngưỡng và một đòn vượt nhiều ngưỡng. Kiểm tra riêng số lần áp dụng và số lần lóe.

## Render và bàn giao

- [ ] Dùng renderer thật. Xem khung trước, tại và sau va chạm, lúc hiệu ứng mở hết, lúc tan và khi vào trận tiếp theo.
- [ ] Kiểm tra hàng gần, hàng xa, cạnh sân, zoom, rung, vùng cắt và các tỷ lệ màn hình liên quan. Đọc thử thanh máu, chữ, số sát thương trên cảnh đông.
- [ ] Thử pause, tiếp tục, tốc độ thường và tăng tốc. Nghe nhịp âm thanh. Kiểm tra shader, callback, tài nguyên còn dùng khi thoát và chi phí GPU nếu có số đo.
- [ ] Khi tích hợp, quay lại trong game. Đối chiếu demo với bản thật, ghi khác biệt có chủ ý và cảnh báo còn lại. Không suy ra FPS khi chơi từ tốc độ xuất video.
