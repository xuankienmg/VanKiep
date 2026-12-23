# Wiki Cultivation Slots trên GitHub Pages — thiết kế

Ngày: 2026-12-21

## Mục tiêu

Site wiki tĩnh cho **người chơi**: cách chơi, ngũ hành, môn phái, bị động / tuyệt kĩ / thần thông, yêu & boss, đợt, Phường Thị, cây truyền thừa. Số liệu **sinh từ code game** để không lệch khi chỉnh cân bằng. Deploy tự động lên GitHub Pages (`https://xuankienmg.github.io/VanKiep/`).

Ngoài phạm vi: song ngữ (chỉ tiếng Việt), sửa trực tuyến, tài liệu dev / số đo cân bằng nội bộ.

## Kiến trúc

```
godot/tools/export_wiki.gd   SceneTree headless: đọc VK (data.gd), items.json, skill_tree.json
        │                     → ghi wiki/data/*.json, chép ảnh dùng tới → wiki/public/img/
        ▼
wiki/                         dự án VitePress (lang vi, base "/VanKiep/", local search)
  data/*.json                 dữ liệu đã xuất (commit vào repo)
  public/img/…                sprite chibi đệ tử/yêu, icon bị động/vật phẩm, nền
  .vitepress/config.mts       nav, sidebar
  .vitepress/theme/           theme mở rộng: màu ngũ hành, font tiêu đề, component
  *.md                        các trang
        ▼
.github/workflows/wiki.yml    push main (wiki/**) → npm ci + build → actions/deploy-pages
```

Chọn **commit JSON** (không chạy Godot trong CI): CI nhanh, không phụ thuộc tải Godot. Đổi dữ liệu game thì chạy lại `export_wiki.gd` và commit.

## Bộ xuất dữ liệu (`godot/tools/export_wiki.gd`)

- Chạy: `godot --headless --path godot -s res://tools/export_wiki.gd` (đường ra mặc định `../wiki`, có thể đổi bằng biến môi trường `VK_WIKI_OUT`).
- Chỉ đọc dữ liệu tĩnh/hàm thuần (`VK`, `Passives` nếu cần chữ mô tả); không tạo `Game`/`Battle`, không đổi núm.
- File ra (mỗi file một mảng/dict, khoá ổn định, sắp xếp để diff gọn):
  - `elements.json` — `ELS`, `EL_COLOR` (hex), `KHAC`, hệ số khắc từ `VK.mult`.
  - `sects.json` — `SECT` (tên, chỉ số gốc, mô tả), ảnh chibi, thần thông theo `SECT_ULTS`.
  - `actives.json` — `ACTIVES` theo môn, `TK_HOA`, `TK_BUFFS`.
  - `passives.json` — `PASSIVES` (tên, môn, tầng, mô tả).
  - Kĩ năng (bị động, tuyệt kĩ) **không chia theo cấp**: mỗi kĩ năng một mô tả (chữ ở cấp 1), không xuất bảng theo cấp hay Đại Thành.
  - `ults.json` — `ULTS`.
  - `enemies.json` — `ENEMY` + `ENEMY_ROLE`, ảnh, chiêu boss.
  - `waves.json` — `WAVES` (đợt → nhóm loài/hành/số/pha), `Game.WAVE_COUNT`.
  - `quality.json`, `realms.json` — `QUALITY`, `REALMS`.
  - `items.json`, `skill_tree.json` — chép/lọc từ `godot/data/`.
- Giá trị không phải JSON (Color, Vector2, đường dẫn `res://`) được chuẩn hoá: màu → `#rrggbb`, đường dẫn ảnh → `img/<tên>` sau khi chép file.
- Trường nào chưa có dữ liệu (thiếu ảnh, thiếu mô tả) thì để `null`, trang hiển thị "—"; không làm hỏng bộ xuất.

## Trang

| Trang | Nguồn |
|---|---|
| Trang chủ | viết tay + ảnh nền |
| Cách chơi (chiêu mộ Bát Quái, đội hình, hợp thành, cảnh giới & đan đột phá, 30 đợt, thẻ đột phá) | viết tay từ đặc tả + `docs/ban-chieu-mo.md` |
| Ngũ hành | `elements.json` |
| Môn phái (mỗi môn một mục) | `sects.json`, `actives.json`, `ults.json`, `passives.json` |
| Bị động · Tuyệt kĩ · Thần thông | bảng tra, lọc theo môn |
| Yêu thú & Boss, Các đợt | `enemies.json`, `waves.json` |
| Phường Thị | `items.json` |
| Cây truyền thừa | `skill_tree.json` (danh sách theo nhánh) |

Component Vue: `DataTable` (bảng + ô lọc), `UnitCard` (ảnh, tên, hành, chỉ số), `ElTag` (nhãn màu hành). Phần chữ cách chơi viết tay; mọi con số lấy từ JSON (không ghi cứng số đợt, dùng `WAVE_COUNT`).

## Deploy

`.github/workflows/wiki.yml`: trigger `push` lên `main` với `paths: wiki/**, .github/workflows/wiki.yml` và `workflow_dispatch`; job build (Node 20, `npm ci`, `npm run build` trong `wiki/`) → `actions/upload-pages-artifact` (`wiki/.vitepress/dist`) → job deploy `actions/deploy-pages`. Quyền `pages: write`, `id-token: write`.

Việc người dùng tự làm: Settings → Pages → Source = "GitHub Actions".

## Kiểm tra

- `export_wiki.gd` chạy headless < 3 phút, thoát 0, mọi file JSON parse được.
- `npm run build` trong `wiki/` thành công (VitePress báo lỗi link chết).
- Xem thử bằng `npm run dev` / chụp vài trang.
- Không push / chạy workflow khi chưa được người dùng đồng ý.
