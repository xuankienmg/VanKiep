extends SceneTree

# godot --headless --path godot --script res://tools/peerless_portraits.gd
const VK = preload("res://scripts/data.gd")

func _init() -> void:
	for sect in CLOTH:
		var path: String = VK.SECT[sect].portrait
		var img := Image.load_from_file(path)
		apply_palette(img, sect)
		var error := img.save_png("res://assets/peerless/" + path.get_file())
		if error != OK:
			quit(error)
			return
	quit()


# Đường bao vải trên chân dung 512px. Giữ nguyên tóc, mặt, tay và pháp khí.
const CLOTH := {
	"kiem": [0,512, 0,400, 85,350, 70,295, 200,177, 232,170, 309,202, 366,268, 335,330, 376,365, 412,343, 485,455, 485,512],
	"dan": [0,512, 135,445, 165,392, 153,348, 210,258, 263,224, 325,252, 393,309, 453,348, 512,415, 512,512],
	"khoi": [0,512, 0,303, 37,290, 52,253, 141,233, 145,187, 170,176, 225,184, 223,211, 263,245, 290,181, 332,190, 309,234, 374,260, 435,206, 440,170, 484,170, 512,206, 512,512],
	"loi": [0,512, 0,386, 60,340, 57,293, 183,171, 228,177, 288,204, 346,237, 383,300, 414,229, 440,271, 512,326, 512,512],
	"thu": [0,512, 0,258, 90,239, 165,170, 233,170, 279,225, 328,243, 307,190, 360,188, 409,250, 393,276, 427,280, 451,375, 512,387, 512,512],
	"the": [145,512, 136,477, 160,374, 307,335, 353,178, 415,234, 447,350, 398,364, 365,407, 414,512],
	"tran": [0,512, 52,469, 115,433, 102,395, 0,385, 0,358, 125,321, 174,236, 244,216, 365,282, 389,317, 404,268, 465,242, 512,352, 512,512],
}

static func apply_palette(img: Image, sect: String) -> void:
	var points := PackedVector2Array()
	var coords: Array = CLOTH[sect]
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i+1]))
	var scale := Vector2(512, 512) / Vector2(img.get_size())
	for y in range(int(170 / scale.y), img.get_height()):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0 or not Geometry2D.is_point_in_polygon(Vector2(x,y) * scale, points):
				continue
			var h := c.h
			var s := c.s
			var v := c.v
			match sect:
				"kiem":
					if h > 0.51 and h < 0.72:
						c = Color.from_hsv(0.565, s * 2.1, minf(v * 1.48, 1), c.a)
				"dan":
					if h > 0.139 and h < 0.44:
						c = Color.from_hsv(0.97, s * 1.65, minf(v * 1.5, 1), c.a)
				"khoi":
					var p := Vector2(x,y) * scale
					if p.x > 334 and p.x < 433 and p.y < 223:
						continue
					var sleeve := p.x < 210 or p.x > 323 or p.y > 385
					if h > 0.075 and h < 0.14 and s > 0.32:
						c = Color.from_hsv(0.11, s, minf(v * 1.23, 1), c.a)
					elif (h < 0.045 or h > 0.94) and s > 0.45:
						c = Color.from_hsv(0.99, 0.92, minf(v * 1.25, 1), c.a)
					elif sleeve and v < 0.51 and s < 0.46:
						c = Color.from_hsv(0.986, 0.93, minf(v * 2.32, 0.88), c.a)
				"loi":
					var pos := Vector2(x, y) * scale
					if pos.y > 365 and pos.x > 207 and pos.x < 310:
						continue
					if h > 0.066 and h < 0.135 and v < 0.85 and s > 0.21:
						c = Color.from_hsv(0.743, s, v, c.a)
				"thu":
					var p := Vector2(x,y) * scale
					if h > 0.14 and h < 0.46 and s > 0.24 and not (p.x > 275 and p.x < 366 and p.y > 340 and p.y < 415):
						c = Color.from_hsv(0.465, 0.96, minf(v * 1.26, 1), c.a)
					elif p.x < 257 and (p.y < 355 or p.x < 75 or (p.x > 151 and p.y < 409)) and v > 0.35 and s < 0.49:
						c = Color.from_hsv(0.625, (1.0-v)*0.23, minf(v * 1.04, 1), c.a)
					elif h > 0.083 and h < 0.13 and s > 0.4:
						c = Color.from_hsv(0.116, s, minf(v * 1.22, 1), c.a)
				"tran":
					if h > 0.15 and h < 0.57:
						c = Color.from_hsv(0.605, minf(s * 1.42, 1), v, c.a)
				"the":
					if v > 0.48 and s < 0.41:
						c = Color.from_hsv(0.108, 0.76, v, c.a)
			img.set_pixel(x, y, c)

