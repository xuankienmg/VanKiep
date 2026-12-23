# Quy ước hiệu ứng Cultivation Slots

Áp dụng khi dùng [godot-shader-vfx](../skills/godot-shader-vfx/SKILL.md) trong dự án này. Các gói trong `output/` là bản tham khảo cục bộ, có thể thiếu trên máy khác. Đối chiếu với mã đang chạy trong `godot/scripts/` và shader trong `godot/assets/fx/shader/`.

- Không vẽ dây liên kết giữa nhân vật. Dùng dấu ấn, hào quang tại từng người hoặc phản ứng tại đích.
- Đặt bộ đếm Chưởng Tâm Lôi gọn phía trên thanh máu. Đặt phản ứng giảm hồi chiêu trên thanh tuyệt kĩ bên dưới. Giữ số sát thương dễ đọc.
- Tận dụng khoảng trời phía trên bằng `battle_view.gd` và `sky_y()`. Kiểm tra mây Ngự Lôi, thiên ấn và các tia sét trong khung sân thực tế.
- Khi port bản Hoá, kiểm tra `data.gd`, `actives.gd`, `tk_scene.gd` và `battle_view.gd`. Kiểm tra bị động trong `passive_fx.gd`. Tránh thay đổi chiêu khác dùng chung cơ chế.

| Bản tham khảo | Điều cần giữ khi kiểm tra |
|---|---|
| hong-chan-tam-gioi-demo-v1 | Gầm vọng sau 0,6 giây mô phỏng, sóng xanh nhỏ hơn, không mở lại cảnh. |
| minh-vuong-phan-chan-demo-v1 | Chuông vỡ một lần khi giáp vỡ hoặc hết hạn, mảnh văng từ vị trí chuông. |
| long-hanh-demo-v1 | Ba móng xanh đi theo đích chính, sóng vàng ở điểm chạm. |
| luu-tinh-vu-demo-v1 | Ba kiếm tổng cộng, cách 1/6 giây. Thiếu đích thì kiếm dư hội tụ. |
| kiem-tran-di-hinh-demo-v2 | Đại Canh Hoá đứng yên, bán kính cơ sở 2 ô, bản thường 1,5 ô. Nhốt 3 giây, chém luân phiên 10 nhịp. Bản V1 bám đích đã cũ. |
| ho-phap-kim-than-demo-v1 | Mỗi 10% máu mất tích lũy giảm hồi chiêu. Kiểm tra 6% rồi 4% và một lần 20%. |
| ngu-loi-may-cao-v1 | Mây không bị cắt khi camera phóng gần, sét vẫn chạm đích. |
| Độc Kinh và Lăng Ba | Giữ số lớp độc đúng trạng thái, nở hoa tại chỗ chết. Tách tàn ảnh né khỏi dấu hiệu đứng một mình. |

Chạy `godot --headless --path godot -s res://tests/active_test.gd` khi thay đổi cơ chế. Dùng `godot/tests/tk_demo.gd` để dựng cảnh với renderer thật. Bật bản Hoá trong kịch bản thử khi cần. Kiểm tra cả tốc độ 1× và 2×.
