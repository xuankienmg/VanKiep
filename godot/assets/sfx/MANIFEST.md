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
| `../music/prep_loop.wav` | 12.00 s (lặp) |
| `../music/battle_loop.wav` | 15.36 s (lặp) |

Bộ Bát Quái (`tick`, `stop`, `hit_row`, `tam_tai`, `miss`, `recruit`): tái tạo bằng `node tools/sfx/build_bat_quai.mjs` sau lệnh build chung. Ngọc, khánh đồng và đàn tranh ngũ cung; WAV mono 16-bit 44,1 kHz. Không dùng mẫu âm bên ngoài.

Âm chiến đấu · Chạy `node tools/sfx/build_combat.mjs` sau khi tạo mẫu chung. Dùng lại sword, punch, drop và wave_start kết hợp âm tổng hợp. WAV stereo PCM 16-bit 44,1 kHz. Các môn the, kiem, loi, dan có hit_* (0,54 s) và ult_* (1,60 s). Ba lớp bổ sung blade, arc và dew dài 0,54 s. Bản nghe thử ở output/combat-preview.wav.

Tiếng quay bàn chiêu mộ (bóng vỡ) · `node tools/sfx/build_spin.mjs`, trích DSP từ `design/demo-quay-bong-bong.html` (bộ `poc`). WAV mono 16-bit 44,1 kHz, không dùng mẫu ngoài: `spin_pop_0..3` (lúc quay), `spin_latch_0..7` (cung thứ n chốt, cao dần), `spin_lock` (cung cuối), `spin_win` (chuông ngọc; mẫu khác ở `WINS`, đổi `WIN` trong trang demo rồi xuất lại) / `spin_win_chan` / `spin_win_kieu` (trúng đường: thường / có Chân truyền, nổ ở 0,70 s / có Thiên kiêu, nổ ở 1,00 s — khớp `QUAKE_PEAK` trong `ui_board.gd`). `summon_bamboo_*`, `summon_latch`, `summon_lock` là bộ cũ, game không còn phát.
