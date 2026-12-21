# Wiki Vận Kiếp trên GitHub Pages — kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Site wiki tĩnh cho người chơi (VitePress, tiếng Việt), số liệu xuất từ code Godot, deploy GitHub Pages bằng Actions.

**Architecture:** `godot/tools/wiki_data.gd` (hàm thuần, trả Dictionary/Array từ `VK`, `Passives`, `Actives`, `items.json`, `skill_tree.json`) → `godot/tools/export_wiki.gd` (SceneTree headless, ghi `wiki/data/*.json` + PNG vào `wiki/public/img/`) → VitePress trong `wiki/` import JSON trực tiếp trong trang `.md` → `.github/workflows/wiki.yml` build + deploy Pages. JSON và ảnh được commit; CI không chạy Godot.

**Tech Stack:** Godot 4.7 GDScript (headless), Node 20+, VitePress 1.x, Vue 3 SFC, GitHub Actions (`actions/configure-pages`, `upload-pages-artifact`, `deploy-pages`).

Spec: `docs/superpowers/specs/2026-12-21-wiki-github-pages-design.md`.

Godot: không có trong PATH — xem memory `godot-binary-path` (đường dẫn WinGet). Dưới đây viết `$GODOT`. Mọi lệnh Godot đặt timeout ~3 phút.

---

## Cấu trúc file

| File | Trách nhiệm |
|---|---|
| `godot/tools/wiki_data.gd` | Hàm static thuần: `elements()`, `quality()`, `sects()`, `actives()`, `passives()`, `ults()`, `enemies()`, `waves()`, `items()`, `skill_tree()`, `all()`; ghi yêu cầu ảnh vào `images` (dst → nguồn) |
| `godot/tools/export_wiki.gd` | SceneTree: gọi `WikiData.all()`, ghi JSON, cắt/ghi ảnh, thoát 0/1 |
| `godot/tests/wiki_test.gd` | Test hàm thuần của `wiki_data.gd` (`check(cond, name)` như các test khác) |
| `wiki/package.json`, `wiki/.gitignore` | Dự án VitePress |
| `wiki/.vitepress/config.mts` | base, lang, nav, sidebar, search |
| `wiki/.vitepress/theme/index.ts`, `custom.css` | Theme mở rộng, màu, font, đăng ký component |
| `wiki/.vitepress/theme/components/ElTag.vue`, `DataTable.vue`, `UnitCard.vue` | Component hiển thị |
| `wiki/*.md` | 11 trang |
| `wiki/data/*.json`, `wiki/public/img/**` | Đầu ra bộ xuất (commit) |
| `.github/workflows/wiki.yml` | Build + deploy Pages |
| `CLAUDE.md`, `README.md` | Thêm lệnh xuất wiki |

---

### Task 1: Hàm thuần dữ liệu wiki + test

**Files:**
- Create: `godot/tools/wiki_data.gd`
- Create: `godot/tests/wiki_test.gd`

- [ ] **Step 1: Viết test (thất bại)**

`godot/tests/wiki_test.gd`:

```gdscript
extends SceneTree
## Test bộ dữ liệu wiki (tools/wiki_data.gd): đủ mục, đúng kiểu, ảnh trỏ tới file có thật.

const W = preload("res://tools/wiki_data.gd")
const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")

var fails := 0
var verbose := OS.get_environment("VK_VERBOSE") == "1"


func check(cond: bool, name: String) -> void:
	if cond:
		if verbose:
			print("PASS ", name)
	else:
		fails += 1
		print("FAIL ", name)


func _init() -> void:
	var d: Dictionary = W.all()
	print("== Ngũ hành")
	check(d.elements.list.size() == 5, "5 hành")
	check(String(d.elements.list[0].color).begins_with("#") and String(d.elements.list[0].color).length() == 7, "màu dạng #rrggbb")
	check(d.elements.list.all(func(e): return e.khac != ""), "hành nào cũng khắc một hành")
	check(d.elements.mult.Kim.Mộc > 1.0 and d.elements.mult.Mộc.Kim < 1.0 + 1e-6, "Kim khắc Mộc có hệ số > 1")
	print("== Môn phái")
	check(d.sects.size() == VK.SECT_KEYS.size(), "đủ môn")
	for s in d.sects:
		check(s.actives.size() == 3, "môn %s có 3 tuyệt kĩ" % s.id)
		check(s.ults.size() == 3, "môn %s có 3 thần thông" % s.id)
		check(s.hp > 0 and s.dmg > 0, "môn %s có chỉ số" % s.id)
	check(d.sects.filter(func(s): return s.base).size() == VK.BASE_SECTS.size(), "đánh dấu môn gốc")
	print("== Tuyệt kĩ / bị động / thần thông")
	check(d.actives.size() == VK.ACTIVES.size(), "đủ tuyệt kĩ")
	check(d.actives.all(func(a): return a.text != "" and a.hoa_name != ""), "tuyệt kĩ có mô tả + tên Hoá")
	check(d.passives.size() == VK.PASSIVES.size(), "đủ bị động")
	check(d.passives.all(func(p): return p.levels.size() == VK.MAX_LV), "bị động có mô tả 5 cấp")
	check(d.ults.size() == VK.ULTS.size(), "đủ thần thông")
	print("== Yêu & đợt")
	check(d.enemies.size() == VK.ENEMY.size(), "đủ loài yêu")
	check(d.enemies.filter(func(e): return e.boss).size() == 3, "3 boss")
	check(d.waves.list.size() == Game.WAVE_COUNT, "số đợt = WAVE_COUNT")
	check(d.waves.count == Game.WAVE_COUNT, "ghi WAVE_COUNT")
	check(d.waves.list[9].boss, "đợt 10 có boss")
	check(d.waves.list[0].groups[0].type == "lang", "đợt 1 là Yêu lang")
	print("== Phường Thị / cây")
	check(d.items.size() > 0 and d.items.all(func(i): return i.name != ""), "có vật phẩm")
	check(d.skill_tree.nodes.size() > 0 and d.skill_tree.regions.size() > 0, "có cây")
	print("== Ảnh")
	check(d.images.size() > 0, "có ảnh cần xuất")
	for dst in d.images:
		var src: Dictionary = d.images[dst]
		check(String(dst).begins_with("img/") and String(dst).ends_with(".png"), "đường ảnh %s" % dst)
		check(ResourceLoader.exists(src.path), "nguồn ảnh tồn tại %s" % src.path)
	for s in d.sects:
		check(s.img == null or d.images.has(s.img), "ảnh môn %s được xuất" % s.id)
	print("%s — %d lỗi" % ["OK" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
```

- [ ] **Step 2: Chạy test, phải lỗi**

Run: `"$GODOT" --headless --path godot -s res://tests/wiki_test.gd` (timeout 180 s)
Expected: lỗi parse/không tìm thấy `res://tools/wiki_data.gd`, exit ≠ 0.

- [ ] **Step 3: Viết `godot/tools/wiki_data.gd`**

```gdscript
extends RefCounted
## Dữ liệu cho wiki người chơi (wiki/): hàm thuần đọc dữ liệu tĩnh của game, không tạo Game/Battle.
## Ảnh: mỗi hàm ghi vào `images` (đường đích "img/..png" → {path, region}) để export_wiki.gd cắt/ghi file.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Passives = preload("res://scripts/passives.gd")
const Actives = preload("res://scripts/actives.gd")
const UiPlay = preload("res://scripts/ui/ui_play.gd")

static var images := {}


static func hex(c: Color) -> String:
	return "#" + c.to_html(false)


## Đăng ký ảnh nguồn `path` (có thể kèm vùng cắt) cho đích `dst`; trả dst, hoặc null nếu nguồn không có.
static func _img(dst: String, path: String, region := Rect2()) -> Variant:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var r = null if region.size == Vector2.ZERO else [region.position.x, region.position.y, region.size.x, region.size.y]
	images[dst] = {"path": path, "region": r}
	return dst


## Ảnh chibi nếu có, không thì bản gốc.
static func _sprite(path: String) -> String:
	var c := VK.chibi_path(path)
	return c if c != "" and ResourceLoader.exists(c) else path


static func _tex_img(dst: String, t: Texture2D) -> Variant:
	if t == null:
		return null
	if t is AtlasTexture:
		return _img(dst, t.atlas.resource_path, t.region)
	return _img(dst, t.resource_path)


static func elements() -> Dictionary:
	var list := []
	var mult := {}
	for el in VK.ELS:
		list.append({"id": el, "color": hex(VK.EL_COLOR[el]), "khac": VK.KHAC[el], "bi_khac": VK.counter_of(el)})
		mult[el] = {}
		for t in VK.ELS:
			mult[el][t] = snappedf(VK.mult(el, t), 0.01)
	return {"list": list, "mult": mult}


static func quality() -> Array:
	var out := []
	for i in VK.QUALITY.size():
		var q: Dictionary = VK.QUALITY[i]
		out.append({"id": i, "name": q.name, "color": hex(q.color), "mult": Game.Q_MULT[i]})
	return out


static func sects() -> Array:
	var out := []
	for k in VK.SECT_KEYS:
		var s: Dictionary = VK.SECT[k]
		out.append({
			"id": k, "name": s.name, "short": s.short, "base": VK.BASE_SECTS.has(k),
			"hp": s.hp, "dmg": s.dmg, "aspd": s.aspd, "range": s.range,
			"img": _img("img/sects/%s.png" % k, _sprite(s.sprite)),
			"portrait": _img("img/sects/%s_portrait.png" % k, s.portrait),
			"actives": Actives.pool(k), "ults": VK.SECT_ULTS[k],
			"passives_lk": VK.pool(k, "luyen_khi", VK.PASSIVES.keys()),
			"passives_tc": VK.pool(k, "truc_co_mon", VK.PASSIVES.keys()),
		})
	return out


static func actives() -> Array:
	var out := []
	for id in VK.ACTIVES:
		var a: Dictionary = VK.ACTIVES[id]
		var levels := []
		for lv in range(1, VK.TK_MAX_LV + 1):
			levels.append(Actives.text(id, lv))
		out.append({
			"id": id, "name": a.name, "sect": a.sect, "kind": a.kind, "cd": a.cd, "first": a.first,
			"text": Actives.text(id, 1), "levels": levels,
			"hoa_name": VK.TK_HOA[id].name, "hoa_text": Actives.hoa_text(id, 1),
		})
	return out


static func passives() -> Array:
	var out := []
	for id in VK.PASSIVES:
		var p: Dictionary = VK.PASSIVES[id]
		var levels := []
		for lv in range(1, VK.MAX_LV + 1):
			levels.append(Passives.summary(id, lv, true))
		out.append({
			"id": id, "name": p.name, "sect": p.get("sect", ""), "tier": p.tier,
			"unlock": p.get("unlock", ""), "levels": levels,
			"dai_thanh": Passives.summary(id, VK.MAX_LV, true, true),
			"icon": _tex_img("img/passives/%s.png" % id.replace(".", "_"), Passives.icon(id)),
		})
	return out


static func ults() -> Array:
	var out := []
	for id in VK.ULTS:
		var u: Dictionary = VK.ULTS[id]
		out.append({"id": id, "name": u.name, "sect": u.sect, "desc": u.desc,
			"default": VK.SECT_ULTS[u.sect][0] == id})
	return out


const ROLE_NAME := {"khien": "Khiên", "chu_luc": "Chủ lực", "ho_tro": "Hỗ trợ", "bao": "Tự bạo", "nhanh": "Nhanh", "rinh": "Rình", "boss": "Boss"}


static func enemies() -> Array:
	var out := []
	for k in VK.ENEMY:
		var e: Dictionary = VK.ENEMY[k]
		var waves := []
		for w in range(1, VK.WAVES.size() + 1):
			if VK.WAVES[w - 1].any(func(g): return g[0] == k):
				waves.append(w)
		out.append({
			"id": k, "name": e.n, "boss": VK.is_boss(k), "role": ROLE_NAME.get(VK.enemy_role(k), ""),
			"hp": e.hp, "dmg": e.dmg, "aspd": e.aspd, "range": e.range, "speed": e.sp,
			"desc": e.get("desc", ""), "waves": waves,
			"img": _img("img/enemies/%s.png" % k, _sprite(VK.enemy_tex(k))),
		})
	return out


static func waves() -> Dictionary:
	var list := []
	for w in range(1, Game.WAVE_COUNT + 1):
		var groups := []
		for g in VK.WAVES[w - 1]:
			groups.append({"type": g[0], "name": VK.ENEMY[g[0]].n, "el": g[1], "n": VK.group_count(g, w),
				"phase": VK.group_phase(g), "boss": VK.is_boss(g[0])})
		var sc := VK.wave_scale(w)
		list.append({"wave": w, "boss": VK.boss_waves().has(w), "groups": groups,
			"hp_k": snappedf(sc.x, 0.01), "dmg_k": snappedf(sc.y, 0.01)})
	return {"count": Game.WAVE_COUNT, "list": list}


const KIND_NAME := {"co_vat": "Cổ vật", "bua": "Bùa", "dan": "Đan dược", "de_tu": "Đệ tử"}
const RARITY_NAME := {"thuong": "Thường", "hiem": "Hiếm"}


static func items() -> Array:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	var out := []
	for it in j.items:
		var icon = null
		var idx: int = UiPlay.SHOP_ART_IDS.find(it.id)
		if UiPlay.BREAK_PILL_ART.has(it.id):
			icon = _img("img/items/%s.png" % it.id, UiPlay.BREAK_PILL_ART[it.id].resource_path)
		elif idx >= 0:
			var col := idx % 5
			var row := idx / 5
			var r := Rect2(UiPlay.SHOP_ART_X[col], UiPlay.SHOP_ART_Y[row],
				UiPlay.SHOP_ART_X[col + 1] - UiPlay.SHOP_ART_X[col], UiPlay.SHOP_ART_Y[row + 1] - UiPlay.SHOP_ART_Y[row])
			icon = _img("img/items/%s.png" % it.id, UiPlay.SHOP_ART.resource_path, r)
		out.append({"id": it.id, "name": it.name, "kind": KIND_NAME.get(it.kind, it.kind),
			"rarity": RARITY_NAME.get(it.rarity, it.rarity), "price": it.price, "desc": it.get("desc", ""), "icon": icon})
	return out


static func skill_tree() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_tree.json"))
	var nodes := []
	for n in j.nodes:
		nodes.append({"id": n.id, "name": n.name, "region": n.region, "tier": n.get("tier", ""), "cost": n.get("cost", 0),
			"ring": n.get("ring", 0), "desc": n.get("desc", ""), "choice": n.get("kind", "") == "choice",
			"soon": n.get("coming_soon", false),
			"icon": _img("img/tree/%s.png" % n.icon, "res://assets/skills/%s.png" % n.icon) if n.has("icon") else null})
	return {"regions": j.regions, "nodes": nodes}


static func all() -> Dictionary:
	images = {}
	return {
		"elements": elements(), "quality": quality(), "realms": VK.REALMS, "sects": sects(),
		"actives": actives(), "passives": passives(), "ults": ults(), "enemies": enemies(),
		"waves": waves(), "items": items(), "skill_tree": skill_tree(), "images": images,
	}
```

Lưu ý khi làm: nếu `Actives.text` / `Passives.summary` / `VK.counter_of` có chữ ký khác dự kiến thì đọc hàm (`actives.gd:398`, `passives.gd:347`, `data.gd` `counter_of`) và sửa lời gọi, không đổi hàm game. `preload` của `ui_play.gd` chỉ để đọc hằng; nếu nạp chuỗi UI lỗi headless, chuyển 4 hằng `SHOP_ART*`/`BREAK_PILL_ART` sang `scripts/shop.gd` và cho `ui_play.gd` dùng lại từ đó (không nhân bản bảng).

- [ ] **Step 4: Chạy test, phải qua**

Run: `"$GODOT" --headless --path godot -s res://tests/wiki_test.gd`
Expected: `OK — 0 lỗi`, exit 0. Sửa tới khi qua.

- [ ] **Step 5: Commit**

```bash
git add godot/tools/wiki_data.gd godot/tests/wiki_test.gd
git commit -m "Wiki: hàm thuần xuất dữ liệu game + test"
```

---

### Task 2: Bộ xuất `export_wiki.gd`

**Files:**
- Create: `godot/tools/export_wiki.gd`

- [ ] **Step 1: Viết bộ xuất**

```gdscript
extends SceneTree
## Xuất dữ liệu wiki: godot --headless --path godot -s res://tools/export_wiki.gd
## Ghi <VK_WIKI_OUT, mặc định ../wiki>/data/*.json và public/img/**.png. Thoát 1 nếu có lỗi.

const W = preload("res://tools/wiki_data.gd")


func _init() -> void:
	var out := OS.get_environment("VK_WIKI_OUT")
	if out == "":
		out = ProjectSettings.globalize_path("res://").path_join("../wiki").simplify_path()
	var d: Dictionary = W.all()
	var errs := 0
	DirAccess.make_dir_recursive_absolute(out.path_join("data"))
	for key in ["elements", "quality", "realms", "sects", "actives", "passives", "ults", "enemies", "waves", "items", "skill_tree"]:
		var f := FileAccess.open(out.path_join("data/%s.json" % key), FileAccess.WRITE)
		if f == null:
			errs += 1
			push_error("không ghi được %s" % key)
			continue
		f.store_string(JSON.stringify(d[key], "  ", false) + "\n")
		f.close()
	for dst in d.images:
		var src: Dictionary = d.images[dst]
		var tex: Texture2D = load(src.path)
		var img: Image = tex.get_image() if tex != null else null
		if img == null:
			errs += 1
			push_error("không đọc được ảnh %s" % src.path)
			continue
		if img.is_compressed():
			img.decompress()
		if src.region != null:
			var r: Array = src.region
			img = img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
		var path := out.path_join("public").path_join(dst)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if img.save_png(path) != OK:
			errs += 1
			push_error("không ghi được %s" % path)
	print("Wiki: %d file JSON, %d ảnh → %s (%d lỗi)" % [11, d.images.size(), out, errs])
	quit(1 if errs > 0 else 0)
```

- [ ] **Step 2: Chạy xuất**

Run: `"$GODOT" --headless --path godot -s res://tools/export_wiki.gd` (timeout 180 s)
Expected: dòng `Wiki: 11 file JSON, N ảnh → D:/projects/VanKiep/wiki (0 lỗi)`, exit 0; có `wiki/data/sects.json`, `wiki/public/img/sects/kiem.png`.

- [ ] **Step 3: Kiểm JSON**

Run: `node -e "for (const f of require('fs').readdirSync('wiki/data')) JSON.parse(require('fs').readFileSync('wiki/data/'+f,'utf8')); console.log('ok')"`
Expected: `ok`. Mở 2–3 ảnh trong `wiki/public/img/` (Read) xem cắt đúng (icon vật phẩm, icon bị động).

- [ ] **Step 4: Commit**

```bash
git add godot/tools/export_wiki.gd wiki/data wiki/public/img
git commit -m "Wiki: bộ xuất JSON + ảnh từ dữ liệu game"
```

---

### Task 3: Khung VitePress + theme + component

**Files:**
- Create: `wiki/package.json`, `wiki/.gitignore`, `wiki/.vitepress/config.mts`, `wiki/.vitepress/theme/index.ts`, `wiki/.vitepress/theme/custom.css`, `wiki/.vitepress/theme/components/ElTag.vue`, `DataTable.vue`, `UnitCard.vue`
- Copy: `godot/assets/fonts/NotoSerif-Variable.ttf` → `wiki/public/fonts/NotoSerif-Variable.ttf` (+ `OFL-NotoSerif.txt`)

- [ ] **Step 1: `wiki/package.json`**

```json
{
  "name": "van-kiep-wiki",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vitepress dev",
    "build": "vitepress build",
    "preview": "vitepress preview"
  },
  "devDependencies": {
    "vitepress": "^1.6.3",
    "vue": "^3.5.13"
  }
}
```

`wiki/.gitignore`:

```
node_modules/
.vitepress/cache/
.vitepress/dist/
```

Run: `cd wiki && npm install` → tạo `package-lock.json` (commit file này; CI dùng `npm ci`).

- [ ] **Step 2: `wiki/.vitepress/config.mts`**

```ts
import { defineConfig } from 'vitepress'

export default defineConfig({
  lang: 'vi-VN',
  title: 'Vận Kiếp Wiki',
  description: 'Cẩm nang Vận Kiếp — roguelite thủ thành tu tiên',
  base: '/VanKiep/',
  cleanUrls: true,
  lastUpdated: true,
  head: [['link', { rel: 'icon', href: '/VanKiep/img/sects/kiem.png' }]],
  themeConfig: {
    logo: '/img/sects/kiem.png',
    nav: [
      { text: 'Cách chơi', link: '/cach-choi' },
      { text: 'Đệ tử', link: '/mon-phai' },
      { text: 'Yêu thú', link: '/yeu-thu' },
      { text: 'Phường Thị', link: '/phuong-thi' },
      { text: 'Truyền thừa', link: '/cay-truyen-thua' },
    ],
    sidebar: [
      { text: 'Nhập môn', items: [
        { text: 'Cách chơi', link: '/cach-choi' },
        { text: 'Ngũ hành', link: '/ngu-hanh' },
      ] },
      { text: 'Đệ tử', items: [
        { text: 'Môn phái', link: '/mon-phai' },
        { text: 'Tuyệt kĩ', link: '/tuyet-ky' },
        { text: 'Bị động', link: '/bi-dong' },
        { text: 'Thần thông', link: '/than-thong' },
      ] },
      { text: 'Yêu thú', items: [
        { text: 'Yêu & Boss', link: '/yeu-thu' },
        { text: 'Các đợt', link: '/cac-dot' },
      ] },
      { text: 'Tài nguyên', items: [
        { text: 'Phường Thị', link: '/phuong-thi' },
        { text: 'Cây Truyền Thừa', link: '/cay-truyen-thua' },
      ] },
    ],
    socialLinks: [{ icon: 'github', link: 'https://github.com/xuankienmg/VanKiep' }],
    search: { provider: 'local', options: { translations: {
      button: { buttonText: 'Tìm kiếm', buttonAriaLabel: 'Tìm kiếm' },
      modal: { noResultsText: 'Không thấy kết quả cho', resetButtonTitle: 'Xoá', footer: { selectText: 'chọn', navigateText: 'di chuyển', closeText: 'đóng' } },
    } } },
    outline: { label: 'Trong trang' },
    docFooter: { prev: 'Trang trước', next: 'Trang sau' },
    lastUpdated: { text: 'Cập nhật' },
    darkModeSwitchLabel: 'Giao diện',
    sidebarMenuLabel: 'Mục lục',
    returnToTopLabel: 'Lên đầu trang',
    footer: { message: 'Số liệu xuất tự động từ mã nguồn game.' },
  },
})
```

- [ ] **Step 3: Theme**

`wiki/.vitepress/theme/index.ts`:

```ts
import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import ElTag from './components/ElTag.vue'
import DataTable from './components/DataTable.vue'
import UnitCard from './components/UnitCard.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('ElTag', ElTag)
    app.component('DataTable', DataTable)
    app.component('UnitCard', UnitCard)
  },
} satisfies Theme
```

`wiki/.vitepress/theme/custom.css`:

```css
@font-face {
  font-family: 'Noto Serif VK';
  src: url('/fonts/NotoSerif-Variable.ttf') format('truetype');
  font-weight: 100 900;
  font-display: swap;
}
:root {
  --vp-c-brand-1: #b8862f;
  --vp-c-brand-2: #d4a64a;
  --vp-c-brand-3: #8f6620;
  --vp-c-brand-soft: rgba(212, 166, 74, 0.16);
  --vk-kim: #e0c259; --vk-moc: #5cb85c; --vk-thuy: #4aa3e8; --vk-hoa: #e8574a; --vk-tho: #b07a45;
}
.dark {
  --vp-c-bg: #14110d;
  --vp-c-bg-alt: #1b1712;
  --vp-c-bg-soft: #221d16;
}
.VPDoc h1, .VPDoc h2, .VPDoc h3, .VPHero .name, .VPHero .text {
  font-family: 'Noto Serif VK', serif;
}
.vk-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 14px; margin: 16px 0; }
.vk-img { image-rendering: auto; object-fit: contain; }
```

- [ ] **Step 4: Component**

`wiki/.vitepress/theme/components/ElTag.vue`:

```vue
<script setup lang="ts">
const COLORS: Record<string, string> = { Kim: 'var(--vk-kim)', 'Mộc': 'var(--vk-moc)', 'Thủy': 'var(--vk-thuy)', 'Hỏa': 'var(--vk-hoa)', 'Thổ': 'var(--vk-tho)' }
defineProps<{ el: string }>()
</script>

<template>
  <span class="el-tag" :style="{ '--c': COLORS[el] ?? 'var(--vp-c-text-2)' }">{{ el }}</span>
</template>

<style scoped>
.el-tag { display: inline-block; padding: 0 8px; border-radius: 10px; font-size: 12px; font-weight: 600;
  color: var(--c); border: 1px solid var(--c); white-space: nowrap; }
</style>
```

`wiki/.vitepress/theme/components/DataTable.vue` — bảng có ô lọc chữ và lọc theo một cột (vd môn):

```vue
<script setup lang="ts">
import { computed, ref } from 'vue'
import { withBase } from 'vitepress'

export interface Col { key: string; label: string; type?: 'text' | 'img' | 'el' | 'list' }
const props = defineProps<{ rows: Record<string, any>[]; cols: Col[]; filterKey?: string; filterLabel?: string }>()

const q = ref('')
const pick = ref('')
const options = computed(() => props.filterKey ? [...new Set(props.rows.map(r => String(r[props.filterKey!])))] : [])
const shown = computed(() => {
  const s = q.value.trim().toLowerCase()
  return props.rows.filter(r =>
    (!pick.value || String(r[props.filterKey!]) === pick.value) &&
    (!s || JSON.stringify(r).toLowerCase().includes(s)))
})
const cell = (v: any) => v === null || v === undefined || v === '' ? '—' : v
</script>

<template>
  <div class="dt">
    <div class="dt-bar">
      <input v-model="q" placeholder="Lọc…" />
      <select v-if="filterKey" v-model="pick">
        <option value="">{{ filterLabel ?? 'Tất cả' }}</option>
        <option v-for="o in options" :key="o" :value="o">{{ o }}</option>
      </select>
      <span class="dt-n">{{ shown.length }} / {{ rows.length }}</span>
    </div>
    <table>
      <thead><tr><th v-for="c in cols" :key="c.key">{{ c.label }}</th></tr></thead>
      <tbody>
        <tr v-for="(r, i) in shown" :key="r.id ?? i">
          <td v-for="c in cols" :key="c.key">
            <img v-if="c.type === 'img' && r[c.key]" class="vk-img" :src="withBase('/' + r[c.key])" width="40" height="40" alt="" />
            <ElTag v-else-if="c.type === 'el' && r[c.key]" :el="r[c.key]" />
            <ol v-else-if="c.type === 'list'" class="dt-list"><li v-for="(x, j) in r[c.key]" :key="j">{{ x }}</li></ol>
            <span v-else>{{ cell(r[c.key]) }}</span>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<style scoped>
.dt-bar { display: flex; gap: 8px; align-items: center; margin: 12px 0; }
.dt-bar input, .dt-bar select { border: 1px solid var(--vp-c-divider); border-radius: 6px; padding: 4px 8px; background: var(--vp-c-bg-soft); }
.dt-n { margin-left: auto; color: var(--vp-c-text-2); font-size: 13px; }
.dt-list { margin: 0; padding-left: 18px; font-size: 13px; }
</style>
```

`wiki/.vitepress/theme/components/UnitCard.vue`:

```vue
<script setup lang="ts">
import { withBase } from 'vitepress'
defineProps<{ name: string; img?: string | null; sub?: string; stats?: Record<string, string | number> }>()
</script>

<template>
  <div class="uc">
    <img v-if="img" class="vk-img" :src="withBase('/' + img)" :alt="name" />
    <div class="uc-body">
      <div class="uc-name">{{ name }}</div>
      <div v-if="sub" class="uc-sub">{{ sub }}</div>
      <dl v-if="stats"><template v-for="(v, k) in stats" :key="k"><dt>{{ k }}</dt><dd>{{ v }}</dd></template></dl>
      <slot />
    </div>
  </div>
</template>

<style scoped>
.uc { display: flex; gap: 12px; padding: 12px; border: 1px solid var(--vp-c-divider); border-radius: 10px; background: var(--vp-c-bg-soft); }
.uc img { width: 72px; height: 72px; flex: none; }
.uc-name { font-family: 'Noto Serif VK', serif; font-weight: 700; font-size: 17px; }
.uc-sub { color: var(--vp-c-text-2); font-size: 13px; }
dl { display: grid; grid-template-columns: auto 1fr; gap: 0 10px; margin: 6px 0 0; font-size: 13px; }
dt { color: var(--vp-c-text-2); } dd { margin: 0; }
</style>
```

- [ ] **Step 5: Trang chủ tạm để build thử**

`wiki/index.md`:

```md
---
layout: home
hero:
  name: Vận Kiếp
  text: Cẩm nang tu tiên thủ thành
  tagline: Chiêu mộ đệ tử ngũ hành trên vòng Bát Quái, giữ sơn môn qua các đợt yêu thú.
  image: { src: /img/sects/kiem.png, alt: Kiếm tu }
  actions:
    - { theme: brand, text: Cách chơi, link: /cach-choi }
    - { theme: alt, text: Môn phái, link: /mon-phai }
features:
  - { title: Vòng Bát Quái, details: Chiêu mộ trên bàn 3×3 — ba cung cùng môn thẳng hàng thành đệ tử. }
  - { title: Ngũ hành tương khắc, details: Đặt đúng linh căn để khắc chế yêu thú từng đợt. }
  - { title: Tu luyện & đột phá, details: Hợp thành, dùng đan đột phá, chọn thẻ tuyệt kĩ và thần thông. }
---
```

- [ ] **Step 6: Build**

Run: `cd wiki && npm run build` (dead link tới trang chưa viết sẽ làm build lỗi — tạm thêm `ignoreDeadLinks: true` vào config rồi bỏ ở Task 5)
Expected: `build complete`.

- [ ] **Step 7: Commit**

```bash
git add wiki/package.json wiki/package-lock.json wiki/.gitignore wiki/.vitepress wiki/index.md wiki/public/fonts
git commit -m "Wiki: khung VitePress, theme và component"
```

---

### Task 4: Các trang dữ liệu

**Files:**
- Create: `wiki/ngu-hanh.md`, `wiki/mon-phai.md`, `wiki/tuyet-ky.md`, `wiki/bi-dong.md`, `wiki/than-thong.md`, `wiki/yeu-thu.md`, `wiki/cac-dot.md`, `wiki/phuong-thi.md`, `wiki/cay-truyen-thua.md`

Mỗi trang import JSON bằng `<script setup>`; đường `./data/x.json` tương đối với `wiki/`.

- [ ] **Step 1: `wiki/ngu-hanh.md`**

```md
<script setup>
import el from './data/elements.json'
</script>

# Ngũ hành

Mỗi đệ tử và mỗi yêu mang một hành. Đòn đánh của hành **khắc** mục tiêu gây thêm sát thương; bị khắc thì yếu đi.

Kim khắc Mộc · Mộc khắc Thổ · Thổ khắc Thủy · Thủy khắc Hỏa · Hỏa khắc Kim.

## Bảng hệ số sát thương

Hàng = hành người đánh, cột = hành mục tiêu.

<table>
  <thead><tr><th></th><th v-for="t in el.list" :key="t.id"><ElTag :el="t.id" /></th></tr></thead>
  <tbody>
    <tr v-for="a in el.list" :key="a.id">
      <th><ElTag :el="a.id" /></th>
      <td v-for="t in el.list" :key="t.id" :style="{ fontWeight: el.mult[a.id][t.id] > 1 ? 700 : 400, opacity: el.mult[a.id][t.id] < 1 ? 0.6 : 1 }">×{{ el.mult[a.id][t.id] }}</td>
    </tr>
  </tbody>
</table>
```

- [ ] **Step 2: `wiki/mon-phai.md`**

```md
<script setup>
import sects from './data/sects.json'
import actives from './data/actives.json'
import ults from './data/ults.json'
import passives from './data/passives.json'
const byId = (arr) => Object.fromEntries(arr.map(x => [x.id, x]))
const A = byId(actives), U = byId(ults), P = byId(passives)
</script>

# Môn phái

Bốn môn gốc có sẵn từ đầu; các môn còn lại mở qua cây Truyền Thừa. Mỗi đệ tử rút 1 trong 3 tuyệt kĩ của môn khi chiêu mộ, và chọn 1 trong 3 thần thông khi đột phá Kết Đan.

<div v-for="s in sects" :key="s.id">
  <h2 :id="s.id">{{ s.name }} <Badge v-if="!s.base" type="tip" text="Mở bằng cây" /></h2>
  <UnitCard :name="s.name" :img="s.img" :stats="{ 'Máu': s.hp, 'Công': s.dmg, 'Tốc đánh': s.aspd, 'Tầm': s.range }" />
  <h3>Tuyệt kĩ</h3>
  <ul><li v-for="id in s.actives" :key="id"><b>{{ A[id].name }}</b> — {{ A[id].text }}</li></ul>
  <h3>Thần thông Kết Đan</h3>
  <ul><li v-for="id in s.ults" :key="id"><b>{{ U[id].name }}</b><span v-if="U[id].default"> (mặc định)</span> — {{ U[id].desc }}</li></ul>
  <h3>Bị động</h3>
  <p><b>Luyện Khí:</b> {{ s.passives_lk.map(id => P[id].name).join(' · ') || '—' }}<br />
  <b>Trúc Cơ:</b> {{ s.passives_tc.map(id => P[id].name).join(' · ') || '—' }}</p>
</div>
```

(`Badge` là component có sẵn của VitePress. Heading sinh bằng `v-for` không vào mục lục bên phải — chấp nhận.)

- [ ] **Step 3: `wiki/tuyet-ky.md`, `wiki/bi-dong.md`, `wiki/than-thong.md`**

`wiki/tuyet-ky.md`:

```md
<script setup>
import actives from './data/actives.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const rows = actives.map(a => ({ ...a, mon: name[a.sect], hoi: a.cd + ' giây', hoa: a.hoa_name + ': ' + a.hoa_text }))
</script>

# Tuyệt kĩ

Tuyệt kĩ tự thi triển trong trận: lần đầu sau vài giây, sau đó theo hồi chiêu. Hợp thành hai đệ tử cùng tuyệt kĩ thì tuyệt kĩ lên cấp. Thẻ đột phá có thể **Tăng lực**, **Hoá** (đổi cơ chế) hoặc **Đổi chiêu**.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' }, { key: 'hoi', label: 'Hồi chiêu' },
  { key: 'levels', label: 'Theo cấp', type: 'list' }, { key: 'hoa', label: 'Hoá' } ]" />
```

`wiki/bi-dong.md`:

```md
<script setup>
import passives from './data/passives.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const TIER = { luyen_khi: 'Luyện Khí', truc_co_mon: 'Trúc Cơ', truc_co_hanh: 'Trúc Cơ (hành)' }
const rows = passives.map(p => ({ ...p, mon: name[p.sect] ?? 'Chung', tang: TIER[p.tier] ?? p.tier, mo: p.unlock ? 'Mở bằng cây' : '' }))
</script>

# Bị động

Mỗi bị động có 5 cấp, mạnh dần theo cấp. Đệ tử đã Kết Đan có bị động cấp 5 đạt **Đại Thành**, mạnh hơn nữa.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' },
  { key: 'tang', label: 'Tầng' }, { key: 'levels', label: 'Lv1 → Lv5', type: 'list' },
  { key: 'dai_thanh', label: 'Đại Thành' }, { key: 'mo', label: '' } ]" />
```

`wiki/than-thong.md`:

```md
<script setup>
import ults from './data/ults.json'
import sects from './data/sects.json'
const name = Object.fromEntries(sects.map(s => [s.id, s.name]))
const rows = ults.map(u => ({ ...u, mon: name[u.sect], md: u.default ? 'Mặc định' : '' }))
</script>

# Thần thông

Khi đệ tử đột phá **Kết Đan**, chọn 1 trong 3 thần thông của môn.

<DataTable :rows="rows" filter-key="mon" filter-label="Mọi môn" :cols="[
  { key: 'name', label: 'Tên' }, { key: 'mon', label: 'Môn' }, { key: 'desc', label: 'Hiệu ứng' }, { key: 'md', label: '' } ]" />
```

- [ ] **Step 4: `wiki/yeu-thu.md`, `wiki/cac-dot.md`**

`wiki/yeu-thu.md`:

```md
<script setup>
import enemies from './data/enemies.json'
const bosses = enemies.filter(e => e.boss)
const rows = enemies.filter(e => !e.boss).map(e => ({ ...e, dot: e.waves.join(', ') }))
</script>

# Yêu thú & Boss

Chỉ số dưới đây là chỉ số gốc ở đợt 1; yêu mạnh dần theo đợt (xem [Các đợt](./cac-dot)).

## Boss

<div class="vk-grid">
  <UnitCard v-for="b in bosses" :key="b.id" :name="b.name" :img="b.img" :sub="'Đợt ' + b.waves.join(', ')"
    :stats="{ 'Máu': b.hp, 'Công': b.dmg, 'Tầm': b.range }">
    <p style="font-size:13px">{{ b.desc }}</p>
  </UnitCard>
</div>

## Yêu thường

<DataTable :rows="rows" filter-key="role" filter-label="Mọi vai trò" :cols="[
  { key: 'img', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'role', label: 'Vai trò' },
  { key: 'hp', label: 'Máu' }, { key: 'dmg', label: 'Công' }, { key: 'speed', label: 'Tốc chạy' },
  { key: 'range', label: 'Tầm' }, { key: 'desc', label: 'Đặc điểm' }, { key: 'dot', label: 'Xuất hiện ở đợt' } ]" />
```

`wiki/cac-dot.md`:

```md
<script setup>
import waves from './data/waves.json'
</script>

# Các đợt

Một ván có **{{ waves.count }} đợt**. Đợt có boss được đánh dấu ★. Số lượng ghi ở đây là số gốc, chưa tính *yêu triều* (đánh dễ thì đợt sau đông hơn, thua thì bớt). Hệ số máu/công nhân vào chỉ số gốc của yêu.

<table>
  <thead><tr><th>Đợt</th><th>Yêu</th><th>Máu ×</th><th>Công ×</th></tr></thead>
  <tbody>
    <tr v-for="w in waves.list" :key="w.wave">
      <td><b>{{ w.wave }}</b><span v-if="w.boss"> ★</span></td>
      <td><span v-for="g in w.groups" :key="g.type + g.el" style="margin-right:10px">
        <b v-if="g.boss">{{ g.name }}</b><span v-else>{{ g.n }} {{ g.name }}</span> <ElTag :el="g.el" /><small v-if="g.phase"> (đợt sau)</small>
      </span></td>
      <td>{{ w.hp_k }}</td><td>{{ w.dmg_k }}</td>
    </tr>
  </tbody>
</table>
```

- [ ] **Step 5: `wiki/phuong-thi.md`, `wiki/cay-truyen-thua.md`**

`wiki/phuong-thi.md`:

```md
<script setup>
import items from './data/items.json'
const rows = items.map(i => ({ ...i, gia: i.price + ' linh thạch' }))
</script>

# Phường Thị

Giữa các đợt, Phường Thị bày hàng: cổ vật (hiệu lực cả ván), bùa, đan dược và đệ tử. Đan đột phá (Trúc Cơ Đan, Kết Đan Đan) luôn được bày khi có đệ tử đang Viên Mãn cần dùng.

<DataTable :rows="rows" filter-key="kind" filter-label="Mọi loại" :cols="[
  { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'kind', label: 'Loại' },
  { key: 'rarity', label: 'Độ hiếm' }, { key: 'gia', label: 'Giá' }, { key: 'desc', label: 'Hiệu ứng' } ]" />
```

`wiki/cay-truyen-thua.md`:

```md
<script setup>
import tree from './data/skill_tree.json'
const regions = tree.regions.map(r => ({ ...r, nodes: tree.nodes.filter(n => n.region === r.id) })).filter(r => r.nodes.length)
</script>

# Cây Truyền Thừa

Sau mỗi ván bạn nhận **Đạo Vận** để mở nút trên cây. Hiệu ứng nút áp cho mọi ván sau. Nút ◇ là nút lựa chọn.

<div v-for="r in regions" :key="r.id">
  <h2 :id="r.id" :style="{ color: r.color }">{{ r.name }}</h2>
  <p v-if="r.desc">{{ r.desc }}</p>
  <DataTable :rows="r.nodes.map(n => ({ ...n, gia: n.cost + ' Đạo Vận', ghi: (n.choice ? '◇ Lựa chọn ' : '') + (n.soon ? 'Sắp có' : '') }))" :cols="[
    { key: 'icon', label: '', type: 'img' }, { key: 'name', label: 'Tên' }, { key: 'gia', label: 'Giá' },
    { key: 'desc', label: 'Hiệu ứng' }, { key: 'ghi', label: '' } ]" />
</div>
```

- [ ] **Step 6: Build**

Run: `cd wiki && npm run build`
Expected: `build complete`, không lỗi import JSON / component.

- [ ] **Step 7: Commit**

```bash
git add wiki/*.md
git commit -m "Wiki: các trang dữ liệu (ngũ hành, môn phái, kĩ năng, yêu, đợt, Phường Thị, cây)"
```

---

### Task 5: Trang Cách chơi + bỏ ignoreDeadLinks

**Files:**
- Create: `wiki/cach-choi.md`
- Modify: `wiki/.vitepress/config.mts` (bỏ `ignoreDeadLinks` nếu đã thêm ở Task 3)

Trước khi viết, đọc `van-kiep-dac-ta.md`, `docs/ban-chieu-mo.md` để kiểm lại chữ; không ghi con số kinh tế cứng (lệch được với code). Không ghi cứng số đợt — dùng `waves.count`.

- [ ] **Step 1: `wiki/cach-choi.md`**

```md
<script setup>
import waves from './data/waves.json'
import quality from './data/quality.json'
import realms from './data/realms.json'
const bossWaves = waves.list.filter(w => w.boss).map(w => w.wave).join(', ')
</script>

# Cách chơi

Bạn là chưởng môn giữ sơn môn qua **{{ waves.count }} đợt** yêu thú, boss ở đợt {{ bossWaves }}. Mỗi đợt gồm pha **chuẩn bị** (chiêu mộ, mua sắm, xếp đội hình) rồi pha **giao chiến** tự động.

## Chiêu mộ trên vòng Bát Quái

- Bàn 3×3 gồm 9 cung (8 cung trên vòng + trung cung). Mỗi lần chiêu mộ tốn linh thạch, mỗi cung rút một ký hiệu môn phái (hoặc Tạp khí — ô trống) và một hành viền.
- Ba cung cùng môn nằm trên một **đường** — hàng, cột, chéo, hoặc ba cung liền nhau trên vòng — thì chiêu mộ được một đệ tử môn đó.
- Linh căn (hành) của đệ tử: hành chiếm ít nhất 2/3 cung của đường; ba hành khác nhau thì lấy hành cung giữa.
- **Cải vận**: rút lại riêng một cung, có số lượt miễn phí mỗi đợt.
- Càng nhiều cung cùng môn, đệ tử càng dễ ra phẩm chất cao:
  <span v-for="q in quality" :key="q.id" :style="{ color: q.color, marginRight: '10px' }">{{ q.name }}</span>

## Đội hình

Kéo đệ tử lên sân: 3 hàng chiều sâu, yêu tràn vào từ phải sang trái về phía cổng. Thể tu và Kiếm tu đánh cận chiến nên đứng trước; Lôi phù sư và Đan sư đánh xa đứng sau. Số đệ tử trên sân có giới hạn — dư thì phải hợp thành hoặc giải tán.

## Hợp thành & cảnh giới

- Hợp hai đệ tử **cùng môn** để cộng tu vi. Kết quả giữ phẩm chất và linh căn cao hơn; tuyệt kĩ trùng thì lên cấp.
- Cảnh giới: {{ realms.join(' → ') }}. Đủ tu vi thì đệ tử **Viên Mãn**: không hợp thành thêm được tới khi dùng **đan đột phá** (Trúc Cơ Đan, Kết Đan Đan — mua ở [Phường Thị](./phuong-thi)).
- Mỗi lần đột phá, chọn **thẻ đột phá**: tăng lực / hoá / đổi [tuyệt kĩ](./tuyet-ky), chọn [bị động](./bi-dong) Trúc Cơ, hoặc [thần thông](./than-thong) khi lên Kết Đan.

## Ngũ hành

Đòn khắc hành mục tiêu mạnh hơn hẳn — xem [Ngũ hành](./ngu-hanh) và hành của từng đợt ở [Các đợt](./cac-dot) để chuẩn bị linh căn.

## Thắng & thua

Mỗi yêu lọt tới cổng khi hết đợt làm mất linh mạch (boss mất nhiều hơn). Hết linh mạch là thua ván. Thắng đợt nhận linh thạch thưởng. Sau mỗi ván, **Đạo Vận** dùng để mở [Cây Truyền Thừa](./cay-truyen-thua).
```

Kiểm lại với code từng gạch đầu dòng ở mục "Thắng & thua" và "Đội hình" (`game.gd` `finish_wave`, `MAX_UNITS_BASE`) — sửa chữ nếu khác luật hiện hành.

- [ ] **Step 2: Build, không bỏ qua dead link**

Bỏ `ignoreDeadLinks` trong `config.mts`. Run: `cd wiki && npm run build`
Expected: `build complete`.

- [ ] **Step 3: Xem thử**

Run: `cd wiki && npm run preview` (nền), mở `http://localhost:4173/VanKiep/` và kiểm từng trang có dữ liệu + ảnh; dừng tiến trình preview sau đó.

- [ ] **Step 4: Commit**

```bash
git add wiki/cach-choi.md wiki/.vitepress/config.mts
git commit -m "Wiki: trang Cách chơi"
```

---

### Task 6: GitHub Actions deploy Pages

**Files:**
- Create: `.github/workflows/wiki.yml`

- [ ] **Step 1: Workflow**

```yaml
name: Wiki

on:
  push:
    branches: [main]
    paths: ['wiki/**', '.github/workflows/wiki.yml']
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: false

jobs:
  build:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: wiki
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0 # lastUpdated cần lịch sử git
      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: npm
          cache-dependency-path: wiki/package-lock.json
      - uses: actions/configure-pages@v5
      - run: npm ci
      - run: npm run build
      - uses: actions/upload-pages-artifact@v3
        with:
          path: wiki/.vitepress/dist

  deploy:
    needs: build
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - id: deployment
        uses: actions/deploy-pages@v4
```

- [ ] **Step 2: Kiểm cú pháp**

Run: `node -e "require('fs').readFileSync('.github/workflows/wiki.yml','utf8')"` và đọc lại bằng mắt (thụt lề YAML). Không chạy workflow.

- [ ] **Step 3: Commit**

```bash
git add .github/workflows/wiki.yml
git commit -m "Wiki: workflow deploy GitHub Pages"
```

---

### Task 7: Tài liệu

**Files:**
- Modify: `CLAUDE.md` (mục Lệnh + bảng chọn test + mục dự án), `README.md`

- [ ] **Step 1: CLAUDE.md**

Thêm vào khối lệnh:

```
godot --headless --path godot -s res://tests/wiki_test.gd      # dữ liệu wiki (tools/wiki_data.gd)
godot --headless --path godot -s res://tools/export_wiki.gd   # xuất wiki/data/*.json + wiki/public/img (chạy lại khi đổi dữ liệu game, commit kết quả)
```

Thêm vào danh sách thư mục ở mục "Dự án": `` - `wiki/` — wiki người chơi (VitePress), số liệu từ `tools/export_wiki.gd`; `cd wiki && npm run dev`; deploy GitHub Pages qua `.github/workflows/wiki.yml` khi push `main`. ``

Thêm hàng bảng chọn test: `| Dữ liệu hiển thị trên wiki (data.gd, items.json, skill_tree.json, chữ mô tả bị động/tuyệt kĩ) | wiki_test, rồi chạy lại export_wiki.gd nếu muốn cập nhật wiki |`.

- [ ] **Step 2: README.md** — thêm mục ngắn "Wiki" (xem thử local `cd wiki && npm install && npm run dev`; cập nhật số liệu bằng `export_wiki.gd`; bật Pages: Settings → Pages → Source = GitHub Actions).

- [ ] **Step 3: Commit**

```bash
git add CLAUDE.md README.md
git commit -m "Wiki: ghi lệnh xuất và cách deploy vào tài liệu"
```

Lưu ý: `CLAUDE.md` đang có thay đổi chưa commit của người dùng — chỉ `git add -p` phần mình thêm, hoặc hỏi người dùng trước khi commit file này.

---

### Task 8: Bàn giao

- [ ] Chạy lại `wiki_test.gd` và `npm run build` lần cuối, báo kết quả thật.
- [ ] **Không push, không chạy workflow.** Hỏi người dùng có muốn push nhánh lên GitHub không; nhắc bật Settings → Pages → Source = GitHub Actions; URL dự kiến `https://xuankienmg.github.io/VanKiep/`.
