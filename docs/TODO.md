# Việc làm sau

Danh sách ý tưởng và việc đã bàn nhưng chưa làm. Lỗi và chỗ lệch giữa đặc tả với code nằm ở `docs/viec-ton-dong.md`. Khi bắt tay vào một mục: viết đặc tả trong `docs/superpowers/specs/`, rồi xoá mục đó ở đây (hoặc ghi link sang đặc tả).

## Đổi "Khai quẻ" → "Chiêu mộ" ở phần cây kĩ năng (cho ticket cây)

Ngày 2026-12-04 đã đổi tên "Khai quẻ" thành "Chiêu mộ" trong game và tài liệu hiện hành. `skill_tree.json` và `meta.gd` đã đổi xong; chỉ còn `cay-ky-nang-dac-ta.md` (3 chỗ: bảng nút Đại Diễn, ví dụ trần giảm giá, bảng modifier `board.cost`).

## Nút Song Truyền đang khoá, chờ hiệu ứng mới (cho ticket cây)

Từ 2026-12-11 chỉ hợp được đệ tử cùng môn (`Game.can_merge`), nên `cp.hop_hai` Song Truyền (cờ `cross_merge_two`) không còn tác dụng. 2026-12-22: đánh dấu `coming_soon`; người đã mua được hoàn 8 Đạo Vận khi nạp hồ sơ. Còn lại: nghĩ hiệu ứng mới cho nút, rồi xoá nhánh khác môn của `Game.merged_skills` (có test hàm thuần) cùng màu viền "khác môn" trong `battle_view.gd`.

## Phần còn lại của việc định hình vai 4 môn (2026-12-07)

Spec: `docs/superpowers/specs/2026-12-07-vai-mon-phai-design.md`.

- Icon mới cho bị động **Chưởng Tâm Lôi** (`loi.ho_the`, đang mượn icon Ngũ Lôi Oanh Đỉnh) và **Bạo Khí Đan Hương** (`dan.kim_dan`, đang mượn icon Bách Thảo Quyết). Icon cũ `dan.kim_dan_cu.png` và ô atlas cũ của `loi.ho_the` không còn dùng.
- Hiện đặc tính bẩm sinh của môn trên UI (Lôi: đòn đánh nổ lan; Đan: đòn đánh gây độc). UI chưa hiện ở đâu.

- Tranh riêng cho **Nguyên Anh Đan** (`assets/shop/nguyen_anh_dan.png` đang là Kết Đan Đan đổi sắc tím).
- `assets/fx/shader/loi_bao_splash.gdshader` không còn nơi dùng từ khi bỏ thần thông; giữ hay xoá do người dùng quyết.

## Ba môn mới: phần còn thiếu

Ngự Thú sư (`thu`, linh hồ), Trận sư (`tran`, trận pháp) và Khôi Lỗi sư (`khoi`, mộc ngẫu) đã có trong code: chỉ số `VK.SECT`, tuyệt kĩ `VK.ACTIVES`, bị động, sprite. Ba môn này mở bằng nút `sect.unlock` của cây (`VK.available_sects`); bốn môn gốc là `VK.BASE_SECTS`. Còn thiếu:

- **Phường Thị:** chưa có cổ vật riêng cho 3 môn mới trong `data/relics.json` (4 môn gốc mỗi môn một cổ vật, vd Bích Tiêu Kiếm).
- **Tài liệu:** `van-kiep-dac-ta.md`, `docs/balance.md`, `CLAUDE.md` (mục Kiến trúc) chưa nhắc 3 môn mới.
- **Tranh thẻ:** Thiên Ti Khiên Hồn và Linh Hồ Ấn Hồn chưa có tranh, đang lùi về sprite của môn. Cần 4 file trong `godot/assets/skills/`: `khoi_khien_hon_cast.png`, `khoi_khien_hon_hoa_cast.png`, `thu_an_hon_cast.png`, `thu_an_hon_hoa_cast.png`. Có tranh thì xoá hai id khỏi `NO_CAST_ART` trong `tests/ui_test.gd`.
- **Tranh thẻ bốn chiêu mới** (Thế Mệnh Khôi, Bạo Liệt Khôi, Nhân Thú Hợp Nhất, Phệ Linh) cũng chưa có: 8 file `<môn>_<chiêu>_cast.png` và `<môn>_<chiêu>_hoa_cast.png` với `khoi_the_menh`, `khoi_bao_liet`, `thu_hop_nhat`, `thu_phe_linh`; id cũng ở `NO_CAST_ART`.
- **Cân bằng bốn chiêu mới** chưa đo; núm đầu tiên: `keep` của `khoi.the_menh`, `atk` / `aspd` của `thu.hop_nhat`, `stack` / `max` của `thu.phe_linh`.
- **Cân bằng hai chiêu này** chưa đo; núm đầu tiên là `share` của `khoi.khien_hon`.
- **Cân bằng:** chưa đo riêng 3 môn (`passive_power.gd` lọc theo tiền tố `thu.` / `tran.` / `khoi.`). Chỉ đo khi người dùng yêu cầu.

## Ý tưởng môn phái chưa làm (đề xuất 2026-12-04)

Hai hướng còn lại từ đề xuất cũ; Trận pháp sư và Ngự thú sư đã làm (xem mục trên).

- **Huyết tu (ma tu), đổi máu lấy sức mạnh:** cận chiến, mỗi đòn tự trừ 2% máu đổi lại hút máu, dưới 30% máu thì công ×2. Tuyệt kĩ Huyết Tế: đốt 20% máu để đòn kế gây ×3 sát thương lan. Rủi ro cân bằng cao vì cộng hưởng mạnh với hồi máu của Đan sư.
- **Cầm sư (âm tu), hỗ trợ bằng tiếng đàn:** tấu luân phiên khúc chiến (+tốc đánh) và khúc an (hồi máu nhẹ), bị động ru ngủ yêu. Rủi ro trùng vai với Dẫn Lôi Quyết và Đan sư.

Việc chung khi thêm một môn (rút từ lần làm 3 môn trên): mục `VK.SECT` + `SECT_KEYS`, biểu tượng bàn chiêu mộ (`VK.SYM`, `SYM_TEX`), 3 tuyệt kĩ + bản Hoá (`VK.ACTIVES`, `VK.TK_HOA`), bị động Luyện Khí/Trúc Cơ (bậc theo cảnh giới, không còn cấp riêng) + icon (`Passives.ICON_ROWS` hoặc `assets/skills/passives/<id>.png`), nút mở môn trên cây (báo ticket cây), ảnh chibi/chân dung/tư thế, hình đòn đánh và âm thanh (`fx_test`, `audio_test`), bùa Phường Thị, bot và test, rồi viết đặc tả trước khi làm.

## Hoá cho bị động Luyện Khí (để sau)

Bản 1 của spec ba cảnh giới (`docs/superpowers/specs/2026-12-15-bi-dong-ba-canh-gioi-design.md` §4.1) có bảng 16 bản Hoá cho bị động Luyện Khí (ví dụ Kim Chung Tráo → Chung Minh: khiên vỡ thì choáng). Bản 2 chỉ Hoá tuyệt kĩ, nên phần này để sau. Đại Thành đã bỏ từ 2026-12-21 (bậc bị động giờ theo cảnh giới), nên nếu làm thì cần chỗ khác để trao, vd một loại thẻ đột phá mới ở lượt `pas`.
