# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Dự án

**Vận Kiếp** — roguelite thủ thành chơi đơn, chủ đề tu tiên, viết bằng **Godot 4.7 / GDScript** (renderer `gl_compatibility`, viewport 1440×810). Toàn bộ tài liệu, comment, chuỗi UI và tên test đều bằng tiếng Việt — giữ nguyên quy ước này khi sửa code.

- `godot/` — dự án Godot (mở bằng `--path godot`). Không có class_name/autoload: các script nạp nhau bằng `preload("res://scripts/...")` và thường đặt alias `VK` (data), `Game`, `Battle`, `Meta`.
- `van-kiep-dac-ta.md` — đặc tả cơ chế chính; `cay-ky-nang-dac-ta.md` — đặc tả cây kĩ năng meta. **Con số trong đặc tả có thể lệch với code** (vd. đặc tả ghi 8 linh thạch khởi đầu, code/test là 50). Khi lệch, `tests/sim_test.gd` phản ánh luật hiện hành.
- `docs/TODO.md` — việc làm sau / ý tưởng đã bàn chưa làm (vd đề xuất môn phái mới); `docs/viec-ton-dong.md` — rà soát lỗi và chỗ lệch đặc tả/code.
- `docs/balance.md` — trạng thái cân bằng, núm, cách đo, lịch sử (cập nhật khi chỉnh cân bằng). Cây kĩ năng do ticket khác phụ trách: không sửa khi cân bằng.
- `docs/superpowers/specs|plans/` — thiết kế & kế hoạch triển khai đang làm (vd. mở rộng roguelite 30 đợt).
- `design/` — mockup HTML các màn (Home/Play/Result/SkillTree), brief sinh asset/âm thanh, `sfx-demo.html` (nguồn DSP của bộ âm thanh).
- `index.html` (gốc) — bản demo web cũ, độc lập với bản Godot.
- `output/` — báo cáo/task giao cho Codex khi sinh asset.

## Lệnh

Godot không có trong PATH; dùng đường dẫn tới binary Godot 4.7 thay cho `godot`.

```
godot --headless --path godot -s res://tests/sim_test.gd     # luật game, kinh tế, hợp thành, meta (exit 1 nếu FAIL)
godot --headless --path godot -s res://tests/passive_test.gd  # bộ bị động 5 cấp: dữ liệu, bộ tích lũy, hiệu ứng trong trận, bảng chọn Trúc Cơ, sprite sheet
godot --headless --path godot -s res://tests/ui_test.gd      # hàm thuần của play_ui.gd
godot --headless --path godot -s res://tests/audio_test.gd   # mọi âm gọi tới đều có file trong assets/sfx
godot --headless --path godot -s res://tests/fx_test.gd      # mọi đòn đánh có sprite pixelfx đủ 5 hành
godot --headless --path godot -s res://tests/balance.gd      # bot cân bằng (300 ván/biến thể), in tỉ lệ thắng
godot --headless --path godot -s res://tests/tree_ablation.gd # cây đầy bỏ từng nút → nút nào kéo tỉ lệ thắng lên nhiều nhất
godot --headless --path godot -s res://tests/passive_power.gd -- 6 kiem. [dmg]  # sức mạnh bị động Lv1/3/5 (tu vi 6, lọc theo tiền tố id; "base" = đội không bị động; dmg = đo theo công yêu) — chậm, chạy song song theo môn
godot --path godot -s res://tests/shot.gd                    # chụp các màn -> user://shot_*.png (cần cửa sổ, không headless)
godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd   # -> user://ui_*.png
godot --path godot                                           # chạy game
```

Ảnh `user://` nằm ở `%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\`. Không có framework test: mỗi test là một `SceneTree` script với `check(cond, name)`; mặc định chỉ in `FAIL` + dòng tổng kết (đặt biến môi trường `VK_VERBOSE=1` để in cả `PASS`); muốn chạy một phần thì tạm comment các khối `print("== ...")` khác trong `_init`.

Công cụ asset (chạy từ thư mục gốc):
- `node tools/sfx/build_sfx.mjs` — trích DSP từ `design/sfx-demo.html`, xuất `godot/assets/sfx/*.wav` và `godot/assets/music/*_loop.wav`.
- `node tools/export_summon_fx.mjs <repo pixelfx>` — xuất sprite sheet triệu hồi `godot/assets/fx/summon_<hành>.png/.json`.
- `node tools/export_skill_fx.mjs <repo pixelfx>` — xuất sprite sheet hiệu ứng bị động `godot/assets/fx/skill_<kind>_<hành>.png/.json` (danh sách effect ở `tools/skill_fx_config.json`).
- `node tools/export_skill_fx.mjs <repo pixelfx> [--config tools/attack_fx_config.json --prefix atk]` — với `--config/--prefix` xuất sprite sheet đòn đánh `godot/assets/fx/atk_<kind>_<hành>.png/.json`. Repo pixelfx clone ở `D:\projects\pixelfx`.
- `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/projectile_fx_config.json --prefix proj` — xuất sheet đạn bay `godot/assets/fx/proj_<arrow|missile|ball>_<hành>.png/.json`. Ảnh phi kiếm `proj_sword.png` vẽ riêng (không xuất).
- `godot --headless --path godot -s res://tools/split_bg_lane.gd` — tách ảnh nền sân thành lớp trời/đất.

## Kiến trúc

Tách rõ **mô phỏng thuần** (RefCounted, không Node, test được headless) và **giao diện** (Control):

- `scripts/data.gd` — dữ liệu tĩnh: ngũ hành & bảng khắc (`KHAC`, `mult`), môn phái, yêu, đợt, đường dẫn asset, `tex()`. Một ván **30 đợt** (`VK.WAVES` viết tay, `Game.WAVE_COUNT`); boss ở đợt 10/20/30 (Lang Vương `frenzy`, Hồ Vương `summon_fox`, Huyền Quy `shell` — mục `VK.ENEMY` có `"boss": true` + `"skill"`, chiêu chạy trong `battle.gd` `_boss_skills`; thiếu sprite boss thì `VK.enemy_tex` dùng sprite cùng loài `"alt"`). Yêu mạnh dần theo `VK.wave_scale(đợt)`.
- `scripts/passives.gd` (truy vấn bảng `VK.PASSIVES`: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả — hàm thuần) và `scripts/passive_fx.gd` (mọi điểm móc hiệu ứng bị động trong trận; xác suất dùng bộ tích lũy tất định, `battle.gd` chỉ gọi). `scripts/skill_vfx.gd` chỉ phát hình ảnh: phát pixelfx cho vfx `sk_*` (bị động) và đòn đánh trong `ATTACK_FX` của `battle_view.gd` (`atk_*`); thiếu sheet thì `battle_view.gd` vẽ tay như cũ. Mục `ATTACK_FX` có `proj` thì `skill_vfx.play_proj` cho đạn (kiếm `proj_sword.png`/dự phòng `proj_arrow`, `proj_missile` one-shot kéo giãn tới đích, `proj_ball`) bay từ tay đệ tử tới đích (~0,2 s, theo tốc độ trận) rồi mới phát nổ `atk_*` (`hit: false` = bỏ nổ).
- `scripts/game.gd` — trạng thái một ván + mọi hành động pha chuẩn bị: chiêu mộ trên bàn 3×3 (8 `LINES`, rơi/combo, khí vận; trước gọi là "khai quẻ"; trung cung ô `CENTER` = 4 không ra Tạp khí — `roll_cell`/`roll_sect`; `els` = hành viền 9 cung rút mỗi lần chiêu mộ, đệ tử của đường trúng mang linh căn `line_el`: hành có ≥2/3 cung, ba hành khác nhau → cung giữa; `reroll_cell(i)` = Cải vận: rút lại riêng cung i (0–8, cả trung cung) trên `rng`, miễn phí `reroll_max()` lần/đợt (`can_reroll(i)`; thay xoay vòng 45° từ 2026-12-05), ký hiệu mới luôn khác cũ, 8 cung kia giữ nguyên, rồi `_resolve` như chiêu mộ (không tính Khí vận/lần chiêu mộ); UI: bấm cung để chọn (`reroll_sel`, vòng vàng `bat_quai_dial.sel_cell`) rồi nút "Cải vận" (`do_reroll`); nút Thiên Cơ của cây: Tái Chuyển thêm lượt Cải vận, Hoành Chuyển (cờ `respin_row`) rút cả hành viền `els[i]` của cung đó (khác hành cũ), Tiên Tri `preview_center()`, Định Quẻ `toggle_hold_center()` — rút bàn chung ở `_draw_grid()`, cây trống thì thứ tự rút y hệt luật gốc), tự đặt đệ tử (`free_spot`), đặt/đổi chỗ, hợp thành (`merge_preview`/`merge`), cổ vật, chỉ số đệ tử (`u_dmg`, `u_max_hp`…), `begin_battle`/`finish_wave`. Có `rng` riêng (seed) cho bàn quay.
- `scripts/battle.gd` — mô phỏng một đợt, bước `DT = 0.1`s, **tất định** (không random). `step()` theo thứ tự: yêu xuất hiện → di chuyển → đầu đợt/tick bị động → đánh & thần thông → hồi máu → hồi sinh → kiểm tra kết thúc. Sinh ra hàng đợi fx/vfx/sfx để view phát lại; `run_to_end()` dùng cho test/bot.
- `scripts/meta.gd` — tiến trình giữa các ván: Đạo Vận, cây kĩ năng đọc từ `data/skill_tree.json`, lưu `user://profile.json`; `mods()` trả dict modifier truyền vào `Game.new(seed, mods)` — phần gộp hiệu ứng nằm ở `scripts/tree_effects.gd` (hàm thuần `mods(tree, owned)`, `summary(m)`). `data/skill_tree.json` v3 (2026-12-04, spec `docs/superpowers/specs/2026-12-04-cay-truyen-thua-v3-design.md`): 7 nhánh theo loại kĩ năng, vị trí tự tính từ `ring`/`lane` (`tree_view.gd` `layout_pos`), nút `coming_soon` không mua được, `kind: "choice"` = nút lựa chọn (◇) — luật trong `game.gd`/`shop.gd`, bot bỏ qua.
- `scripts/shop.gd` + `data/items.json` — Phường Thị: hàng bán mỗi pha chuẩn bị (4 ô, luồng ngẫu nhiên riêng), túi đan, món đang hiệu lực; `eff(stat, sect)` là nguồn duy nhất của hiệu ứng item, `game.gd` đọc khi tính chỉ số/bàn quay/giá quay/khí vận/thưởng đợt. Không còn hệ cổ vật riêng (`relics`) hay phase `relic`.
- `tests/bot.gd` — bot dùng chung cho `sim_test.gd` và `balance.gd` (mua hàng → chiêu mộ → hợp thành → đánh).
- `scripts/play_ui.gd` — hàm static thuần cho màn chơi (phóng sân, nhóm yêu, xác suất) — kiểm thử ở `ui_test.gd`.
- `scripts/main.gd` — Control gốc (`main.tscn`), dựng toàn bộ UI bằng code (không có scene con), 4 màn qua `show_screen()`: home / tree / play / result. Giữ `meta`, `sfx`, ván hiện tại `G`. Bản thân file chỉ có `_ready`/`_process`; mã từng màn nằm ở `scripts/ui/` theo **chuỗi kế thừa** `ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → main` (cùng một đối tượng, chung mọi biến): `ui_base` (hằng, biến trạng thái, theme, hàm dựng control, `show_screen`), `ui_home`, `ui_tree`, `ui_result` (+ lớp phủ: bảng chọn Trúc Cơ, bảng giữ/thay bị động `_render_swap`), `ui_board` (hiệu ứng chiêu mộ, kéo-thả, tắt tiếng), `ui_play` (màn game: thanh tiến độ, dải yêu; dock dưới = panel Nhân vật (đệ tử đang chọn) + 4 tab Đội hình · Phường Thị · Túi đan · Thống kê — tab Thống kê đọc `Battle.dmg_by` / `Game.dmg_wave` / `Game.dmg_run`; mọi chỗ đệ tử gây sát thương cho yêu phải gọi `Battle.credit`). Thêm biến trạng thái UI vào `ui_base`; hàm định nghĩa ở tầng sau mà tầng trước cần gọi thì khai báo hàm rỗng cùng chữ ký ở cuối `ui_base` (mục "HÀM KHAI BÁO TRƯỚC").
- `scripts/ui/bat_quai_dial.gd` — vòng Bát Quái của bàn chiêu mộ (chỉ vẽ): 9 cung xếp theo Lạc Thư (8 cung trên vòng sét tím + trung cung), hàng/cột ngoài là cung tròn, hàng giữa/cột giữa/chéo là đường xuyên tâm, vòng ngũ hành ở giữa. Ô cung do `ui_play.gd` tạo, hiệu ứng ở `ui_board.gd`. Mockup: `design/demo-quay-bat-quai.html`.
- `scripts/battle_view.gd` — vẽ sân (900×380, 3 hàng chiều sâu, phối cảnh) bằng `_draw`; kéo-thả đệ tử lúc chuẩn bị (phát signal `unit_placed`/`unit_merged`), phát lại trận từ `battle.gd`.
- `scripts/tree_view.gd`, `summon_fx.gd` (chỉ hình ảnh, không đụng sim), `sfx.gd` (ưu tiên file `assets/sfx/<tên>.ogg|.wav`, thiếu thì tổng hợp bằng code).

Quy ước quan trọng:
- Logic luật đặt trong `game.gd`/`battle.gd`, không trong UI; giữ battle tất định.
- Các núm chỉnh thử là `static var` để test/bot đổi được: `Game.STARTER_UNIT`, `Game.ONLY_ROWS`, `Game.PTS_BONUS` / `Game.PTS_SOFT` / `Game.PTS_SOFT_RATE` (hệ số tu vi: +0,25 mỗi tu vi, sau Kết Đan chỉ 10% mức đó), `Game.WAVE_REWARD_BASE`, `Game.WAVE_REWARD_PER`, `Game.LOSS_STREAK_BONUS`, `Game.TAM_TAI_STONES`, `Game.DISCARD_PER_PTS`, `Game.MAX_PASSIVES` (tối đa 5 bị động mỗi đệ tử; dư thì bảng giữ/thay `u.swap`), `Battle.ENEMY_HP_MULT`, `Battle.ENEMY_DMG_MULT`, `VK.COUNT_MULT` / `VK.COUNT_PER_WAVE` (số yêu mỗi nhóm), `VK.HP_PER_WAVE`, `VK.DMG_PER_WAVE` (tăng máu/công yêu mỗi đợt). Số đợt là hằng `Game.WAVE_COUNT` (30) — đừng ghi cứng số đợt trong code/UI/test. Đổi núm/luật kinh tế thì chạy lại `balance.gd`; muốn cân bằng thì dùng skill `balancing-van-kiep` (`.claude/skills/`).
- **30 đợt (2026-12-03, chưa chỉnh núm):** thưởng `15 + 4 × đợt`, `wave_scale` 0,08 / 0,05 → bot (`balance.gd`, N = 300) thắng 87,3% (cây trống, đợt TB 26,6, thua 1,1/ván) / 99,0% (cây đầy). Bộ kĩ năng nữ Đan sư (2026-12-04, `docs/superpowers/specs/2026-12-04-dan-su-nu-ky-nang-design.md`): 88,3% / 99,0%. Cân bằng bị động sau hợp thành (2026-12-04, cuối ván mọi bị động đều Lv5; mục cuối `docs/superpowers/specs/2026-12-02-passive-skills-design.md`): 87,3% / 99,0%; thêm trần 5 bị động (đệ tử cuối ván từ ~11 bị động xuống 5) vẫn 87,3% / 99,0%. **Hãm hợp thành (2026-12-04):** hệ số tu vi từ +1,0/tu vi không trần (đệ tử mạnh nhất cuối ván ×~120) xuống +0,25/tu vi và hãm sau Kết Đan (×3,5 ở Kết Đan, tối đa ~×4,5) → 56,7% / 95,7% (đợt TB 18,4 / 29,1). **Vòng Bát Quái (2026-12-04):** trung cung không ra Tạp khí → 60,7% / 96,3%. **Cây v3 (2026-12-04, đo trước khi gộp hãm hợp thành/trần bị động của main): cây trống 87,3% (không đổi), cây đầy 100% — cây đầy còn thắng 64% ở yêu ×200/×30 (bỏ nhánh Hộ Sơn → 16%, Tông Môn → 18%, Thiên Cơ → 26%): chưa cân bằng, cần giảm nút kinh tế/đệ tử khởi đầu; đo lại sau khi gộp.** **Cân bằng sau cây v3 (2026-12-05, chốt, `docs/balance.md`):** sau khi gộp cây v3 mốc là 60,7% / 99,7%; luật mới **bị động kế thừa từ môn khác có hiệu ứng nhưng không cộng chỉ số** (`Passives.stat_active`) → 36,3% / 88,3%; thêm yêu đông dần theo đợt (`VK.COUNT_PER_WAVE` 0,12) và yêu ×3,25 / ×1 → **19,0% / 61,3%** (đạt mục tiêu ~20% / ~60%). Nhân số yêu đều mọi đợt thì một lần thua sớm là hết máu (thua mất 1 máu mỗi yêu còn sống) — chỉ tăng theo đợt. Chỉnh núm theo skill `balancing-van-kiep` khi người dùng duyệt số.
- **Cân bằng bản 6 đợt cũ (trước 30 đợt): chủ ý để game DỄ cho bản demo** (người dùng chấp nhận). Bot thắng ~85% (cây trống) / ~99,7% (cây đầy) với kinh tế mới (khởi đầu 50, thưởng `6 + 4 × đợt`, thua còn máu vẫn được thưởng + phụ thu chuỗi thua `[0, 5, 10]`, giá chiêu mộ reset về 10 mỗi đợt) và yêu ×3,5 / ×1. Mục tiêu dài hạn vẫn là ~20% / ~60%. Đã thử: chỉ vặn sức yêu không đạt cả hai (×10 / ×6 → 23% / 98%); đã giảm 4 nút tài nguyên của cây (Song Tu, Đại Diễn, Thanh Mộc Hộ Mạch, Địa Mạch, Hộ Sơn Trận) theo `tree_ablation.gd` — ở mức dễ hiện tại cả hai đều bão hoà nên chưa thấy khác. Muốn khó lại: chỉnh kinh tế (reset giá chiêu mộ, linh thạch khởi đầu) trước, theo skill `balancing-van-kiep`.
- Đệ tử là `Dictionary` (id, sect, el, pos, row/depth, pts, skills…), không phải object.
- Vị trí đệ tử: `pos` 0,5 → 5 (từ cổng ra giữa sân), độ sâu 0 (xa) → 2 (gần); đổi toạ độ màn hình qua `xp/gy/sc` trong `battle_view.gd`.
- `godot/assets/MANIFEST.md` và `assets/sfx/MANIFEST.md` ghi prompt/nguồn của từng asset — cập nhật khi thêm asset. Thư mục `assets/*/min/` và `characters_chibi/` là biến thể đang dùng trên sân (`VK.chibi_path`).
