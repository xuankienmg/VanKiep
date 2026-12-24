# Động tác rảnh của đệ tử (2026-12-24)

Mục tiêu: ngoài đứng thở, đệ tử thỉnh thoảng làm một động tác riêng của môn. Chỉ hình ảnh, không đụng luật hay `battle.gd`.
Hướng đã duyệt: dùng rối xương đang có, không vẽ thêm tư thế. Đã làm đủ 7 môn (Kiếm tu, Thể tu duyệt trước).

| Môn | Động tác 1 | Động tác 2 |
|---|---|---|
| Kiếm tu | Kiếm bay xoay rồi về tay | Vuốt kiếm, thân kiếm loé sáng |
| Thể tu | Đấm gió hai nhát bằng tay trước: nhanh, rồi lấy đà nhát mạnh (tay sau dính thân, không đấm được) | Gồng người, dậm chân, bụi bay |
| Lôi tu | Phẩy lá bùa, tia sét nhỏ | Lá bùa xẹt điện, giật mình |
| Đan sư | Tung viên đan rồi hứng lại | Nâng lò hương, khói bay tới mũi, gật nhẹ |
| Ngự thú | Lắc chuông, vòng âm lan | Đầu thú trên vai cựa quậy rồi gầm nhẹ |
| Khôi lỗi | Giật dây, dây rung sáng | Hai tay múa lần lượt |
| Trận sư | Bát quái xoay nhanh, toả sáng | Nâng bát quái lên ngắm, gật đầu |

- **Dữ liệu:** `data/rigs/<ảnh>.json` mục `acts`: `[{name, dur, keys, fx}]`; `keys` cùng dạng `attack.keys`, đầu và cuối về 0 (góc quay cuối được là bội của 2π); `fx`: `[{kind, t, dur, bone, a, b}]`.
- **Phát:** `cutout_rig.gd` `play_act(i)` / `stop_act()` (tắt êm 0,15 giây). Động tác cộng lên nhịp thở; tóc, áo tự bay bằng lò xo.
- **Lịch:** `idle_acts.gd` (hàm thuần, không Node). Lúc chuẩn bị mỗi người cách 6–14 giây, cả sân tối đa 2 người cùng lúc. Bị kéo, đang triệu hồi, đang chọn người dùng đan thì không diễn.
- **Trận:** đang đánh thì không diễn, động tác dở tắt êm. Thắng đợt: người còn sống ăn mừng bằng một động tác, lệch nhau một chút, gọn trong 2 giây trước khi về pha chuẩn bị.
- **Kiểm tra:** `fx_test` soát dữ liệu động tác, tắt êm và lịch; xem bằng `cutout_demo.gd` phím 5 / 6.
