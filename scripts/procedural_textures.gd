extends Node
class_name ProceduralTextures

# Generates gritty low-resolution PS1-style textures AND horror textures
# (haunted posters, night window glass, bloody handprints, peeking faces).

static var _cache: Dictionary = {}

static func _load_png_asset(filename: String) -> ImageTexture:
	var res_path = "res://assets/textures/" + filename
	# Prioritize ResourceLoader/load so exported .pck builds (Web/HTML5, mobile, desktop) always resolve assets!
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is ImageTexture:
			return loaded
		elif loaded is Texture2D:
			var img = (loaded as Texture2D).get_image()
			if img and not img.is_empty():
				if img.is_compressed():
					img.decompress()
				return ImageTexture.create_from_image(img)
	# Desktop/editor fallback for loose PNGs on disk
	if not OS.has_feature("web"):
		var abs_path = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img_disk = Image.load_from_file(abs_path)
			if img_disk and not img_disk.is_empty():
				return ImageTexture.create_from_image(img_disk)
	return null

static func get_concrete_texture() -> ImageTexture:
	if _cache.has("concrete"):
		return _cache["concrete"]
	var png_tex = _load_png_asset("concrete_wall.png")
	if png_tex:
		_cache["concrete"] = png_tex
		return png_tex
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 101
	for y in range(128):
		for x in range(128):
			var base = 0.24 + rng.randf_range(-0.045, 0.045)
			var streak = sin(float(x) * 0.22 + sin(float(y) * 0.05)) * 0.03
			var seam = -0.06 if (y % 32 == 0 or y % 32 == 1) else 0.0
			var v = clamp(base + streak + seam, 0.08, 0.42)
			img.set_pixel(x, y, Color(v, v * 0.98, v * 0.93, 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["concrete"] = tex
	return tex

static func get_step_texture() -> ImageTexture:
	if _cache.has("step"):
		return _cache["step"]
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 202
	for y in range(64):
		for x in range(64):
			var v = 0.20 + rng.randf_range(-0.04, 0.04)
			if y < 8:
				v = 0.09 + rng.randf_range(-0.02, 0.02)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.94, 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["step"] = tex
	return tex

static func get_fire_door_texture() -> ImageTexture:
	if _cache.has("door"):
		return _cache["door"]
	var png_tex = _load_png_asset("fire_door.png")
	if png_tex:
		_cache["door"] = png_tex
		return png_tex
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 303
	for y in range(128):
		for x in range(128):
			var noise = rng.randf_range(-0.04, 0.04)
			var r = 0.34 + noise
			var g = 0.11 + noise * 0.5
			var b = 0.09 + noise * 0.5
			if x < 6 or x > 121 or y < 6 or y > 121:
				r *= 0.55
				g *= 0.55
				b *= 0.55
			if y > 100:
				var scuff = float(y - 100) / 28.0
				r *= (1.0 - scuff * 0.55)
				g *= (1.0 - scuff * 0.55)
				b *= (1.0 - scuff * 0.55)
			img.set_pixel(x, y, Color(clamp(r, 0.0, 1.0), clamp(g, 0.0, 1.0), clamp(b, 0.0, 1.0), 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["door"] = tex
	return tex

static func get_handprint_texture() -> ImageTexture:
	if _cache.has("hand"):
		return _cache["hand"]
	var png_tex = _load_png_asset("window_hand.png")
	if png_tex:
		_cache["hand"] = png_tex
		return png_tex
	var img = Image.create(96, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 404
	
	# Long, gaunt, skeletal hand pressed & dragging down cold glass (NO cute stubby cartoon hand!)
	var finger_tips = [Vector2(14, 52), Vector2(28, 12), Vector2(46, 6), Vector2(64, 14), Vector2(78, 30)]
	var finger_mids = [Vector2(22, 66), Vector2(33, 36), Vector2(47, 32), Vector2(61, 37), Vector2(72, 48)]
	var finger_bases = [Vector2(30, 80), Vector2(37, 56), Vector2(48, 54), Vector2(58, 56), Vector2(66, 64)]
	
	for y in range(128):
		for x in range(96):
			var p = Vector2(x, y)
			var alpha = 0.0
			# Narrow bony palm & wrist fading into dark shadow
			var d_palm1 = Vector2((p.x - 48.0) / 16.0, (p.y - 72.0) / 19.0).length()
			var d_palm2 = Vector2((p.x - 49.0) / 11.0, (p.y - 96.0) / 16.0).length()
			if d_palm1 < 1.0:
				alpha = max(alpha, (1.0 - d_palm1 * d_palm1) * 0.72)
			if d_palm2 < 1.0:
				alpha = max(alpha, (1.0 - d_palm2 * d_palm2) * 0.45)
			
			# Thin, crooked two-segment bony fingers + long cold condensation/grime streaks dragging downward
			for f in range(5):
				for seg_pair in [[finger_tips[f], finger_mids[f]], [finger_mids[f], finger_bases[f]]]:
					var a: Vector2 = seg_pair[0]
					var b: Vector2 = seg_pair[1]
					var ab = b - a
					var t = clamp((p - a).dot(ab) / max(ab.length_squared(), 0.001), 0.0, 1.0)
					var closest = a + ab * t
					var thickness = 2.8 if f > 0 else 3.4
					var dist = (p - closest).length() / thickness
					if dist < 1.0:
						alpha = max(alpha, (1.0 - dist * dist) * 0.88)
				var tip = finger_tips[f]
				if y > tip.y and y < tip.y + 84 and abs(x - tip.x) < 2.6:
					var smear = (1.0 - float(y - tip.y) / 84.0) * (1.0 - abs(x - tip.x) / 2.6) * 0.32
					alpha = max(alpha, smear)
			
			if alpha > 0.04:
				var grain = rng.randf_range(-0.08, 0.08)
				var a_out = clamp(alpha + grain * 0.4, 0.0, 0.88)
				# Pale corpse-gray pressed flesh fading into filthy dark glass smudges
				var tone = clamp(0.18 + alpha * 0.28 + grain, 0.05, 0.50)
				img.set_pixel(x, y, Color(tone * 0.94, tone * 0.96, tone * 0.92, a_out))
	
	var tex = ImageTexture.create_from_image(img)
	_cache["hand"] = tex
	return tex

static func get_peeking_face_texture() -> ImageTexture:
	# Uncanny-valley PS1 analog-horror human face: loads real generated PNG when available!
	if _cache.has("face"):
		return _cache["face"]
	var png_tex = _load_png_asset("peeking_face.png")
	if png_tex:
		_cache["face"] = png_tex
		return png_tex
	var w = 96
	var h = 112
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 8087
	
	for y in range(h):
		for x in range(w):
			# Anatomically gaunt human head profile (narrower jaw at bottom, wider temples)
			var ny = (float(y) - 54.0) / 42.0
			var jaw_taper = 1.0 - clamp((ny - 0.15) * 0.42, 0.0, 0.36)
			var nx = (float(x) - 48.0) / (27.0 * jaw_taper)
			var head_d = nx * nx + ny * ny
			if head_d >= 1.0:
				continue
			
			var edge_fade = clamp((1.0 - head_d) * 2.1, 0.0, 1.0)
			# Dramatic top-down chiaroscuro lighting (forehead, cheekbones, nose bridge lit; deep hollow cheeks)
			var brow_light = exp(-pow((nx) * 1.6, 2.0) - pow((ny + 0.52) * 3.0, 2.0)) * 0.56
			var cheek_l = exp(-pow((nx + 0.48) * 3.2, 2.0) - pow((ny - 0.08) * 3.8, 2.0)) * 0.44
			var cheek_r = exp(-pow((nx - 0.48) * 3.2, 2.0) - pow((ny - 0.05) * 3.8, 2.0)) * 0.42
			var nose_bridge = exp(-pow((nx) * 9.5, 2.0) - pow((ny + 0.05) * 3.0, 2.0)) * 0.46
			var chin_light = exp(-pow((nx) * 3.2, 2.0) - pow((ny - 0.72) * 4.5, 2.0)) * 0.28
			
			# Sunken dark hollows under cheekbones & nose shadow
			var hollow_l = exp(-pow((nx + 0.56) * 3.8, 2.0) - pow((ny - 0.34) * 3.2, 2.0)) * 0.36
			var hollow_r = exp(-pow((nx - 0.56) * 3.8, 2.0) - pow((ny - 0.34) * 3.2, 2.0)) * 0.36
			var under_nose = exp(-pow((nx) * 6.0, 2.0) - pow((ny - 0.22) * 9.5, 2.0)) * 0.35
			
			var lum = clamp(0.14 + brow_light + cheek_l + cheek_r + nose_bridge + chin_light - hollow_l - hollow_r - under_nose, 0.02, 0.76)
			
			# Deep sunken eye sockets (wide dark hollows under heavy brow)
			var sock_l = Vector2((float(x) - 35.5) / 9.5, (float(y) - 46.5) / 6.8).length()
			var sock_r = Vector2((float(x) - 60.5) / 9.5, (float(y) - 45.5) / 6.2).length()
			if sock_l < 1.0:
				lum *= clamp(sock_l * sock_l * 0.55, 0.04, 1.0)
			if sock_r < 1.0:
				lum *= clamp(sock_r * sock_r * 0.55, 0.04, 1.0)
			
			# Narrow, asymmetrical human eyes staring straight ahead (left eye slightly wider than right!)
			var eye_l = Vector2((float(x) - 36.0) / 5.2, (float(y) - 46.0) / 2.3).length()
			var eye_r = Vector2((float(x) - 60.0) / 5.0, (float(y) - 45.5) / 1.75).length()
			var is_eye = false
			if eye_l < 1.0:
				is_eye = true
				var iris_l = Vector2(float(x) - 36.2, float(y) - 46.0).length()
				lum = 0.02 if iris_l < 1.7 else 0.58 * (1.0 - eye_l * 0.35)
			elif eye_r < 1.0:
				is_eye = true
				var iris_r = Vector2(float(x) - 59.8, float(y) - 45.5).length()
				lum = 0.02 if iris_r < 1.55 else 0.54 * (1.0 - eye_r * 0.35)
			
			# Tense, slightly crooked narrow dark mouth (subtle uncanny teeth hint, NO cartoon oval!)
			var mouth_y = 75.5 + (float(x) - 48.0) * 0.09 + sin((float(x) - 48.0) * 0.14) * 1.1
			var mouth_dx = abs(float(x) - 48.0) / 12.5
			var mouth_dy = abs(float(y) - mouth_y) / (2.4 * max(0.15, 1.0 - mouth_dx * mouth_dx))
			if mouth_dx < 1.0 and mouth_dy < 1.0:
				lum = 0.03
				# Faint eerie teeth sliver in the narrow gap
				if abs(float(y) - mouth_y) < 0.75 and mouth_dx < 0.65 and int(x) % 3 != 0:
					lum = 0.24
			
			# Analog-horror low-light photographic grain & cold corpse tint
			var grit = rng.randf_range(-0.045, 0.045)
			var v = clamp(lum + grit, 0.01, 0.82)
			var alpha = clamp(edge_fade * (1.0 if is_eye else 0.94), 0.0, 0.96)
			img.set_pixel(x, y, Color(v * 0.88, v * 0.92, v * 0.86, alpha))
	var tex = ImageTexture.create_from_image(img)
	_cache["face"] = tex
	return tex

static func get_poster_normal_texture() -> ImageTexture:
	# Vintage building safety/evacuation notice poster with a worker portrait
	if _cache.has("poster_norm"):
		return _cache["poster_norm"]
	var png_tex = _load_png_asset("poster_normal.png")
	if png_tex:
		_cache["poster_norm"] = png_tex
		return png_tex
	var img = Image.create(64, 96, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 911
	
	for y in range(96):
		for x in range(64):
			var grit = rng.randf_range(-0.04, 0.04)
			# Aged yellowish paper background
			var col = Color(0.72 + grit, 0.69 + grit, 0.60 + grit, 1.0)
			# Dark border
			if x < 3 or x > 60 or y < 3 or y > 92:
				col = Color(0.18, 0.16, 0.14, 1.0)
			# Top red safety header bar
			elif y >= 6 and y <= 18 and x >= 6 and x <= 57:
				col = Color(0.58 + grit, 0.16, 0.12, 1.0)
			# Portrait frame in middle (x 14..50, y 24..64)
			elif x >= 14 and x <= 50 and y >= 24 and y <= 64:
				col = Color(0.25 + grit, 0.28 + grit, 0.30 + grit, 1.0)
				# Normal calm human head silhouette & eyes
				var h_dist = Vector2((x - 32.0) / 10.0, (y - 39.0) / 12.0).length()
				var s_dist = Vector2((x - 32.0) / 16.0, (y - 62.0) / 10.0).length()
				if h_dist < 1.0:
					col = Color(0.62 + grit, 0.52 + grit, 0.44 + grit, 1.0)
					# Normal eyes & neutral mouth
					if (abs(x - 28) <= 1 and y == 38) or (abs(x - 36) <= 1 and y == 38):
						col = Color(0.12, 0.12, 0.12, 1.0)
					elif abs(x - 32) <= 3 and y == 45:
						col = Color(0.22, 0.15, 0.14, 1.0)
				elif s_dist < 1.0 and y > 48:
					col = Color(0.18, 0.24, 0.36, 1.0)
			# Fake text lines at bottom (y 70..86)
			elif y >= 70 and y <= 86 and (y % 4 == 0 or y % 4 == 1) and x >= 10 and x <= 53:
				col = Color(0.20, 0.19, 0.18, 1.0)
			img.set_pixel(x, y, col)
	
	var tex = ImageTexture.create_from_image(img)
	_cache["poster_norm"] = tex
	return tex

static func get_poster_haunted_texture() -> ImageTexture:
	# Distorted haunted version of the same poster: loads real generated PNG when available!
	if _cache.has("poster_haunt"):
		return _cache["poster_haunt"]
	var png_tex = _load_png_asset("poster_haunted.png")
	if png_tex:
		_cache["poster_haunt"] = png_tex
		return png_tex
	var img = Image.create(64, 96, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 911
	
	for y in range(96):
		for x in range(64):
			var grit = rng.randf_range(-0.05, 0.05)
			var col = Color(0.64 + grit, 0.60 + grit, 0.52 + grit, 1.0)
			if x < 3 or x > 60 or y < 3 or y > 92:
				col = Color(0.15, 0.13, 0.12, 1.0)
			elif y >= 6 and y <= 18 and x >= 6 and x <= 57:
				col = Color(0.42 + grit, 0.06, 0.05, 1.0)
			elif x >= 14 and x <= 50 and y >= 24 and y <= 64:
				col = Color(0.10 + grit * 0.5, 0.08, 0.08, 1.0)
				var h_dist = Vector2((x - 32.0) / 10.5, (y - 40.0) / 13.5).length()
				if h_dist < 1.0:
					# Corpse pale distorted face
					col = Color(0.55 + grit, 0.52 + grit, 0.50 + grit, 1.0)
					var el = Vector2((x - 27.0) / 3.2, (y - 37.0) / 4.2).length()
					var er = Vector2((x - 37.0) / 3.2, (y - 37.0) / 4.2).length()
					var mouth = Vector2((x - 32.0) / 4.2, (y - 48.0) / 6.5).length()
					if el < 1.0 or er < 1.0 or mouth < 1.0:
						col = Color(0.02, 0.0, 0.0, 1.0)
						# Tiny red glint inside hollow sockets
						if el < 0.28 or er < 0.28:
							col = Color(0.85, 0.08, 0.05, 1.0)
					# Dark blood tears dripping from eye sockets
					elif (abs(x - 27) <= 1 or abs(x - 37) <= 1) and y > 38 and y < 58:
						col = Color(0.28, 0.02, 0.02, 1.0)
			elif y >= 70 and y <= 86 and (y % 4 == 0 or y % 4 == 1) and x >= 10 and x <= 53:
				col = Color(0.35, 0.04, 0.04, 1.0)
			img.set_pixel(x, y, col)
	
	var tex = ImageTexture.create_from_image(img)
	_cache["poster_haunt"] = tex
	return tex

static func get_evac_poster_normal() -> ImageTexture:
	# Green & white "EM CASO DE INCÊNDIO" stairwell poster
	if _cache.has("evac_norm"):
		return _cache["evac_norm"]
	var png_tex = _load_png_asset("poster_fire_normal.png")
	if png_tex:
		_cache["evac_norm"] = png_tex
		return png_tex
	var img = Image.create(64, 80, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 742
	for y in range(80):
		for x in range(64):
			var g = rng.randf_range(-0.03, 0.03)
			var col = Color(0.14 + g, 0.42 + g, 0.22 + g, 1.0) # Emergency exit green
			if x < 4 or x > 59 or y < 4 or y > 75:
				col = Color(0.78 + g, 0.78 + g, 0.74 + g, 1.0)
			# White stairs descending bottom-left to bottom-right
			elif (x >= 10 and x <= 24 and y >= 48 and y <= 68) or (x >= 24 and x <= 38 and y >= 56 and y <= 68) or (x >= 38 and x <= 54 and y >= 63 and y <= 68):
				col = Color(0.84 + g, 0.85 + g, 0.82 + g, 1.0)
			# White stick figure head & torso walking down
			elif Vector2(x - 24, y - 24).length() < 5.0:
				col = Color(0.86, 0.88, 0.85, 1.0)
			elif x >= 21 and x <= 28 and y >= 30 and y <= 46:
				col = Color(0.86, 0.88, 0.85, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["evac_norm"] = tex
	return tex

static func get_evac_poster_haunted() -> ImageTexture:
	# Haunted fire poster: dark crimson "NÃO OLHE PARA TRÁS"
	if _cache.has("evac_haunt"):
		return _cache["evac_haunt"]
	var png_tex = _load_png_asset("poster_fire_haunted.png")
	if png_tex:
		_cache["evac_haunt"] = png_tex
		return png_tex
	var img = Image.create(64, 80, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 742
	for y in range(80):
		for x in range(64):
			var g = rng.randf_range(-0.04, 0.04)
			var col = Color(0.32 + g, 0.08 + g * 0.5, 0.08 + g * 0.5, 1.0)
			if x < 4 or x > 59 or y < 4 or y > 75:
				col = Color(0.55 + g, 0.52 + g, 0.48 + g, 1.0)
			# Towering black figure looming behind the stick figure on the right!
			elif x >= 34 and x <= 54 and y >= 14 and y <= 68:
				col = Color(0.03, 0.02, 0.02, 1.0)
				if (abs(x - 41) <= 1 and abs(y - 23) <= 1) or (abs(x - 48) <= 1 and abs(y - 23) <= 1):
					col = Color(0.95, 0.12, 0.08, 1.0)
			elif (x >= 10 and x <= 24 and y >= 48 and y <= 68) or (x >= 24 and x <= 38 and y >= 56 and y <= 68):
				col = Color(0.68 + g, 0.65 + g, 0.62 + g, 1.0)
			elif Vector2(x - 19, y - 34).length() < 4.5:
				col = Color(0.80, 0.78, 0.75, 1.0)
			elif x >= 17 and x <= 22 and y >= 39 and y <= 50:
				col = Color(0.80, 0.78, 0.75, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["evac_haunt"] = tex
	return tex

static func get_rules_poster_normal() -> ImageTexture:
	if _cache.has("rules_norm"):
		return _cache["rules_norm"]
	var png_tex = _load_png_asset("poster_rules_normal.png")
	if png_tex:
		_cache["rules_norm"] = png_tex
		return png_tex
	return get_poster_normal_texture()

static func get_rules_poster_haunted() -> ImageTexture:
	if _cache.has("rules_haunt"):
		return _cache["rules_haunt"]
	var png_tex = _load_png_asset("poster_rules_haunted.png")
	if png_tex:
		_cache["rules_haunt"] = png_tex
		return png_tex
	return get_poster_haunted_texture()

static func get_missing_poster_normal() -> ImageTexture:
	# Vintage faded "DESAPARECIDO" flyer: loads real full-bleed PNG when available!
	if _cache.has("miss_norm"):
		return _cache["miss_norm"]
	var png_tex = _load_png_asset("poster_missing_normal.png")
	if png_tex:
		_cache["miss_norm"] = png_tex
		return png_tex
	var img = Image.create(64, 88, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 412
	for y in range(88):
		for x in range(64):
			var g = rng.randf_range(-0.04, 0.04)
			var col = Color(0.76 + g, 0.74 + g, 0.66 + g, 1.0)
			# Tear-off phone number strips at bottom
			if y >= 72 and (x % 9 == 0):
				col = Color(0.18, 0.18, 0.17, 1.0)
			elif y == 71:
				col = Color(0.25, 0.24, 0.22, 1.0)
			# Bold dark header bar
			elif y >= 6 and y <= 15 and x >= 6 and x <= 57:
				col = Color(0.16 + g, 0.16 + g, 0.17 + g, 1.0)
			# Photo box
			elif x >= 15 and x <= 48 and y >= 20 and y <= 55:
				col = Color(0.45 + g, 0.44 + g, 0.42 + g, 1.0)
				var hd = Vector2((x - 32.0) / 9.0, (y - 34.0) / 11.0).length()
				var bd = Vector2((x - 32.0) / 15.0, (y - 54.0) / 10.0).length()
				if hd < 1.0:
					col = Color(0.28 + g, 0.25 + g, 0.23 + g, 1.0)
				elif bd < 1.0 and y > 44:
					col = Color(0.20 + g, 0.20 + g, 0.22 + g, 1.0)
			elif y >= 59 and y <= 67 and (y % 3 == 0) and x >= 10 and x <= 53:
				col = Color(0.22, 0.22, 0.20, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["miss_norm"] = tex
	return tex

static func get_missing_poster_haunted() -> ImageTexture:
	# Macabre corrupted "DESAPARECIDO" flyer: loads real corrupted PNG when available!
	if _cache.has("miss_haunt"):
		return _cache["miss_haunt"]
	var png_tex = _load_png_asset("poster_missing_haunted.png")
	if png_tex:
		_cache["miss_haunt"] = png_tex
		return png_tex
	var img = Image.create(64, 88, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 412
	for y in range(88):
		for x in range(64):
			var g = rng.randf_range(-0.04, 0.04)
			var col = Color(0.65 + g, 0.60 + g, 0.55 + g, 1.0)
			if y >= 72 and (x % 9 == 0):
				col = Color(0.15, 0.12, 0.12, 1.0)
			elif y >= 6 and y <= 15 and x >= 6 and x <= 57:
				col = Color(0.48 + g, 0.04, 0.04, 1.0)
			elif x >= 15 and x <= 48 and y >= 20 and y <= 55:
				col = Color(0.12 + g, 0.08, 0.08, 1.0)
				# Violent red X slashed across the photo
				if abs((x - 15) - (y - 20)) <= 2 or abs((48 - x) - (y - 20)) <= 2:
					col = Color(0.68 + g, 0.04, 0.03, 1.0)
				if (abs(x - 27) <= 1 and abs(y - 34) <= 1) or (abs(x - 37) <= 1 and abs(y - 34) <= 1):
					col = Color(1.0, 0.12, 0.08, 1.0)
			elif y >= 59 and y <= 67 and (y % 3 == 0) and x >= 10 and x <= 53:
				col = Color(0.45, 0.04, 0.04, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["miss_haunt"] = tex
	return tex

static func get_warning_poster_normal() -> ImageTexture:
	# Yellow & black industrial "ATENÇÃO / USE O CORRIMÃO" poster
	if _cache.has("warn_norm"):
		return _cache["warn_norm"]
	var png_tex = _load_png_asset("poster_cipa_normal.png")
	if png_tex:
		_cache["warn_norm"] = png_tex
		return png_tex
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 518
	for y in range(64):
		for x in range(64):
			var g = rng.randf_range(-0.03, 0.03)
			var col = Color(0.72 + g, 0.58 + g, 0.10 + g, 1.0)
			if x < 4 or x > 59 or y < 4 or y > 59:
				col = Color(0.12, 0.12, 0.12, 1.0)
			elif y >= 12 and y <= 46:
				var half_w = float(y - 12) * 0.62
				if abs(x - 32.0) <= half_w:
					if abs(x - 32.0) >= half_w - 3.0 or y >= 43:
						col = Color(0.10, 0.10, 0.10, 1.0)
					elif abs(x - 32.0) <= 2.0 and ((y >= 21 and y <= 34) or (y >= 38 and y <= 41)):
						col = Color(0.10, 0.10, 0.10, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["warn_norm"] = tex
	return tex

static func get_warning_poster_haunted() -> ImageTexture:
	# Haunted hazard sign: dark red "PERIGO / ESTÁ TE OLHANDO"
	if _cache.has("warn_haunt"):
		return _cache["warn_haunt"]
	var png_tex = _load_png_asset("poster_cipa_haunted.png")
	if png_tex:
		_cache["warn_haunt"] = png_tex
		return png_tex
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 518
	for y in range(64):
		for x in range(64):
			var g = rng.randf_range(-0.04, 0.04)
			var col = Color(0.45 + g, 0.06, 0.05, 1.0)
			if x < 4 or x > 59 or y < 4 or y > 59:
				col = Color(0.08, 0.02, 0.02, 1.0)
			else:
				var eye_w = Vector2((x - 32.0) / 16.0, (y - 32.0) / 9.0).length()
				var pupil = Vector2(x - 32.0, y - 32.0).length()
				if eye_w < 1.0:
					col = Color(0.82 + g, 0.78 + g, 0.72 + g, 1.0)
					if pupil < 5.5:
						col = Color(0.04, 0.01, 0.01, 1.0)
					if pupil < 2.0:
						col = Color(0.95, 0.10, 0.06, 1.0)
			img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache["warn_haunt"] = tex
	return tex

static func get_blood_wall_splatter_texture() -> ImageTexture:
	# Exaggerated, visceral PS1-style dried blood smear + long vertical drips + chaotic splatters for wall clues
	if _cache.has("blood_wall"):
		return _cache["blood_wall"]
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 6667
	
	# 1. Main frantic horizontal/diagonal hand-smeared blood streaks in upper-middle region
	var smear_blobs = [
		Vector3(34, 42, 22), Vector3(64, 38, 28), Vector3(92, 46, 24),
		Vector3(48, 56, 20), Vector3(80, 58, 22), Vector3(24, 52, 14), Vector3(106, 40, 15)
	]
	# 2. Vertical dripping blood trails running down from the smears
	var drip_x = [18, 29, 41, 53, 62, 74, 86, 97, 108]
	var drip_len = [52, 78, 64, 96, 84, 72, 108, 60, 48]
	
	for y in range(128):
		for x in range(128):
			var p = Vector2(x, y)
			var alpha = 0.0
			
			# Smeared core streaks
			for b in smear_blobs:
				var dx = (x - b.x) / (b.z * 1.25)
				var dy = (y - b.y) / (b.z * 0.72)
				var d = dx * dx + dy * dy
				if d < 1.0:
					var streak_noise = 0.65 + 0.35 * sin(y * 0.45 + x * 0.15)
					alpha = max(alpha, (1.0 - d) * 0.88 * streak_noise)
			
			# Long gravity drips running down the concrete
			for i in range(drip_x.size()):
				var dx = abs(x - drip_x[i])
				if y >= 36 and y <= 36 + drip_len[i] and dx <= 2.6:
					var prog = float(y - 36) / float(drip_len[i])
					var width = lerp(2.5, 1.1, prog)
					if prog > 0.90:
						width = 2.4 # Bulbous droplet tip at bottom of drip!
					if dx <= width:
						alpha = max(alpha, (1.0 - dx / (width + 0.4)) * 0.92)
			
			# Random tiny splatter flecks around edges
			if alpha < 0.1 and rng.randf() < 0.012:
				var dist_center = (p - Vector2(64, 54)).length()
				if dist_center < 60.0:
					alpha = rng.randf_range(0.35, 0.78)
			
			if alpha > 0.05:
				var g = rng.randf_range(-0.06, 0.05)
				# Deep visceral dried/wet crimson
				var r = clamp(0.42 + alpha * 0.24 + g, 0.12, 0.68)
				var gr = clamp(0.02 + g * 0.3, 0.0, 0.06)
				var bl = clamp(0.02 + g * 0.3, 0.0, 0.06)
				img.set_pixel(x, y, Color(r, gr, bl, clamp(alpha, 0.0, 0.92)))
	
	var tex = ImageTexture.create_from_image(img)
	_cache["blood_wall"] = tex
	return tex

# =============================================================================
# HAND-PAINTED TREMBLING BLOOD CALLIGRAPHY GENERATOR (Zero clean computer fonts!)
# Draws jagged, frantic, finger-smeared strokes with real drips hanging off letters!
# =============================================================================
static func make_blood_handwritten_texture(symbol: String, phrase: String) -> ImageTexture:
	var cache_key = "blood_txt_" + symbol + "_" + phrase
	if _cache.has(cache_key):
		return _cache[cache_key]
	
	var w = 320
	var h = 224
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(cache_key)
	
	# 1. Draw the large frantic symbol at the top center (X=160, Y=36)
	_draw_blood_symbol(img, symbol, Vector2(160, 38), 24.0, rng)
	
	# 2. Wrap phrase into 2-3 ragged lines
	var words = phrase.to_upper().split(" ")
	var lines: Array[String] = []
	var cur = ""
	for word in words:
		if cur.length() + word.length() + 1 > 15 and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = word if cur == "" else (cur + " " + word)
	if cur != "":
		lines.append(cur)
	
	# 3. Draw each letter with trembling hand strokes, uneven baseline, frantic slant & hanging drips!
	var line_y = 92.0
	for line in lines:
		var char_w = 17.0
		var total_w = float(line.length()) * char_w
		var start_x = (float(w) - total_w) * 0.5 + rng.randf_range(-10.0, 10.0)
		var baseline_drift = rng.randf_range(-0.4, 0.4)
		for ci in range(line.length()):
			var ch = line[ci]
			if ch == " ":
				continue
			var cx = start_x + float(ci) * char_w + rng.randf_range(-2.2, 2.2)
			var cy = line_y + float(ci) * baseline_drift + rng.randf_range(-4.5, 4.5)
			var scale_x = rng.randf_range(11.0, 15.5)
			var scale_y = rng.randf_range(22.0, 31.0)
			var slant = rng.randf_range(-3.5, 4.5)
			_draw_blood_glyph(img, ch, Vector2(cx, cy), Vector2(scale_x, scale_y), slant, rng)
		line_y += 44.0 + rng.randf_range(-3.0, 5.0)
	
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func _draw_blood_symbol(img: Image, sym: String, center: Vector2, r: float, rng: RandomNumberGenerator) -> void:
	match sym:
		"◈":
			var pts = [center + Vector2(0, -r), center + Vector2(r * 0.85, 0), center + Vector2(0, r), center + Vector2(-r * 0.85, 0)]
			for i in range(4):
				_paint_blood_stroke(img, pts[i], pts[(i + 1) % 4], 3.4, rng, true)
			_paint_blood_stroke(img, center + Vector2(-4, -3), center + Vector2(4, 3), 3.6, rng, false)
		"✕":
			_paint_blood_stroke(img, center + Vector2(-r * 0.8, -r * 0.9), center + Vector2(r * 0.85, r * 0.9), 3.8, rng, true)
			_paint_blood_stroke(img, center + Vector2(r * 0.85, -r * 0.85), center + Vector2(-r * 0.8, r * 0.95), 3.8, rng, true)
		"☾":
			var prev = Vector2.ZERO
			for s in range(9):
				var ang = lerp(deg_to_rad(55.0), deg_to_rad(305.0), float(s) / 8.0)
				var pt = center + Vector2(cos(ang) * r * 0.85, sin(ang) * r)
				if s > 0:
					_paint_blood_stroke(img, prev, pt, 3.6, rng, s == 8)
				prev = pt
		"▲":
			var p1 = center + Vector2(0, -r)
			var p2 = center + Vector2(r * 0.95, r * 0.85)
			var p3 = center + Vector2(-r * 0.95, r * 0.85)
			_paint_blood_stroke(img, p1, p2, 3.6, rng, true)
			_paint_blood_stroke(img, p2, p3, 3.6, rng, true)
			_paint_blood_stroke(img, p3, p1, 3.6, rng, false)

static func _draw_blood_glyph(img: Image, ch: String, pos: Vector2, sz: Vector2, slant: float, rng: RandomNumberGenerator) -> void:
	# Normalize accented Portuguese letters to base strokes + quick accent slash
	var base = ch
	var has_tilde = false
	var has_acute = false
	var has_circumflex = false
	var has_cedilla = false
	match ch:
		"Á": base = "A"; has_acute = true
		"Ã": base = "A"; has_tilde = true
		"Â": base = "A"; has_circumflex = true
		"É": base = "E"; has_acute = true
		"Ê": base = "E"; has_circumflex = true
		"Í": base = "I"; has_acute = true
		"Ó": base = "O"; has_acute = true
		"Õ": base = "O"; has_tilde = true
		"Ô": base = "O"; has_circumflex = true
		"Ú": base = "U"; has_acute = true
		"Ç": base = "C"; has_cedilla = true
	
	# Normalized 0..1 strokes for jagged horror handwriting
	var strokes: Array = []
	match base:
		"A": strokes = [[[0.0,1.0],[0.5,0.0]], [[0.5,0.0],[1.0,1.0]], [[0.18,0.62],[0.85,0.58]]]
		"B": strokes = [[[0.05,0.0],[0.05,1.0]], [[0.05,0.0],[0.8,0.18]], [[0.8,0.18],[0.1,0.48]], [[0.1,0.48],[0.9,0.72]], [[0.9,0.72],[0.05,1.0]]]
		"C": strokes = [[[0.95,0.15],[0.25,0.0]], [[0.25,0.0],[0.0,0.5]], [[0.0,0.5],[0.25,1.0]], [[0.25,1.0],[0.95,0.85]]]
		"D": strokes = [[[0.05,0.0],[0.05,1.0]], [[0.05,0.0],[0.85,0.22]], [[0.85,0.22],[0.92,0.72]], [[0.92,0.72],[0.05,1.0]]]
		"E": strokes = [[[0.08,0.0],[0.05,1.0]], [[0.08,0.0],[0.92,0.05]], [[0.08,0.48],[0.78,0.46]], [[0.05,1.0],[0.95,0.95]]]
		"F": strokes = [[[0.08,0.0],[0.05,1.0]], [[0.08,0.0],[0.92,0.05]], [[0.08,0.48],[0.75,0.46]]]
		"G": strokes = [[[0.92,0.15],[0.25,0.0]], [[0.25,0.0],[0.0,0.52]], [[0.0,0.52],[0.3,1.0]], [[0.3,1.0],[0.92,0.88]], [[0.92,0.88],[0.92,0.52]], [[0.92,0.52],[0.5,0.52]]]
		"H": strokes = [[[0.05,0.0],[0.05,1.0]], [[0.92,0.0],[0.92,1.0]], [[0.05,0.5],[0.92,0.46]]]
		"I": strokes = [[[0.5,0.0],[0.48,1.0]], [[0.22,0.02],[0.78,0.02]], [[0.22,0.98],[0.78,0.98]]]
		"J": strokes = [[[0.78,0.0],[0.75,0.85]], [[0.75,0.85],[0.35,1.0]], [[0.35,1.0],[0.05,0.78]]]
		"L": strokes = [[[0.08,0.0],[0.08,1.0]], [[0.08,1.0],[0.92,0.95]]]
		"M": strokes = [[[0.0,1.0],[0.08,0.0]], [[0.08,0.0],[0.5,0.62]], [[0.5,0.62],[0.92,0.0]], [[0.92,0.0],[1.0,1.0]]]
		"N": strokes = [[[0.05,1.0],[0.08,0.0]], [[0.08,0.0],[0.92,1.0]], [[0.92,1.0],[0.92,0.0]]]
		"O": strokes = [[[0.48,0.0],[0.95,0.35]], [[0.95,0.35],[0.88,0.82]], [[0.88,0.82],[0.45,1.0]], [[0.45,1.0],[0.05,0.72]], [[0.05,0.72],[0.12,0.22]], [[0.12,0.22],[0.48,0.0]]]
		"P": strokes = [[[0.08,0.0],[0.08,1.0]], [[0.08,0.0],[0.88,0.12]], [[0.88,0.12],[0.85,0.48]], [[0.85,0.48],[0.08,0.55]]]
		"Q": strokes = [[[0.48,0.0],[0.95,0.35]], [[0.95,0.35],[0.85,0.85]], [[0.85,0.85],[0.42,1.0]], [[0.42,1.0],[0.05,0.68]], [[0.05,0.68],[0.12,0.2]], [[0.12,0.2],[0.48,0.0]], [[0.55,0.68],[1.0,1.05]]]
		"R": strokes = [[[0.08,0.0],[0.08,1.0]], [[0.08,0.0],[0.88,0.14]], [[0.88,0.14],[0.82,0.48]], [[0.82,0.48],[0.08,0.52]], [[0.42,0.5],[0.95,1.0]]]
		"S": strokes = [[[0.92,0.12],[0.35,0.0]], [[0.35,0.0],[0.05,0.25]], [[0.05,0.25],[0.88,0.62]], [[0.88,0.62],[0.78,0.95]], [[0.78,0.95],[0.05,0.88]]]
		"T": strokes = [[[0.0,0.04],[1.0,0.0]], [[0.5,0.02],[0.48,1.0]]]
		"U": strokes = [[[0.08,0.0],[0.12,0.85]], [[0.12,0.85],[0.52,1.0]], [[0.52,1.0],[0.9,0.82]], [[0.9,0.82],[0.92,0.0]]]
		"V": strokes = [[[0.0,0.0],[0.5,1.0]], [[0.5,1.0],[1.0,0.0]]]
		"X": strokes = [[[0.05,0.0],[0.95,1.0]], [[0.95,0.0],[0.05,1.0]]]
		"Z": strokes = [[[0.05,0.04],[0.95,0.0]], [[0.95,0.0],[0.05,0.98]], [[0.05,0.98],[0.95,0.94]]]
		_: strokes = [[[0.2,0.5],[0.8,0.5]]]
	
	if has_acute:
		strokes.append([[0.45,-0.25],[0.75,-0.08]])
	if has_tilde:
		strokes.append([[0.2,-0.15],[0.85,-0.22]])
	if has_circumflex:
		strokes.append([[0.25,-0.1],[0.5,-0.28]])
		strokes.append([[0.5,-0.28],[0.78,-0.1]])
	if has_cedilla:
		strokes.append([[0.5,1.02],[0.42,1.22]])
	
	for seg in strokes:
		var a = Vector2(pos.x + seg[0][0] * sz.x + (1.0 - seg[0][1]) * slant, pos.y + seg[0][1] * sz.y)
		var b = Vector2(pos.x + seg[1][0] * sz.x + (1.0 - seg[1][1]) * slant, pos.y + seg[1][1] * sz.y)
		_paint_blood_stroke(img, a, b, rng.randf_range(1.7, 2.7), rng, rng.randf() < 0.22)

static func _paint_blood_stroke(img: Image, a: Vector2, b: Vector2, radius: float, rng: RandomNumberGenerator, allow_drip: bool) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var dist = a.distance_to(b)
	var steps = max(int(dist * 1.4), 4)
	var jitter_x = 0.0
	var jitter_y = 0.0
	
	for s in range(steps + 1):
		var t = float(s) / float(steps)
		# Trembling hand micro-jitter along the stroke
		jitter_x = lerp(jitter_x, rng.randf_range(-1.4, 1.4), 0.45)
		jitter_y = lerp(jitter_y, rng.randf_range(-1.4, 1.4), 0.45)
		var p = a.lerp(b, t) + Vector2(jitter_x, jitter_y)
		# Uneven bloody finger pressure (thicker at start, scratchy/thin at end)
		var r = radius * lerp(1.15, 0.72, t) + rng.randf_range(-0.4, 0.4)
		var ir = int(ceil(r)) + 1
		
		for dy in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				var px = int(p.x) + dx
				var py = int(p.y) + dy
				if px < 0 or px >= w or py < 0 or py >= h:
					continue
				var d = sqrt(float(dx * dx + dy * dy))
				if d <= r:
					# Scratchy concrete grain gaps at outer edge of finger stroke
					if d > r * 0.65 and rng.randf() < 0.35:
						continue
					var core = 1.0 - (d / (r + 0.2))
					var red = clamp(0.32 + core * 0.30 + rng.randf_range(-0.05, 0.05), 0.14, 0.65)
					var alpha = clamp(0.75 + core * 0.25, 0.0, 0.96)
					var existing = img.get_pixel(px, py)
					if alpha > existing.a:
						img.set_pixel(px, py, Color(red, 0.015, 0.012, alpha))
		
		# Occasional vertical blood drip running straight down off the letter stroke!
		if allow_drip and s == steps and rng.randf() < 0.48:
			var drip_len = rng.randi_range(12, 42)
			for dl in range(drip_len):
				var py = int(p.y) + dl
				var px = int(p.x) + (1 if (dl > 20 and rng.randf() < 0.2) else 0)
				if px >= 1 and px < w - 1 and py >= 0 and py < h:
					var da = lerp(0.88, 0.55, float(dl) / float(drip_len))
					img.set_pixel(px, py, Color(0.42, 0.015, 0.012, da))
					if dl > drip_len - 4:
						img.set_pixel(px - 1, py, Color(0.36, 0.012, 0.01, da * 0.85))
						img.set_pixel(px + 1, py, Color(0.36, 0.012, 0.01, da * 0.85))

static func get_carpet_texture() -> ImageTexture:
	# Worn dark retro office hallway carpet (PS1 grainy burgundy/brown weave)
	if _cache.has("office_carpet"):
		return _cache["office_carpet"]
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3101
	for y in range(64):
		for x in range(64):
			var g = rng.randf_range(-0.035, 0.035)
			var pattern = 0.025 if ((x / 8 + y / 8) % 2 == 0) else -0.015
			var r = clamp(0.18 + pattern + g, 0.05, 0.35)
			var gr = clamp(0.10 + pattern * 0.6 + g, 0.03, 0.22)
			var b = clamp(0.10 + pattern * 0.6 + g, 0.03, 0.22)
			img.set_pixel(x, y, Color(r, gr, b, 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["office_carpet"] = tex
	return tex

static func get_lobby_tile_texture() -> ImageTexture:
	# Worn retro checkered lobby stone tiles
	if _cache.has("lobby_tiles"):
		return _cache["lobby_tiles"]
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3202
	for y in range(64):
		for x in range(64):
			var g = rng.randf_range(-0.03, 0.03)
			var is_light = ((x / 32 + y / 32) % 2 == 0)
			var v = (0.28 if is_light else 0.11) + g
			if x % 32 == 0 or y % 32 == 0:
				v *= 0.55
			img.set_pixel(x, y, Color(clamp(v, 0.04, 0.42), clamp(v * 0.98, 0.04, 0.42), clamp(v * 0.94, 0.04, 0.42), 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["lobby_tiles"] = tex
	return tex

static func get_crt_screen_texture(is_static: bool = false) -> ImageTexture:
	var key = "crt_static" if is_static else "crt_office"
	if _cache.has(key):
		return _cache[key]
	var img = Image.create(64, 48, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3303 if not is_static else 3309
	for y in range(48):
		for x in range(64):
			if is_static:
				var v = rng.randf_range(0.08, 0.55)
				if y % 2 == 0:
					v *= 0.72
				img.set_pixel(x, y, Color(v * 0.85, v * 0.92, v, 1.0))
			else:
				# Retro 90s green-on-black terminal/spreadsheet
				var col = Color(0.03, 0.10, 0.06, 1.0)
				if y >= 4 and y <= 8 and x >= 4 and x <= 59:
					col = Color(0.18, 0.65, 0.35, 1.0)
				elif y >= 13 and y <= 40 and y % 4 == 0 and x >= 6 and x <= 54:
					if rng.randf() > 0.18:
						col = Color(0.22, 0.72, 0.38, 1.0)
				img.set_pixel(x, y, col)
	var tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# =============================================================================
# DIEGETIC PS1 PIXEL-ART SIGNAGE, 7-SEGMENT LEDs & OPTION C CLUES
# =============================================================================
static func get_industrial_sign_font() -> SystemFont:
	if _cache.has("font_industrial"):
		return _cache["font_industrial"]
	var f = SystemFont.new()
	f.font_names = PackedStringArray(["Bahnschrift", "Arial Narrow", "Franklin Gothic Medium", "Impact", "Arial"])
	f.font_weight = 700
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_cache["font_industrial"] = f
	return f

static func get_paper_note_font() -> SystemFont:
	if _cache.has("font_paper_note"):
		return _cache["font_paper_note"]
	var f = SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "Courier New", "Lucida Console", "Monospace"])
	f.font_weight = 600
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_cache["font_paper_note"] = f
	return f

static func create_sign_label(parent: Node3D, text: String, pos: Vector3, rot_y: float, font_size: int, pixel_size: float, col: Color, is_lit_sign: bool = false, use_paper_font: bool = false) -> Label3D:
	var lbl = Label3D.new()
	lbl.position = pos
	lbl.rotation.y = rot_y
	lbl.font = get_paper_note_font() if use_paper_font else get_industrial_sign_font()
	lbl.font_size = font_size
	lbl.pixel_size = pixel_size
	lbl.outline_size = 0
	lbl.shaded = not is_lit_sign
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lbl.modulate = col
	lbl.text = text
	parent.add_child(lbl)
	return lbl

static func get_ps1_glint_texture() -> ImageTexture:
	# Classic PS1 survival-horror item/document sparkle diamond (Resident Evil / Silent Hill style!)
	if _cache.has("ps1_glint"):
		return _cache["ps1_glint"]
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var dx = abs(float(x) - 7.5)
			var dy = abs(float(y) - 7.5)
			var star = max(0.0, 1.0 - (dx * 0.26 + dy * 0.26))
			var cross = 0.0
			if dx < 1.2 and dy < 7.0:
				cross = max(cross, 1.0 - dy / 7.0)
			if dy < 1.2 and dx < 7.0:
				cross = max(cross, 1.0 - dx / 7.0)
			var a = clamp(max(star * 1.15, cross * 0.95), 0.0, 1.0)
			if a > 0.05:
				img.set_pixel(x, y, Color(1.0, 0.93, 0.72, a))
	var tex = ImageTexture.create_from_image(img)
	_cache["ps1_glint"] = tex
	return tex

static func create_ps1_glint_node(parent: Node3D, pos: Vector3, size: float = 0.11) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = get_ps1_glint_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = false
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func make_metal_plate_bg_texture(bg_col: Color, border_col: Color = Color(0.26, 0.28, 0.26)) -> ImageTexture:
	var cache_key = "metal_bg_" + bg_col.to_html(false) + "_" + border_col.to_html(false)
	if _cache.has(cache_key):
		return _cache[cache_key]
	var w = 64
	var h = 32
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(cache_key)
	for y in range(h):
		for x in range(w):
			var g = rng.randf_range(-0.025, 0.025)
			var is_b = (x < 2 or x >= w - 2 or y < 2 or y >= h - 2)
			var base = border_col if is_b else bg_col
			img.set_pixel(x, y, Color(clamp(base.r + g, 0.0, 1.0), clamp(base.g + g, 0.0, 1.0), clamp(base.b + g, 0.0, 1.0), 1.0))
	for rx in [4, w - 6]:
		for ry in [4, h - 6]:
			_fill_rect(img, rx, ry, 2, 2, border_col.lightened(0.25))
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func make_led_display_texture(text: String, led_color: Color = Color(1.0, 0.16, 0.12)) -> ImageTexture:
	var cache_key = "led_" + text + "_" + led_color.to_html(false)
	if _cache.has(cache_key):
		return _cache[cache_key]
	var char_w = 18
	var pad = 6
	var w = max(48, text.length() * char_w + pad * 2)
	var h = 34
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.025, 0.03, 1.0))
	
	# 7-segment bitmasks: top(1), top-left(2), top-right(4), mid(8), bot-left(16), bot-right(32), bot(64)
	var segs = {
		"0": 1 | 2 | 4 | 16 | 32 | 64,
		"1": 4 | 32,
		"2": 1 | 4 | 8 | 16 | 64,
		"3": 1 | 4 | 8 | 32 | 64,
		"4": 2 | 4 | 8 | 32,
		"5": 1 | 2 | 8 | 32 | 64,
		"6": 1 | 2 | 8 | 16 | 32 | 64,
		"7": 1 | 4 | 32,
		"8": 1 | 2 | 4 | 8 | 16 | 32 | 64,
		"9": 1 | 2 | 4 | 8 | 32 | 64,
		"-": 8
	}
	var ghost_col = Color(led_color.r * 0.12, led_color.g * 0.12, led_color.b * 0.12, 1.0)
	
	for idx in range(text.length()):
		var ch = text[idx]
		var ox = pad + idx * char_w
		if ch == ":":
			_fill_rect(img, ox + 7, 10, 3, 3, led_color)
			_fill_rect(img, ox + 7, 21, 3, 3, led_color)
			continue
		if ch == " ":
			_fill_rect(img, ox + 7, 10, 3, 3, ghost_col)
			_fill_rect(img, ox + 7, 21, 3, 3, ghost_col)
			continue
		var mask = segs.get(ch, 0)
		_fill_rect(img, ox + 3, 5, 10, 2, led_color if (mask & 1) else ghost_col)   # top
		_fill_rect(img, ox + 1, 7, 2, 9, led_color if (mask & 2) else ghost_col)    # top-left
		_fill_rect(img, ox + 13, 7, 2, 9, led_color if (mask & 4) else ghost_col)   # top-right
		_fill_rect(img, ox + 3, 16, 10, 2, led_color if (mask & 8) else ghost_col)  # mid
		_fill_rect(img, ox + 1, 18, 2, 9, led_color if (mask & 16) else ghost_col)  # bot-left
		_fill_rect(img, ox + 13, 18, 2, 9, led_color if (mask & 32) else ghost_col) # bot-right
		_fill_rect(img, ox + 3, 27, 10, 2, led_color if (mask & 64) else ghost_col) # bot
	
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func make_stencil_plate_texture(line1: String, line2: String, bg_col: Color, fg_col: Color, border_col: Color = Color(0.28, 0.30, 0.28)) -> ImageTexture:
	var cache_key = "plate_" + line1 + "|" + line2 + "_" + bg_col.to_html(false) + "_" + fg_col.to_html(false)
	if _cache.has(cache_key):
		return _cache[cache_key]
	var w = 160
	var h = 64 if line2 != "" else 40
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(cache_key)
	
	for y in range(h):
		for x in range(w):
			var g = rng.randf_range(-0.025, 0.025)
			var is_border = (x < 2 or x >= w - 2 or y < 2 or y >= h - 2)
			var base = border_col if is_border else bg_col
			img.set_pixel(x, y, Color(clamp(base.r + g, 0.0, 1.0), clamp(base.g + g, 0.0, 1.0), clamp(base.b + g, 0.0, 1.0), 1.0))
	
	# Four corner rivets
	for rx in [5, w - 7]:
		for ry in [5, h - 7]:
			_fill_rect(img, rx, ry, 2, 2, border_col.lightened(0.22))
	
	if line2 == "":
		_draw_bitmap_text_centered(img, line1, h / 2 - 7, 2, fg_col)
	else:
		_draw_bitmap_text_centered(img, line1, 10, 2, fg_col)
		_draw_bitmap_text_centered(img, line2, 36, 2, fg_col.darkened(0.12))
	
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func make_document_prop_texture(symbol: String) -> ImageTexture:
	var cache_key = "doc_prop_" + symbol
	if _cache.has(cache_key):
		return _cache[cache_key]
	var w = 64
	var h = 80
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(cache_key) + 19
	img.fill(Color(0, 0, 0, 0))
	
	# Aged paper sheet with slightly worn edges
	for y in range(6, h - 4):
		for x in range(6, w - 6):
			var n = rng.randf_range(-0.03, 0.03)
			var stain = 0.06 if (x > 42 and y > 54) else 0.0
			img.set_pixel(x, y, Color(clamp(0.76 - stain + n, 0.4, 0.85), clamp(0.72 - stain + n, 0.35, 0.82), clamp(0.58 - stain + n, 0.25, 0.72), 1.0))
	
	# Masking tape strip at top center
	_fill_rect(img, 22, 2, 20, 8, Color(0.65, 0.60, 0.44, 0.88))
	# Red/dark header bar
	_fill_rect(img, 10, 13, 44, 4, Color(0.22, 0.12, 0.10, 1.0))
	# Simulated typed lines
	for ly in [22, 27, 32, 39, 44, 49, 56, 61]:
		var line_len = rng.randi_range(24, 42)
		_fill_rect(img, 11, ly, line_len, 2, Color(0.16, 0.15, 0.14, 0.88))
	
	# Small dark red ink stamp in bottom-right corner
	_fill_rect(img, 42, 62, 11, 9, Color(0.48, 0.10, 0.08, 0.82))
	
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func make_tally_marks_texture(symbol: String, count: int) -> ImageTexture:
	# Option C Visual Clue: ZERO cheesy text! Only a carved/smeared symbol + countable scratch/tally marks!
	var cache_key = "tally_" + symbol + "_" + str(count)
	if _cache.has(cache_key):
		return _cache[cache_key]
	var w = 192
	var h = 128
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(cache_key) + 707
	
	# Dark dried-blood / rust-iron tone (more realistic & unsettling than bright neon red!)
	var ink_col = Color(0.36, 0.04, 0.035, 0.94)
	var edge_col = Color(0.22, 0.025, 0.02, 0.55)
	
	# 1. Draw the Symbol scratched at top-center (CX = 96, CY = 32)
	var cx = 96
	var cy = 30
	if symbol == "◈":
		_draw_rough_line(img, cx, cy - 17, cx + 16, cy, 3, ink_col, rng)
		_draw_rough_line(img, cx + 16, cy, cx, cy + 17, 3, ink_col, rng)
		_draw_rough_line(img, cx, cy + 17, cx - 16, cy, 3, ink_col, rng)
		_draw_rough_line(img, cx - 16, cy, cx, cy - 17, 3, ink_col, rng)
		_fill_rect(img, cx - 2, cy - 2, 5, 5, ink_col)
	elif symbol == "✕":
		_draw_rough_line(img, cx - 15, cy - 15, cx + 15, cy + 15, 3, ink_col, rng)
		_draw_rough_line(img, cx + 15, cy - 15, cx - 15, cy + 15, 3, ink_col, rng)
	elif symbol == "☾":
		for a_i in range(28):
			var ang = deg_to_rad(55.0 + float(a_i) * 9.0)
			var px = int(cx + cos(ang) * 15.0)
			var py = int(cy + sin(ang) * 15.0)
			_fill_rect(img, px - 2, py - 2, 4, 4, ink_col)
	else: # ▲
		_draw_rough_line(img, cx, cy - 17, cx + 17, cy + 14, 3, ink_col, rng)
		_draw_rough_line(img, cx + 17, cy + 14, cx - 17, cy + 14, 3, ink_col, rng)
		_draw_rough_line(img, cx - 17, cy + 14, cx, cy - 17, 3, ink_col, rng)
	
	# Thin uneven divider scratch underneath symbol
	_draw_rough_line(img, 54, 54, 138, 56, 2, edge_col, rng)
	
	# 2. Draw countable tally scratches (for 0: draw stark crossed empty circle Ø!)
	if count <= 0:
		for a_i in range(36):
			var ang = float(a_i) / 36.0 * TAU
			var px = int(96 + cos(ang) * 18.0)
			var py = int(90 + sin(ang) * 18.0)
			_fill_rect(img, px - 2, py - 2, 4, 4, ink_col)
		_draw_rough_line(img, 74, 110, 118, 70, 3, ink_col, rng)
	else:
		# Group in 5s (classic prison-wall tally marks!) so 1..9 is crystal-clear to count under flickering light!
		var groups = 2 if count > 5 else 1
		var start_x = 46 if groups == 2 else 74
		var remaining = count
		for g_idx in range(groups):
			var gx = start_x + g_idx * 60
			var in_group = min(remaining, 5)
			var verticals = min(in_group, 4)
			for v_i in range(verticals):
				var vx = gx + v_i * 11
				var top_y = 66 + rng.randi_range(-3, 3)
				var bot_y = 108 + rng.randi_range(-4, 5)
				_draw_rough_line(img, vx + rng.randi_range(-1, 1), top_y, vx + rng.randi_range(-2, 2), bot_y, 3, ink_col, rng)
			if in_group == 5:
				# Diagonal 5th tally slash across the 4 vertical scratches!
				_draw_rough_line(img, gx - 5, 102, gx + 39, 71, 3, ink_col, rng)
			remaining -= in_group
	
	var tex = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

static func _fill_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	for y in range(ry, ry + rh):
		for x in range(rx, rx + rw):
			if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
				img.set_pixel(x, y, col)

static func _draw_rough_line(img: Image, x0: int, y0: int, x1: int, y1: int, thickness: int, col: Color, rng: RandomNumberGenerator) -> void:
	var steps = max(abs(x1 - x0), abs(y1 - y0))
	if steps <= 0:
		return
	for i in range(steps + 1):
		var t = float(i) / float(steps)
		var px = int(round(lerp(float(x0), float(x1), t))) + rng.randi_range(-1, 1)
		var py = int(round(lerp(float(y0), float(y1), t)))
		_fill_rect(img, px - thickness / 2, py - thickness / 2, thickness, thickness, col)

static func _draw_bitmap_text_centered(img: Image, text: String, start_y: int, scale: int, col: Color) -> void:
	var glyphs = {
		"0": ["111", "101", "101", "101", "111"],
		"1": ["010", "110", "010", "010", "111"],
		"2": ["111", "001", "111", "100", "111"],
		"3": ["111", "001", "111", "001", "111"],
		"4": ["101", "101", "111", "001", "001"],
		"5": ["111", "100", "111", "001", "111"],
		"6": ["111", "100", "111", "101", "111"],
		"7": ["111", "001", "001", "010", "010"],
		"8": ["111", "101", "111", "101", "111"],
		"9": ["111", "101", "111", "001", "111"],
		"A": ["010", "101", "111", "101", "101"],
		"B": ["110", "101", "110", "101", "110"],
		"C": ["011", "100", "100", "100", "011"],
		"D": ["110", "101", "101", "101", "110"],
		"E": ["111", "100", "110", "100", "111"],
		"F": ["111", "100", "110", "100", "100"],
		"G": ["011", "100", "101", "101", "011"],
		"H": ["101", "101", "111", "101", "101"],
		"I": ["111", "010", "010", "010", "111"],
		"L": ["100", "100", "100", "100", "111"],
		"M": ["101", "111", "111", "101", "101"],
		"N": ["111", "101", "101", "101", "101"],
		"O": ["010", "101", "101", "101", "010"],
		"P": ["110", "101", "110", "100", "100"],
		"R": ["110", "101", "110", "101", "101"],
		"S": ["011", "100", "010", "001", "110"],
		"T": ["111", "010", "010", "010", "010"],
		"U": ["101", "101", "101", "101", "111"],
		"V": ["101", "101", "101", "101", "010"],
		"º": ["110", "110", "000", "000", "000"],
		"-": ["000", "000", "111", "000", "000"],
		"↓": ["010", "010", "111", "010", "000"],
		"↑": ["010", "111", "010", "010", "000"],
		" ": ["000", "000", "000", "000", "000"]
	}
	var up = text.to_upper().replace("Á", "A").replace("Ã", "A").replace("Â", "A").replace("É", "E").replace("Ê", "E").replace("Í", "I").replace("Ó", "O").replace("Õ", "O").replace("Ú", "U").replace("Ç", "C")
	var step = 4 * scale
	var total_w = up.length() * step - scale
	var start_x = (img.get_width() - total_w) / 2
	for i in range(up.length()):
		var ch = up[i]
		var rows = glyphs.get(ch, glyphs[" "])
		for ry in range(5):
			for rx in range(3):
				if rows[ry][rx] == "1":
					_fill_rect(img, start_x + i * step + rx * scale, start_y + ry * scale, scale, scale, col)
