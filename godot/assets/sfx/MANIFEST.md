# Âm thanh Cultivation Slots

Chạy `node tools/sfx/build_sfx.mjs` để xuất các bản **Mẫu mới** từ demo dưới dạng WAV stereo 16-bit, 44,1 kHz. Các hàng đánh dấu Mẫu mới dùng công thức và [nguồn CC0](../../../design/sfx-samples.md) của trang nghe thử. Các hàng còn lại ghi thời lượng của tài nguyên có sẵn.

| File | Độ dài |
|---|---|
| `click.wav` | 0.49 s (Mẫu mới) |
| `tick.wav` | 0.05 s (Bát Quái: tổng hợp nguyên bản) |
| `stop.wav` | 0.29 s (Bát Quái: tổng hợp nguyên bản) |
| `hit_row.wav` | 1.18 s (Bát Quái: tổng hợp nguyên bản) |
| `tam_tai.wav` | 2.30 s (Bát Quái: tổng hợp nguyên bản) |
| `miss.wav` | 0.95 s (Bát Quái: tổng hợp nguyên bản) |
| `recruit.wav` | 1.46 s (Bát Quái: tổng hợp nguyên bản) |
| `drop.wav` | 0.14 s (Mẫu mới) |
| `pop.wav` | 1.08 s (Mẫu mới) |
| `unlock.wav` | 2.51 s (Mẫu mới) |
| `sword.wav` | 0.22 s (Mẫu mới) |
| `zap.wav` | 0.83 s (Mẫu mới) |
| `punch.wav` | 1.60 s (Mẫu mới) |
| `heal.wav` | 2.55 s (Mẫu mới) |
| `claw.wav` | 0.14 s (Mẫu mới) |
| `enemy_die.wav` | 0.67 s (Hồn tan) |
| `unit_die.wav` | 1.97 s (Mẫu mới) |
| `leak.wav` | 0.39 s (Mẫu mới) |
| `ult.wav` | 2.68 s (Mẫu mới) |
| `wave_start.wav` | 3.28 s (Mẫu mới) |
| `win.wav` | 1.86 s (Mẫu mới) |
| `lose.wav` | 4.42 s |
| `khac_kim.wav` | 1.55 s |
| `khac_moc.wav` | 1.60 s |
| `khac_thuy.wav` | 1.88 s |
| `khac_hoa.wav` | 1.95 s |
| `khac_tho.wav` | 1.93 s |
| `boss_appear.wav` | 4.49 s (Mẫu mới) |
| `../music/home_loop.ogg` | 144,5 s (lặp) |
| `../music/prep_loop.ogg` | 118,9 s (lặp) |
| `../music/battle_loop.ogg` | 92,4 s (lặp) |

## Nhạc nền

Ba bản lặp của **PeriTune** (Sei Mutsuki), giấy phép [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), tải ngày 2026-12-24, giữ nguyên file OGG gốc 48 kHz. Độ to cân bằng dB riêng từng bản trong `sfx.gd` (`TRACKS`). Ghi công nằm trong bảng Cài đặt (`ui.options.music_credit`).

| File | Bản gốc | Dùng ở |
|---|---|---|
| `home_loop.ogg` | [Shenxian](https://peritune.com/blog/2020/06/05/shenxian/) | Màn chính, cây truyền thừa |
| `prep_loop.ogg` | [Wuxia3 (Healing)](https://peritune.com/blog/2021/05/22/wuxia3/) | Pha chuẩn bị, màn kết quả |
| `battle_loop.ogg` | [Wuxia3 (Orchestra)](https://peritune.com/blog/2021/05/22/wuxia3/) | Giao chiến, kể cả boss |

Bộ Bát Quái (`tick`, `stop`, `hit_row`, `tam_tai`, `miss`, `recruit`): tái tạo bằng `node tools/sfx/build_bat_quai.mjs` sau lệnh build chung. Ngọc, khánh đồng và đàn tranh ngũ cung; WAV mono 16-bit 44,1 kHz. Không dùng mẫu âm bên ngoài.

Âm chiến đấu · Chạy `node tools/sfx/build_combat.mjs` sau khi tạo mẫu chung. Dùng lại sword, punch, drop và wave_start kết hợp âm tổng hợp. WAV stereo PCM 16-bit 44,1 kHz. Các môn the, kiem, loi, dan có hit_* (0,54 s) và ult_* (1,60 s). Ba lớp bổ sung blade, arc và dew dài 0,54 s. Bản nghe thử ở output/combat-preview.wav.

Tiếng quay bàn chiêu mộ (bóng vỡ) · `node tools/sfx/build_spin.mjs`, trích DSP từ `design/demo-quay-bong-bong.html` (bộ `poc`). WAV mono 16-bit 44,1 kHz, không dùng mẫu ngoài: `spin_pop_0..3` (lúc quay), `spin_latch_0..7` (cung thứ n chốt, cao dần), `spin_lock` (cung cuối), `spin_win` (chuông ngọc; mẫu khác ở `WINS`, đổi `WIN` trong trang demo rồi xuất lại) / `spin_win_chan` / `spin_win_kieu` (trúng đường: thường / có Chân truyền, nổ ở 0,70 s / có Thiên kiêu, nổ ở 1,00 s — khớp `QUAKE_PEAK` trong `ui_board.gd`). `summon_bamboo_*`, `summon_latch`, `summon_lock` là bộ cũ, game không còn phát.

Âm bổ sung · `node tools/sfx/build_extra.mjs`, DSP trích từ `design/sfx-demo.html`, WAV mono 16-bit 44,1 kHz, không dùng mẫu ngoài. Nghe thử: `output/extra-preview.wav`. Thêm âm mới thì khai ở `EXTRA` và `CAT` trong `sfx.gd`.

| File | Dùng ở |
|---|---|
| `hit_thu` / `hit_tran` / `hit_khoi` | Đánh thường Ngự Thú sư (gầm, vuốt) / Trận sư (phù khí, khánh) / Khôi Lỗi sư (khớp gỗ; rối con cao hơn) |
| `boss_shell` | Huyền Quy bật Huyền Giáp |
| `revive` | Đệ tử hồi sinh |
| `dodge` / `block` | Né đòn / giáp nuốt trọn đòn |
| `coin` | Mua đồ; bán đan, giải tán (trầm hơn) |
| `bag_in` | Món tới túi; cổ vật lên thanh (trầm hơn) |
| `merchant` | Thương Nhân Thần Bí ghé |
| `run_win` / `run_lose` | Màn kết quả cả ván |
| `summon_nguyen_anh` | Đột phá Nguyên Anh (phá cảnh ở 0,76 s, khớp `realm_reveal.gd`) |
| `kiep_warn` / `kiep_bolt` | Độ kiếp: báo trước 1 giây / thiên lôi giáng |
| `kiep_win` / `kiep_fail` | Độ kiếp thành công / thất bại |
