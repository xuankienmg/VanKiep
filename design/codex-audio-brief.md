# Brief cho Codex — Bộ âm thanh demo Cultivation Slots

Bạn là Codex. Nhiệm vụ: **tạo bộ file âm thanh demo** cho game *Cultivation Slots* (roguelite thủ thành tu tiên, Godot 4.7), lưu đúng đường dẫn và tên file bên dưới, rồi làm **một trang nghe thử** để duyệt.

- **Không sửa** `godot/scripts/sfx.gd` hay code gameplay. `sfx.gd` đã tự ưu tiên file `res://assets/sfx/<tên>.ogg` (hoặc `.wav`) nếu tồn tại, nên chỉ cần đặt file đúng tên là game dùng ngay.
- Tham khảo `design/sfx-demo.html` (cột **Đề xuất**) để biết **ý tưởng và nhịp** của từng âm. Bản đó thuần nhạc cụ cổ và hơi mộc. Bản của bạn phải **hiện đại hơn**, theo mục 1.
- Đặc tả cơ chế: `van-kiep-dac-ta.md`.

---

## 1. Phong cách chung: tu tiên hiện đại (hybrid)

Hướng tới chất âm thanh của game tiên hiệp/gacha thương mại 2020s: bóng bẩy, có lực, nhiều lớp, mix sạch. **Nhạc cụ cổ là màu sắc nhận diện, sound design hiện đại là phần thân.**

- **Công thức lớp** cho phần lớn âm:
  1. **Lớp hiện đại:** whoosh/riser, transient đanh, sub-bass, synth pad hoặc pluck mềm, sparkle (tiếng lấp lánh synth bell), reverse cymbal, impact điện ảnh.
  2. **Lớp màu cổ:** một nét đàn tranh, chuông đồng, khánh, mõ, trống taiko, sáo trúc đặt lên trên để nhận ra đây là tu tiên.
  3. **Không gian:** reverb hall hoặc plate rõ, có thể thêm delay ngắn. Stereo rộng cho âm mốc trận, âm chiến đấu giữ gần mono để rõ.
- **Cấm:** chiptune 8-bit, sóng vuông trần, tiếng "bíp" kiểu điện thoại, EDM drop lố, dubstep wobble.
- **Giai điệu:** gam ngũ cung Đô–Rê–Mi–Sol–La (C D E G A). Có thể đệm hợp âm sus2/sus4 hoặc pad quãng 5 cho cảm giác hiện đại, tránh hợp âm trưởng ba nốt kiểu phương Tây.
- **Mix:**
  - Chuẩn hoá đỉnh khoảng **-1 dBTP**, độ to cảm nhận đồng đều giữa các âm.
  - `tick`, `click`, `drop`, `stop` nhỏ hơn khoảng 6 dB vì chúng phát rất dày.
  - Cắt tần số dưới 30 Hz. Sub-bass chỉ dùng cho âm có lực (đấm, trống, mở đợt, tuyệt kỹ, boss).
- **Kỹ thuật file:**
  - Định dạng `.ogg` Vorbis, 44,1 kHz, chất lượng q6 trở lên. Âm UI và chiến đấu: mono. Âm mốc trận: stereo.
  - Cắt sát đầu file, không có khoảng lặng trước transient. Có fade ngắn ở cuối, không bị click.
- **Độ dài:** tiếng phát dày (`tick`, `click`, `claw`, `sword`, `zap`, `punch`, `drop`) không quá **0,4 s**, vì game chặn phát lại cùng âm trong 45 ms. Âm mốc trận tối đa khoảng 2,5 s.

---

## 2. Danh sách file — `godot/assets/sfx/`

Tên file phải trùng khoá trong `sfx.gd`.

### Khai quẻ và Tông Môn

| File | Khi phát | Mô tả âm | Độ dài |
|---|---|---|---|
| `click.ogg` | Bấm nút bất kỳ | Tick UI hiện đại sạch, có lớp mõ gỗ rất mỏng | ≤0,08 s |
| `tick.ogg` | Quẻ đang quay (phát liên tục, game đổi pitch 0,9–1,2) | Tiếng lách cách ngắn, trong, trung tính để đổi pitch không lộ | ≤0,05 s |
| `stop.ogg` | Mỗi cung dừng | Thẻ ngọc khoá vào khe: transient đanh, thêm tiếng ngân đá nhẹ | ≤0,35 s |
| `hit_row.ogg` | Trúng một hàng. Combo phát lại với pitch ×1,12 mỗi bậc | Ba nốt pluck đàn tranh Đô–Mi–Sol, synth sparkle đè lên, đuôi reverb sáng | ~1,2 s |
| `tam_tai.ogg` | Tam Tài Hội Tụ (cả ba hàng trúng) | Riser ngắn, rồi impact sáng: đàn tranh lướt lên ngũ cung, chuông đồng, pad mở rộng stereo | ~2,5 s |
| `miss.ogg` | Khai quẻ trượt | Pluck mềm đi xuống, pitch hơi chùng, có gió. Buồn nhẹ, không nặng nề | ~1 s |
| `recruit.ogg` | Chiêu mộ được đệ tử | Whoosh, rồi "ting" khánh đá cộng synth bell, hai nốt đàn | ~1,5 s |
| `drop.ogg` | Thả đệ tử vào ô | Thump mềm có lớp quân cờ ngọc | ≤0,25 s |
| `pop.ogg` | Phế bỏ | Bong bóng linh khí vỡ, có sparkle ngắn | ≤0,4 s |
| `unlock.ogg` | Mở nút cây kỹ năng | Riser rất ngắn, rồi chuông gió ngọc cộng synth shimmer | ~1,3 s |

### Chiến đấu

| File | Khi phát | Mô tả âm | Độ dài |
|---|---|---|---|
| `sword.ogg` | Kiếm tu chém | Whoosh nhanh, rồi slash kim loại có ngân ngắn | ≤0,4 s |
| `zap.ogg` | Lôi Phù tung bùa | Sét điện có lực: crack giòn, có sub thump, đuôi điện xèo | ≤0,4 s |
| `punch.ogg` | Thể tu / Kim Cang đấm | **Hướng đã duyệt:** whoosh, rồi impact nhiều lớp (sub-bass cộng "bốp" đanh), đất rung ngắn, tiếng đồng tắt nhanh. Không có tiếng ngân dài | ~0,3 s |
| `heal.ogg` | Đan sư hồi máu | **Hướng đã duyệt:** linh khí dâng lên. Pad synth ấm phồng lên, ba bốn nốt êm Đô–Mi–Sol–Đô, sparkle ở đỉnh. Không dùng tiếng giọt nước kiểu chim kêu | ~1,1 s |
| `claw.ogg` | Yêu cào | Ba vệt cào nhanh, có lớp xé gió | ≤0,15 s |
| `enemy_die.ogg` | Yêu bị diệt | Gầm méo ngắn, rồi tan thành bụi khí (reverse whoosh) | ~0,8 s |
| `unit_die.ogg` | Đệ tử ngã xuống | Dây đàn đứt, chuông nhỏ lặng dần, có low-pass dần như mất ý thức | ~1,5 s |
| `leak.ogg` | Yêu lọt sơn môn | Báo động: hai cú taiko dồn cộng sub thump, nghe rõ là cảnh báo | ~0,6 s |
| `ult.ogg` | Tuyệt kỹ | Riser hút khí (~0,6 s), rồi impact điện ảnh: boom sub, chuông đồng lớn, đuôi stereo rộng | ~2,5 s |

### Mốc trận

| File | Khi phát | Mô tả âm | Độ dài |
|---|---|---|---|
| `wave_start.ogg` | Mở đợt yêu triều | Boom điện ảnh: taiko lớn cộng sub drop, một hơi "braam" trầm pha tù và | ~1,6 s |
| `win.ogg` | Chiến thắng | **Đã duyệt: giữ đơn giản.** Bốn nốt pluck đàn tranh đi lên Sol(thấp)–Đô–Mi–Sol, nốt cuối ngân trên một pad sáng, cùng **một** impact nhẹ và **một** tiếng chuông. Không có trống dồn hay dàn kèn | ~2 s |
| `lose.ogg` | Thất thủ | Sáo trúc đi xuống La–Sol–Mi–Rê trên pad tối, có gió, tape-stop nhẹ ở cuối | ~2,4 s |

### Âm bổ sung (game chưa gọi, cứ tạo sẵn để duyệt)

| File | Mô tả |
|---|---|
| `khac_kim.ogg` | Lớp phủ khi đánh khắc hệ (×1,3), hành Kim: kim loại ngân. ≤0,6 s |
| `khac_moc.ogg` | Hành Mộc: gỗ gãy. ≤0,3 s |
| `khac_thuy.ogg` | Hành Thủy: nước bắn. ≤0,4 s |
| `khac_hoa.ogg` | Hành Hỏa: lửa phụt, lách tách. ≤0,5 s |
| `khac_tho.ogg` | Hành Thổ: đất rung, đá vỡ. ≤0,5 s |
| `boss_appear.ogg` | Huyết Ảnh Ma Quân xuất hiện: tim đập sub, braam trầm, hợp xướng tối, chuông lớn. ~4 s |

### Nhạc nền (tuỳ chọn) — `godot/assets/music/`

| File | Mô tả |
|---|---|
| `prep_loop.ogg` | Pha chuẩn bị. Lo-fi tu tiên khoảng 80 BPM: beat nhẹ, pad ấm, đàn tranh và sáo rải nét ngũ cung. Vòng lặp liền mạch 60–90 s, stereo |
| `battle_loop.ogg` | Pha giao chiến. Hybrid điện ảnh khoảng 120–130 BPM: taiko cộng beat điện tử, bass synth, ostinato đàn tranh. Vòng lặp liền mạch 60–90 s, stereo |

Hai bản cùng tông để crossfade qua lại mượt. Game chưa phát nhạc nền; chỉ cần tạo file để duyệt.

---

## 3. Cách tạo

Chọn một trong hai cách (hoặc kết hợp), miễn là **tái tạo được** và **không vướng bản quyền**.

1. **Tổng hợp bằng script.**
   - Viết Python (numpy + scipy/soundfile, có thể dùng `pedalboard` cho reverb, EQ, nén) trong `tools/sfx/build_sfx.py`.
   - Một lệnh sinh lại toàn bộ thư mục `sfx/`.
   - Gợi ý kỹ thuật:
     - Đàn tranh: Karplus-Strong, có bend nhẹ ở đuôi nốt.
     - Chuông, khánh, chiêng: tổng sine có bội âm không hài hoà.
     - Pad: nhiều sóng răng cưa detune qua low-pass.
     - Sub và impact: sine tụt pitch, có saturation.
     - Riser và whoosh: nhiễu qua bandpass quét tần số.
     - Kết thúc mỗi âm bằng reverb và limiter.
2. **Thư viện CC0.**
   - Chỉ dùng nguồn **CC0 / public domain**, ví dụ Kenney, OpenGameArt (lọc CC0) hoặc Freesound (lọc CC0).
   - Ghi rõ nguồn từng file.
   - Có thể ghép lớp hoặc chỉnh lại cho đúng mô tả.

---

## 4. Trang nghe thử — `design/sfx-files-demo.html`

- Một file HTML tĩnh, phát các file `.ogg` thật bằng đường dẫn tương đối `../godot/assets/sfx/<tên>.ogg` (nhạc nền: `../godot/assets/music/`).
- Mỗi dòng gồm: tên khoá, thời điểm phát, mô tả, nút ▶. Nhóm theo các mục như bảng trên.
- Hai nút **chuỗi**:
  - **Khai quẻ:** 14 lần `tick` cách nhau 65 ms với pitch ngẫu nhiên 0,9–1,2, ba lần `stop`, `hit_row`, `hit_row` pitch 1,12, `tam_tai`, `recruit`.
  - **Giao chiến:** `wave_start`, `sword`, `claw`, `zap`, `punch`, `heal`, `enemy_die`, `leak`.
- Nếu có nhạc nền: cho phép bật nhạc nền chạy dưới các chuỗi, với âm lượng nhạc thấp hơn SFX khoảng 8–10 dB.
- Giao diện tối theo bảng màu game: nền `#110E0C`, chữ `#F1E8D8`, vàng `#D4A64A`.

---

## 5. Khi xong

- Ghi `godot/assets/sfx/MANIFEST.md`, mỗi file một dòng: tên, độ dài, cách tạo (script hoặc nguồn và giấy phép), mô tả ngắn.
- Mở `godot/` bằng Godot một lần để các file `.ogg` được import (sinh file `.import`). Xác nhận game chạy và các tiếng trong `click`, khai quẻ và giao chiến phát ra từ file mới.
- Không xoá phần tổng hợp trong `sfx.gd`: đó là bản dự phòng khi thiếu file.
