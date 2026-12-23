---
name: balancing-van-kiep
description: Use when tuning Cultivation Slots game balance or difficulty — win rate too high or too low, after changing economy rules (linh thạch, thưởng đợt, giá chiêu mộ), enemy strength, skill tree nodes (data/skill_tree.json), Phường Thị items or passives, or when balance.gd numbers drift from the ~20% / ~60% target.
---

# Cân bằng Cultivation Slots

## Tổng quan

Cân bằng = đo bằng bot, đổi **một** thứ, đo lại. Mục tiêu: bot thắng **~20%** với cây kĩ năng trống, **~60%** với cây đầy (chấp nhận 15–25% / 55–65%). Hai con số này là **hai ràng buộc riêng**: khoảng cách giữa chúng do cây kĩ năng quyết định, mức chung do kinh tế + sức yêu quyết định.

## Công cụ

| Lệnh (headless, `--path godot -s res://tests/…`) | Dùng để |
|---|---|
| `balance.gd` | Tỉ lệ thắng, hợp/ván, tu vi max, Kết Đan, đợt TB, thua/ván cho từng dòng `VARIANTS` (300 ván/dòng, vài phút) |
| `tree_ablation.gd` | Cây đầy bỏ từng nút → nút nào đóng góp nhiều nhất vào khoảng cách. Đo ở sức yêu riêng `ABL_HP/ABL_DMG` sao cho dòng "Cây đầy" in ra ~50–70%; nếu ~100% thì kết quả vô nghĩa (bão hoà) → tăng hai hằng đó rồi chạy lại |
| `sim_test.gd`, `passive_test.gd`, `ui_test.gd`, `audio_test.gd` | Phải 0 FAIL sau mọi thay đổi |

Godot không trong PATH: `C:\Users\KienBui\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe`. Chạy lâu → `run_in_background`, ghi log ra file, đọc vài dòng đầu.

Núm (`static var`): `Game.WAVE_REWARD_BASE/PER`, `Game.LOSS_STREAK_BONUS`, `Game.TAM_TAI_STONES`, `Game.DISCARD_PER_PTS`, `Game.PTS_BONUS`, `Battle.ENEMY_HP_MULT/DMG_MULT`. Dữ liệu: `data/skill_tree.json` (nút cây), `data/items.json` (Phường Thị), `scripts/data.gd` (môn phái, yêu, đợt, `PASSIVES`).

## Quy trình

```dot
digraph balance {
  "Đo balance.gd (mốc)" -> "Khoảng cách trống/đầy ≈ 40 điểm?";
  "Khoảng cách trống/đầy ≈ 40 điểm?" -> "tree_ablation.gd, giảm/tăng vài nút" [label="không"];
  "tree_ablation.gd, giảm/tăng vài nút" -> "Đo balance.gd (mốc)";
  "Khoảng cách trống/đầy ≈ 40 điểm?" -> "Dịch cả hai bằng kinh tế, rồi sức yêu" [label="có"];
  "Dịch cả hai bằng kinh tế, rồi sức yêu" -> "Chạy 4 bộ test, chốt";
}
```

1. **Đo mốc** trước khi đổi gì (ghi lại bảng).
2. **Sửa khoảng cách trước**: nếu cây đầy − cây trống lệch xa 40 điểm, đó là việc của cây kĩ năng. Chạy `tree_ablation.gd`, giảm các nút đóng góp lớn nhất (ưu tiên nút tài nguyên: linh thạch/máu tông môn khởi đầu, chiêu mộ miễn phí, đệ tử/cổ vật khởi đầu). Nút tầng 2 (`requires.all`) bị bỏ theo khi bỏ tiền đề — đọc số với lưu ý đó.
3. **Dịch mức chung**: kinh tế trước (thưởng đợt, giá chiêu mộ), sức yêu sau, bước nhỏ.
4. **Dò thô rồi tinh**: được hạ `N` xuống 100 để dò thô; số chốt phải từ `N = 300`, và trả `N` về 300.
5. **Chốt**: sửa giá trị mặc định trong code, dòng "Mặc định" của `VARIANTS` khớp code, 4 bộ test 0 FAIL, cập nhật dòng trạng thái cân bằng trong `CLAUDE.md`.

## Giới hạn cứng

- `ENEMY_HP_MULT` ≤ ~6, `ENEMY_DMG_MULT` ≤ ~2. Vượt mức này trận thành đua chỉ số (vd ×10/×6: Yêu lang 140 máu, 24 công vs Thể tu 48 máu) — dừng lại, báo người dùng, đi sửa kinh tế/cây.
- Thưởng đợt 1 ≥ 10 (đủ một lần chiêu mộ); thưởng đợt 5 ≥ 2,5 × đợt 1.
- Không đổi luật game (cơ chế mới) khi đang cân bằng — đề xuất cho người dùng duyệt trước.
- Test phụ thuộc sức yêu (vd "Thắng trận không mất máu") thì ghim núm cục bộ trong test (đặt rồi trả lại), không nới điều kiện.

## Sai lầm thường gặp

| Sai lầm | Thay vào đó |
|---|---|
| Chỉ vặn sức yêu tới khi cây trống đạt, bỏ mặc cây đầy 98% | Khoảng cách sai = sửa cây kĩ năng, không phải yêu |
| Vặn 2–3 núm cùng lúc rồi đọc một bảng | Một thay đổi mỗi lần đo |
| Tin số N = 100 | Dò thô thôi; chốt bằng N = 300 |
| Đọc ablation khi cây đầy ~100% ("không nút nào quan trọng") | Bão hoà — đo lại ở sức yêu làm cây đầy ~60% |
| Quên `VARIANTS` ghi đè núm (`Game.WAVE_REWARD_BASE = v[3]`…) | Dòng "Mặc định" phải khớp giá trị trong code |
| Chốt khi chưa chạy 4 bộ test | Luôn chạy, 0 FAIL |
| Commit giá trị cực đoan "vì đạt một mục tiêu" | Báo người dùng các lựa chọn và đánh đổi |

## Báo cáo cho người dùng

Bảng trước/sau (cây trống, cây đầy, hợp/ván, thua/ván), các điểm đã thử, giá trị chốt, test nào phải sửa và vì sao, mục tiêu nào chưa đạt.
