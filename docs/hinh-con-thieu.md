# Hình còn thiếu

Rà ngày 2026-12-26. Danh sách để gen tranh rồi quay lại kiểm. Gen xong một hình: đặt đúng đường dẫn, đổi `[ ]` thành `[x]`, ghi prompt/nguồn vào `godot/assets/MANIFEST.md`.

Mọi đường dẫn tính từ `godot/assets/`. File này chỉ ghi **tranh**; hiệu ứng vẽ bằng code nằm ở `docs/hieu-ung-chua-co.md`.

## Tóm tắt

| Nhóm | Số hình | Khi nào cần |
|---|---|---|
| A. Tranh sai / thiếu trong game hiện tại | 2 | Gen được ngay, đặt vào là dùng |
| B. Icon bị động đang mượn | 20 | Gen được ngay, đặt vào là dùng |
| C. Hóa Đạo: hai dạng Kiếm tu | 8 | Sau khi chơi thử và chốt lối đánh (giai đoạn 3 của đặc tả) |
| D. Hóa Đạo: bản Tuyệt Thế | 4 | Không bắt buộc |

## A. Tranh sai / thiếu trong game hiện tại

- [ ] `skills/khoi_the_menh_hoa_cast.png` — khoảng 1870×841, không cần nền trong. Tranh Hoá **Thế Thân Phản Phệ** của Thế Mệnh Khôi (hình nhân chết thay, nổ choáng yêu xung quanh). File đang có **trùng y hệt** `khoi_khien_hon_hoa_cast.png`, tức đang hiện nhầm tranh chiêu khác.
  - Ảnh tham chiếu: `skills/khoi_the_menh_cast.png` (giữ nhân vật, bố cục), `skills/khoi_khien_hon_hoa_cast.png` (tông tím vàng của bản Hoá).
  - Prompt: *Wide cinematic xianxia skill illustration, same puppet master as the reference on the left with bronze mechanical arm and red scarf, golden threads from his fingers. In the center a wooden substitute puppet shatters while taking a fatal blow, releasing a circular golden shockwave that stuns and throws back dark demon beasts around it. Night violet sky, waterfalls and pavilions, bold ink outlines, vivid gold energy. No text, no watermark, no frame.*
- [ ] `enemies_chibi/nhen_con.png` — 128×128, nền trong, **quay mặt sang TRÁI**. Nhện con do Chu Mẫu gọi ra, đang mượn ảnh Chu Mẫu thu nhỏ.
  - Ảnh tham chiếu: `enemies_chibi/chu_mau.png`.
  - Gen ảnh lớn rồi lưu bản tách nền vào `output/2026-12-24_yeu_moi/nhen_con_goc_lon.png` (thư mục này không có trên máy đang dùng, cần tạo). Chạy `python tools/anim_tinh_anh.py nhen_con` để xuất ảnh tĩnh và các sheet động.
  - Prompt: *Single small spiderling demon, child of the reference spider: same black-purple fur, cream leg bands and small gold markings, but round body, oversized violet eyes, tiny fangs, no egg sacs and no crown horns. Chibi game sprite facing screen LEFT, eight legs clearly separated, bold ink outlines, readable at 36 pixels. True transparent background, no shadow, no ground, no text.*

## B. Icon bị động đang mượn

Đường dẫn `skills/passives/<id>.png`, **202×202, PNG RGB**. Không cần sửa code: có file là game tự dùng thay icon mượn.

**Prompt chung** (thay phần `<MÔ TẢ>` và `<MÀU>`), kèm ảnh tham chiếu `skills/passive_icons.png`:

> *Single flat game ability icon matching the reference sheet: `<MÔ TẢ>`. Simple bold vector-like shapes, `<MÀU>` palette with soft inner glow, centered with clear margin, on a plain very dark navy background like the reference. Readable at 32 pixels. No frame, no text, no watermark.*

### Ngự Thú sư — màu đỏ san hô

- [ ] `thu.linh_tuc.png` — Linh Tức (tự hồi máu): *a beast paw print breathing out a curling healing wisp*
- [ ] `thu.liep_nha.png` — Liệp Nha (đòn đầu lên mỗi yêu rất mạnh): *two large fangs snapping shut with an impact burst*
- [ ] `thu.doc_trao.png` — Độc Trảo (đòn đánh gây độc): *three claw slashes dripping green venom*
- [ ] `thu.huyet_khe.png` — Huyết Khế (ra tuyệt kĩ thì hồi máu): *a blood drop holding a paw mark, circled by a pact ring*
- [ ] `thu.bay_dan.png` — Quần Thú (đồng môn ở gần thì mạnh hơn): *three wolf heads side by side in one pack silhouette*
- [ ] `thu.thu_tinh.png` — Dã Tính (tuyệt kĩ kết liễu yêu yếu máu): *a feral slit-pupil eye above a nearly empty health bar*

### Trận sư — màu xanh lam

- [ ] `tran.ho_phu.png` — Hộ Phù (vào trận có khiên): *a paper talisman projecting a round shield*
- [ ] `tran.dinh_an.png` — Định Ấn (đòn đánh có tỉ lệ choáng): *a square seal stamp pinning a spiral stun mark*
- [ ] `tran.lien_hoan.png` — Liên Hoàn Ấn (đòn đánh lan sang yêu gần): *three round seals linked by arcs of light*
- [ ] `tran.sinh_khi.png` — Sinh Khí Trận (đồng đội ở gần đánh nhanh hơn): *a circular formation with upward chevrons rising from it*
- [ ] `tran.tran_nhan.png` — Trận Nhãn (che chở người đứng sau): *an eye in the center of an octagonal formation, a shield behind it*
- [ ] `tran.phuc_hy.png` — Phục Hy Ấn (mỗi vài đòn nổ một vùng): *an octagonal trigram seal bursting outward in a shockwave*

### Khôi Lỗi sư — màu vàng đồng

- [ ] `khoi.phi_luan.png` — Phi Luân (đòn đánh nảy sang yêu khác): *a spinning toothed throwing wheel with a bouncing zigzag trail*
- [ ] `khoi.thiet_xuyen.png` — Thiết Xuyên (mỗi vài đòn xuyên hàng): *an iron bolt piercing through two round targets*
- [ ] `khoi.gai_dong.png` — Gai Đồng (phản sát thương): *a bronze puppet torso covered in spikes*
- [ ] `khoi.lien_kich.png` — Liên Kích (có tỉ lệ đánh thêm nhát): *two mechanical fists striking in quick succession*
- [ ] `khoi.hoa_duoc.png` — Hỏa Dược (mỗi vài đòn nổ): *a round gunpowder bomb with a lit fuse and blast ring*
- [ ] `khoi.xao_thu.png` — Xảo Thủ (đứng một mình thì né và đánh nhanh): *a nimble jointed puppet hand with motion lines*

### Bốn môn gốc

- [ ] `loi.ho_the.png` — Chưởng Tâm Lôi, **tím**: *an open palm with a charged lightning seal glowing in its center, small stacked sparks around it*
- [ ] `dan.kim_dan.png` — Bạo Khí Đan Hương, **xanh lục**: *a small incense burner releasing swirling smoke that forms a fast-forward arrow*

## C. Hóa Đạo: hai dạng Kiếm tu

Đặc tả: `docs/superpowers/specs/2026-12-26-hoa-dao-design.md`. **Nên chờ chơi thử xong rồi mới gen**, vì lối đánh có thể đổi. Đường dẫn dưới đây là tên dự kiến, code sẽ làm theo.

Yêu cầu chung cho ảnh trên sân và ảnh tư thế:

- 256×256, **nền trong suốt thật**, quay mặt sang **PHẢI**, đầu chiếm khoảng 40% chiều cao, thân cao khoảng 85% khung, chân ở 92% chiều cao.
- Tay, chân, tóc, vạt áo tách rõ khỏi thân: ảnh sẽ được gắn xương để cử động, phần dính liền sẽ bị kéo méo.
- Ảnh tư thế phải cùng nhân vật, cùng cỡ, cùng vị trí chân với ảnh trên sân.
- Gen ảnh trên sân trước, duyệt xong mới dùng nó làm tham chiếu cho các ảnh còn lại của dạng đó.

**Prompt chung** cho ảnh trên sân, thêm vào sau câu riêng, kèm ảnh tham chiếu `characters_chibi/kiem_tu.png`:

> *Keep the same recognizable face as the reference. Full-body chibi arena sprite, head 40% of head-to-feet height, large expressive mature eyes, three-quarter view facing screen RIGHT. Chinese xianxia ink wash style blended with clean 2D game art, bold brush outlines, soft top-left lighting. Hair, sleeves and robe hem clearly separated from the body. Feet at 92% of canvas height, figure 85% of a square canvas. True transparent background, no floor, no shadow, no aura, no text. Readable at 40 pixels.*

### Ngự Kiếm Tiên (`ngu_kiem`)

- [ ] `characters_chibi/ngu_kiem.png` — 256×256. Không vẽ phi kiếm vào ảnh, vì kiếm là file rời để bay đi được.
  - *Serene sword immortal, high ponytail with silver crown, flowing white and pale cyan robes with long ribbons, empty hands, one hand forming a two-finger sword seal before the chest. No sword anywhere.*
- [ ] `characters_pose/ngu_kiem_danh.png` — 256×256, tư thế ra đòn.
  - *Same character as the reference, right arm thrust forward to the right with two fingers pointing, commanding an unseen sword, other sleeve swept back, robes blown left. No sword.*
- [ ] `characters/portrait_ngu_kiem.png` — 512×512, nền trong, nửa người, quay phải.
  - *Waist-up portrait of the same sword immortal, natural adult proportions, calm gaze, white and pale cyan robes, silver crown, three slim silver swords floating behind the shoulders.*
- [ ] `fx/phi_kiem.png` — 256×64, nền trong. Một phi kiếm **nằm ngang, mũi hướng PHẢI**; code vẽ lại 3 lần sau lưng và dùng cho đòn bay.
  - *One isolated slender Chinese straight jian, perfectly horizontal side view, tip pointing right, bright silver blade with a thin cyan edge glow, small white jade guard, short cyan tassel. No hand, no background, no motion trail.*

### Cuồng Kiếm Ma (`cuong_kiem`)

- [ ] `characters_chibi/cuong_kiem.png` — 256×256.
  - *Frenzied demonic swordsman, long loose wild black hair, tattered black and dark crimson robes, one shoulder guard, glowing red eyes, gripping a huge broad heavy sword in both hands, held low to the right. Clear gap between sword and body.*
- [ ] `characters_pose/cuong_kiem_chem.png` — 256×256, chém ngang (đòn 1 và 2).
  - *Same character as the reference, lunging right with the heavy sword swung horizontally forward, hair and robes trailing left. No slash effect.*
- [ ] `characters_pose/cuong_kiem_xoay.png` — 256×256, chém xoáy (đòn 3).
  - *Same character as the reference, mid spin with knees bent, heavy sword extended fully outward at waist height, hair and torn robes whirling around in a circle. No slash effect.*
- [ ] `characters/portrait_cuong_kiem.png` — 512×512, nền trong, nửa người, quay phải.
  - *Waist-up portrait of the same demonic swordsman, natural adult proportions, fierce grin, loose wild hair, glowing red eyes, black and crimson robes, heavy sword resting on the shoulder.*

## D. Hóa Đạo: bản Tuyệt Thế (không bắt buộc)

Đệ tử Tuyệt Thế đang có ảnh riêng ở `peerless/`. Chưa có bốn hình dưới thì đệ tử Tuyệt Thế đã Hóa Đạo dùng ảnh thường của dạng ở mục C. Cách gen: đưa ảnh mục C tương ứng và `peerless/kiem_tu.png` làm tham chiếu, yêu cầu giữ nhân vật và lấy độ lộng lẫy của bản Tuyệt Thế.

- [ ] `peerless/ngu_kiem.png` — 256×256
- [ ] `peerless/portrait_ngu_kiem.png` — 512×512
- [ ] `peerless/cuong_kiem.png` — 256×256
- [ ] `peerless/portrait_cuong_kiem.png` — 512×512

## Đã rà, không thiếu

- 27 tuyệt kĩ: đủ tranh thường và tranh Hoá (trừ file trùng ở mục A). Phần "Tranh thẻ" trong `docs/TODO.md` ghi thiếu 12 file là **đã cũ**.
- Nguyên Anh Đan: file đang có, chưa commit, là tranh riêng (sen bảy cánh, tím). Ghi chú "tranh tạm" trong `TODO.md` và `MANIFEST.md` đã cũ.
- 32 cổ vật, 18 món Phường Thị, icon cây kĩ năng: món nào cũng có hình. Trên cây có 21 icon dùng chung cho nhiều nút (vd `cp.evolve` chung với `cp.bang_chon`); chưa tính là thiếu.
- Ảnh đệ tử theo cảnh giới (`*_truc_co.png`, `*_ket_dan.png`): code hiện không dùng, nên không cần vẽ thêm cho 3 môn mới.

## Kiểm lại sau khi gen

- Đúng đường dẫn, đúng kích thước, đúng hướng mặt.
- Nhóm nền trong: bốn góc ảnh có alpha = 0, không có viền trắng quanh nhân vật.
- Không file nào trùng nội dung với file khác.
- Mở game (hoặc import lại) để Godot tạo file `.import`, rồi chạy `ui_test.gd`; thêm hình trong `fx/` thì chạy cả `fx_test.gd`.
