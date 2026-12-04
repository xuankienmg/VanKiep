Thực hiện ngay task dưới đây đến khi xong, không dừng lại hỏi giữa chừng. Dùng công cụ tạo/sửa ảnh (ImageGen) như các đợt trước, rồi script tạm (để ngoài godot/, xoá sau khi dùng) để tách nền trong suốt, căn chỉnh, tạo bản xám và kiểm tra. Nếu bước nào không làm được, nêu rõ lý do cụ thể.

Thư mục làm việc: `D:\projects\VanKiep-cay-v3` (git worktree nhánh `feat/cay-truyen-thua-v3`). KHÔNG ghi vào `D:\projects\VanKiep`.

Task: **vẽ icon cho cây kĩ năng Tông Môn Truyền Thừa v3 (75 nút) và 8 bị động mới.** Hiện các nút này chưa có ảnh nên giao diện đang vẽ tạm một chữ Hán.

## Phần A — 75 icon nút cây

Mở trước để đối chiếu phong cách (đây là bộ icon nút cây đang có, phải đồng bộ tuyệt đối): `godot/assets/skills/tu_bao.png`, `linh_kho.png`, `thien_co.png`, `dai_dien.png`, `can_cot.png`, `ngo_tinh.png`, `song_tu.png`, `dia_mach.png`, `ho_son_tran.png`, `tran_son_chi_bao.png`, `ngu_hanh_tinh_thong.png`, `nhap_mon.png` và bản `*_locked.png` tương ứng. Prompt gốc của bộ này nằm trong `godot/assets/MANIFEST.md` (các dòng `skills/*.png`): "Single circular jade seal relief UI icon, isolated and centered, <chủ thể>; warm gold rim. Chinese xianxia cultivation fantasy, ink wash painting style blended with clean 2D game art, bold brush outlines where appropriate, palette of dark ink, aged paper and muted gold, soft top-left lighting, no text, no watermark, readable silhouette at small size. Square canvas, true transparent background, object within safe margins."

Mỗi nút cần 2 file trong `godot/assets/skills/`:
- `<icon>.png` — 192×192 RGBA, nền trong suốt thật (góc alpha = 0), ấn ngọc tròn có viền vàng ấm như bộ cũ.
- `<icon>_locked.png` — biến thể xám tối từ bản màu, giữ alpha (làm bằng script: khử bão hoà + tối đi, giống cách các `*_locked.png` cũ trông).

Màu chủ đạo của chủ thể theo nhánh (để người chơi nhận ra nhánh ở cỡ nhỏ, viền vàng giữ nguyên):
- `thien_co`: Thiên Cơ (gieo quẻ / bàn Cửu Cung 3×3, vận may) — vàng kim
- `phuong_thi`: Phường Thị (chợ, hàng hoá, đan dược, linh thạch) — cam đồng
- `can_cot`: Căn Cốt (chỉ số thân thể từng môn: Thể tu đỏ đồng, Kiếm tu bạc lam, Lôi phù tím điện, Đan sư ngọc bích) — đỏ son
- `cong_phap`: Công Pháp (bí kíp, bị động, ngũ hành) — lục ngọc
- `tong_mon`: Tông Môn (đệ tử, truyền nhân, linh căn) — lam
- `ho_son`: Hộ Sơn (linh mạch, trận pháp hộ sơn, sống còn) — nâu đất
- `kiep_nan`: Kiếp Nạn (thiên kiếp, sấm sét, độ khó) — tím xám

Nút tầng **Đại** nên trang trọng hơn một chút (thêm hoa văn mây/vầng sáng), nhưng cùng khung. Nút "Sắp có" vẫn vẽ đầy đủ như nút thường (game tự làm mờ).

Tự chọn chủ thể minh hoạ phù hợp tên + hiệu ứng (KHÔNG có chữ, kể cả chữ Hán). Mỗi icon phải khác nhau rõ ở cỡ 48 px; các nút cùng nhánh có cùng "họ" hình ảnh nhưng phân biệt được.

| Tên file (`<icon>`) | Tên nút | Nhánh | Tầng | Hiệu ứng |
|---|---|---|---|---|
| `tc_tam_tai` | Tam Tài Linh Ứng | thien_co | Tiểu | Tam Tài +3 linh thạch |
| `tc_tap_hoan` | Hoàn Khí | thien_co | Tiểu | Chiêu mộ trượt hoàn 2 linh thạch |
| `tc_xoay_them` | Tái Chuyển | thien_co | Trung | +1 lượt xoay lại mỗi đợt |
| `tc_khi_van` | Khí Vận Hanh Thông | thien_co | Trung | Khí vận cần ít hơn 1 lần trượt |
| `tc_xoay_hang` | Hoành Chuyển | thien_co | Trung | Xoay lại được cả một hàng |
| `tc_thien_co_2` | Thiên Cơ II | thien_co | Trung | Tạp khí thêm −3 (trần −6) |
| `tc_xem_truoc` | Tiên Tri | thien_co | Trung | Thấy trước cột trái của lần chiêu mộ kế |
| `tc_chu_mon` | Chủ Môn | thien_co | Trung | Mỗi đợt chọn 1 môn ưu tiên: trọng số +30% |
| `tc_combo` | Liên Hoàn | thien_co | Trung | Combo tối đa 2 → 3 lần rơi |
| `tc_giu_cot` | Định Quẻ | thien_co | Đại | Giữ nguyên 1 cột khi chiêu mộ (giá +5) |
| `pt_lam_moi_re` | Thương Lộ | phuong_thi | Tiểu | Giá làm mới 3 → 2 |
| `pt_tui_dan` | Càn Khôn Đại | phuong_thi | Tiểu | Túi đan 3 → 4 |
| `pt_ban_dan` | Đan Thương | phuong_thi | Tiểu | Bán đan trong túi lấy 50% giá |
| `pt_lam_moi_free` | Tân Hoá | phuong_thi | Trung | Lần làm mới đầu mỗi đợt miễn phí |
| `pt_khach_quen` | Khách Quen | phuong_thi | Trung | Món mua đầu tiên mỗi đợt −2 |
| `pt_giu_hang` | Ký Gửi | phuong_thi | Trung | Giữ 1 món chưa mua sang đợt sau |
| `pt_hang_hiem` | Bảo Các | phuong_thi | Trung | Trọng số hàng hiếm 1 → 2 |
| `pt_thuong_hoi` | Thương Hội | phuong_thi | Trung | Thưởng đợt +2 |
| `pt_o_hang` | Đại Thị | phuong_thi | Trung | 4 → 5 ô hàng |
| `pt_de_tu_khac` | Tuyển Tú | phuong_thi | Trung | Đệ tử bán ở Phường Thị khắc yêu đợt tới |
| `pt_dai_thuong` | Vạn Bảo Lâu | phuong_thi | Đại | Sau mỗi đợt boss: 1 món hiếm miễn phí |
| `pt_mo_phap_bao` | Pháp Bảo Các | phuong_thi (Sắp có) | Trung | Mở nhóm Pháp Bảo mới trong Phường Thị |
| `pt_mo_bua_hiem` | Phù Lục Đường | phuong_thi (Sắp có) | Trung | Mở bùa hiếm mới |
| `pt_mo_dan_hiem` | Đan Đỉnh Phòng | phuong_thi (Sắp có) | Trung | Mở đan hiếm mới |
| `cc_luyen_the` | Luyện Thể | can_cot | Tiểu | Mọi đệ tử HP +3 |
| `ban_thach` | Bàn Thạch | can_cot | Tiểu | Thể tu HP +8 |
| `cc_the_cong` | Thiết Quyền | can_cot | Tiểu | Thể tu công +1 |
| `cc_the_hp2` | Đồng Bì | can_cot | Trung | Thể tu HP +8 |
| `cc_the_giap` | Kim Cốt | can_cot | Trung | Thể tu nhận sát thương −5% |
| `phong_nhan` | Phong Nhận | can_cot | Tiểu | Kiếm tu công +1 |
| `cc_kiem_hp` | Kiếm Cốt | can_cot | Tiểu | Kiếm tu HP +6 |
| `cc_kiem_toc` | Tật Phong | can_cot | Trung | Kiếm tu tốc đánh +8% |
| `cc_kiem_tam` | Kiếm Khí Tung Hoành | can_cot | Trung | Kiếm tu tầm +0,5 |
| `loi_dong` | Lôi Động | can_cot | Tiểu | Lôi phù làm chậm +10% |
| `cc_loi_cong` | Lôi Ấn Tâm | can_cot | Tiểu | Lôi phù công +1 |
| `cc_loi_hp` | Lôi Thân | can_cot | Tiểu | Lôi phù HP +6 |
| `cc_loi_tam` | Lôi Vực | can_cot | Trung | Lôi phù tầm +0,5 |
| `thanh_tam` | Thanh Tâm | can_cot | Tiểu | Đan sư hồi +1 |
| `ngoc_dich` | Ngọc Dịch | can_cot | Tiểu | Đan sư hồi +2 |
| `cc_dan_hp` | Dược Thể | can_cot | Tiểu | Đan sư HP +6 |
| `cc_ton_mon_hp` | Tông Môn Hộ Thể | can_cot | Đại | Mọi đệ tử HP +5% |
| `cc_ton_mon_cong` | Tông Môn Sát Khí | can_cot | Đại | Mọi đệ tử sát thương +5% |
| `cp_bang_chon` | Bác Lãm | cong_phap | Trung | Bảng chọn Trúc Cơ thêm 1 lựa chọn |
| `cp_the_lk` | Truyền: Thiết Sơn Kháo | cong_phap | Trung | Mở bị động Luyện Khí Thể tu: Thiết Sơn Kháo |
| `cp_kiem_lk` | Truyền: Phá Giáp Kiếm | cong_phap | Trung | Mở bị động Luyện Khí Kiếm tu: Phá Giáp Kiếm |
| `cp_loi_lk` | Truyền: Lôi Hỏa Phù | cong_phap | Trung | Mở bị động Luyện Khí Lôi phù: Lôi Hỏa Phù |
| `cp_dan_lk` | Truyền: Diệu Đan Bạo Phát | cong_phap | Trung | Mở bị động Luyện Khí Đan sư: Diệu Đan Bạo Phát |
| `cp_the_tc` | Truyền: Hộ Pháp Kim Thân | cong_phap | Trung | Mở bị động Trúc Cơ Thể tu: Hộ Pháp Kim Thân |
| `cp_kiem_tc` | Truyền: Vạn Hoa Kiếm Trận | cong_phap | Trung | Mở bị động Trúc Cơ Kiếm tu: Vạn Hoa Kiếm Trận |
| `cp_loi_tc` | Truyền: Cửu Thiên Lôi Ngục | cong_phap | Trung | Mở bị động Trúc Cơ Lôi phù: Cửu Thiên Lôi Ngục |
| `cp_dan_tc` | Truyền: Kim Đan Hộ Thể | cong_phap | Trung | Mở bị động Trúc Cơ Đan sư: Kim Đan Hộ Thể |
| `cp_chon_lai` | Tái Ngộ | cong_phap | Trung | Mỗi ván 1 lần: rút lại bảng chọn Trúc Cơ |
| `phan_thien` | Phần Thiên | cong_phap | Trung | Hạ bằng đòn khắc → nổ 6 |
| `cp_hop_hai` | Song Truyền | cong_phap | Đại | Hợp thành khác môn: học 2 bị động |
| `tm_them_de_tu` | Thu Đồ | tong_mon | Trung | +1 đệ tử Luyện Khí khởi đầu |
| `tm_chon_mon` | Chọn Truyền Nhân | tong_mon | Trung | Chọn môn của đệ tử khởi đầu |
| `tm_tu_vi_khoi_dau` | Tiên Thiên | tong_mon | Trung | Đệ tử khởi đầu tu vi +1 |
| `tm_phe_bo` | Hoàn Nguyên | tong_mon | Tiểu | Phế bỏ 3 linh thạch/tu vi |
| `tm_ket_dan` | Kết Đan Đạo Quả | tong_mon | Trung | Mỗi Kết Đan +1 Đạo Vận |
| `tm_truyen_cong` | Truyền Công | tong_mon | Trung | Phế bỏ: truyền tu vi cho đồng môn |
| `tm_doi_linh_can` | Tẩy Linh Căn | tong_mon | Trung | Mỗi đợt đổi linh căn 1 đệ tử Luyện Khí |
| `tm_song_khoi` | Song Môn Khai Sơn | tong_mon | Đại | +1 đệ tử Luyện Khí khởi đầu nữa |
| `tm_mon_ngu_thu` | Ngự Thú Tông | tong_mon (Sắp có) | Đại | Mở môn Ngự Thú sư |
| `tm_mon_tran` | Trận Đạo Tông | tong_mon (Sắp có) | Đại | Mở môn Trận sư |
| `tm_mon_khoi_loi` | Khôi Lỗi Tông | tong_mon (Sắp có) | Đại | Mở môn Khôi Lỗi sư |
| `hs_tu_bao_2` | Tụ Bảo II | ho_son | Tiểu | +5 linh thạch khởi đầu |
| `hs_chuoi_thua` | Bại Trung Cầu Thắng | ho_son | Tiểu | Phụ thu chuỗi thua +3 mỗi mức |
| `hoi_nguyen` | Hồi Nguyên | ho_son | Trung | Dưới 30% HP hồi ×2 |
| `hs_ho_son_2` | Hộ Sơn Đại Trận | ho_son | Trung | Hộ Sơn Trận dùng lại mỗi 10 đợt |
| `hs_lai` | Sinh Lợi | ho_son | Trung | Cuối đợt +1 linh thạch mỗi 20 đang giữ (tối đa 3) |
| `hs_hoi_mach_boss` | Trảm Yêu Hồi Mạch | ho_son | Trung | Thắng đợt boss hồi 2 linh mạch |
| `bat_diet_dan` | Bất Diệt Đan | ho_son | Trung | Hồi sinh 1 lần/đợt |
| `kn_kiep_1` | Tiểu Kiếp | kiep_nan (Sắp có) | Trung | Bật độ khó cao hơn, nhận thêm Đạo Vận |
| `kn_kiep_2` | Trung Kiếp | kiep_nan (Sắp có) | Trung | Bật độ khó cao hơn, nhận thêm Đạo Vận |
| `kn_kiep_3` | Đại Kiếp | kiep_nan (Sắp có) | Đại | Bật độ khó cao hơn, nhận thêm Đạo Vận |

Gợi ý: có thể tạo theo lô (một ảnh nhiều icon trên lưới rồi cắt) để đồng bộ nét, miễn sao mỗi file cuối 192×192 đúng quy cách và căn giữa giống bộ cũ (đo tỉ lệ đường kính ấn so với khung của `tu_bao.png` và theo đúng).

## Phần B — 8 icon bị động mới

Bị động mới (mở bằng nhánh Công Pháp). Phong cách phải giống các ô trong `godot/assets/skills/passive_icons.png` (atlas 1254×1254 RGB, mỗi ô 202×202, nền tối `#14111F`, hình phẳng viền sáng nhẹ, màu bão hoà; xem `godot/scripts/passives.gd` `ICON_ROWS/ICON_X/ICON_Y` để biết ô nào là kĩ năng nào). **Không sửa atlas.** Lưu mỗi icon thành file riêng `godot/assets/skills/passives/<id>.png`, 202×202, RGB, nền `#14111F` như ô atlas.

| id | Tên | Môn | Hiệu ứng | Gợi ý hình |
|---|---|---|---|---|
| `the.thiet_son` | Thiết Sơn Kháo | Thể tu | đòn đánh có xác suất choáng yêu | vai/cùi chỏ húc tạo sóng chấn dạng núi đá, các ngôi sao choáng |
| `the.ho_phap` | Hộ Pháp Kim Thân | Thể tu | dưới 50% máu giảm sát thương nhận | thân kim cương phát sáng vàng, khiên hào quang nứt vẫn đứng |
| `kiem.pha_giap` | Phá Giáp Kiếm | Kiếm tu | sát thương thêm lên yêu bị chậm/choáng | mũi kiếm xuyên vỡ tấm giáp, mảnh giáp văng |
| `kiem.van_hoa` | Vạn Hoa Kiếm Trận | Kiếm tu | tăng tốc đánh đồng đội xung quanh | vòng tròn nhiều thanh kiếm xếp như cánh hoa |
| `loi.loi_hoa` | Lôi Hỏa Phù | Lôi phù | bạo kích | lá bùa vàng cháy lửa đỏ có tia sét tím |
| `loi.loi_nguc` | Cửu Thiên Lôi Ngục | Lôi phù | đòn kết liễu yêu yếu máu | lồng sét chín tầng giáng xuống từ mây |
| `dan.dieu_dan` | Diệu Đan Bạo Phát | Đan sư | hồi máu có xác suất bạo (×2) | viên đan ngọc nổ ra vầng sáng xanh lục hình sao |
| `dan.kim_dan` | Kim Đan Hộ Thể | Đan sư | người được hồi giảm sát thương nhận ngắn hạn | viên kim đan vàng trong vòng khiên ngọc mờ |

Màu theo môn như các ô cùng hàng trong atlas.

## Tự kiểm tra trước khi xong

1. Đủ 150 file phần A (75 × 2) đúng tên, 192×192, góc alpha = 0; 8 file phần B 202×202. In danh sách file thiếu (phải rỗng).
2. Ghép ảnh kiểm tra phần A: lưới các icon màu ở 64 px, nhóm theo nhánh, kèm vài icon cũ làm mốc → `output/2026-12-04_cay_v3_icons/contact_sheet_tree.png`; bản 40 px → `contact_sheet_tree_small.png`.
3. Ghép phần B: 8 icon mới cạnh hàng icon cũ cùng môn cắt từ atlas, ở 96 px → `output/2026-12-04_cay_v3_icons/contact_sheet_passives.png`.

Cập nhật `godot/assets/MANIFEST.md`: thêm một dòng cho mỗi file mới (đúng định dạng bảng sẵn có ở các dòng `skills/*.png`; với `_locked` ghi "Biến thể xám tối từ bản màu, giữ alpha"; phần B ghi 202×202 và "ô rời, cùng phong cách passive_icons.png").

KHÔNG sửa hay xoá ảnh có sẵn. KHÔNG sửa `godot/scripts/`, `godot/tests/`, `godot/data/`, `project.godot`. Không chạy git commit. Chỉ thêm file ảnh mới, sửa MANIFEST.md và ghi vào `output/2026-12-04_cay_v3_icons/`.

Khi xong, ghi báo cáo ngắn vào `output/2026-12-04_cay_v3_icons/codex_report.md`: số file đã tạo, cách làm, kết quả 3 bước kiểm tra, icon nào chưa ưng ý.
