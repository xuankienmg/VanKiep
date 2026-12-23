# File dịch

Mọi chữ người chơi thấy (tên riêng, mô tả, nhãn nút, nhật ký, chữ nổi trong trận) nằm ở `godot/locale/vi.po`, mỗi câu một khoá. Dữ liệu (`data/*.json`, `data.gd`) và code chỉ còn gọi theo khoá qua `scripts/text.gd` (`Txt.t`).

## Sửa câu tiếng Việt

Sửa dòng `msgstr` trong `vi.po`. Giữ nguyên khoá (`msgid`) và các chỗ trống `{tên}`; đổi thứ tự chỗ trống thì được.

## Nhóm khoá

| Khoá | Nội dung |
|---|---|
| `item.<id>` | đan, bùa, cổ vật |
| `relic_pair.<id>`, `relic_tip.*` | cặp cộng hưởng và câu trong tooltip cổ vật |
| `tree.<id>`, `tree_region.<id>` | nút và nhánh cây truyền thừa |
| `trial.<id>`, `trial.reward` | luật kiếp nạn, câu thưởng Đạo Vận |
| `way.<id>`, `way_variant.<id>` | Đại Đạo và biến thể |
| `passive.<kiểu hiệu ứng>`, `passive.stat.*` | bị động |
| `skill.effect.*`, `skill.hoa.*`, `skill.buff.*`, `skill.short.*`, `skill.preview.*`, `skill.card.*` | tuyệt kĩ, Hoá, thẻ tăng lực, xem trước |
| `ult.<id>` | thần thông |
| `enemy.<id>` | yêu thú |
| `fmt.*` | dấu thập phân, dấu ngăn danh sách, "và"/"hoặc", "{n} giây" |
| `name.<nhóm>.<id>` | tên riêng: môn, hành, cảnh giới, phẩm, tuyệt kĩ, Hoá, bị động, thần thông, món, yêu, nút cây, thế trận… |
| `ui.<màn>.*` | nhãn, tiêu đề, tooltip theo màn (`ui.board`, `ui.shop`, `ui.pick`, `ui.tree`…) |
| `log.*` | nhật ký |
| `merge.*` | xem trước và lý do không hợp thành được |
| `fx.*` | chữ nổi trong trận |
| `stat.*` | bảng tóm tắt cây |

Tên riêng đọc qua hàm, không qua dữ liệu: `VK.sect_name`, `VK.skill_name`, `VK.passive_name`, `VK.ult_name`, `VK.enemy_name`, `VK.el_name`, `Shop.item_name`, `Meta.node_name`… Trong code "Kim", "Mộc"… vẫn là khoá logic của ngũ hành; chỉ dịch lúc hiển thị bằng `VK.el_name`. Đừng so sánh hay dò theo chữ đã dịch.

Thêm món, nút, chiêu mới thì thêm câu vào `vi.po`; thiếu thì `tests/locale_test.gd` báo.

## Thêm ngôn ngữ (vd tiếng Anh)

1. Chép `vi.po` thành `en.po`, đổi `Language: vi` thành `Language: en`, dịch các dòng `msgstr` (mở bằng Poedit hoặc trình soạn thảo).
2. Thêm `"res://locale/en.po"` vào `locale/translations` trong `project.godot`.
3. Chạy `locale_test.gd`: bắt khoá lạ và chỗ trống sai.

Godot chọn ngôn ngữ theo hệ điều hành, câu thiếu thì về tiếng Việt. Game chưa có nút đổi ngôn ngữ.

## Chưa tách

- Bảng Admin (F1, `ui_admin.gd`): nhãn viết thẳng vì là công cụ dev. Tên món, chiêu, môn trong bảng vẫn đọc từ file dịch.
- Cảnh báo `push_warning` cho người phát triển.
- Vài nhãn chỉ có trên wiki (vai trò yêu, loại món) trong `tools/wiki_data.gd`.
- Chữ nằm sẵn trong ảnh.
