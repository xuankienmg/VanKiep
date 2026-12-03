# 30 đợt và 3 boss yêu thú

Ngày: 2026-12-03 · Trạng thái: đã duyệt thiết kế · Thay cho bản gọn của `2026-12-02-roguelite-mo-rong-design.md` (bản đầy đủ chương/Kỳ Ngộ/độ kiếp vẫn để sau)

## Mục tiêu

- Một ván dài **30 đợt** (thay 6). Yêu mạnh dần theo đợt.
- **Boss ở đợt 10, 20, 30**: ba yêu thú khổng lồ mới, mỗi con một chiêu riêng, sprite chibi do Codex vẽ. **Bỏ Huyết Ảnh Ma Quân** và phân thân khỏi game.
- **Linh thạch mỗi đợt cao hơn**: `15 + 4 × đợt`.

Ngoài phạm vi: chương/ngã rẽ/Kỳ Ngộ/độ kiếp/nghỉ chân (spec roguelite đầy đủ); thay đổi Phường Thị, cây kĩ năng, bị động.

## Luật ván

- `Game.WAVE_COUNT := 30` (const). Mọi chỗ ghi cứng `6` (`run_ends`, thông báo "Tông môn thất thủ", nhãn "Đợt x/6", Đạo Vận "Vượt 6 đợt", bot/test) dùng hằng này.
- `run_ends(res)`: `wave == WAVE_COUNT or (res == "lose" and veins <= 0)`. Thắng đợt 30 = thắng ván; thua đợt 30 hoặc hết máu = thua ván. Thua đợt 10/20 chỉ mất máu như mọi đợt.
- Boss còn sống khi thua trận làm mất `VK.BOSS_LOSS` (5) máu, như Ma Quân trước đây.
- Thưởng đợt: `WAVE_REWARD_BASE := 15`, `WAVE_REWARD_PER := 4` (đợt 1 = 19 … đợt 29 = 131); phụ thu chuỗi thua giữ nguyên.

### Đạo Vận cuối ván
| Mục | Điểm |
|---|---|
| Vượt N đợt | `N / 3` (làm tròn xuống) |
| Mỗi boss đã hạ (đợt 10/20/30 thắng) | +2 |
| Chiến thắng (qua đợt 30) | +4 |
| Mỗi đệ tử Kết Đan | +1 (như cũ) |

Tối đa ≈ 10 + 6 + 4 + Kết Đan. `dao_van_breakdown` ghi từng dòng như hiện tại.

## Đợt yêu

`VK.WAVES` viết tay 30 phần tử, mỗi phần tử là danh sách nhóm `[loại, hành, số lượng]`:

| Đợt | Nhóm |
|---|---|
| 1 | lang Mộc 3 |
| 2 | lang Mộc 3, lang Thủy 3 |
| 3 | ho Hỏa 4, lang Kim 2 |
| 4 | lang Kim 4, ho Thủy 3 |
| 5 | quy Thổ 2, ho Hỏa 4 |
| 6 | lang Thủy 5, ho Kim 3 |
| 7 | quy Mộc 3, lang Hỏa 4 |
| 8 | ho Thủy 6, quy Thổ 2 |
| 9 | lang Kim 5, ho Mộc 4, quy Hỏa 1 |
| **10** | **lang_vuong Mộc 1**, lang Mộc 6 |
| 11 | ho Hỏa 6, quy Thủy 3 |
| 12 | lang Thổ 6, ho Kim 4 |
| 13 | quy Kim 4, lang Hỏa 5 |
| 14 | ho Mộc 7, quy Thổ 3 |
| 15 | lang Thủy 6, ho Hỏa 4, quy Kim 2 |
| 16 | quy Mộc 5, ho Thủy 5 |
| 17 | lang Hỏa 7, quy Thổ 4 |
| 18 | ho Kim 8, lang Mộc 4 |
| 19 | lang Thổ 6, ho Thủy 5, quy Hỏa 3 |
| **20** | **ho_vuong Hỏa 1**, ho Hỏa 6 |
| 21 | quy Thủy 5, lang Kim 6 |
| 22 | ho Mộc 8, quy Thổ 4 |
| 23 | lang Hỏa 8, ho Kim 5 |
| 24 | quy Kim 6, lang Thủy 6 |
| 25 | ho Thổ 8, quy Mộc 4, lang Hỏa 3 |
| 26 | lang Kim 8, ho Thủy 6 |
| 27 | quy Hỏa 6, ho Mộc 7 |
| 28 | lang Thủy 8, quy Thổ 5, ho Kim 3 |
| 29 | ho Hỏa 9, lang Mộc 5, quy Kim 3 |
| **30** | **huyen_quy Thổ 1**, quy Thổ 4, lang Thủy 6 |

### Tăng sức theo đợt
`static func wave_scale(w: int) -> Vector2` trong `data.gd`: `x` = hệ số máu `1 + HP_PER_WAVE × (w − 1)`, `y` = hệ số công `1 + DMG_PER_WAVE × (w − 1)`, với `static var HP_PER_WAVE := 0.08`, `DMG_PER_WAVE := 0.05` (núm, chỉnh khi cân bằng). `battle.gd` nhân thêm vào máu/công lúc sinh yêu (cả yêu thường lẫn boss, cả yêu được boss triệu), ngoài `ENEMY_HP_MULT/DMG_MULT`.

## Ba boss

Mục mới trong `VK.ENEMY` (chỉ số gốc, trước `ENEMY_*_MULT` và `wave_scale`); mỗi boss có khoá `"boss": true` và `"skill"`:

| id | Tên | Đợt | hp | dmg | sp | aspd | range | size | skill |
|---|---|---|---|---|---|---|---|---|---|
| `lang_vuong` | Lang Vương | 10 | 160 | 10 | 1.2 | 1.0 | 1.0 | 260 | `frenzy` |
| `ho_vuong` | Hồ Vương | 20 | 220 | 9 | 1.4 | 1.2 | 1.0 | 260 | `summon_fox` |
| `huyen_quy` | Huyền Quy | 30 | 360 | 16 | 0.6 | 0.6 | 1.2 | 300 | `shell` |

- `frenzy` (Lang Vương — Huyết Nguyệt Cuồng Hoá): lần đầu máu ≤ 50%, tốc đánh và tốc chạy ×1,5 tới hết trận. fx "Cuồng hoá!".
- `summon_fox` (Hồ Vương — Cửu Vĩ Hô Phong): mỗi 6 s (lần đầu 4 s sau khi xuất hiện) triệu 2 Phong hồ cùng hành boss ở vị trí boss, hàng 0 và 2. Hồ được triệu tính như yêu thường khi thua trận (1 máu mỗi con còn sống).
- `shell` (Huyền Quy — Huyền Giáp): lần đầu máu ≤ 50%, giảm 60% sát thương nhận trong 4 s. fx "Huyền Giáp!".
- Thay cho `e.boss` (cờ) + logic phân thân: `e.boss` vẫn là cờ (cho BOSS_LOSS, choáng ngắn hơn, banner), chiêu đọc `VK.ENEMY[type].skill`. Xoá `"boss"` (Ma Quân) và `"clone"` khỏi `VK.ENEMY`, xoá nhánh tách phân thân trong `battle.gd`.
- Khi boss xuất hiện: banner tên boss (thay "Ma Quân" hiện có), âm `boss_appear`.

## Sprite boss (Codex)

`godot/assets/enemies_chibi/lang_vuong.png`, `ho_vuong.png`, `huyen_quy.png`, **384×384**, cùng quy cách đợt chibi trước (nền trong suốt, quay mặt sang **trái**, chân ở ~92% chiều cao, phong cách `design/codex-asset-brief.md` mục 1). Phải trông là bản **vương** to lớn, uy hiếp hơn yêu thường cùng loài (`yeu_lang.png`, `phong_ho.png`, `thach_quy.png`): Lang Vương — sói xám khổng lồ, bờm đỏ, sẹo, trăng máu; Hồ Vương — cáo chín đuôi lửa; Huyền Quy — rùa đá khổng lồ, mai có rune phát sáng, rêu và tinh thể. Ghi MANIFEST. Đường dẫn trong `VK.ENEMY[...].tex` trỏ `enemies_chibi` như các yêu khác (xem `VK.chibi_path`).

Nếu sprite chưa có, game dùng sprite cùng loài phóng to (yeu_lang / phong_ho / thach_quy) để không vỡ.

## Giao diện

- Nhãn trên cùng: `"Đợt %d/%d" % [wave, WAVE_COUNT]` + 3 chấm chương (đợt 1–10 / 11–20 / 21–30; chấm đầy khi đã qua boss chương đó).
- Thông báo trận: "Tông môn thất thủ!" khi `veins <= 0 or wave == WAVE_COUNT`.
- Thanh yêu triều (`PlayUI.wave_groups`) hiển thị boss với tên boss.
- Màn kết quả hiển thị "Vượt N/30 đợt".

## Kiểm thử

- `VK.WAVES.size() == 30`; boss đúng ở đợt 10/20/30, không đợt nào khác có boss; không còn `"boss"`/`"clone"` trong `VK.ENEMY`.
- `wave_scale(1) == (1,1)`, tăng ngặt theo đợt; yêu đợt 20 có máu lớn hơn cùng loại đợt 1.
- Mỗi chiêu boss: frenzy kích hoạt đúng 1 lần ở ≤ 50%; summon_fox triệu đúng 2 hồ mỗi 6 s; shell giảm 60% sát thương trong 4 s rồi hết, chỉ 1 lần.
- `finish_wave("win")` ở đợt 30 → thắng ván; đợt 29 → sang đợt 30; thua đợt 10 còn máu → sang đợt 11.
- Thưởng đợt `15 + 4 × đợt`; Đạo Vận theo bảng.
- Test cũ ghi cứng 6 đợt / Ma Quân / "Ma Quân tính 5 máu" sửa theo boss mới.
- Bot cân bằng chạy 30 đợt; báo tỉ lệ thắng và đợt trung bình (cây trống / cây đầy). Chỉnh `HP_PER_WAVE`/`DMG_PER_WAVE` theo skill `balancing-van-kiep` sau khi người dùng xem số.
