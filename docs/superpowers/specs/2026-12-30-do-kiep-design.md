# Độ kiếp khi đột phá

Ngày 2026-12-30 · **Đã làm, chưa đo cân bằng** · Lấy ý từ mục 2 của [spec roguelite](2026-12-02-roguelite-mo-rong-design.md), chỉnh theo luật đột phá bằng đan hiện hành.

## 1. Mục tiêu

- Đột phá lên Kết Đan và Nguyên Anh phải có rủi ro và cần chuẩn bị đội hình, không chỉ cần linh thạch.
- Người chơi luôn biết rõ: ai đang độ kiếp, còn mấy tia, **thành công hay thất bại**, và vì sao.
- Trận vẫn tất định: không có tỉ lệ may rủi.

Ngoài phạm vi: kiếp cho Trúc Cơ, kiếp thương (giảm chỉ số sau thất bại), cổ vật / nút cây kĩ năng riêng cho độ kiếp.

## 2. Luật

### 2.1 Bắt đầu

- Trúc Cơ: giữ nguyên, dùng đan là lên ngay.
- Kết Đan, Nguyên Anh: dùng đan thì mất đan, đệ tử vào trạng thái **chờ kiếp** (`u.kiep = true`). Cảnh giới chưa đổi, chưa có thẻ.
- Mỗi đợt chỉ một người chờ kiếp. Đã có người thì không dùng được đan Kết Đan / Nguyên Anh cho người khác (không mất đan, có nêu lý do).
- Người chờ kiếp không hợp thành được, cả khi là người nhận lẫn người bị hợp. Giải tán vẫn được, mất luôn viên đan.
- Thử thách Vô Đan (`trial("pills")`): nút đột phá miễn phí cũng đi qua độ kiếp.

### 2.2 Thiên lôi

| Kiếp | Số tia | Giây rơi | Sát thương mỗi tia (máu tối đa) |
|---|---|---|---|
| Kết Đan | 3 | 4 · 8 · 12 | 25% |
| Nguyên Anh | 5 | 4 · 7 · 10 · 13 · 16 | 30% |

- Đồng đội trong bán kính 0,6 quanh người độ kiếp chịu 50% số phần trăm đó, tính theo máu tối đa của chính họ.
- Giảm sát thương, khiên và miễn thương tác dụng bình thường. **Không né được.**
- Sét không giảm hồi chiêu qua `HURT_CDR`, không kích hoạt Hộ Pháp Kim Thân, không bị phản đòn. Nếu không, độ kiếp thành cách nạp tuyệt kĩ.
- Thế Mệnh Khôi, hồi sinh và Bất Diệt Đan được phép cứu: đó là chuẩn bị của người chơi.

### 2.3 Kết quả

Xét ở cuối mỗi bước mô phỏng, sau mọi hiệu ứng hồi sinh. Kết quả chốt một lần và không đổi nữa.

| Tình huống | Kết quả |
|---|---|
| Còn sống sau tia cuối | Thành công (sau đó có ngã trong trận vẫn tính) |
| Thắng trận trước tia cuối, người độ kiếp còn sống | Thành công, mây kiếp tan |
| Ngã trước khi xong tia cuối, dù do sét hay do yêu | Thất bại |
| Trận thua trước tia cuối (kể cả hết giờ) | Thất bại |

- **Thành công:** cảnh giới lên khi hết trận, rồi có lượt chọn thẻ như hiện nay. Đợt thua nhưng kiếp đã thành thì vẫn lên.
- **Thất bại:** bỏ trạng thái chờ kiếp, giữ nguyên tu vi. Muốn thử lại thì mua đan mới.

## 3. Thông báo và hiệu ứng

### 3.1 Trước và trong lúc độ kiếp

- **Bước chọn người dùng đan:** bảng xem trước ghi số tia, sát thương mỗi tia, bán kính lan và hậu quả khi thất bại.
- **Pha chuẩn bị:** nhãn "Chờ độ kiếp" trên thẻ và trên sân; vòng bán kính 0,6 dưới chân, ai đứng trong vòng thì được tô sáng.
- **Đầu trận:** băng chữ "{tên môn} độ kiếp {cảnh giới}"; mây đen tụ trên đầu, sân tối nhẹ.
- **Trước mỗi tia 1 giây:** vòng cảnh báo tím dưới chân siết lại. Trên thanh máu có dãy chấm báo số tia còn lại.
- **Sét rơi:** tia tím từ trời xuống, chớp trắng, rung màn nhẹ, số sát thương; người bị lan có tia nhỏ.

### 3.2 Thành công

Tại chỗ, ngay khi chốt kết quả:
- Mây kiếp tách ra, cột sáng vàng rọi xuống người độ kiếp, sóng sáng lan trên sân, đốm linh khí bay lên.
- Băng chữ vàng **"Độ kiếp thành công!"**, dòng nhỏ "{tên môn} sẽ bước vào {cảnh giới} sau trận".
- Âm `kiep_win`.

Sau trận, khi về pha chuẩn bị: phát cảnh đột phá sẵn có (`_celebrate_breakthrough` → `realm_reveal`), xong mới mở bảng thẻ.

### 3.3 Thất bại

Tại chỗ, ngay khi chốt kết quả:
- Tia sét đỏ sẫm cuối cùng, linh khí quanh người vỡ thành mảnh rồi rơi xuống, khói xám bốc lên, mặt đất cháy sém mờ dần. Sân tối và nhạt màu khoảng 0,5 giây.
- Băng chữ đỏ **"Độ kiếp thất bại"**, dòng nhỏ nêu lý do: "Ngã khi còn {n} tia" hoặc "Trận thua khi kiếp chưa xong".
- Âm `kiep_fail`.

Sau trận, khi về pha chuẩn bị: băng chữ ngắn "{tên môn} giữ nguyên tu vi, cần {tên đan} để thử lại". Không có bảng phải bấm đóng.

### 3.4 Quy tắc chung

- Cả hai kết quả đều ghi vào nhật ký, nên vẫn xem lại được khi lỡ băng chữ.
- Băng kết quả kiếp dài 1,8 giây, không dừng trận. Trùng lúc với băng thắng/thua thì kiếp hiện trước, băng thắng/thua nối sau; thời gian chờ về pha chuẩn bị cộng thêm phần đó.
- Băng tên boss đang hiện thì băng kiếp chờ.
- Khác nhau cả chữ, hình và âm, không chỉ khác màu.
- Tắt rung màn (`sfx.allow_shake = false`) thì bỏ rung; giảm chớp (`sfx.low_flash`) thì bỏ chớp trắng. Băng chữ, cột sáng, khói vẫn còn.
- Hình kiếp không thuộc hình bị động, nên `PASSIVE_FX = false` không tắt nó.

## 4. Chỗ sửa trong code

| File | Việc |
|---|---|
| `scripts/kiep.gd` (mới) | Hàm static nhận `b` = Battle: bảng số tia, lịch, đánh sét, xét kết quả |
| `scripts/game.gd` | `KIEP_ON`; `start_break(u)` (Trúc Cơ hoặc tắt núm → `breakthrough`, còn lại → chờ kiếp); lý do chặn; `finish_wave` chốt kết quả **ở đầu hàm**, trước khi tính tu vi thưởng, Đạo Vận và hàng Phường Thị; `kiep_last` cho UI |
| `scripts/shop.gd` | `use_pill` gọi `start_break`; `pill_fits` chặn khi đã có người chờ kiếp |
| `scripts/battle.gd` | Gọi `Kiep.tick` sau lượt đánh, `Kiep.settle` sau các hiệu ứng hồi sinh và lúc trận kết thúc |
| `scripts/passive_fx.gd` | Tách phần giảm sát thương và khiên khỏi phần né trong `incoming` để sét dùng chung |
| `scripts/kiep_fx.gd` (mới) | Mây, cảnh báo, sét, cảnh thành công / thất bại; chỉ đọc trạng thái |
| `scripts/battle_view.gd` | Gọi `kiep_fx`, hàng đợi băng chữ |
| `scripts/play_ui.gd`, `scripts/ui/*` | Xem trước, nhãn chờ kiếp, cảnh sau trận; nút đột phá miễn phí ở `ui_dock` |
| `locale/vi.po`, `en.po` | Mọi chữ ở mục 3 |
| `tools/sfx/build_extra.mjs` | `kiep_warn`, `kiep_bolt`, `kiep_win`, `kiep_fail`; ghi vào `MANIFEST.md` |
| `tests/bot.gd` | Dùng đan kiếp lần lượt từng người, không dùng trước đợt boss |

- `breakthrough(u)` vẫn lên cảnh giới ngay, nên các test đang gọi thẳng hàm này không đổi.
- Lưu ván: đọc `u.get("kiep", false)`, nên bản lưu cũ vẫn dùng được và không cần tăng `VERSION`. UI xoá `kiep_last` sau khi đã báo để mở lại ván không báo lần nữa.
- Số tia, giây rơi, phần trăm và bán kính là `static var` trong `kiep.gd` để chỉnh khi cân bằng.

## 5. Kiểm thử

`tests/kiep_test.gd` (mới):
- Trúc Cơ lên ngay; Kết Đan và Nguyên Anh vào chờ kiếp, mất đúng một đan; người thứ hai bị chặn và không mất đan.
- Người chờ kiếp không hợp thành được; lưu rồi mở lại vẫn chờ kiếp.
- Sét rơi đúng giây, đúng sát thương, lan đúng bán kính; không né được; khiên và giảm sát thương có tác dụng; hồi chiêu không giảm vì sét.
- Đủ các dòng của bảng 2.3, thêm trường hợp được cứu ở đúng tia cuối.
- Thành công: lên một cảnh giới, có lượt thẻ. Thất bại: giữ tu vi.
- Mỗi kết quả phát đúng một thông báo; hai lần chạy cùng seed cho kết quả giống nhau.

Chạy thêm `sim_test`, `passive_test`, `active_test`, `ui_test`, `aim_test`, `resume_test`, `locale_test`, `audio_test`, và chụp màn cảnh thành công / thất bại.

## 6. Cân bằng

Thẻ và bậc kĩ năng đến muộn hơn ít nhất một đợt, nên dự kiến khó hơn, nhất là cây đầy. Làm xong cần đo `balance.gd` với `KIEP_ON` bật / tắt **khi người dùng đồng ý**, ghi tỉ lệ độ kiếp thành công theo từng cảnh giới. Nếu quá khó, giảm phần trăm sát thương sét trước, chưa đụng sức yêu.
