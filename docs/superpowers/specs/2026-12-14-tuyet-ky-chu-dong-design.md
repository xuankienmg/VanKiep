# Tuyệt kĩ chủ động — thiết kế (2026-12-14)

Tên chiêu lấy từ truyện nổi tiếng (Kim Dung, Cổ Long, Phàm Nhân Tu Tiên, Tru Tiên, Thế Giới Hoàn Mỹ) hoặc tên trận phổ biến trong truyện tu tiên (Tụ Linh Trận); hiệu ứng và hình bám theo nghĩa tên. 3 chiêu Đan sư chia vai: 1 buff, 1 trận hồi máu, 1 debuff.

## Mục tiêu

Mỗi đệ tử mặc định có **1 bị động + 1 tuyệt kĩ chủ động**. Tuyệt kĩ tự dùng theo hồi chiêu (CD) riêng của nó, mỗi chiêu một CD khác nhau. Đánh thường và tuyệt kĩ có vfx tách biệt hẳn.

## Hiện trạng (trước thay đổi)

- Mỗi môn có 1 thần thông chủ động cố định trong `VK.SECT[sect].active`, chỉ mở khi lên Trúc Cơ (`battle.gd`: `"act": u.realm >= 1`), cast ở `Battle._cast_active`.
- Chiêu Kết Đan (`VK.SECT[sect].ult`) mở ở Kết Đan — **giữ nguyên**, không thuộc phạm vi này.
- Vfx: nổ của chủ động là sheet `atk_act_*` riêng, nhưng Ngự Kiếm / Lôi Võng dùng lại đạn bay của đánh thường.

## Luật

1. Chiêu mộ: đệ tử có 1 bị động (như cũ) + **1 tuyệt kĩ Lv1** rút ngẫu nhiên trong 3 chiêu của môn. Có ngay từ Luyện Khí.
2. Rút tuyệt kĩ bằng `tk_rng` — luồng ngẫu nhiên riêng tạo từ seed của ván (vd `seed * 7919 + 17`). `rng` chính của ván **không đổi chuỗi**, các test theo seed giữ kết quả.
3. Trong trận: lần đầu dùng sau `first` giây, sau đó mỗi `cd(id, lv)` giây. Không cần mục tiêu thì vẫn tính lượt (giữ nhịp tất định); chiêu cần mục tiêu mà không có thì bỏ lượt đó, không chờ.
4. Cấp Lv1–5: sức mạnh `power(lv) = 1 + 0,2 × (lv − 1)` (nhân vào sát thương / hồi máu / giáp; thời lượng và bán kính không đổi), `cd(id, lv) = cd × (1 − 0,05 × (lv − 1))`.
5. Hợp thành (chỉ cùng môn, như hiện nay):
   - cùng chiêu → `tk_lv = min(5, max(lv_t, lv_d) + 1)`;
   - khác chiêu → giữ chiêu cấp cao hơn; bằng cấp giữ của người nhận (`t`).
6. Lên Trúc Cơ không còn "lĩnh ngộ chủ động". Chiêu Kết Đan giữ nguyên.
7. Sát thương tuyệt kĩ đi qua `battle.hit` (khắc hành, giáp, né…) và `Battle.credit` (tab Thống kê). Battle giữ tất định.

## 12 tuyệt kĩ

`pm` = hệ số tu vi của đệ tử (`u.pm`), `công` = `u.dmg`. Số liệu ở Lv1, nhân `power(lv)`. ★ = thần thông cũ, giữ nguyên số.

| id | Môn | Tên | CD | first | kind | Hiệu ứng |
|---|---|---|---|---|---|---|
| `the.su_tu_hong` ★ | Thể | Sư Tử Hống | 7 | 3 | `roar` | Gầm vang: yêu trong bán kính 2 chịu 10×pm, choáng 0,8s (boss 0,4s), bị đẩy lùi 0,4 (boss không) |
| `the.minh_vuong` | Thể | Bất Động Minh Vương | 10 | 2 | `guard` | Hiện pháp tướng 4s: giáp 30% máu tối đa (hết giờ mất phần dư), **bất động như núi**: giảm 30% sát thương nhận (đệ tử vốn không bị choáng/đẩy nên "bất động" thể hiện bằng giảm sát thương), yêu trong bán kính 2 buộc nhắm mình (khiêu khích, boss cũng bị) |
| `the.khang_long` | Thể | Kháng Long Hữu Hối | 9 | 3 | `dash` | Lao tới yêu gần nhất trong 3 ô, tung chưởng rồng: 2,5× công, đẩy lùi 0,8 (boss 0,3); chưởng lực xuyên: yêu cùng hàng phía sau trong 1 ô chịu 50% |
| `kiem.luu_tinh` ★ | Kiếm | Lưu Tinh Nhất Kiếm | 6 | 2 | `sky_strike` | Một kiếm như sao băng từ trời giáng xuống yêu gần tông môn nhất toàn sân: 3× công (đường kiếm từ trên cao, không bay từ tay) |
| `kiem.dai_canh` | Kiếm | Đại Canh Kiếm Trận | 8 | 3 | `sword_array` | Bày kiếm trận bán kính 1,5 quanh yêu trong tầm có nhiều yêu quanh nó nhất, 3s: mỗi 0,3s một tơ kiếm Canh Kim chém 1 yêu trong trận (xoay vòng, gần tâm trước) 0,5× công; yêu trong trận chậm 30% (bị vây khốn) |
| `kiem.luc_mach` | Kiếm | Lục Mạch Thần Kiếm | 10 | 4 | `six_beams` | 6 đạo kiếm khí bắn liên tiếp (cách 0,1s) từ ngón tay vào yêu trong tầm + 1 (xoay vòng theo gần nhất), mỗi đạo 0,6× công, xuyên qua đánh thêm 1 yêu cùng hàng phía sau 50% |
| `loi.tich_ta` ★ | Lôi | Tịch Tà Thần Lôi | 7 | 3 | `net` | Kim lôi trừ tà đánh tối đa 3 yêu trong tầm: 12×pm, chậm 50% trong 2s; yêu đánh xa (`ai` khác rỗng: Hắc Nha, Yêu Vu) chịu ×1,5 |
| `loi.loi_tran` | Lôi | Lôi Trận | 9 | 3 | `field` | Bày trận sét bán kính 1,2 dưới chân yêu trong tầm có nhiều yêu quanh nó nhất, 4s: mỗi 0,5s 3×pm và chậm 40% 0,6s cho yêu đứng trong trận |
| `loi.ngu_loi` | Lôi | Ngự Lôi Chân Quyết | 12 | 4 | `smite` | Bấm quyết dẫn lôi 0,5s (sét giáng sau 0,5s; người ra chiêu gục trong lúc tụ thì mất chiêu) rồi thiên lôi giáng yêu nhiều máu nhất trong tầm + 1: 4× công, choáng 1s (boss 0,5s); sét lan 50% sang yêu trong bán kính 1 quanh mục tiêu |
| `dan.dai_hoan` | Đan | Đại Hoàn Đan (buff) | 10 | 3 | `buff` | Ném đan cho tối đa 3 đồng đội có công cao nhất trong bán kính 3: +30% công, +25% tốc đánh trong 5s (nhân `power(lv)` vào phần %) |
| `dan.tu_linh` ★ | Đan | Tụ Linh Trận (trận hồi máu) | 9 | 4 | `heal_array` | Thay Thanh Mộc Đan Lô: lập trận bán kính 2,5 tại chỗ có nhiều đồng đội đứng gần nhất, 5s: đồng đội trong trận hồi 3×pm/giây (tính mỗi 0,5s). Bạo Khí Đan Hương (`lo_power`) đọc vị trí/thời gian trận thay cho lò |
| `dan.nhuyen_can` | Đan | Thập Hương Nhuyễn Cân Tán (debuff) | 9 | 3 | `debuff` | Rắc hương bán kính 1,5 tại chỗ có nhiều yêu trong tầm nhất: yêu trúng hương −30% công, −30% tốc chạy, −30% tốc đánh trong 5s (boss chịu một nửa; mức % nhân `power(lv)`, trần 60%) |

Số liệu là điểm khởi đầu; chỉnh khi đo cân bằng.

## Kiến trúc

### Dữ liệu — `scripts/data.gd`
- `const ACTIVES := { id: {name, sect, cd, first, kind, ...params, desc} }` (12 mục trên). `desc` là chữ mẫu cho Lv1.
- Bỏ khoá `active` khỏi `VK.SECT` (4 chiêu ★ chuyển sang `ACTIVES`). Giữ `ult`.
- `static func active_pool(sect) -> Array` (id theo thứ tự khai báo).

### Module mới — `scripts/actives.gd` (RefCounted, hàm static thuần)
- `pool(sect)`, `roll(sect, r: RandomNumberGenerator) -> String`.
- `power(lv) -> float`, `cd(id, lv) -> float`.
- `merged(t, d) -> Array` = `[id, lv]` theo luật 5.
- `text(id, lv) -> String` (một dòng: CD + hiệu ứng theo cấp), `tooltip(id, lv) -> String` (Lv1–5, đánh dấu cấp hiện tại).
- `cast(b, u, ev: Array) -> void`: `match ACTIVES[u.tk].kind` → hàm riêng cho từng kind (`_roar`, `_guard`, `_dash`, `_sky_strike`, `_sword_array`, `_six_beams`, `_net`, `_field`, `_smite`, `_buff`, `_heal_array`, `_debuff`). Mỗi hàm tự ghi `ev` / `add_vfx` / `add_fx` / callout.
- `tick(b, ev) -> void`: chạy mọi vùng đang hiệu lực trong `b.zones` (Lôi Trận, Đại Canh Kiếm Trận, Tụ Linh Trận), đếm giờ khiêu khích / giáp tạm / bất động / buff Đại Hoàn / debuff Nhuyễn Cân; xoá mục hết hạn. Lục Mạch Thần Kiếm bắn tia theo hàng đợi trong `b.zones` (cách nhau 0,1s).

### Game — `scripts/game.gd`
- `tk_rng` khởi tạo từ seed trong `_init`; `make_unit` gán `"tk": Actives.roll(sect, tk_rng), "tk_lv": 1`. Đệ tử khởi đầu (`starter`) cũng có.
- `merge()`: `var m = Actives.merged(t, d); t.tk = m[0]; t.tk_lv = m[1]`.
- `merge_preview` thêm `tk_from`, `tk_to`, `tk_lv_to`; bỏ `learn_active`. `merge_preview_lines` thêm dòng "Đại Canh Kiếm Trận → Lv2" / "Giữ Lục Mạch Thần Kiếm Lv1" (chỉ khi có thay đổi).
- Bỏ log "Lĩnh ngộ chủ động" khi lên Trúc Cơ; `ui_board.gd` bỏ `extra_txt` tên chủ động lúc đột phá.

### Battle — `scripts/battle.gd`
- Khi tạo đơn vị: `"tk": u.tk, "tk_lv": u.tk_lv, "act_next": ACTIVES[u.tk].first`, bỏ `"act"`.
- Vòng đánh: `if t >= u.act_next - EPS: u.act_next += Actives.cd(u.tk, u.tk_lv); Actives.cast(self, u, ev)`.
- Thêm `var zones: Array = []`; gọi `Actives.tick(self, ev)` một lần mỗi bước, ngay sau vòng đánh của đệ tử.
- Khiêu khích: `_enemy_target` ưu tiên đệ tử có `taunt_t > 0` trong bán kính đã ghi.
- Debuff Nhuyễn Cân: `e.nc_t`, `e.nc_amt` — nhân (1 − amt) vào sát thương yêu (`hit`), tốc chạy và tốc đánh yêu.
- Buff Đại Hoàn: `u.dh_t`, `u.dh_atk`, `u.dh_aspd` — nhân vào sát thương (`PassiveFx.strike`) và nhịp đánh của đệ tử.
- Bất động (Minh Vương): choáng/đẩy lùi bỏ qua khi `u.immovable_t > 0`.
- Xoá `_cast_active`.

### Vfx — tách khỏi đánh thường
- `tools/active_fx_config.json` (id → effect pixelfx), xuất bằng `node tools/export_skill_fx.mjs D:\projects\pixelfx --config tools/active_fx_config.json --prefix tk` → `godot/assets/fx/tk_<id bỏ môn>_<hành>.png/.json` (vd `tk_dai_canh_Kim`). Hình từng chiêu:

| Chiêu | Hình (pixelfx tô màu theo hành, trừ ghi chú) |
|---|---|
| Sư Tử Hống | `explosions/implosion` tại đệ tử (sóng xung lan vòng ra ngoài), + vòng sóng âm vẽ tay (2–3 vòng elip nở theo phối cảnh sân) |
| Bất Động Minh Vương | `holy/halo` sau đầu (vầng hào quang pháp tướng) + `scifi/force-field` bọc thân, cả hai lặp suốt 4s |
| Kháng Long Hữu Hối | `moves/dash-strike` khi lướt tới, chạm thì `water/wave-crash` (chưởng phong cuộn như rồng) |
| Lưu Tinh Nhất Kiếm | kiếm sáng vẽ tay rơi theo đường cong từ trên cao xuống mục tiêu (vệt như sao băng, không bay từ tay), chạm thì nổ `melee/thrust` (sao kiếm) |
| Đại Canh Kiếm Trận | `arcane/rune-circle` lặp làm trận đồ dưới đất suốt 3s (luôn sắc Kim vàng — Canh Kim), mỗi nhát `arcane/star-fall` |
| Lục Mạch Thần Kiếm | 6 tia `arcane/arcane-beam` ngắn (kéo giãn từ tay tới đích, ~0,15s mỗi tia) |
| Tịch Tà Thần Lôi | `lightning/lightning-strike` luôn sắc kim lôi (vàng trắng — tịch tà), không theo hành |
| Lôi Trận | trận đồ sét vẽ tay (vòng phù văn phát sáng dưới đất theo phối cảnh) + `lightning/tesla-coil` lặp suốt 4s |
| Ngự Lôi Chân Quyết | `lightning/charge-up` trên đệ tử (tụ lôi 0,5s) → `holy/smite` (cột thiên lôi) tại mục tiêu, sét lan `lightning/spark-arc` |
| Đại Hoàn Đan | viên đan vàng `arcane/arcane-orb` nở trên người nhận, rồi `status/rage` cuộn quanh thân suốt 5s |
| Tụ Linh Trận | `arcane/magic-circle-cast` khi lập, rồi `arcane/rune-circle` sắc lục lặp suốt 5s, hạt linh khí bay vào người đứng trong trận |
| Thập Hương Nhuyễn Cân Tán | `nature/spore-burst` (khói hương tím hồng) khi rắc, rồi `shadow/curse` bám trên yêu trúng hương suốt 5s |

- Hình vẽ tay (sóng âm, trận đồ sét) và lớp lặp (`loop`) đều chỉ là hiển thị, thời lượng đọc từ `b.zones`.
- Sheet xuất theo kind hình (một chiêu có thể nhiều kind, vd `minh_vuong_halo` + `minh_vuong_giap`); danh sách đầy đủ ở kế hoạch triển khai.
- Tụ lực lúc dùng chiêu: `arcane/spell-charge` trên đệ tử (~0,2s, chỉ hiển thị) + callout tên chiêu (nét bút như bị động, `passive_fx.callout`) + âm `ult`.
- `battle_view.gd`: bảng `ACTIVE_FX` riêng (cùng định dạng mục với `ATTACK_FX`: `from`, `enemy`, `proj`, `hit`, `loop`), vfx kind `tk_*` đọc từ đây; xoá 4 mục `act_*` khỏi `ATTACK_FX` và sheet `atk_act_*` không còn dùng. Thiếu sheet thì vẽ tay dự phòng như đòn đánh.
- Cập nhật `godot/assets/MANIFEST.md`.

### Giao diện
- Panel Nhân vật (`ui_play._tab_skill`): dòng "◆ Tuyệt kĩ: **Đại Canh Kiếm Trận** Lv2 · CD 7,6s" + `Actives.text`, tooltip `Actives.tooltip`; hiện với mọi đệ tử, đặt trên bị động (dưới chiêu Kết Đan).
- Trên sân trong trận: vòng hồi chiêu nhỏ dưới chân đệ tử (`battle_view`, chỉ vẽ: tỉ lệ `(act_next − t) / cd`).
- Banner chiêu mộ: kèm tên tuyệt kĩ của đệ tử mới.

## Kiểm thử

- `sim_test.gd`:
  - `make_unit` có `tk` thuộc kho của môn, `tk_lv = 1`; cùng seed → cùng tuyệt kĩ; chuỗi `rng` chính không đổi (so kết quả chiêu mộ trước/sau khi gán tuyệt kĩ).
  - `Actives.merged`: cùng chiêu lên cấp, trần 5, khác chiêu giữ cao hơn, bằng cấp giữ người nhận.
  - Trận: tuyệt kĩ dùng lần đầu đúng `first`, lần hai đúng `first + cd(id, lv)`; CD giảm theo cấp.
  - Mỗi `kind`: một kịch bản nhỏ kiểm tác dụng (sát thương, choáng, chậm, đẩy lùi, giáp, bất động, khiêu khích, hồi máu, buff công/tốc đánh, debuff công/tốc chạy/tốc đánh (boss một nửa), xuyên, vùng hết hạn).
  - `Battle.credit` ghi sát thương tuyệt kĩ.
- `passive_test.gd`: chỗ đặt `act_next` cho Đan Lô / Bạo Khí Đan Hương chuyển sang Tụ Linh Trận (`tk = "dan.tu_linh"`); kiểm Bạo Khí Đan Hương cộng công khi đứng trong trận.
- `fx_test.gd`: mọi `ACTIVE_FX` có sheet `tk_*` đủ 5 hành.
- `audio_test.gd`: âm gọi tới có file.
- `bot.gd` không đổi (tuyệt kĩ tự dùng).

## Ngoài phạm vi
- Chỉnh cân bằng (đo lại `balance.gd` sau khi xong, khi người dùng yêu cầu).
- Cây kĩ năng mở/khoá tuyệt kĩ, item Phường Thị liên quan tuyệt kĩ.
- Chiêu Kết Đan.
