# Việc tồn đọng & chỗ lệch — Cultivation Slots

Rà soát ngày 2026-12-03 trên nhánh `main` (commit `19e265b`): đối chiếu toàn bộ đặc tả (`van-kiep-dac-ta.md`, `cay-ky-nang-dac-ta.md`) và `docs/superpowers/specs|plans/` với code trong `godot/`. Chỉ ghi điều đã xác minh trong code; mục chưa xác minh có ghi rõ.

Mức ưu tiên: **P1** lỗi người chơi gặp / số liệu sai mục tiêu · **P2** lệch thiết kế, thiếu test · **P3** dọn dẹp, tài liệu.

---

## 1. Lỗi / làm sai (cần sửa code)

| # | Ưu tiên | Vấn đề | Chỗ trong code | Nguồn |
|---|---|---|---|---|
| 1.1 | ✅ đã sửa | ~~Nút Căn Cốt vô tác dụng khi vào ván không có đệ tử.~~ Nay: **đệ tử đầu tiên chiêu mộ được** trong ván (không tính đệ tử mua có sẵn linh căn) mang linh căn khắc yêu đợt 1; vẫn áp cho Thể tu khởi đầu nếu bật `STARTER_UNIT`. Không làm lệch luồng ngẫu nhiên. Có test. Cần cập nhật mô tả trong `cay-ky-nang-dac-ta.md`. | `game.gd` `_apply_can_cot`, `skill_tree.json` desc | `cay-ky-nang-dac-ta.md` nhánh Tu Luyện |
| 1.2 | ✅ đã sửa | ~~Không hoàn Đạo Vận khi cây đổi phiên bản.~~ Nay hồ sơ lưu `paid` (giá đã trả từng nút). Khi nạp: nút bị xoá, nút đổi giá, nút mất điều kiện mở đều bị gỡ và hoàn đúng số đã trả; lưu lại hồ sơ; màn chính hiện hộp thoại báo một lần. Hồ sơ cũ chưa có `paid` coi như trả đúng giá hiện tại (nút bị xoá trong hồ sơ cũ không biết giá → hoàn 0). Có test. | `meta.gd` `load_profile`/`_refund`, `ui/ui_home.gd` `render_home` | `cay-ky-nang-dac-ta.md` mục "Đổi phiên bản cây" |
| 1.7 | ✅ đã sửa trên `main` (PR #3) | ~~`passive_test.gd` FAIL~~ "Có 16 kind vfx khác nhau" — commit `8ff3bb2` bỏ `thorns` khỏi `FX_VFX` (còn 15) mà không sửa test. Chốt cùng mục 5.2. | `tests/passive_test.gd` | — |
| 1.9 | P3 | `tests/shot.gd:59` lỗi: khung 312 gán `bview.battle.over` nhưng trận đã tự kết thúc (tự chuyển sau 2 s) nên `battle` là null. Ảnh màn tổng kết vẫn chụp được. | `tests/shot.gd` | — |
| 1.8 | ✅ đã xử lý | Sprite boss và `fx/proj_*` chưa được import sau khi pull → đã chạy `--headless --import`. | `.godot/imported/` | — |
| 1.3 | ~~P2~~ Hết hiệu lực: đã bỏ thần thông (2026-12-24) | **Buff công/hồi từ item không áp đều vào thần thông.** Thể/Lôi/Đan dùng `u.pm` (`10*u.pm`, `12*u.pm`, `18*u.pm`) nên không ăn `atk_pct`/`heal_pct`; riêng Kiếm dùng `u.dmg*3` nên có ăn → không nhất quán giữa các môn. | `battle.gd:467,479,486,495` | spec Phường Thị §3 |
| 1.4 | P2 | **Bùa tính theo lần quay bị trừ cả khi quay miễn phí/quay trượt** (`shop.on_spin()` gọi sau mọi `spin()`), trong khi `respin_col` lại không trừ. Cần chốt luật. | `game.gd:302`, `game.gd:311` | spec Phường Thị §3 |
| 1.5 | ~~P2~~ Hết hiệu lực: đã bỏ thần thông (2026-12-24) | Thần thông Lôi đặt `slow_amt` thẳng, không qua `apply_slow` / trần `FX_CAPS.slow` (hiện chưa vượt 0,9). | `battle.gd:489` | spec bị động §4 |
| 1.6 | P3 | `assets/enemies/{lang_vuong,ho_vuong,huyen_quy}.png` không tồn tại; chỉ chạy được nhờ bản `enemies_chibi/`. Tắt `USE_CHIBI` thì boss dùng sprite loài thường. | `data.gd:162-166` | spec 30 đợt |

## 2. Cân bằng chưa đạt mục tiêu

| # | Ưu tiên | Vấn đề | Nguồn |
|---|---|---|---|
| 2.1 | P1 | Sau khi lên 30 đợt + 3 boss, bot thắng **87,3% (cây trống) / 99,0% (cây đầy)**, xa mục tiêu ~20% / ~60%. Chưa chỉnh `Battle.HP_PER_WAVE` / `DMG_PER_WAVE` (0,08 / 0,05) — spec chờ người dùng duyệt số. CLAUDE.md ghi đang chủ ý để dễ cho demo. Dùng skill `balancing-van-kiep`. | spec 30 đợt mục "Kiểm thử"; plan linh thạch Task 5 |
| 2.2 | P2 | Tỉ lệ 19,3% / 63,3% trong spec Phường Thị đo trên ván 6 đợt, không còn đúng. | spec Phường Thị §6 |
| 2.3 | P2 | Chưa xác minh: boss đợt 30 có bị hạ kịp trước `TIME_LIMIT = 90s` không. | `battle.gd:33` |

## 3. Chưa làm (tính năng)

### 3.1 Đã hoãn theo quyết định của người dùng
- **Tứ Tượng** (combo) và **Đồng Môn** — hoãn, cập nhật sau.
- Trang bị riêng từng đệ tử — spec Phường Thị ghi ngoài phạm vi.

### 3.2 Roguelite mở rộng (`2026-12-02-roguelite-mo-rong-design.md`) — spec 30 đợt ghi "để sau"
Chưa có gì trong code:
- Dữ liệu: `data/chapters.json`, `events.json`, `relics.json`, `pills.json`, `kungfu.json`.
- Script: `run.gd`, `kiep.gd`, `route.gd`, `ui_route.gd`, `ui_tang_thu.gd`.
- Đầu lĩnh đợt 5, nghỉ chân, chuyển chương/đổi nền.
- Tự lưu `user://run.json` + nút "Tiếp tục".
- Độ kiếp, Nguyên Anh, kiếp thương.
- Công pháp, ngã rẽ (Kỳ Ngộ, Chiêu Hiền, Linh Mạch, Tinh Anh). Icon `assets/icons/route/*.svg` đã có nhưng chưa dùng.
- Tàng Thư (`unlocks`, `kiep_max`), Trận pháp sư, bậc Kiếp 1–10.
- Cây ~80 nút với `exclusive_group` (hiện 21 nút).

Từ mục 2b của spec này:
- Dòng "Trên sân: N đệ tử" ở thanh trên (plan chiêu mộ Task 6 cũng yêu cầu).
- Bot giữ tối thiểu 4 người: hiện `bot.gd:65` `merge_all` hợp hết.

### 3.3 Cây kĩ năng mở rộng (`cay-ky-nang-dac-ta.md`, phần "vài trăm nút") — định hướng, chưa cam kết
Tu vi/cảnh giới tông môn, điểm truyền thừa, loadout, zoom/minimap/tìm kiếm/lọc.

### 3.4 Asset thiếu
- **8 icon cây kĩ năng không có file** (cả bản thường lẫn `_locked`): `ban_thach`, `bat_diet_dan`, `hoi_nguyen`, `loi_dong`, `ngoc_dich`, `phan_thien`, `phong_nhan`, `thanh_tam`. Game không lỗi vì `tree_view.gd:120-125` vẽ glyph thay thế.

## 4. Thiếu test

- `ONLY_ROWS` khi cả bàn cùng một môn: không test nào đặt núm này.
- Phế bỏ +2 × tu vi (`discard_value`): spec Phường Thị §6 yêu cầu, chưa có test.
- `heal_pct` (Ngọc Liên Đài): code đọc ở `game.gd:222` nhưng chưa có test.
- Bị động: spec §10 đòi test mỗi kiểu ở Lv1/Lv3/Lv5, cùng/khác môn, chạy lại cùng seed; `passive_test.gd` mới test khoảng một mốc mỗi kiểu → làm một phần.
- Spec layout §9: chụp màn 1280×720; `ui_shot.gd` chỉ chụp 1920×1080. Kéo/thả sau khi phóng sân chưa thử tay.
- Chưa xác minh: kiểm tra va chạm trần ở `cay-ky-nang-dac-ta.md` (spec bị động §9).

## 5. Code khác thiết kế (cần chốt: sửa code hay sửa tài liệu)

| # | Tài liệu nói | Code đang làm | Nguồn |
|---|---|---|---|
| 5.1 | Trần 12 hiệu ứng, bỏ cái cũ nhất **cùng kind** | `MAX_ITEMS := 40`, bỏ cái cũ nhất bất kể kind (`skill_vfx.gd:8,157`) | spec bị động §7.3 |
| 5.2 | `thorns` → vfx `nature/thorns` | Cố ý bỏ khỏi `FX_VFX` (commit 8ff3bb2). `passive_fx.gd:228` vẫn `emit("thorns")` nhưng không ra gì. Còn 5 file `fx/skill_thorns_*` và `tools/skill_fx_config.json:9` không dùng | spec bị động §7.1 |
| 5.3 | Bot ưu tiên đan hồi máu khi máu ≤ 4 | Mua Hồi Linh Đan khi máu ≤ 6, không ưu tiên (`bot.gd:49`) | spec Phường Thị §6 |
| 5.4 | Thanh giao chiến: "Linh mạch mất: −N", "Yêu lọt qua: N" | "Đệ tử còn / Yêu còn"; "Máu mất" chỉ hiện khi thua (`ui/ui_play.gd` `_battle_status_text`) | spec layout §6.3 |
| 5.5 | Linh mạch: ♥ + thanh + "22/22" | Chỉ số hiện tại, không thanh (đúng yêu cầu người dùng trước đó) (`ui/ui_play.gd` `_render_header`) | spec layout §7 |
| 5.6 | Hết đợt có nút "Tiếp tục →" | Tự chuyển sau 2 giây (`AUTO_CONTINUE_S`, `ui/ui_play.gd` `_on_battle_finished`) | spec layout §3.2 |
| 5.7 | Thanh đệ tử có tab Linh căn | Chỉ Kĩ năng / Hợp thành; chuyển linh căn đã bỏ khỏi luật (cố ý) | spec layout §6.1 |
| 5.8 | Thả lên thân người khác hiện "Đổi chỗ" | Luôn coi là hợp thành (`battle_view.gd:406-409`) | spec layout §8 |
| 5.9 | `play(v, prefix, anchor_from, flip)` | Thêm tham số `on_enemy` và khoá `hit:false` cho `dan` (`skill_vfx.gd:111`); chức năng vẫn đúng | spec pixelfx |

## 6. Tài liệu lỗi thời cần cập nhật

- **`van-kiep-dac-ta.md`** vẫn mô tả bản 6 đợt cũ. Lệch:
  - Kinh tế cũ (8 linh thạch, trần 12, khai quẻ 2, vượt đợt 4, 20 linh mạch). Code hiện tại:
    - 50 linh thạch;
    - giá khai quẻ 10 + 5×n, reset mỗi đợt;
    - thưởng 15 + 4×đợt;
    - 10 máu;
    - không có đệ tử khởi đầu.
  - Có Thể tu khởi đầu, Tam Tài +2 (code: 5), phế bỏ +1 (code: 2×tu vi).
  - Bảng 6 đợt và Huyết Ảnh Ma Quân (đã thay bằng Lang Vương / Hồ Vương / Huyền Quy).
  - Trận pháp/pháp bảo chọn sau đợt 2/4 (đã thay bằng Phường Thị), "Bồi linh mạch".
  - "Yêu lọt qua mất 2 linh mạch", "thua là hết ván" (luật mới: thua mất 1 máu mỗi yêu còn sống, boss 5, còn máu thì đi tiếp).
  - Ví dụ chơi dòng 157, UI dòng 163-164 (6 chấm, nút Bồi linh mạch, nút Tiếp tục).
- **`cay-ky-nang-dac-ta.md`**: đặc tả 13 nút / 3 nhánh; `skill_tree.json` có 21 nút / 5 vùng.
  - Hiệu ứng đã đổi: Đại Diễn, Song Tu, Hộ Sơn Trận, Địa Mạch, Thanh Mộc Hộ Mạch.
  - Công thức Đạo Vận cũ: code là N/3 + 2×boss + 4.
  - Trấn Sơn Chi Bảo nay cấp cổ vật Phường Thị.
- **Spec Phường Thị** (`2026-12-02-jackpot-phuong-thi-design.md`):
  - Phần Jackpot gộp tu vi đã bị thay bằng "mỗi đường trúng ra 1 đệ tử tu vi 1" (commit 74e4dd0). §5, §6 ("1/3/6/11") và Mục tiêu hướng 1 vẫn nói jackpot.
  - Vẫn ghi "ván 6 đợt", "Ma Quân tính 5".
  - Thưởng đợt ghi 20 + 2w (§1) và 10 + 2w (§6) — tự mâu thuẫn; code là 15 + 4w.
- **Spec bị động**:
  - §7.1 (`thorns`) và §7.3 (trần vfx) cần cập nhật theo code.
  - §13.9 chưa ghi việc bỏ vfx `thorns`.
- **Spec roguelite mở rộng**: bị spec 30 đợt thay một phần; nên đánh dấu ở đầu file.
  - HP tuyến tính 1 + 0,08(w−1), không còn ×1,07^(w−1).
  - Boss mới, thua còn máu vẫn đi tiếp.
  - Công thức Đạo Vận đã đổi.
- **Spec linh thạch thắng/thua**: còn "đợt 6 là đợt cuối", bảng 6 + 4×đợt, ràng buộc "đợt 5 ≥ 2,5× đợt 1" (code ~1,84×), "thua Ma Quân".
- **Spec layout**:
  - "Đợt N/6 + 6 chấm" (nay 30 đợt, chấm theo chương), nút Bồi linh mạch, `_hint_text`.
  - Cột trái chỉ có Chiêu Mộ (nay thêm Phường Thị + túi đan).
  - Nút Tiếp tục, tab Linh căn.
- **Plan**: cả 6 plan đều để mọi ô `- [ ]` dù gần hết đã làm. Cần tick lại hoặc ghi "đã xong" ở đầu file. Thật sự còn dở:
  - plan linh thạch Task 5 (cân bằng);
  - plan Phường Thị Task 3 (jackpot), nay đã lỗi thời.
- **Plan layout**: Task 8 dùng `sel_tab = "el"` (tab không còn).
- **Plan chiêu mộ** (dòng 18-23) và **spec pixelfx** (dòng 34, 36): đường dẫn cũ `D:/projects/...`, `C:/Users/KienBui/...`, "chưa là git repo".

## 7. Dọn dẹp asset / manifest

- `assets/enemies*/huyet_anh_ma_quan.png`, `huyet_anh_phan_than.png`: không còn code dùng. `MANIFEST.md:13-14,84-85` vẫn ghi.
- `MANIFEST.md` thiếu mục `board/min/sym_{the,kiem,loi,dan,tap}.png/.svg` (bộ đang dùng, `data.gd:151-152`).
- 5 file `fx/skill_thorns_*` không dùng (xem 5.2).
- Nhạc nền đã bỏ hẳn trên `main` (PR #3, bộ âm "Mẫu mới").
