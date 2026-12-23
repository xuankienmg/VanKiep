# Brief cho Codex — Asset đồ hoạ Cultivation Slots

Bạn là Codex. Nhiệm vụ: **tạo asset đồ hoạ** cho game *Cultivation Slots* (roguelite thủ thành tu tiên, Godot 4) theo đúng danh sách bên dưới, lưu đúng đường dẫn và tên file. **Không sửa code** trong `godot/scripts/`. Khi xong, ghi `godot/assets/MANIFEST.md` liệt kê từng file, kích thước và mô tả ngắn.

Tham khảo phong cách giao diện: `design/index.html` (4 màn hình mẫu), đặc tả cơ chế: `van-kiep-dac-ta.md`.

---

## 1. Phong cách chung (áp dụng cho MỌI asset)

- **Chủ đề:** tu tiên / tiên hiệp Trung Hoa cổ, tranh **thủy mặc** (ink wash) kết hợp nét vẽ game 2D sạch, dễ đọc ở kích thước nhỏ.
- **Bảng màu nền:** mực tối `#110E0C`, giấy cũ `#F1E8D8`, vàng kim `#D4A64A`, đỏ son (ấn triện) `#C9442F`.
- **Màu ngũ hành** (dùng làm viền / hào quang để nhận diện hành, KHÔNG tô cả nhân vật):
  Kim `#E0C25A` · Mộc `#5CB85C` · Thủy `#4AA3E8` · Hỏa `#E8574A` · Thổ `#B07A45`.
- **Góc nhìn:** nhân vật và quái nhìn **nghiêng 3/4**, đệ tử quay mặt sang **phải**, quái quay mặt sang **trái** (yêu đi từ phải sang trái về tông môn).
- **Nền trong suốt** (PNG alpha) cho icon, nhân vật, quái. Không chữ, không watermark, không viền khung ảnh.
- Silhouette phải phân biệt được ở 48 px. Tránh chi tiết li ti.
- Nhất quán: cùng nguồn sáng (trên-trái), cùng độ dày nét mực, cùng mức bão hoà.

**Đoạn style dùng chung cho mọi prompt** (gắn vào cuối mỗi prompt):
> `Chinese xianxia cultivation fantasy, ink wash painting style blended with clean 2D game art, bold brush outlines, limited palette of dark ink, aged paper and muted gold, soft top-left lighting, transparent background, centered, no text, no watermark, readable silhouette at small size`

---

## 2. Tông Môn Chiêu Mộ — icon biểu tượng (ưu tiên số 1)

Bàn 3×3, mỗi cung hiện một biểu tượng. Cần 5 icon + khung bàn + hiệu ứng.

| File | Kích thước | Nội dung | Prompt (thêm đoạn style chung) |
|---|---|---|---|
| `godot/assets/board/sym_kim_cang.png` | 256×256 | Biểu tượng **Kim Cang Môn** (Thể tu) | `round jade-and-bronze talisman medallion, embossed vajra and shield motif, golden rim, monk body-cultivation sect emblem` |
| `godot/assets/board/sym_kiem.png` | 256×256 | Biểu tượng **Kiếm** (Kiếm tu) | `round talisman medallion with a flying straight jian sword crossing a cloud swirl, silver-blue rim, sword sect emblem` |
| `godot/assets/board/sym_loi_phu.png` | 256×256 | Biểu tượng **Lôi Phù** (Lôi phù sư) | `yellow paper talisman with red ink thunder rune, crackling lightning arcs, inside a round medallion, thunder talisman sect emblem` |
| `godot/assets/board/sym_dan.png` | 256×256 | Biểu tượng **Đan** (Đan sư) | `round medallion with a small three-legged bronze alchemy cauldron emitting green spirit smoke and a glowing pill, alchemy sect emblem` |
| `godot/assets/board/sym_tap_khi.png` | 256×256 | **Tạp khí** (ô trượt) | `dull grey medallion filled with murky chaotic mist, desaturated, clearly less valuable than the sect emblems` |
| `godot/assets/board/board_frame.png` | 720×720 | Khung bàn 3×3 | `ornate octagonal bagua-style divination board, dark lacquered wood with gold inlay, 3x3 grid of empty square sockets, top-down view` |
| `godot/assets/board/cell_hit_glow.png` | 256×256 | Hào quang khi hàng trúng | `soft golden radial glow ring with faint rune particles, additive light effect, mostly transparent` |
| `godot/assets/board/cell_lock.png` | 96×96 | Dấu khoá (Định quẻ) | `small red cinnabar seal stamp shaped like a lock, chinese seal style` |

Yêu cầu riêng: 4 icon môn phái phải **khác nhau rõ về màu chủ đạo và hình dạng**; Tạp khí phải trông "vô giá trị" (xám, đục).

---

## 3. Nhân vật — đệ tử (4 môn phái)

Mỗi môn: 1 sprite đứng chiến đấu + 1 chân dung. Ba cảnh giới thể hiện bằng **hào quang/trang phục**, không đổi nhân vật.

| File | Kích thước | Nội dung |
|---|---|---|
| `godot/assets/characters/the_tu.png` | 256×256 | **Thể tu (Kim Cang Môn):** võ tăng vạm vỡ, ngực trần có hình xăm kinh văn, vòng tay đồng, tư thế thủ, da ánh kim nhẹ |
| `godot/assets/characters/kiem_tu.png` | 256×256 | **Kiếm tu:** kiếm khách thanh mảnh, áo trắng xanh, tóc buộc cao, một thanh kiếm bay lơ lửng cạnh người |
| `godot/assets/characters/loi_phu_su.png` | 256×256 | **Lôi phù sư:** đạo sĩ áo vàng sẫm, tay kẹp lá bùa đỏ đang toé sét, đạo bào bay |
| `godot/assets/characters/dan_su.png` | 256×256 | **Đan sư:** dược sư áo lục nhạt, ôm hồ lô và đan lô nhỏ, khói linh dược xanh quanh tay |
| `godot/assets/characters/portrait_<mon>.png` | 512×512 | Chân dung bán thân của từng môn trên (4 file: `the_tu`, `kiem_tu`, `loi_phu_su`, `dan_su`) |
| `godot/assets/characters/aura_truc_co.png` | 256×256 | Hào quang Trúc Cơ: vòng khí mờ màu trắng ngà dưới chân |
| `godot/assets/characters/aura_ket_dan.png` | 256×256 | Hào quang Kết Đan: viên kim đan phát sáng sau lưng + vòng vàng rực |

Prompt mẫu (đổi phần mô tả theo bảng): `full-body 2D game character sprite, [MÔ TẢ], three-quarter view facing right, idle combat stance` + style chung.

Ghi chú: hành (Kim/Mộc/Thủy/Hỏa/Thổ) sẽ được game tô viền màu bằng shader/modulate, nên **nhân vật vẽ màu trung tính**, không gắn màu hành cố định.

---

## 4. Quái (yêu tộc)

Quái quay mặt sang **trái**. Hành của quái thay đổi theo đợt, game sẽ phủ màu hành lên — vẽ màu trung tính, chừa vùng sáng (mắt, hoa văn) để tô màu.

| File | Kích thước | Nội dung | Cảm giác |
|---|---|---|---|
| `godot/assets/enemies/yeu_lang.png` | 192×192 | **Yêu lang** — sói yêu gầy, lông dựng, mắt phát sáng | thường, cân bằng |
| `godot/assets/enemies/phong_ho.png` | 160×160 | **Phong hồ** — cáo yêu nhiều đuôi mảnh, dáng phóng, vệt gió phía sau | nhanh, nhỏ |
| `godot/assets/enemies/thach_quy.png` | 224×224 | **Thạch quy** — rùa yêu mai đá phủ rêu, chân to, chậm | nặng, chắc |
| `godot/assets/enemies/huyet_anh_ma_quan.png` | 384×384 | **Huyết Ảnh Ma Quân** (boss) — ma tướng mặc giáp đen, áo choàng đỏ máu rách, sừng, bóng máu toả ra | to gấp ~2 quái thường, đáng sợ |
| `godot/assets/enemies/huyet_anh_phan_than.png` | 160×160 | **Phân thân** — bản sao mờ, nửa trong suốt, đỏ máu của Ma Quân, dáng nhỏ như Phong hồ | ma ảo |

Prompt mẫu: `2D game monster sprite, [MÔ TẢ], three-quarter view facing left, menacing, demon beast of chinese mythology` + style chung.

---

## 5. Background

| File | Kích thước | Nội dung |
|---|---|---|
| `godot/assets/backgrounds/bg_home.png` | 1920×1080 | Màn hình chính: núi non thủy mặc chồng lớp, mây, tông môn cổ trên đỉnh núi, trăng đỏ son lớn bên phải, chừa khoảng trống giữa cho logo + menu |
| `godot/assets/backgrounds/bg_truyen_thua.png` | 1920×1080 | Tông Môn Truyền Thừa: bầu trời đêm mực tối có tinh tú mờ như bản đồ sao, rất ít chi tiết để cây kĩ năng nổi lên |
| `godot/assets/backgrounds/bg_lane.png` | 1920×640 | Sơn môn duy nhất (dải ngang, cao): bên **trái** là cổng tông môn bằng gỗ đỏ, đường đá dẫn sang **phải** ra rừng sương mù nơi yêu xuất hiện. Chừa đủ chiều cao cho 4 đệ tử đứng nối tiếp và yêu kéo tới |
| `godot/assets/backgrounds/bg_result_win.png` | 1920×1080 | Bình minh vàng trên tông môn, mây tan |
| `godot/assets/backgrounds/bg_result_lose.png` | 1920×1080 | Tông môn đổ nát, khói đỏ, trời u ám |

Background **không cần nền trong suốt**, nhưng giữ độ tương phản thấp ở vùng UI để chữ đọc được.

---

## 6. Icon cây kĩ năng — Tông Môn Truyền Thừa

Xem `cay-ky-nang-dac-ta.md` và màn `design/SkillTree.html`. Icon tròn, 192×192, nền trong suốt, kiểu **ấn ngọc/phù điêu tròn**. Màu viền theo nhánh: Khí Vận vàng kim `#D4A64A`, Tu Luyện lục ngọc `#4FB39A`, Hộ Sơn đỏ son `#E06A50`. Ngoài bản màu, xuất thêm một bản **xám tối** cho trạng thái chưa mở (`_locked.png`).

| File (`godot/assets/skills/…`) | Nút | Hình gợi ý |
|---|---|---|
| `nhap_mon.png` | Nhập Môn (gốc) | cổng sơn môn nhỏ giữa mây |
| `tu_bao.png` | Tụ Bảo | chồng linh thạch phát sáng |
| `linh_kho.png` | Linh Khố | rương ngọc mở nắp |
| `thien_co.png` | Thiên Cơ | la bàn bát quái, kim chỉ phát sáng |
| `dai_dien.png` | Đại Diễn | 50 que thẻ quẻ xoè hình quạt |
| `can_cot.png` | Căn Cốt | bộ xương/kinh mạch phát ngũ sắc |
| `ngo_tinh.png` | Ngộ Tính | con mắt thứ ba giữa hoa sen |
| `tang_kinh_mo_rong.png` | Tàng Kinh Mở Rộng | giá sách cổ thêm một ngăn |
| `song_tu.png` | Song Tu | hai bóng người ngồi thiền đối xứng |
| `dia_mach.png` | Địa Mạch | rễ cây/mạch linh khí dưới núi |
| `ho_son_tran.png` | Hộ Sơn Trận | màn chắn trận pháp hình bán cầu |
| `ngu_hanh_tinh_thong.png` | Ngũ Hành Tinh Thông | ngũ giác 5 hạt ngũ hành |
| `tran_son_chi_bao.png` | Trấn Sơn Chi Bảo | ấn ngọc trấn sơn trên đệm lụa |
| `dao_van.png` (64×64) | Tiền tệ Đạo Vận | hạt âm dương vàng nhỏ |

Prompt mẫu: `circular jade seal emblem icon, [HÌNH GỢI Ý], [màu viền nhánh] rim` + style chung.

---

## 7. Quy tắc giao nộp

1. PNG, sRGB. Icon/nhân vật/quái: nền trong suốt, nhân vật căn giữa, chân chạm mép dưới ~8% chiều cao.
2. Đúng tên file và thư mục ở trên (chữ thường, không dấu, dùng `_`).
3. Tạo **cùng một lượt style** cho mỗi nhóm (cùng seed/prompt gốc) để đồng bộ.
4. Ghi `godot/assets/MANIFEST.md`: bảng `file | kích thước | prompt đã dùng | ghi chú`.
5. Không sửa `godot/scripts/`, `godot/main.tscn`, `project.godot`. Việc gắn asset vào game sẽ làm riêng.

**Thứ tự ưu tiên:** (1) 5 icon Tông Môn Chiêu Mộ → (2) 4 quái + boss → (3) 4 nhân vật → (4) background → (5) icon cây kĩ năng → (6) chân dung, hào quang, hiệu ứng.

---

## 8. Đợt 2 — asset còn thiếu (sau khi thiết kế thay đổi)

Đợt 1 đã ráp vào `design/*.html` và `godot/assets/`. Thiết kế sau đó đổi: cây kĩ năng thành **1 nút gốc giữa + 5 hướng ngũ hành**, có 8 nút mới; màn chuẩn bị và trận **gộp làm một**; game **chỉ có 1 sơn môn**. Cần tạo thêm (cùng phong cách, cùng quy tắc giao nộp):

**Icon cây kĩ năng mới** — `godot/assets/skills/`, 192×192, kèm bản `_locked.png`. Viền theo màu **hướng ngũ hành** (Kim `#E0C25A`, Mộc `#5CB85C`, Thổ `#C08A52`, Thủy `#4AA3E8`, Hỏa `#E8574A`):

| File | Hướng | Nút | Hình gợi ý |
|---|---|---|---|
| `ban_thach.png` | Thổ | Bàn Thạch | tảng đá lớn vững chãi khắc phù văn |
| `thanh_tam.png` | Thủy | Thanh Tâm | giọt nước trong trên lá sen |
| `ngoc_dich.png` | Thủy | Ngọc Dịch | bình ngọc rót dòng nước phát sáng chữa thương |
| `hoi_nguyen.png` | Thủy | Hồi Nguyên | vòng xoáy nước ôm một hạt nguyên khí |
| `bat_diet_dan.png` | Thủy | Bất Diệt Đan | viên đan xanh lam toả hào quang phượng hoàng nước |
| `phong_nhan.png` | Hỏa | Phong Nhận | lưỡi kiếm sắc rực lửa |
| `loi_dong.png` | Hỏa | Lôi Động | lá bùa toé sét đỏ |
| `phan_thien.png` | Hỏa | Phần Thiên | ngọn lửa bùng lên che trời |

**Nền** — `godot/assets/backgrounds/`:

| File | Kích thước | Nội dung |
|---|---|---|
| `bg_truyen_thua.png` | 1920×1080 | Trời đêm mực tối, tinh tú mờ xếp gợi hình ngũ giác, giữa hơi sáng vàng nhạt. Rất ít chi tiết để cây kĩ năng nổi lên. |

`bg_prep.png` không còn dùng. (`bg_lane.png` cần làm lại cho sân 3 hàng, xem mục 9.)

## 9. Đợt 3 — nền sơn môn 3 hàng (số đo vẫn dùng cho mục 11)

Sơn môn giờ có **3 hàng** (3 làn song song) và nhân vật đứng tự do trên cả 3 hàng. Ảnh `bg_lane.png` hiện là cảnh nhìn ngang, phần đất chỉ chiếm ~1/4 dưới nên game đang tạm kéo giãn dải đất. Cần làm lại:

| File | Kích thước | Nội dung |
|---|---|---|
| `godot/assets/backgrounds/bg_lane.png` | **1920×800** (đúng kích thước này) | Góc nhìn **3/4 từ trên xuống** (không phải nhìn ngang). Bên **trái** là cổng tông môn gỗ đỏ có bậc thềm; **mặt sân lát đá rộng** chạy ngang từ trái sang phải, đủ cho 3 hàng người đứng từ xa (trên) đến gần (dưới); bên **phải** là bìa rừng sương mù nơi yêu xuất hiện. Phần trên: núi, mây, trời. Mặt sân sáng đều, không vật cản; trang trí chỉ ở mép trên và mép dưới. |

**Ảnh khung bố cục:** [`design/bg_lane_layout_guide.png`](bg_lane_layout_guide.png), cùng kích thước 1920×800. Dùng làm ảnh tham chiếu bố cục (layout/structure reference) khi gen, rồi chồng lên kết quả để kiểm tra. Mọi số đo dưới đây tính bằng pixel trên ảnh 1920×800.

Game phóng ảnh đều xuống 0,475 lần (800 → 380px), **căn trái**, không kéo giãn, và cắt khoảng 25px ở mép phải. Vị trí chân nhân vật là cố định trong code, nên **ảnh phải khớp với code**, không phải ngược lại:

| Vùng | Toạ độ (px) | Yêu cầu |
|---|---|---|
| Trời, núi, mây | y 0–320 | Cảnh xa. Mép trên bên trái (x 29–259, y 25–65) có nhãn "SƠN MÔN", giữ ít chi tiết. |
| Mép sau của sân | y ≈ 340–360 | Chân tường hoặc bờ sân xa. Đầu nhân vật hàng 1 sẽ chồng lên cảnh xa, như vậy là bình thường. |
| **Hàng 1 (xa)** | chân ở **y = 476** | Nhân vật cao khoảng **145px** |
| **Hàng 2 (giữa)** | chân ở **y = 585** | Nhân vật cao khoảng **165px** |
| **Hàng 3 (gần)** | chân ở **y = 699** | Nhân vật cao khoảng **185px** |
| Phối cảnh | — | Vật ở hàng 1 phải nhỏ bằng **0,78 lần** vật ở hàng 3 (ví dụ viên đá lát, cột đèn). Mặt sân không được dốc nghiêng hay cong. |
| Cổng và bậc thềm | x 0–270 | Bậc thềm **phải kết thúc trước x = 270**. Vùng xếp quân bắt đầu từ x ≈ 272. |
| Sân xếp quân | x 272–1110, y 360–750 | Lát đá phẳng, sáng đều. Không đá to, không cây, không bụi cỏ trong vùng này. |
| Giữa sân | x ≈ 1032 | Game vẽ một vạch đứt ở đây. Không cần vật gì đánh dấu. |
| Đường yêu đi | x 1110–1895, y 360–750 | Vẫn là sân hoặc đường đá, có thể cũ và nứt hơn khi về gần rừng. |
| Bìa rừng | x > 1700 | Sương mù, rừng trúc, nơi yêu xuất hiện. Không che các vạch hàng. |
| Hộp dự báo yêu (UI) | x 1263–1869, y 93–505 | Lớp UI tối đè lên. Giữ vùng này ít chi tiết, tương phản thấp. |
| Dải đáy | y 750–800 | Sương hoặc giấy tối, trơn. Game vẽ trục vị trí 0–10 ở đây. |
| Mép phải bị cắt | x 1895–1920 | Không đặt gì quan trọng. |

**Prompt** (thêm đoạn style chung ở mục 1, **bỏ** "transparent background, centered"):
> `wide 3/4 top-down view of an ancient xianxia sect courtyard, red wooden sect gate with short stone steps on the far left edge, a broad flat evenly lit stone-paved plaza filling the lower 55% of the image running left to right, far edge of the plaza at 43% height, gentle consistent perspective, misty bamboo forest edge on the far right, distant ink-wash mountains, waterfalls and clouds in the upper 40%, plaza completely clear of rocks, trees and bushes, decorations only along the top edge of the plaza and a soft dark mist strip along the bottom edge, no characters, no text, 1920x800`

**Kiểm tra trước khi giao:** chồng ảnh khung lên ảnh mới với độ mờ khoảng 50%. Ba vạch đỏ phải nằm trên mặt đá phẳng, cột bóng người ở hàng 1 phải trông nhỏ hơn hàng 3 đúng như phối cảnh của ảnh, bậc thềm nằm gọn trong khối đỏ bên trái.

**Gắn vào game:** chỉ cần ghi đè `godot/assets/backgrounds/bg_lane.png`, không phải sửa code. `battle_view.gd` tự nhận ra ảnh có tỉ lệ rộng/cao ≤ 3 (hằng `BG_FULL_MAX_ASPECT`) và vẽ nguyên ảnh, không ghép hai dải nữa. Ảnh 1920×360 cũ vẫn hiển thị như trước.

**Hai lớp:** game ưu tiên vẽ hai lớp nếu có, gồm `bg_lane_sky.png` (trời, núi, mây; đục) ở dưới và `bg_lane_ground.png` (mặt sân và cổng; trong suốt phía trên chân trời y≈350) ở trên. Hai file này hiện được tách tự động từ `bg_lane.png` bằng `godot/tools/split_bg_lane.gd`; chỗ cổng trên lớp trời chỉ được vá bằng trời phản chiếu. Nếu cần dịch lớp trời nhiều (parallax) thì nên vẽ lại `bg_lane_sky.png` sạch: 1920×800, trời và núi kéo liền ra sau cổng, không có cổng.

## 10. Đợt 4 — icon bàn quay, bản rõ hơn (ưu tiên số 1)

Cần mức **ở giữa** hai bộ đã có:
- Bộ đầu (mục 2, `board/sym_*.png`) đẹp nhưng quá nhiều chi tiết: núi, mây, cảnh nền, viền khắc dày. Khi thu còn 42px thì rối, quay nhanh không phân biệt được.
- Bộ tạm hiện tại (`board/min/*.svg`) dễ đọc nhưng phẳng quá, mất chất tiên hiệp.

**Giữ từ bộ đầu:** phong cách tranh thuỷ mặc / bùa ngọc tiên hiệp, viền huy chương tròn, có chất liệu (ngọc, đồng, giấy bùa), ánh sáng mềm và chút phát quang.

**Bỏ hoặc giảm:**
- **Không có cảnh nền**: bỏ núi, chùa, mây cuộn phía sau. Lòng huy chương chỉ là một mảng màu môn phái có chuyển sắc nhẹ, kèm hoa văn mờ rất nhạt.
- **Một biểu tượng chính, to và đậm**, chiếm 60–65% đường kính. Hình dáng phải nhận ra được ngay cả khi chỉ còn bóng đen (silhouette).
- **Viền mỏng hơn bộ đầu**, chỉ một vòng kim loại, không có núm hay hoa văn quanh viền.
- **Mỗi icon có một màu chủ đạo riêng, tương phản rõ** để nhìn màu là biết môn phái.

**Kiểm tra khi giao:** thu nhỏ còn 42px và đặt 5 icon cạnh nhau, phải phân biệt được ngay trong chưa tới nửa giây.

**Định dạng:** PNG 256×256, nền trong suốt, huy chương cách mép ~6px. Cả bộ dùng cùng kích thước viền, cùng hướng sáng (trên-trái).

| File | Màu chủ đạo | Biểu tượng chính | Gợi ý prompt |
|---|---|---|---|
| `godot/assets/board/min/sym_the.png` | vàng hổ phách / đồng | chày kim cang (vajra) hoặc nắm đấm vàng | `round bronze-rimmed medallion, warm amber-gold field, single bold golden vajra in center, soft glow, xianxia ink-wash style, no background scenery, clean readable game icon` |
| `godot/assets/board/min/sym_kiem.png` | xanh thép / bạc | thanh kiếm thẳng đặt chéo, lưỡi sáng | `round silver-rimmed medallion, steel-blue field, single bold straight jian sword diagonal, bright blade with faint qi trail, xianxia style, no scenery, clean readable game icon` |
| `godot/assets/board/min/sym_loi.png` | tím / vàng sét | lá bùa vàng có tia sét lớn ở giữa | `round medallion, deep violet field, single yellow paper talisman with one big lightning bolt, small sparks, xianxia style, no scenery, clean readable game icon` |
| `godot/assets/board/min/sym_dan.png` | xanh ngọc | viên đan tròn phát sáng (có thể kèm lò đan nhỏ phía dưới, đơn giản) | `round jade-rimmed medallion, emerald field, single glowing spirit pill above a tiny simple cauldron, soft green glow, xianxia style, no scenery, clean readable game icon` |
| `godot/assets/board/min/sym_tap.png` | xám nâu, bạc màu | vòng khí đục xoáy, không phát sáng | `round dull grey stone medallion, desaturated, murky swirling mist in center, no glow, clearly less valuable, same frame size as others, clean game icon` |

Khi đặt PNG vào `godot/assets/board/min/`, game tự dùng ảnh mới thay cho bản SVG tạm, không cần sửa code.

## 11. Đợt 5 — nền sơn môn nhiều lớp (thay cho mục 9)

Vẽ lại **toàn bộ** nền sơn môn thành **6 lớp riêng**, để game cho từng lớp đứng yên hoặc trôi với tốc độ khác nhau (parallax). Không tách từ ảnh cũ: mỗi lớp là một bức vẽ riêng. Riêng phần sân và cổng có thể giữ thiết kế của `bg_lane.png` hiện tại.

**Quy tắc chung cho cả 6 lớp:**

- Cùng kích thước **1920×800**, cùng khung hình, cùng phong cách (mục 1), cùng nguồn sáng. Xếp chồng 6 lớp đúng thứ tự (không dịch) thì phải ra một bức tranh hoàn chỉnh.
- Mọi số đo vị trí giữ như mục 9 và ảnh khung [`design/bg_lane_layout_guide.png`](bg_lane_layout_guide.png): chân trời (mép sau của sân) ở y≈350; ba hàng chân ở y = 476 / 585 / 699; cổng và bậc thềm trong x < 260; sân trống x 272–1895; hộp dự báo x 1263–1869, y 93–505 giữ ít chi tiết; dải đáy y 750–800 trơn và tối.
- **Vẽ trọn phần bị che.** Mỗi lớp phải vẽ đầy đủ cả phần mà lớp phía trước sẽ che, vì khi lớp trước trôi đi thì phần đó lộ ra. Ví dụ: chân núi vẽ trọn dù có mây che; trời vẽ liền ra sau cổng và sau núi.
- **Lớp trong suốt:** PNG có alpha thật, viền sạch, không quầng trắng hay quầng màu nền quanh vật thể. Mây và sương dùng alpha bán trong suốt, mép mềm.
- **Chừa lề cho lớp trôi:** các lớp 1–5 vẽ thêm cảnh liền mạch ra sát mép trái và mép phải. Không đặt vật quan trọng trong khoảng 40px sát hai mép trái, phải.
- Không chữ, không nhân vật, không khung viền.

| # | File (`godot/assets/backgrounds/`) | Nội dung | Nền | Gợi ý trôi |
|---|---|---|---|---|
| 1 | `bg_lane_sky.png` | Trời chiều màu giấy cũ ấm, vài vệt mây rất xa rất mờ. Phủ kín toàn khung, kể cả phần dưới chân trời (sẽ bị sân che). | **Đục** | đứng yên |
| 2 | `bg_lane_mountains_far.png` | Dãy núi xa nhạt màu, xanh xám, tương phản thấp, chân núi chìm trong sương; nằm khoảng y 120–360. | Trong suốt | rất chậm |
| 3 | `bg_lane_mountains_mid.png` | Ngọn núi chính có chùa, thác nước và vài cây tùng mọc trên vách, nằm khoảng x 350–1200; có thể thêm vài núi phụ. Vẽ trọn cả chân núi xuống tới y≈360. Bên phải (x > 1263) để thấp và nhạt vì hộp dự báo đè lên. | Trong suốt | chậm |
| 4 | `bg_lane_clouds.png` | Mây và sương bán trong suốt: dải sương ôm chân núi khoảng y 230–360, vài cụm mây trắng ngang sườn núi, sương nhẹ phía phải. Không có núi hay cây. | Trong suốt (alpha mềm) | trôi ngang chậm, lặp được |
| 5 | `bg_lane_trees.png` | Cây đứng trước núi, sau sân: rừng trúc mờ trong sương ở bên phải (x > 1650), vài cây tùng hoặc cây lá đỏ thấp dọc mép sau của sân (y 280–360), không cây nào lấn xuống sân (y > 355). | Trong suốt | gần như đứng yên |
| 6 | `bg_lane_ground.png` | Mặt sân lát đá và cổng tông môn, đúng các số đo của mục 9. Phía trên chân trời (y < 350) trong suốt, trừ cổng. | Trong suốt phía trên y≈350 | đứng yên (nhân vật đứng trên lớp này) |

Ngoài 6 lớp, xuất thêm **`bg_lane.png`** là ảnh 6 lớp đã chồng sẵn (1920×800, đục). Game dùng ảnh này khi thiếu lớp nào đó.

**Prompt** (thêm đoạn style chung ở mục 1, bỏ "centered"; lớp 1 bỏ luôn "transparent background"):

- Lớp 1: `empty warm evening sky for a 2D game background, aged paper tones, faint distant wisps of cloud, no mountains, no ground, fills the whole 1920x800 canvas`
- Lớp 2: `isolated layer of distant pale blue-grey ink wash mountain range, low contrast, bases fading into mist, transparent background everywhere else, 1920x800`
- Lớp 3: `isolated layer of one main xianxia mountain peak with small temples, a waterfall and a few pine trees on the cliffs, centered left of middle, fully painted base down to the bottom of the layer, transparent background, 1920x800`
- Lớp 4: `isolated layer of soft semi-transparent white clouds and mist bands, a long mist band near the bottom, a few cloud puffs mid height, transparent background, no mountains, 1920x800`
- Lớp 5: `isolated layer of misty bamboo grove on the far right and a few low pine trees along a horizon line, transparent background, nothing in the lower 55%, 1920x800`
- Lớp 6: giữ prompt và các chỉnh sửa của `bg_lane.png` trong MANIFEST, thêm `sky area above the plaza fully transparent, keep the gate opaque`.

**Kiểm tra trước khi giao:**

1. Chồng 6 lớp đúng thứ tự: phải ra một bức tranh liền, không lỗ, không viền.
2. Lần lượt dịch thử lớp 2–5 sang trái và phải khoảng 40px (tương đương khoảng 20px trong game): không được lộ chỗ trống hay vết cắt.
3. Chồng ảnh khung lên lớp 6 với độ mờ khoảng 50%: ba vạch hàng phải nằm trên mặt đá phẳng, cổng nằm gọn trong khối đỏ.

**Gắn vào game:** chỉ cần đặt file vào đúng thư mục, không phải sửa code. Có `bg_lane_sky.png` và `bg_lane_ground.png` thì game vẽ các lớp hiện có theo đúng thứ tự trên; thiếu lớp nào thì bỏ qua lớp đó. Thiếu một trong hai lớp đầu và cuối thì game dùng `bg_lane.png`. **Không chạy** `godot/tools/split_bg_lane.gd` sau khi đã có lớp của Codex: script tự dừng nếu thấy `bg_lane_mountains_mid.png`.
