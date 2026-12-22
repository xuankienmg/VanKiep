# Bốn tuyệt kĩ mới: Thế Mệnh Khôi, Bạo Liệt Khôi (Khôi Lỗi) · Nhân Thú Hợp Nhất, Phệ Linh (Ngự Thú)

Ngày: 2026-12-22 · Trạng thái: đã duyệt, đã làm · Nối tiếp `2026-12-22-thien-ti-an-hon-design.md` (đã vào `main`).

## 1. Mục tiêu

| Chiêu | Vai còn thiếu |
|---|---|
| Thế Mệnh Khôi | Khôi Lỗi sư cứu đồng đội |
| Bạo Liệt Khôi | Khôi Lỗi sư dồn sát thương diện rộng |
| Nhân Thú Hợp Nhất | Ngự Thú sư tự đánh thay vì dựa vào linh hồ |
| Phệ Linh | Ngự Thú sư mạnh dần trong trận |

Thêm vào kho, không thay chiêu cũ: kho của `thu` và `khoi` từ 4 lên 6 chiêu. Mỗi chiêu có tỉ lệ rút 1/6 (đang là 1/4; môn khác là 1/3). Thẻ Đổi chiêu và Cơ Duyên vẫn là đường đổi sang chiêu khác.

Ngoài phạm vi: cây kĩ năng, chỉnh cân bằng chung, tranh thẻ.

Các số `×pw` nhân hệ số bậc sẵn có: Luyện Khí 1,4 · Trúc Cơ 1,6 · Kết Đan 1,8. Phần trăm trong ngoặc là mức Luyện Khí.

## 2. Thế Mệnh Khôi — `khoi.the_menh`, kind `substitute`

| `cd` / `first` | `dur` | `keep` |
|---|---|---|
| 11,0 / 4,0 | 6,0 | 0,10 × pw máu tối đa (14%), trần 0,4 |

1. Gắn rối lên đồng đội còn sống có **tỉ lệ máu thấp nhất** trên cả sân, kể cả bản thân; bằng nhau thì `ord` nhỏ. Bỏ qua người đang có rối; nếu ai cũng có thì làm mới cho người thấp nhất.
2. Trong 6 giây, lần đầu máu về 0 thì rối vỡ: người đó còn `keep` máu và miễn sát thương 0,5 giây. Khoảng miễn này cần có, vì nhiều đòn cùng một bước 0,1 giây sẽ giết ngay người vừa được cứu.
3. Rối dùng **trước** Kim Thân Bất Diệt, để giữ lại lần cứu duy nhất mỗi trận của Thể tu.
4. Cứu được mọi nguồn sát thương: móc ở `_unit_take` và ở chỗ xét đệ tử gục cuối `step()`.
5. Rối vẫn còn khi Khôi Lỗi sư bị hạ. Hết giờ mà chưa dùng thì mất.
6. **Hoá — Thế Thân Phản Phệ:** rối vỡ thì choáng yêu trong 1,2 ô quanh người được cứu 0,8 giây (boss một nửa).
7. Quảng Vực: `dur`. Không có Bạo Phát.

Khác bản đề xuất: giữ 14% máu thay vì 1 máu, để thẻ Uy Lực và cảnh giới có tác dụng với chiêu này.

## 3. Bạo Liệt Khôi — `khoi.bao_liet`, kind `bomb`

| `cd` / `first` | `mult` | `r` | `extra` | `dur` | `hp` |
|---|---|---|---|---|---|
| 8,0 / 3,0 | 1,85 (259% công) | 1,3 | 2,0 | 4,0 | 0,5 × pw máu chủ |

1. Chọn yêu có đông yêu nhất quanh nó trong `r`, trong tầm đánh + `extra` (`_crowd`). Không có thì mất lượt.
2. Rối xuất phát cạnh chủ, chạy 3,8 ô/giây. Nổ khi tới cách mục tiêu 0,5 ô (cộng thân boss), khi bị hạ, hoặc hết `dur`. Mục tiêu chết giữa đường thì chuyển sang yêu gần rối nhất.
3. Nổ gây `mult × pw` công của chủ lên mọi yêu trong `r`, tính ngũ hành như đòn thường và được nhân phần công của Cơ Quan Trận.
4. Yêu có thể đánh rối như các rối khác. Rối không gây sát thương trước khi nổ.
5. Chủ bị hạ thì rối biến mất, **không nổ**, như Thiết Giáp Vệ và Liên Nỗ Khôi.
6. Hệ số Uy Lực, Tiên Cơ, Bạo Phát chốt lúc thi triển.
7. **Hoá — Tử Mẫu Liên Hoàn:** 0,5 giây sau vụ nổ, 3 rối con rơi xuống 3 yêu gần tâm nổ nhất trong 2,5 ô; mỗi con gây 0,36 × pw (50% công) trong 0,7 ô. Vùng nổ có thể chồng nhau. Ít hơn 3 yêu thì ít rối con hơn.
8. Quảng Vực: `r`. Có Bạo Phát.

## 4. Nhân Thú Hợp Nhất — `thu.hop_nhat`, kind `merge`

| `cd` / `first` | `dur` | `atk` | `aspd` | `leech` |
|---|---|---|---|---|
| 9,0 / 3,0 | 6,0 | 0,5 × pw (+70%) | 0,5 × pw (+70%) | 0,10 cố định |

1. Linh hồ chính nhập vào chủ nhân: rời sân `dur` giây rồi trở lại cạnh chủ với đầy máu. Linh hồ đang chờ hồi sinh cũng nhập được.
2. Trong lúc hợp thể, chủ nhân thêm công, tốc đánh, và hồi 10% sát thương mình gây ra (không tính phần vượt máu còn lại của yêu).
3. Công và tốc đánh cộng với Đại Hoàn Đan, không nhân chồng.
4. **Không gọi `school_cast`:** gọi thêm linh hồ phụ sẽ trái với việc bỏ linh hồ chặn đường.
5. Thần thông Kết Đan tới lượt trong lúc hợp thể thì chờ tới khi linh hồ trở lại, vì cả ba thần thông của môn đều cần linh hồ.
6. Chủ nhân bị hạ thì hết hợp thể ngay.
7. **Hoá — Thú Hồn Xuất Khiếu:** khi hết giờ, linh hồ vồ yêu gần chủ nhất, gây 1,43 × pw (200% công).
8. Quảng Vực: `dur`. Không có Bạo Phát.

**Vì sao đổi số:** bản đề xuất +45% công, +35% tốc đánh gần như không có lợi. Ngự Thú sư đánh 1,1 đòn/giây, nên hai mức đó thêm khoảng 1,05 lần công mỗi giây; linh hồ vắng mặt mất khoảng 0,71 (0,78 công mỗi 1,1 giây). Lợi ròng chỉ khoảng 2 lần công cho cả lần dùng. Mức +70% / +70% lợi ròng khoảng 8 lần công, ngang Hồ Ảnh Truy Hồn tính cả linh hồ phụ.

## 5. Phệ Linh — `thu.phe_linh`, kind `devour`

| `cd` / `first` | `mult` | `stack` | `max` |
|---|---|---|---|
| 7,0 / 2,0 | 1,57 (220% công) | 0,08 | 5 |

1. Cắn yêu **ít máu hiện tại nhất trong tầm đánh**; bằng nhau thì `ord` nhỏ. Không có thì mất lượt.
2. Yêu chết vì chính cú cắn thì được 1 tầng: chủ nhân và mọi linh hồ của người đó +8% công tới hết đợt, tối đa 5 tầng (+40%). Tầng không theo cảnh giới và mất khi sang đợt mới.
3. Yêu bị Dã Tính kết liễu ngay sau cú cắn cũng tính. Yêu chết vì đòn khác trong cùng bước thì không.
4. Gọi `school_cast` như Ấn Hồn: có thêm linh hồ trong 5 giây.
5. **Hoá — Thôn Thiên Phệ Địa:** hạ được yêu thì hoàn 40% hồi chiêu, qua `Actives.refund`. Dùng chung trần 50% mỗi lần thi triển với Dã Tính.
6. Không có Quảng Vực (không có tham số vùng). Có Bạo Phát.

Khác bản đề xuất:
- Nhắm yêu ít máu nhất thay vì gần nhất. Yêu gần nhất thường còn đầy máu nên hiếm khi lên tầng.
- Tầng tăng công cho cả chủ, vì riêng linh hồ +40% chỉ thêm khoảng 0,3 lần công mỗi giây. Bỏ phần cộng máu.

## 6. Thay đổi mô phỏng

| Chỗ | Việc |
|---|---|
| `data.gd` | 4 mục ở cuối nhóm môn trong `ACTIVES`, `TK_HOA`. `TKB_AREA_FIELDS`: `substitute`, `merge` → `dur`; `bomb` → `r`. `TKB_CRIT_KINDS`: `bomb`, `devour` |
| `actives.gd` `cast` | 4 nhánh; `substitute`, `bomb`, `merge` không gọi `school_cast` và không nối câu mô tả phụ |
| `actives.gd` | `cheat_death(b, u)`; vùng `bomb`, `bomb_echo`, `merge` trong `_zone_step`; `leech`; cộng tầng và hoàn hồi chiêu trong `enemy_dead` (đọc `e.tk_kill`) |
| `actives.gd` `haste`, `might`; `passive_fx.gd` `strike` | Cộng hợp thể và tầng Phệ Linh; `strike` gọi `might` thay vì đọc thẳng `dh_atk` |
| `battle.gd` | Gọi `cheat_death` ở `_unit_take` và lúc xét gục; gọi `leech` ở `hit`; `_tick_companions` bỏ qua rối `bomber`; `_companion_strike` nhân tầng; `_ult_tick` chờ hết hợp thể |

Bạo Liệt Khôi chạy trong `b.zones`, không trong `_tick_companions`: như vậy sát thương nổ vào `ev`, được gắn nhãn tuyệt kĩ và áp cùng lượt với các đòn khác.

Trạng thái trên đệ tử, đặt ở `setup_unit`: `tm_t`, `tm_keep`, `tm_stun_r`, `tm_stun` (rối thế mệnh); `hn_t`, `hn_atk`, `hn_aspd`, `hn_leech` (hợp thể); `pl_n` (tầng). Không dùng ngẫu nhiên.

## 7. Hình ảnh

Chỉ ghép từ shader và ảnh có sẵn. Mọi hình phát bằng khoá `tk_*` riêng để không bị `PASSIVE_FX = false` tắt.

| Chiêu | Cảnh ra chiêu | Trong trận |
|---|---|---|
| Thế Mệnh Khôi | Bánh răng `khoi_loi` mode 2 khép vào người được gắn | Giáp `dich_can_armor` thêm uniform màu (mặc định vàng), dùng màu đồng; vỡ bằng `fracture` có sẵn |
| Bạo Liệt Khôi | Bánh răng `khoi_loi` mode 2 ở chỗ rối xuất phát | Ảnh `moc_ngau` chạy, chớp đỏ nhanh dần; nổ bằng `ban_thach_fault` + `ban_thach_dust`, co theo `r` |
| Nhân Thú Hợp Nhất | Linh hồ lao vào người, mặt nạ hồ `ngu_thu` mode 2 sau lưng | Mặt nạ mờ sau lưng tới hết `hn_t`; vệt đòn thường dùng `yeu_claw` thu nhỏ |
| Phệ Linh | Linh hồ vồ, vệt `yeu_claw` ở đích | Hạ được yêu: `tu_linh_drain` tại chỗ yêu gục, chữ "Phệ ×N" trên thanh máu |

Nổ và rối con không đóng băng trận. Tranh thẻ dùng đường lùi về sprite của môn: thêm 4 id vào `NO_CAST_ART`, ghi thêm 8 tranh còn thiếu vào `docs/TODO.md` (tổng 12).

## 8. Giao diện, tài liệu

`ENCOUNTER_TYPES` ("Thế mạng", "Tự bạo", "Hợp thể", "Cắn nuốt"), nhãn Quảng Vực trong `_buff_title`, mô tả gốc / Hoá / Tăng lực, 4 cảnh trong `tk_demo.gd`, xuất wiki cho `thu` và `khoi`, `docs/TODO.md`.

## 9. Kiểm thử

`active_test`:

- Kho `thu`, `khoi` có 6 chiêu; 27 tuyệt kĩ, 27 bản Hoá, 23 kiểu chiêu; chiêu mặc định không đổi.
- Thế Mệnh: chọn đúng người; hai đòn chí tử cùng bước vẫn sống; chỉ cứu một lần; dùng trước Kim Thân; hết giờ thì không cứu; Hoá choáng đúng bán kính.
- Bạo Liệt: chạy tới rồi nổ đúng bán kính; bị hạ thì nổ tại chỗ; chủ gục thì không nổ; đổi mục tiêu; ghi công cho chủ; Hoá ra đúng số rối con.
- Hợp Nhất: linh hồ rời sân rồi về đầy máu; công, tốc đánh, hút máu đúng; thần thông chờ; chủ gục thì hết; Hoá vồ một lần.
- Phệ Linh: chọn yêu ít máu trong tầm; lên tầng khi cú cắn hạ yêu, không lên khi đòn khác hạ; trần 5; hoàn hồi chiêu không quá trần chung.
- Cùng seed cho cùng kết quả.

Chạy thêm `fx_test`, `ui_test`, `wiki_test`, `passive_test` (có sửa `strike`), `sim_test`; chụp 4 chiêu bằng `tk_demo`. Không tự chạy bot cân bằng; các số trên chưa đo.

## 10. Rủi ro

- **Bạo Liệt Khôi giống Phá Quân Pháo** (thần thông cùng môn, nổ quanh yêu gần nhất). Khác ở chỗ rối phải chạy tới nơi và có thể bị chặn. Nếu muốn bớt một chiêu thì bỏ chiêu này.
- **Hợp Nhất cộng Đại Hoàn Đan** cho tốc đánh rất cao. Núm đầu tiên: `aspd`.
- **Thế Mệnh nhiều người cùng dùng** có thể giữ cả đội sống lâu. Núm đầu tiên: `cd`, rồi `dur`.
- **Kho 6 chiêu** làm khó rút trúng chiêu mong muốn. Nếu thấy loãng thì cho hai môn này tỉ lệ rút riêng, thay vì xoá chiêu.
