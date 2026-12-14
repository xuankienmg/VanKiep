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
godot --headless --path godot -s res://tests/sim_test.gd     # luật game, kinh tế, hợp thành, meta (exit 1 nếu FAIL); VK_FULL=1 chạy thêm 400 ván bot in tỉ lệ thắng (chậm, thường không cần)
godot --headless --path godot -s res://tests/passive_test.gd  # bộ bị động 5 cấp: dữ liệu, bộ tích lũy, hiệu ứng trong trận, bảng chọn Trúc Cơ, sprite sheet
godot --headless --path godot -s res://tests/active_test.gd   # tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, nhịp dùng, tác dụng từng chiêu
godot --headless --path godot -s res://tests/ui_test.gd      # hàm thuần của play_ui.gd
godot --headless --path godot -s res://tests/audio_test.gd   # mọi âm gọi tới đều có file trong assets/sfx
godot --headless --path godot -s res://tests/fx_test.gd      # mọi đòn đánh có sprite pixelfx đủ 5 hành
godot --headless --path godot -s res://tests/balance.gd      # bot cân bằng (300 ván/biến thể), in tỉ lệ thắng
godot --headless --path godot -s res://tests/tree_ablation.gd # cây đầy bỏ từng nút → nút nào kéo tỉ lệ thắng lên nhiều nhất
godot --headless --path godot -s res://tests/passive_power.gd -- 6 kiem. [dmg]  # sức mạnh bị động Lv1/3/5 (tu vi 6, lọc theo tiền tố id; "base" = đội không bị động; dmg = đo theo công yêu) — chậm, chạy song song theo môn
godot --path godot -s res://tests/shot.gd                    # chụp các màn -> user://shot_*.png (cần cửa sổ, không headless)
godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd   # -> user://ui_*.png
godot --path godot --resolution 1920x1080 -s res://tests/tk_demo.gd   # demo 12 tuyệt kĩ; VK_DEMO_CAPTURE=1 lưu khung
godot --path godot                                           # chạy game
```

**Chọn test theo thay đổi** (đừng chạy thừa — chỉ chạy bộ liên quan):

| Thay đổi | Chạy |
|---|---|
| Chỉ phần vẽ/giao diện (`battle_view.gd`, `scripts/ui/*`, `skill_vfx.gd`, `summon_fx.gd`), hoặc ghi thêm hàng đợi chỉ-hiển-thị trong `battle.gd` | `--check-only -s res://scripts/<file>.gd` + `ui_test` / `fx_test` nếu liên quan + chụp màn |
| Âm thanh, sprite hiệu ứng | `audio_test`, `fx_test` |
| Luật trong `game.gd`, `battle.gd`, `shop.gd`, `meta.gd`, `passive_fx.gd`, `actives.gd`, `data.gd` | `sim_test` (+ `passive_test` nếu đụng bị động, `active_test` nếu đụng tuyệt kĩ) |
| Núm cân bằng / kinh tế | `sim_test` (+ `balance.gd` chỉ khi người dùng yêu cầu) |

**Không tự chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd` hay `VK_FULL=1`** (bot cân bằng, rất chậm) trừ khi người dùng yêu cầu rõ. Đổi núm/luật thì báo là nên đo lại và hỏi trước.

**Test không được chạy quá lâu:** chỉ chạy các bộ nhanh (`sim_test`, `passive_test`, `active_test`, `ui_test`, `audio_test`, `fx_test`, `--check-only`), luôn đặt timeout ~3 phút. Quá thời gian thì dừng tiến trình Godot đó và báo lại, không chờ tiếp hay chạy nền dài. Khi người dùng yêu cầu đo cân bằng, hỏi trước nếu ước tính lâu và ưu tiên N nhỏ / ít phương án.

Ảnh `user://` nằm ở `%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\`. Không có framework test: mỗi test là một `SceneTree` script với `check(cond, name)`; mặc định chỉ in `FAIL` + dòng tổng kết (đặt biến môi trường `VK_VERBOSE=1` để in cả `PASS`); muốn chạy một phần thì tạm comment các khối `print("== ...")` khác trong `_init`.

Công cụ asset (chạy từ thư mục gốc):
- `node tools/sfx/build_sfx.mjs` — trích DSP từ `design/sfx-demo.html`, xuất `godot/assets/sfx/*.wav` và `godot/assets/music/*_loop.wav`.
- `node tools/export_summon_fx.mjs <repo pixelfx>` — xuất sprite sheet triệu hồi `godot/assets/fx/summon_<hành>.png/.json`.
- `node tools/export_skill_fx.mjs <repo pixelfx>` — xuất sprite sheet hiệu ứng bị động `godot/assets/fx/skill_<kind>_<hành>.png/.json` (danh sách effect ở `tools/skill_fx_config.json`).
- `node tools/export_skill_fx.mjs <repo pixelfx> [--config tools/attack_fx_config.json --prefix atk]` — với `--config/--prefix` xuất sprite sheet đòn đánh `godot/assets/fx/atk_<kind>_<hành>.png/.json`. Repo pixelfx clone ở `D:\projects\pixelfx`.
- `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/boss_fx_config.json --prefix boss` — sheet chiêu boss `godot/assets/fx/boss_<kind>_<hành>`.
- `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/projectile_fx_config.json --prefix proj` — xuất sheet đạn bay `godot/assets/fx/proj_<arrow|missile|ball>_<hành>.png/.json`. Ảnh phi kiếm `proj_sword.png` vẽ riêng (không xuất).
- `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/active_fx_config.json --prefix tk` — sheet tuyệt kĩ `godot/assets/fx/tk_<kind>_<hành>`.
- `godot --headless --path godot -s res://tools/split_bg_lane.gd` — tách ảnh nền sân thành lớp trời/đất.
- `godot --headless --path godot -s res://tools/make_callout_brush.gd` — sinh `assets/fx/callout_brush.png` (nét bút sau tên bị động nổi lên trong trận, `passive_fx.callout` → `battle_view._draw_callout`; mẫu `design/demo-net-but.html`).
- `python tools/make_anim.py auto|split|puppet|pack|import …` — sprite động idle/walk cho đệ tử và yêu (`godot/assets/anim/`). Cách dùng, preset, đầu ra: xem `docs/sprite-dong.md` (chỉ đọc khi làm sprite động).

## Kiến trúc

Tách rõ **mô phỏng thuần** (RefCounted, không Node, test được headless) và **giao diện** (Control):

- `scripts/data.gd` — dữ liệu tĩnh: ngũ hành & bảng khắc (`KHAC`, `mult`), môn phái, yêu, đợt, đường dẫn asset, `tex()`. Một ván **30 đợt** (`VK.WAVES` viết tay, `Game.WAVE_COUNT`); boss ở đợt 10/20/30, mỗi boss 3 chiêu: (1) đánh thường; (2) `"s2"` chiêu hồi chiêu mạnh hơn đánh thường, thay một lượt đánh (`Battle.S2`, `_boss_s2`; Lang Vương Huyết Trảo, Hồ Vương Vĩ Phong Quét, Huyền Quy Địa Chấn); (3) `"skill"` chiêu riêng khi còn ≤ 50% máu, có hồi chiêu (`s3_t`; Lang Vương `beam` Huyết Lang Quang ở `_lang_beam`, Hồ Vương `summon_fox` = Cửu Vĩ Hiệu Lệnh: hú `HOWL_WINDUP` rồi hồ con ra ở cuối sân `SUMMON_POS`, Huyền Quy `shell` ở `_boss_skills`). Hình chiêu boss (bảng `BOSS_FX` trong `battle_view.gd`): Huyết Trảo, Vĩ Phong Quét, Cửu Vĩ Hiệu Lệnh vẽ tay theo demo `output/tuyet-ky-boss-phoi-hop-v4` (dải `_ribbon` lấy sheet pixelfx `boss_*` làm vân, dáng hú `enemies_chibi/ho_vuong_hu.png`); Địa Chấn có tụ lực `windup` + vùng `front`, vẽ theo demo `huyen-quy-dia-chan-pixelfx-v2` (`_draw_dia_chan_floor`/`_air`); Huyền Giáp phát pixelfx lặp; Huyết Lang Quang vẽ tay `_draw_lang_beam`; sheet `boss_*` xuất từ `tools/boss_fx_config.json`; thiếu sprite boss thì `VK.enemy_tex` dùng sprite cùng loài `"alt"`). Yêu mạnh dần theo `VK.wave_scale(đợt)`.
- `scripts/passives.gd` (truy vấn bảng `VK.PASSIVES`: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả — hàm thuần) và `scripts/passive_fx.gd` (mọi điểm móc hiệu ứng bị động trong trận; xác suất dùng bộ tích lũy tất định, `battle.gd` chỉ gọi). `scripts/skill_vfx.gd` chỉ phát hình ảnh: phát pixelfx cho vfx `sk_*` (bị động) và đòn đánh trong `ATTACK_FX` của `battle_view.gd` (`atk_*`); thiếu sheet thì `battle_view.gd` vẽ tay như cũ. Mục `ATTACK_FX` có `proj` thì `skill_vfx.play_proj` cho đạn (kiếm `proj_sword.png`/dự phòng `proj_arrow`, `proj_missile` one-shot kéo giãn tới đích, `proj_ball`) bay từ tay đệ tử tới đích (~0,2 s, theo tốc độ trận) rồi mới phát nổ `atk_*` (`hit: false` = bỏ nổ).
- `scripts/actives.gd` + `VK.ACTIVES` — tuyệt kĩ chủ động: mỗi đệ tử có `tk`/`tk_lv` (rút 1 trong 3 chiêu của môn bằng `Game.tk_rng` lúc chiêu mộ, hợp thành cùng chiêu lên cấp, trần `VK.TK_MAX_LV`), trong trận `Actives.try_cast`/`tick` (vùng/hàng đợi trong `Battle.zones`; khiêu khích, debuff, buff móc trong `battle.gd`/`passive_fx.gd`), vfx `tk_*` qua `ACTIVE_FX` trong `battle_view.gd` (`f0` = bỏ khung đầu sheet, `draw` = vẽ tay chồng thêm); 9 chiêu ưu tiên tranh vẽ tay `assets/fx/tk2/<kind>` (bảng `TK2`: neo, cỡ, tô màu hành, lớp sau/trước người — `skill_vfx.play_paint`, battle_view vẽ lọc linear; thiếu thì về pixelfx `tk_*`), trận đồ Đại Canh/Tụ Linh/Lôi Trận là tranh `assets/fx/tran` (`TRAN`, `_draw_tran`), vòng hồi chiêu dưới chân `_draw_tk_cd`, sheet `assets/fx/tk_*` từ `tools/active_fx_config.json`. Spec `docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md`.
- `scripts/game.gd` — trạng thái một ván + mọi hành động pha chuẩn bị: chiêu mộ trên bàn 3×3 (vòng Bát Quái: 12 `LINES` — hàng/cột/chéo + mọi bộ ba cung liền trên vòng, trung cung, hành viền → linh căn, Cải vận `reroll_cell`, nút Thiên Cơ; `rng` riêng theo seed — chi tiết luật ở `docs/ban-chieu-mo.md`), tự đặt đệ tử (`free_spot`), đặt/đổi chỗ, hợp thành (`merge_preview`/`merge` — kết quả giữ phẩm/linh căn cao hơn `merged_q_el`, bị động cùng môn chỉ lên cấp khi cả hai cùng có, bình cảnh `merge_ok`/`merge_block_reason`; chỉ hợp cùng môn), chỉ số đệ tử (`u_dmg`, `u_max_hp`…), `begin_battle`/`finish_wave`.
- `scripts/battle.gd` — mô phỏng một đợt, bước `DT = 0.1`s, **tất định** (không random). `step()` theo thứ tự: yêu xuất hiện → di chuyển (yêu nhắm ô cùng làn trước mặt đệ tử `approach_slot`, rồi `keep_gap` đẩy yêu ra khỏi thân đệ tử: khoảng `UNIT_GAP` đo theo màn, độ sâu × `GAP_DEPTH_K`; boss to khai `"gap"` trong `VK.ENEMY`, phần dư là `body` cộng vào tầm đánh của yêu và trừ khi đệ tử nhắm tới) → đầu đợt/tick bị động → đánh, tuyệt kĩ & thần thông → hồi máu → hồi sinh → kiểm tra kết thúc. Sinh ra hàng đợi fx/vfx/sfx để view phát lại, và `hits` (`react()`: trúng/né/giáp/hạ yêu, cờ `heavy`) cho phản ứng nhận đòn ở `battle_view.gd` (chớp trắng, giật lùi + nén thân, tia va chạm theo hành, vệt máu trễ, ngưng khung, rung, đệ tử ngả người; mockup `design/demo-nhan-don.html`); `run_to_end()` dùng cho test/bot.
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
- Các núm chỉnh thử là `static var` để test/bot đổi được: `Game.STARTER_UNIT`, `Game.ONLY_ROWS`, `Game.PTS_BONUS` / `Game.PTS_SOFT` / `Game.PTS_SOFT_RATE` (hệ số tu vi: +0,25 mỗi tu vi, sau Kết Đan chỉ 10% mức đó), `Game.WAVE_REWARD_BASE`, `Game.WAVE_REWARD_PER`, `Game.LOSS_STREAK_BONUS`, `Game.TAM_TAI_STONES`, `Game.DISCARD_PER_PTS`, `Game.MAX_PASSIVES` (tối đa 5 bị động mỗi đệ tử; dư thì bảng giữ/thay `u.swap`), `Game.MAX_UNITS_BASE` / `Game.MAX_UNITS_CAP` (giới hạn đệ tử 7 cố định cả ván, + `unit_cap_add` — cây có 3 nút +1 — trần 10; vượt thì `can_begin_battle()` sai tới khi hợp/tán — `fit_cap()` = nút Tự sắp xếp, bot cũng gọi), `Game.MERGE_MIN_TRUC_CO` / `Game.MERGE_MIN_KET_DAN` (bình cảnh hợp thành: người tu vi thấp hơn trong cặp cần tu vi ≥ 3 / 6 khi người cao hơn ở Trúc Cơ / Kết Đan, đối xứng hai chiều; 0 = tắt), `Battle.ENEMY_HP_MULT`, `Battle.ENEMY_DMG_MULT`, `VK.COUNT_MULT` / `VK.COUNT_PER_WAVE` (số yêu mỗi nhóm), `Battle.BOSS_HP_MULT` / `BOSS_DMG_MULT` (sức boss), `Battle.SPAWN_PACK` / `SPAWN_EVERY` (nhịp ra yêu theo bầy), `Battle.PHASE_GAP` (nhóm `VK.WAVES` có phần tử thứ 4 = pha 1 thì ra sau khi pha 0 ra hết + PHASE_GAP giây; đọc qua `VK.group_phase`; một đợt không được có hai nhóm cùng loại + hành), `Battle.TK_ON` (bật tuyệt kĩ chủ động; test đo bị động / số liệu cũ tắt), `Battle.HEAL_CD` (hồi chiêu nền giữa hai nhịp hồi máu của Đan sư, chia cho tốc đánh × (1 + tốc hồi + aura)), `Game.SURGE_*` (yêu triều cảm ứng `Game.surge`: nhân số yêu thường + sức boss, tự chỉnh ±theo kết quả đợt trước trong `update_surge`; `SURGE_STEP = 0` là tắt), `VK.HP_PER_WAVE`, `VK.DMG_PER_WAVE` (tăng máu/công yêu mỗi đợt), `VK.LATE_WAVE` / `LATE_HP` / `LATE_DMG` (tăng thêm sau đợt 15), `VK.THI_BOOM` / `VK.VU_HEAL` (loài mới Bạo Thi nổ khi chết, Yêu Vu hồi bầy; Hắc Nha `"ai": "back"` nhắm đệ tử ít máu nhất — loài thiếu ảnh mượn ảnh `"alt"`), `Game.REWARD_SURGE_K` / `REWARD_MULT_MIN` / `MAX` (thưởng gốc co theo yêu triều), `VK.LOI_SPLASH_PCT` / `VK.LOI_SPLASH_R` (Lôi bạo: đòn thường Lôi nổ lan), `VK.DAN_POISON_PS` / `VK.DAN_POISON_DUR` (Độc đan: đòn thường Đan gây độc), `Game.Q_MULT` / `Game.Q_WEIGHTS` (hệ số và tỉ lệ phẩm chất đệ tử chiêu mộ — khoá `u.q` 0 Ngoại môn..3 Thiên kiêu, `roll_quality`, `q_mult`, tên/màu ở `VK.QUALITY`; phẩm được phép làm lệch tỉ lệ thắng lên, không bù bằng sức yêu). Số đợt là hằng `Game.WAVE_COUNT` (30) — đừng ghi cứng số đợt trong code/UI/test. Đổi núm/luật kinh tế thì báo nên đo lại `balance.gd` (chỉ chạy khi người dùng yêu cầu); muốn cân bằng thì dùng skill `balancing-van-kiep` (`.claude/skills/`).
- **Cân bằng:** mục tiêu bot thắng ~20% (cây trống) / ~60% (cây đầy); hiện tại **21,7% / 97,3%** có phẩm (2026-12-11, N = 300: yêu ×4,2 / ×1,26, tăng thêm từ đợt 10 `LATE_HP` 0,4 / `LATE_DMG` 0,2, yêu triều tối đa ×1,6 — cây đầy còn quá dễ, chờ chỉnh cây kĩ năng; boss ×2,2 / ×1,65, tăng thêm cuối ván `VK.LATE_*`, 3 loài mới, thưởng co theo yêu triều). Bị động kế thừa từ môn khác có hiệu ứng nhưng không cộng chỉ số (`Passives.stat_active`). Đừng nhân số yêu đều mọi đợt (thua mất 1 máu mỗi yêu còn sống → một lần thua sớm là hết ván), chỉ tăng theo đợt. Số đo, núm, lịch sử và các hướng đã thử: `docs/balance.md`. Chỉnh núm theo skill `balancing-van-kiep` khi người dùng duyệt số.
- Đệ tử là `Dictionary` (id, sect, el, pos, row/depth, pts, skills…), không phải object.
- Vị trí đệ tử: `pos` 0,5 → 5 (từ cổng ra giữa sân), độ sâu 0 (xa) → 2 (gần); đổi toạ độ màn hình qua `xp/gy/sc` trong `battle_view.gd`.
- `godot/assets/MANIFEST.md` và `assets/sfx/MANIFEST.md` ghi prompt/nguồn của từng asset — cập nhật khi thêm asset. Thư mục `assets/*/min/` và `characters_chibi/` là biến thể đang dùng trên sân (`VK.chibi_path`).
