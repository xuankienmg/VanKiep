extends RefCounted
## Cửa sổ game: toàn màn hình và cỡ cửa sổ. Lựa chọn lưu cùng tùy chọn hình ảnh / âm thanh (sfx.gd, presentation.cfg).

const SIZES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1440, 810), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]


## Các cỡ cửa sổ vừa trong vùng dùng được `area` của màn hình; luôn còn ít nhất cỡ nhỏ nhất. Hàm thuần.
static func sizes_for(area: Vector2i) -> Array:
	var out := SIZES.filter(func(s): return s.x <= area.x and s.y <= area.y)
	return out if not out.is_empty() else [SIZES[0]]


## Áp lựa chọn lên cửa sổ. size = (0, 0): người chơi chưa chọn, giữ cỡ hiện tại.
static func apply(win: Window, fullscreen: bool, size: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
		return
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_WINDOWED
	if size == Vector2i.ZERO:
		return
	var area := DisplayServer.screen_get_usable_rect(win.current_screen)
	if not sizes_for(area.size).has(size): # đổi sang màn nhỏ hơn
		size = sizes_for(area.size).back()
	win.mode = Window.MODE_WINDOWED
	win.size = size
	win.position = area.position + (area.size - size) / 2
