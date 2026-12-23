# Cultivation Slots

Roguelite thủ thành chơi đơn, chủ đề tu tiên. Chiêu mộ đệ tử ngũ hành trên vòng Bát Quái, xếp đội hình trên sân, hợp thành để đột phá cảnh giới và giữ sơn môn qua **30 đợt** yêu thú (boss ở đợt 10/20/30). Giữa các ván, Đạo Vận mở khoá cây kĩ năng truyền thừa.

Viết bằng **Godot 4.7 / GDScript** (renderer `gl_compatibility`, viewport 1440×810).

## Yêu cầu

| Công cụ | Dùng để | Bắt buộc? |
|---|---|---|
| [Godot 4.7](https://godotengine.org/download) (bản chuẩn, không cần .NET) | Chạy game, chạy test | Có |
| Node.js 18+ | Sinh âm thanh / xuất sprite hiệu ứng (`tools/*.mjs`) | Chỉ khi làm asset |
| Python 3.12 + Pillow | Sprite động (`tools/make_anim.py`) | Chỉ khi làm asset |

Trên Windows có thể cài Godot bằng WinGet:

```powershell
winget install GodotEngine.GodotEngine
```

Godot thường **không có trong PATH**. Các lệnh bên dưới viết `godot` — thay bằng đường dẫn tới file thực thi của bạn, hoặc đặt biến cho tiện:

```powershell
$godot = "C:\đường\dẫn\tới\Godot_v4.7.x-stable_win64_console.exe"
```

Trên Windows dùng bản `_console.exe` để thấy log và mã thoát khi chạy test headless.

## Chạy ở local

1. Clone repo:

   ```powershell
   git clone https://github.com/xuankienmg/VanKiep.git
   ```

2. Lần đầu, nhập asset (tạo thư mục `.godot/` cache) — mở editor một lần hoặc chạy:

   ```powershell
   & $godot --headless --path godot --import
   ```

3. Chạy game:

   ```powershell
   & $godot --path godot
   ```

   Hoặc mở editor: `& $godot --path godot -e`, rồi bấm **Run (F5)**.

Trong game: **F1** (hoặc menu ⚙) mở bảng Admin để thử nhanh — thêm Đạo Vận, linh thạch, nhảy đợt, thêm đệ tử, bất tử…

Dữ liệu lưu (`profile.json`) và ảnh chụp test nằm ở `%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\`. Xoá `profile.json` để chơi lại từ đầu.

## Chạy test

Không dùng framework test: mỗi test là một script `SceneTree`, chỉ in `FAIL` và dòng tổng kết, thoát mã 1 nếu có lỗi. Đặt `VK_VERBOSE=1` để in cả `PASS`.

```powershell
& $godot --headless --path godot -s res://tests/sim_test.gd
```

| Script | Kiểm tra |
|---|---|
| `tests/sim_test.gd` | Luật game, kinh tế, hợp thành, meta |
| `tests/passive_test.gd` | Bị động 5 cấp, bảng chọn Trúc Cơ |
| `tests/active_test.gd` | Tuyệt kĩ chủ động |
| `tests/ui_test.gd` | Hàm thuần của `play_ui.gd` |
| `tests/audio_test.gd` | Mọi âm thanh được gọi đều có file |
| `tests/fx_test.gd` | Mọi đòn đánh có sprite hiệu ứng đủ 5 hành |

Kiểm tra cú pháp một file: `& $godot --headless --path godot --check-only -s res://scripts/battle.gd`

Các script đo cân bằng (`balance.gd`, `tree_ablation.gd`, `passive_power.gd`) chạy hàng trăm ván bot nên **rất chậm** — chỉ chạy khi cần đo lại. Chụp màn hình (`shot.gd`, `ui_shot.gd`) cần cửa sổ, không chạy headless:

```powershell
& $godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd
```

## Cấu trúc thư mục

```
godot/                  Dự án Godot (mở bằng --path godot)
  scripts/              Mã game
    data.gd             Dữ liệu tĩnh: ngũ hành, môn phái, yêu, 30 đợt
    game.gd             Trạng thái một ván, pha chuẩn bị (chiêu mộ, hợp thành)
    battle.gd           Mô phỏng trận, tất định, không Node (test headless được)
    meta.gd             Tiến trình giữa các ván, cây kĩ năng, lưu profile
    battle_view.gd      Vẽ sân và phát lại trận
    ui/                 Các màn: home / tree / result / board / play / admin
  data/                 skill_tree.json, items.json
  assets/               Ảnh, âm thanh, sprite hiệu ứng (nguồn ghi ở MANIFEST.md)
  tests/                Test và bot cân bằng
docs/                   Ghi chú cân bằng, luật bàn chiêu mộ, TODO, spec/plan
design/                 Mockup HTML các màn, nguồn DSP âm thanh
tools/                  Công cụ sinh asset (Node, Python, Godot)
van-kiep-dac-ta.md      Đặc tả cơ chế chính
cay-ky-nang-dac-ta.md   Đặc tả cây kĩ năng meta
index.html              Bản demo web cũ (độc lập với bản Godot)
```

Kiến trúc tách **mô phỏng thuần** (`game.gd`, `battle.gd`, `meta.gd`… — `RefCounted`, test được headless) khỏi **giao diện** (`Control`, dựng hoàn toàn bằng code trong `main.gd` và `scripts/ui/`). Luật luôn đặt ở lớp mô phỏng; trận đấu tất định. Chi tiết hơn xem [CLAUDE.md](CLAUDE.md).

> Con số trong đặc tả có thể lệch với code; khi lệch, `tests/sim_test.gd` phản ánh luật hiện hành.

## Công cụ asset (tuỳ chọn)

Chạy từ thư mục gốc repo:

```powershell
node tools/sfx/build_sfx.mjs
```

Sinh lại `godot/assets/sfx/*.wav` và nhạc nền từ `design/sfx-demo.html`.

Sprite hiệu ứng xuất từ repo pixelfx (clone riêng), ví dụ:

```powershell
node tools/export_skill_fx.mjs <đường-dẫn-pixelfx> --config tools/attack_fx_config.json --prefix atk
```

Sprite động đệ tử / yêu: xem [docs/sprite-dong.md](docs/sprite-dong.md).

## Wiki người chơi

Thư mục `wiki/` là site VitePress (tiếng Việt). Số liệu (môn phái, kĩ năng, yêu, đợt, Phường Thị, cây) xuất từ code game, không viết tay.

```powershell
& $godot --headless --path godot -s res://tools/export_wiki.gd   # cập nhật wiki/data/*.json + wiki/public/img — chạy lại khi đổi dữ liệu game rồi commit
cd wiki; npm install; npm run dev                                 # xem thử ở http://localhost:5173/VanKiep/
```

Push lên `main` có thay đổi trong `wiki/` thì workflow `.github/workflows/wiki.yml` build và deploy lên GitHub Pages (`https://xuankienmg.github.io/VanKiep/`). Lần đầu cần bật: Settings → Pages → Source = **GitHub Actions**.

## Tài liệu

- [van-kiep-dac-ta.md](van-kiep-dac-ta.md) — đặc tả cơ chế
- [cay-ky-nang-dac-ta.md](cay-ky-nang-dac-ta.md) — đặc tả cây kĩ năng
- [docs/balance.md](docs/balance.md) — trạng thái cân bằng, núm chỉnh, cách đo
- [docs/ban-chieu-mo.md](docs/ban-chieu-mo.md) — luật bàn chiêu mộ Bát Quái
- [docs/TODO.md](docs/TODO.md) — việc làm sau
- [docs/viec-ton-dong.md](docs/viec-ton-dong.md) — lỗi và chỗ lệch đặc tả/code
