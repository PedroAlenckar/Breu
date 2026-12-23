extends Node3D
class_name BuildingActs

# Builds & manages the playable PS1 Prologue (Act 1: 10th-Floor Late-Night Office & Elevator Hall)
# and the playable Epilogue (Act 3: Ground Floor Lobby/Portaria & Rainy Night Street)!

# --- ACT 1 STATE (10th Floor Office + Hall at Y = 0.0, Z > 5.45) ---
var act1_root: Node3D
var office_keys_node: Node3D
var office_door_pivot: Node3D
var office_door_col: StaticBody3D
var office_door_open: bool = false
var office_door_target_angle: float = 0.0

var hall_lights: Array[OmniLight3D] = []
var office_lamp_light: OmniLight3D
var office_lamp_is_on: bool = true
var crt_screen_light: OmniLight3D
var hall_exit_sign_light: OmniLight3D
var elevator_indicator_mesh: MeshInstance3D
var wall_clock_mesh: MeshInstance3D
var wall_clock_colon_on: bool = true
var wall_clock_blink_timer: float = 0.0

var sfx_office_crt: AudioStreamPlayer3D
var sfx_office_rain: AudioStreamPlayer3D
var sfx_keys_pickup: AudioStreamPlayer
var sfx_switch_click: AudioStreamPlayer
var sfx_paper_rustle: AudioStreamPlayer
var sfx_elev_beep: AudioStreamPlayer3D
var sfx_elev_groan: AudioStreamPlayer3D
var sfx_blackout: AudioStreamPlayer
var sfx_office_door: AudioStreamPlayer3D

var has_picked_keys: bool = false
var has_triggered_blackout: bool = false
var is_blackout_sequence_running: bool = false

# --- ACT 3 STATE (Ground Floor Lobby & Rainy Street at Y = -48.0, Z > 2.5) ---
var act3_root: Node3D
var act3_base_y: float = -48.0
var street_door_pivot_l: Node3D
var street_door_pivot_r: Node3D
var street_door_col: StaticBody3D
var street_door_open: bool = false
var lobby_desk_lamp: OmniLight3D
var lobby_watcher_node: Node3D
var rain_streaks_root: Node3D
var lobby_radio_is_on: bool = true

var sfx_lobby_radio: AudioStreamPlayer3D
var sfx_open_street_rain: AudioStreamPlayer
var sfx_street_door_open: AudioStreamPlayer3D
var act3_street_entered: bool = false
var act3_ending_triggered: bool = false

signal act1_blackout_completed()
signal act3_street_escape_completed()
signal request_read_document(doc_title: String, doc_body: String)

func build_all(base_ground_y: float) -> void:
	act3_base_y = base_ground_y
	_build_act1_office_and_hall()
	_build_act3_lobby_and_street()

func reset_acts() -> void:
	# Reset Act 1 state for a fresh playthrough
	has_picked_keys = false
	has_triggered_blackout = false
	is_blackout_sequence_running = false
	office_door_open = false
	office_door_target_angle = 0.0
	if office_door_pivot:
		office_door_pivot.rotation.y = 0.0
	if office_door_col:
		office_door_col.process_mode = Node.PROCESS_MODE_INHERIT
	if office_keys_node:
		office_keys_node.visible = true
	if office_lamp_light:
		office_lamp_is_on = true
		office_lamp_light.visible = true
		office_lamp_light.light_energy = 1.25
	if crt_screen_light:
		crt_screen_light.visible = true
		crt_screen_light.light_energy = 0.45
	for l in hall_lights:
		l.visible = true
		l.light_energy = 1.35
	_set_led_mesh_texture(elevator_indicator_mesh, "10", Color(1.0, 0.36, 0.14), 2.2)
	_set_led_mesh_texture(wall_clock_mesh, "02:47", Color(1.0, 0.14, 0.10), 2.4)
	if sfx_office_crt and not sfx_office_crt.playing:
		sfx_office_crt.play()
	
	# Reset Act 3 state
	street_door_open = false
	act3_street_entered = false
	act3_ending_triggered = false
	lobby_radio_is_on = true
	if sfx_lobby_radio and not sfx_lobby_radio.playing:
		sfx_lobby_radio.play()
	if street_door_pivot_l:
		street_door_pivot_l.rotation.y = 0.0
	if street_door_pivot_r:
		street_door_pivot_r.rotation.y = 0.0
	if street_door_col:
		street_door_col.process_mode = Node.PROCESS_MODE_INHERIT
	if lobby_watcher_node:
		lobby_watcher_node.visible = false
	if sfx_open_street_rain:
		sfx_open_street_rain.volume_db = -42.0

func _process(delta: float) -> void:
	# Smooth office door animation
	if office_door_pivot:
		office_door_pivot.rotation.y = move_toward(office_door_pivot.rotation.y, office_door_target_angle, delta * deg_to_rad(155.0))
	if office_door_col:
		office_door_col.process_mode = Node.PROCESS_MODE_DISABLED if office_door_open else Node.PROCESS_MODE_INHERIT
	
	# Smooth Act 3 front glass double doors
	var target_street_ang = deg_to_rad(86.0) if street_door_open else 0.0
	if street_door_pivot_l:
		street_door_pivot_l.rotation.y = move_toward(street_door_pivot_l.rotation.y, -target_street_ang, delta * deg_to_rad(130.0))
	if street_door_pivot_r:
		street_door_pivot_r.rotation.y = move_toward(street_door_pivot_r.rotation.y, target_street_ang, delta * deg_to_rad(130.0))
	if street_door_col:
		street_door_col.process_mode = Node.PROCESS_MODE_DISABLED if street_door_open else Node.PROCESS_MODE_INHERIT
	
	# Blink the 7-segment digital wall clock colon once per second (stops when power goes out!)
	if wall_clock_mesh and not has_triggered_blackout:
		wall_clock_blink_timer += delta
		if wall_clock_blink_timer >= 0.9:
			wall_clock_blink_timer = 0.0
			wall_clock_colon_on = not wall_clock_colon_on
			_set_led_mesh_texture(wall_clock_mesh, "02:47" if wall_clock_colon_on else "02 47", Color(1.0, 0.14, 0.10), 2.4)
	
	# Flicker the empty lobby desk lamp eerily & animate falling PS1 street rain!
	var t_sec = Time.get_ticks_msec() * 0.001
	if lobby_desk_lamp:
		var flick = 1.05 if fmod(t_sec * 4.3, 1.0) > 0.10 else 0.35
		lobby_desk_lamp.light_energy = flick
	
	if rain_streaks_root:
		for child in rain_streaks_root.get_children():
			child.position.y -= delta * 13.5
			if child.position.y < 0.0:
				child.position.y = 6.5

func update_act3_player_tracking(player: PlayerController, delta: float) -> void:
	if not player:
		return
	var local_p = player.global_position - Vector3(0.0, act3_base_y, 0.0)
	var on_ground_level = abs(local_p.y) < 2.2
	
	# Open-air rain swells dramatically once you open the street doors and step outside!
	var target_rain_db = -42.0
	if on_ground_level and local_p.z > 12.2:
		target_rain_db = -1.5
		if not act3_street_entered:
			act3_street_entered = true
			# Reveal the eerie silent watcher standing inside the darkened lobby glass looking out at you!
			if lobby_watcher_node:
				lobby_watcher_node.visible = true
	elif on_ground_level and local_p.z > 5.0 and street_door_open:
		target_rain_db = -11.0
	elif on_ground_level and local_p.z > 3.0:
		target_rain_db = -22.0
	
	if sfx_open_street_rain:
		sfx_open_street_rain.volume_db = lerp(sfx_open_street_rain.volume_db, target_rain_db, delta * 3.2)
	
	# Trigger the unsettling relief ending once player walks out onto the rainy sidewalk past Z = 17.5
	if on_ground_level and local_p.z > 17.8 and not act3_ending_triggered:
		act3_ending_triggered = true
		act3_street_escape_completed.emit()

# =============================================================================
# INTERACTION HELPERS FOR MAIN.GD
# =============================================================================
func get_act1_or_act3_prompt(player: PlayerController) -> String:
	if not player:
		return ""
	var player_global_pos = player.global_position
	# Act 1 prompts (Y near 0.0, Z > 5.3) — requires actually looking at the object!
	if abs(player_global_pos.y) < 1.8 and player_global_pos.z > 5.2:
		if not has_picked_keys and office_keys_node and player.is_looking_at(office_keys_node.global_position, 2.0, 0.72):
			return "[E] Pegar Chaves e Crachá"
		if not has_triggered_blackout and player.is_looking_at(Vector3(5.95, 0.98, 10.90), 1.85, 0.76):
			return "[E] Desligar Abajur" if office_lamp_is_on else "[E] Ligar Abajur"
		if not has_triggered_blackout and player.is_looking_at(Vector3(5.85, 1.0, 11.70), 2.0, 0.74):
			return "[E] Ler Terminal CRT"
		if player.is_looking_at(Vector3(6.31, 1.05, 9.75), 2.35, 0.72):
			return "[E] Ler Recado no Armário"
		if player.is_looking_at(Vector3(2.4, 1.15, 11.35), 2.05, 0.62):
			if not has_picked_keys:
				return "Pegue suas chaves na mesa primeiro"
			return "[E] Fechar Porta" if office_door_open else "[E] Abrir Porta — Sala 1004"
		if player.is_looking_at(Vector3(-2.25, 1.25, 9.85), 2.35, 0.64):
			if has_triggered_blackout:
				return "Elevador sem energia — Use a Escada de Emergência"
			elif is_blackout_sequence_running:
				return "Chamando elevador..."
			return "[E] Chamar Elevador"
	
	# Act 3 prompts (Ground Floor Lobby & Front Glass Doors at Y = act3_base_y)
	var local_3 = player_global_pos - Vector3(0.0, act3_base_y, 0.0)
	if abs(local_3.y) < 1.8:
		if player.is_looking_at(Vector3(-2.45, act3_base_y + 1.08, 7.65), 2.35, 0.72):
			return "[E] Ler Livro de Ocorrências"
		if player.is_looking_at(Vector3(-2.42, act3_base_y + 1.15, 6.62), 2.15, 0.74):
			return "[E] Desligar Rádio" if lobby_radio_is_on else "[E] Ligar Rádio"
		if player.is_looking_at(Vector3(0.0, act3_base_y + 1.25, 12.5), 2.25, 0.60):
			return "[E] Sair para a Rua" if not street_door_open else ""
	
	return ""

func try_interact_act1_or_act3(player: PlayerController) -> bool:
	if not player:
		return false
	var player_global_pos = player.global_position
	# Act 1 interactions
	if abs(player_global_pos.y) < 1.8 and player_global_pos.z > 5.2:
		if not has_picked_keys and office_keys_node and player.is_looking_at(office_keys_node.global_position, 2.0, 0.72):
			has_picked_keys = true
			office_keys_node.visible = false
			if sfx_keys_pickup:
				sfx_keys_pickup.play()
			return true
		if not has_triggered_blackout and player.is_looking_at(Vector3(5.95, 0.98, 10.90), 1.85, 0.76):
			office_lamp_is_on = not office_lamp_is_on
			if office_lamp_light:
				office_lamp_light.visible = office_lamp_is_on
			if sfx_switch_click:
				sfx_switch_click.play()
			return true
		if not has_triggered_blackout and player.is_looking_at(Vector3(5.85, 1.0, 11.70), 2.0, 0.74):
			if sfx_switch_click:
				sfx_switch_click.play()
			request_read_document.emit(
				"TERMINAL 1004 — 02:47",
				"SISTEMA INTERNO — TORRE SUL\nSTATUS: BACKUP CONCLUÍDO\n\nAVISO DA ADMINISTRAÇÃO:\nEvite utilizar a escada de emergência após 00:00.\nA trava noturna da portaria é acionada automaticamente.\nEm caso de queda de energia, aguarde o vigia do turno."
			)
			return true
		if player.is_looking_at(Vector3(6.31, 1.05, 9.75), 2.35, 0.72):
			if sfx_paper_rustle:
				sfx_paper_rustle.play()
			request_read_document.emit(
				"MEMORANDO — MANUTENÇÃO",
				"PARA: PESSOAL DO 10º ANDAR\n\nO elevador voltou a apresentar falha de freio\nentre o 7º e o 4º andar durante a madrugada.\n\nCaso precise descer pela escada de emergência,\na porta do Térreo exige o código de 4 setores\n(◈  ✕  ☾  ▲) atualizado pela portaria."
			)
			return true
		if player.is_looking_at(Vector3(2.4, 1.15, 11.35), 2.05, 0.62):
			if not has_picked_keys:
				return true
			office_door_open = not office_door_open
			office_door_target_angle = deg_to_rad(-86.0) if office_door_open else 0.0
			if sfx_office_door:
				sfx_office_door.play()
			return true
		if player.is_looking_at(Vector3(-2.25, 1.25, 9.85), 2.35, 0.64):
			if not has_triggered_blackout and not is_blackout_sequence_running:
				_run_elevator_blackout_sequence()
			return true
	
	# Act 3 Lobby & Street Door interactions
	var local_3 = player_global_pos - Vector3(0.0, act3_base_y, 0.0)
	if abs(local_3.y) < 1.8:
		if player.is_looking_at(Vector3(-2.45, act3_base_y + 1.08, 7.65), 2.35, 0.72):
			if sfx_paper_rustle:
				sfx_paper_rustle.play()
			request_read_document.emit(
				"LIVRO DE OCORRÊNCIAS — PORTARIA",
				"TURNO NOTURNO — VIGIA DA PORTARIA\n\n01:14 — Sensor de presença do 6º andar acendendo sozinho.\n01:39 — Batidas na porta da escada. Ninguém no visor.\n01:52 — O elevador parou no 10º sem chamado.\n02:04 — Tranquei a portaria. Não vou subir lá de novo."
			)
			return true
		if player.is_looking_at(Vector3(-2.42, act3_base_y + 1.15, 6.62), 2.15, 0.74):
			lobby_radio_is_on = not lobby_radio_is_on
			if sfx_switch_click:
				sfx_switch_click.play()
			if sfx_lobby_radio:
				if lobby_radio_is_on:
					sfx_lobby_radio.play()
				else:
					sfx_lobby_radio.stop()
			return true
		if player.is_looking_at(Vector3(0.0, act3_base_y + 1.25, 12.5), 2.25, 0.60):
			if not street_door_open:
				street_door_open = true
				if sfx_street_door_open:
					sfx_street_door_open.play()
				return true
	
	return false

func _run_elevator_blackout_sequence() -> void:
	is_blackout_sequence_running = true
	if sfx_elev_beep:
		sfx_elev_beep.play()
	await get_tree().create_timer(0.55).timeout
	if sfx_elev_groan:
		sfx_elev_groan.play()
	
	# Lights flicker nervously before snapping out completely!
	for _i in range(4):
		for l in hall_lights:
			l.light_energy = 0.25
		await get_tree().create_timer(0.11).timeout
		for l in hall_lights:
			l.light_energy = 1.45
		await get_tree().create_timer(0.09).timeout
	
	# FULL BUILDING BLACKOUT!
	if sfx_blackout:
		sfx_blackout.play()
	for l in hall_lights:
		l.visible = false
		l.light_energy = 0.0
	if office_lamp_light:
		office_lamp_light.visible = false
	if crt_screen_light:
		crt_screen_light.visible = false
	if sfx_office_crt:
		sfx_office_crt.stop()
	_set_led_mesh_texture(elevator_indicator_mesh, "--", Color(0.45, 0.06, 0.05), 0.35)
	_set_led_mesh_texture(wall_clock_mesh, "02 47", Color(0.20, 0.03, 0.03), 0.0)
	
	has_triggered_blackout = true
	is_blackout_sequence_running = false
	act1_blackout_completed.emit()

# =============================================================================
# ACT 1 GEOMETRY: SALA 1004 (RETRO OFFICE) + HALL DO ELEVADOR (10º ANDAR)
# =============================================================================
func _build_act1_office_and_hall() -> void:
	act1_root = Node3D.new()
	add_child(act1_root)
	
	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_texture = ProceduralTextures.get_concrete_texture()
	wall_mat.albedo_color = Color(0.76, 0.75, 0.70)
	wall_mat.uv1_triplanar = true
	wall_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wall_mat.roughness = 0.92
	
	var carpet_mat = StandardMaterial3D.new()
	carpet_mat.albedo_texture = ProceduralTextures.get_carpet_texture()
	carpet_mat.uv1_triplanar = true
	carpet_mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	carpet_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	carpet_mat.roughness = 0.95
	
	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.26, 0.17, 0.10)
	wood_mat.roughness = 0.85
	
	var metal_mat = StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.24, 0.25, 0.27)
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.45
	
	# --- 1. HALL DO 10º ANDAR (X in [-2.4, +2.4], Z in [+5.45, +13.6], H = 2.8m) ---
	_add_box(act1_root, Vector3(4.9, 0.25, 8.3), Vector3(0.0, -0.125, 9.55), carpet_mat) # Floor
	_add_box(act1_root, Vector3(4.9, 0.20, 8.3), Vector3(0.0, 2.85, 9.55), wall_mat)    # Ceiling
	_add_box(act1_root, Vector3(0.2, 2.9, 8.3), Vector3(-2.4, 1.4, 9.55), wall_mat)     # Left Wall (Elevator side)
	_add_box(act1_root, Vector3(4.9, 2.9, 0.2), Vector3(0.0, 1.4, 13.65), wall_mat)     # Back Wall of Hall
	
	# Front Wall of Hall at Z = 5.45 with doorway opening to Floor 10 Antecâmara (X in [-0.55, +0.55])
	_add_box(act1_root, Vector3(1.85, 2.9, 0.2), Vector3(-1.475, 1.4, 5.45), wall_mat)
	_add_box(act1_root, Vector3(1.85, 2.9, 0.2), Vector3(1.475, 1.4, 5.45), wall_mat)
	_add_box(act1_root, Vector3(1.1, 0.8, 0.2), Vector3(0.0, 2.5, 5.45), wall_mat)
	
	# Glowing green "ESCADA DE EMERGÊNCIA" backlit sign box above the stairwell access door (stays lit during blackout!)
	_add_visual_box(act1_root, Vector3(0.96, 0.26, 0.08), Vector3(0.0, 2.28, 5.56), metal_mat)
	_add_plate_quad(act1_root, Vector2(0.90, 0.21), Vector3(0.0, 2.28, 5.605), 0.0,
		ProceduralTextures.make_metal_plate_bg_texture(Color(0.04, 0.24, 0.08), Color(0.18, 0.48, 0.22)), 1.1)
	ProceduralTextures.create_sign_label(act1_root, "ESCADA DE EMERGÊNCIA", Vector3(0.0, 2.28, 5.612), 0.0, 28, 0.0022, Color(0.75, 1.0, 0.78), true)
	
	hall_exit_sign_light = OmniLight3D.new()
	hall_exit_sign_light.position = Vector3(0.0, 2.15, 6.05)
	hall_exit_sign_light.light_color = Color(0.22, 0.95, 0.35)
	hall_exit_sign_light.light_energy = 0.55
	hall_exit_sign_light.omni_range = 4.6
	act1_root.add_child(hall_exit_sign_light)
	
	# Right Wall of Hall at X = +2.4 with doorway opening into Sala 1004 (Z in [10.8, 11.9], Y in [0, 2.1])
	_add_box(act1_root, Vector3(0.2, 2.9, 5.35), Vector3(2.4, 1.4, 8.125), wall_mat)  # Z 5.45..10.8
	_add_box(act1_root, Vector3(0.2, 2.9, 1.85), Vector3(2.4, 1.4, 12.825), wall_mat) # Z 11.9..13.75
	_add_box(act1_root, Vector3(0.2, 0.8, 1.15), Vector3(2.4, 2.5, 11.35), wall_mat)  # Lintel above door
	
	# Elevator on Left Wall (X = -2.28, Z = 9.4)
	_add_visual_box(act1_root, Vector3(0.08, 2.15, 1.45), Vector3(-2.28, 1.075, 9.4), metal_mat)
	_add_visual_box(act1_root, Vector3(0.10, 2.15, 0.04), Vector3(-2.26, 1.075, 9.4), StandardMaterial3D.new())
	
	# Elevator 7-Segment LED Floor Display inside metallic bezel
	_add_visual_box(act1_root, Vector3(0.07, 0.24, 0.36), Vector3(-2.27, 2.34, 9.4), metal_mat)
	elevator_indicator_mesh = _add_plate_quad(act1_root, Vector2(0.28, 0.17), Vector3(-2.23, 2.34, 9.4), PI * 0.5,
		ProceduralTextures.make_led_display_texture("10", Color(1.0, 0.36, 0.14)), 2.2)
	
	var elev_btn_box = _add_visual_box(act1_root, Vector3(0.06, 0.18, 0.12), Vector3(-2.28, 1.18, 10.35), metal_mat)
	sfx_elev_beep = AudioSynth.create_player_3d(elev_btn_box, AudioSynth.make_elevator_button_beep(), 5.0, 12.0, "Master", 0.0)
	sfx_elev_groan = AudioSynth.create_player_3d(elev_btn_box, AudioSynth.make_elevator_machinery(), 6.0, 16.0, "Muffled", 1.5)
	sfx_blackout = AudioSynth.create_player(act1_root, AudioSynth.make_power_blackout_clunk(), "Stairwell", 2.0)
	
	# Closed Neighbor Door (Sala 1002) with physical metal plaque + shaded industrial typography
	_add_visual_box(act1_root, Vector3(0.06, 2.1, 1.05), Vector3(2.28, 1.05, 7.6), wood_mat)
	_add_plate_quad(act1_root, Vector2(0.36, 0.12), Vector3(2.24, 1.65, 7.6), -PI * 0.5,
		ProceduralTextures.make_metal_plate_bg_texture(Color(0.09, 0.10, 0.11)), 0.0)
	ProceduralTextures.create_sign_label(act1_root, "SALA 1002", Vector3(2.232, 1.65, 7.6), -PI * 0.5, 24, 0.0022, Color(0.78, 0.76, 0.68), false)
	
	# Framed Torre Sul Commercial Poster & Missing Person flyer in the 10th-Floor Hall!
	_add_plate_quad(act1_root, Vector2(0.54, 0.80), Vector3(2.29, 1.48, 9.65), -PI * 0.5, ProceduralTextures.get_poster_normal_texture(), 0.0)
	_add_plate_quad(act1_root, Vector2(0.48, 0.72), Vector3(-2.29, 1.45, 7.15), PI * 0.5, ProceduralTextures.get_missing_poster_normal(), 0.0)
	
	# Hall Lights (Turn off completely during Blackout!)
	for hz in [7.2, 11.4]:
		var hl = OmniLight3D.new()
		hl.position = Vector3(0.0, 2.55, hz)
		hl.light_color = Color(0.92, 0.90, 0.80)
		hl.light_energy = 1.35
		hl.omni_range = 6.2
		act1_root.add_child(hl)
		hall_lights.append(hl)
	
	# --- 2. SALA 1004 — LATE-NIGHT OFFICE (X in [2.4, 7.2], Z in [9.2, 13.8]) ---
	_add_box(act1_root, Vector3(4.9, 0.25, 4.7), Vector3(4.8, -0.125, 11.5), carpet_mat) # Floor
	_add_box(act1_root, Vector3(4.9, 0.20, 4.7), Vector3(4.8, 2.85, 11.5), wall_mat)    # Ceiling
	_add_box(act1_root, Vector3(0.2, 2.9, 4.7), Vector3(7.2, 1.4, 11.5), wall_mat)      # Far Window Wall
	_add_box(act1_root, Vector3(4.9, 2.9, 0.2), Vector3(4.8, 1.4, 9.2), wall_mat)       # North Office Wall
	_add_box(act1_root, Vector3(4.9, 2.9, 0.2), Vector3(4.8, 1.4, 13.8), wall_mat)      # South Office Wall
	
	# Office Door (hinged at X = 2.4, Z = 10.8)
	office_door_pivot = Node3D.new()
	office_door_pivot.position = Vector3(2.4, 0.0, 10.8)
	act1_root.add_child(office_door_pivot)
	_add_visual_box(office_door_pivot, Vector3(0.08, 2.1, 1.1), Vector3(0.0, 1.05, 0.55), wood_mat)
	sfx_office_door = AudioSynth.create_player_3d(office_door_pivot, AudioSynth.make_door_creak_and_latch(), 5.0, 14.0, "Master", -1.0)
	
	office_door_col = StaticBody3D.new()
	office_door_col.position = Vector3(2.4, 1.05, 11.35)
	var odc = CollisionShape3D.new()
	var odb = BoxShape3D.new()
	odb.size = Vector3(0.14, 2.1, 1.1)
	odc.shape = odb
	office_door_col.add_child(odc)
	act1_root.add_child(office_door_col)
	
	# Office Desk + Glowing 90s CRT Monitor + Warm Desk Lamp + Collectible Keys!
	_add_box(act1_root, Vector3(0.85, 0.76, 1.65), Vector3(5.85, 0.38, 11.5), wood_mat)
	# CRT Monitor housing
	var beige_mat = StandardMaterial3D.new()
	beige_mat.albedo_color = Color(0.62, 0.60, 0.52)
	beige_mat.roughness = 0.85
	var crt_box = _add_visual_box(act1_root, Vector3(0.42, 0.38, 0.44), Vector3(6.0, 0.96, 11.65), beige_mat)
	# CRT Screen glowing green
	var scr = MeshInstance3D.new()
	var sq = QuadMesh.new()
	sq.size = Vector2(0.36, 0.28)
	scr.mesh = sq
	scr.position = Vector3(5.78, 0.97, 11.65)
	scr.rotation.y = -PI * 0.5
	var smat = StandardMaterial3D.new()
	smat.albedo_texture = ProceduralTextures.get_crt_screen_texture(false)
	smat.emission_enabled = true
	smat.emission_texture = ProceduralTextures.get_crt_screen_texture(false)
	smat.emission_energy_multiplier = 1.6
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	scr.material_override = smat
	act1_root.add_child(scr)
	
	crt_screen_light = OmniLight3D.new()
	crt_screen_light.position = Vector3(5.55, 1.0, 11.65)
	crt_screen_light.light_color = Color(0.35, 0.88, 0.48)
	crt_screen_light.light_energy = 0.45
	crt_screen_light.omni_range = 2.6
	act1_root.add_child(crt_screen_light)
	
	# Warm Desk Lamp
	_add_visual_box(act1_root, Vector3(0.14, 0.32, 0.14), Vector3(5.95, 0.92, 10.95), metal_mat)
	office_lamp_light = OmniLight3D.new()
	office_lamp_light.position = Vector3(5.45, 1.55, 11.25)
	office_lamp_light.light_color = Color(1.0, 0.80, 0.52)
	office_lamp_light.light_energy = 1.25
	office_lamp_light.omni_range = 5.8
	act1_root.add_child(office_lamp_light)
	
	# Collectible Keys & Badge sitting on the Desk (with classic PS1 glint!)
	office_keys_node = Node3D.new()
	office_keys_node.position = Vector3(5.62, 0.78, 11.12)
	act1_root.add_child(office_keys_node)
	var gold_mat = StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.88, 0.76, 0.25)
	gold_mat.metallic = 0.85
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(0.55, 0.45, 0.12)
	gold_mat.emission_energy_multiplier = 0.65
	_add_visual_box(office_keys_node, Vector3(0.10, 0.02, 0.14), Vector3(0.0, 0.01, 0.0), gold_mat)
	_add_visual_box(office_keys_node, Vector3(0.04, 0.02, 0.12), Vector3(0.08, 0.01, 0.05), metal_mat)
	ProceduralTextures.create_ps1_glint_node(office_keys_node, Vector3(0.02, 0.11, 0.02), 0.12)
	sfx_keys_pickup = AudioSynth.create_player(act1_root, AudioSynth.make_keys_jingle(), "Master", -1.0)
	sfx_switch_click = AudioSynth.create_player(act1_root, AudioSynth.make_light_switch_click(), "Master", -2.0)
	sfx_paper_rustle = AudioSynth.create_player(act1_root, AudioSynth.make_paper_rustle(), "Master", -1.0)
	
	# Retro Keyboard, Coffee Mug & Office Chair for lived-in 90s detail
	_add_visual_box(act1_root, Vector3(0.16, 0.03, 0.42), Vector3(5.60, 0.775, 11.65), beige_mat)
	_add_visual_box(act1_root, Vector3(0.45, 0.08, 0.45), Vector3(5.05, 0.44, 11.65), metal_mat)
	_add_visual_box(act1_root, Vector3(0.08, 0.52, 0.44), Vector3(4.84, 0.72, 11.65), metal_mat)
	_add_visual_box(act1_root, Vector3(0.08, 0.42, 0.08), Vector3(5.05, 0.21, 11.65), metal_mat)
	
	# Filing cabinet + Taped Maintenance Memo (Interactive with classic PS1 glint!)
	_add_box(act1_root, Vector3(0.55, 1.35, 0.58), Vector3(6.6, 0.675, 9.75), metal_mat)
	_add_plate_quad(act1_root, Vector2(0.28, 0.36), Vector3(6.31, 1.05, 9.75), -PI * 0.5,
		ProceduralTextures.make_document_prop_texture("◈"), 0.22)
	ProceduralTextures.create_ps1_glint_node(act1_root, Vector3(6.24, 1.12, 9.75), 0.11)
	
	# Physical 3D Digital Wall Clock Housing + Glowing 7-Segment LED Display (02:47)
	var clock_case_mat = StandardMaterial3D.new()
	clock_case_mat.albedo_color = Color(0.07, 0.07, 0.08)
	clock_case_mat.roughness = 0.55
	_add_visual_box(act1_root, Vector3(0.56, 0.24, 0.08), Vector3(4.8, 2.05, 9.33), clock_case_mat)
	wall_clock_mesh = _add_plate_quad(act1_root, Vector2(0.48, 0.17), Vector3(4.8, 2.05, 9.375), 0.0,
		ProceduralTextures.make_led_display_texture("02:47", Color(1.0, 0.14, 0.10)), 2.4)
	
	# Dark Rainy Office Window on X = 7.08 + Cool Bluish Rain Night Spill Light (fixes flat brown look!)
	var win_mat = StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.04, 0.07, 0.12)
	win_mat.roughness = 0.12
	win_mat.metallic = 0.8
	var off_win = _add_visual_box(act1_root, Vector3(0.06, 1.35, 2.1), Vector3(7.08, 1.48, 11.5), win_mat)
	var win_night_light = OmniLight3D.new()
	win_night_light.position = Vector3(6.55, 1.55, 11.5)
	win_night_light.light_color = Color(0.32, 0.48, 0.78)
	win_night_light.light_energy = 0.62
	win_night_light.omni_range = 5.4
	act1_root.add_child(win_night_light)
	
	sfx_office_crt = AudioSynth.create_player_3d(crt_box, AudioSynth.make_office_crt_hum(), 2.5, 6.5, "Master", -5.0)
	sfx_office_crt.play()
	sfx_office_rain = AudioSynth.create_player_3d(off_win, AudioSynth.make_night_rain_window(), 2.6, 7.5, "Muffled", -15.0)
	sfx_office_rain.play()

# =============================================================================
# ACT 3 GEOMETRY: PORTARIA / LOBBY DO TÉRREO + RUA CHUVOSA (Y = -48.0, Z > 2.5)
# =============================================================================
func _build_act3_lobby_and_street() -> void:
	act3_root = Node3D.new()
	act3_root.position = Vector3(0.0, act3_base_y, 0.0)
	add_child(act3_root)
	
	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_texture = ProceduralTextures.get_concrete_texture()
	wall_mat.uv1_triplanar = true
	wall_mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wall_mat.roughness = 0.92
	
	var tile_mat = StandardMaterial3D.new()
	tile_mat.albedo_texture = ProceduralTextures.get_lobby_tile_texture()
	tile_mat.uv1_triplanar = true
	tile_mat.uv1_scale = Vector3(0.75, 0.75, 0.75)
	tile_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	tile_mat.roughness = 0.35
	
	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.24, 0.15, 0.09)
	wood_mat.roughness = 0.82
	
	var metal_mat = StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.20, 0.22, 0.24)
	metal_mat.metallic = 0.7
	metal_mat.roughness = 0.4
	
	var glass_mat = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.18, 0.22, 0.28)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.15
	
	# --- 1. PORTARIA / LOBBY (X in [-4.4, +4.4], Z in [+2.5, +12.5], H = 3.3m) ---
	_add_box(act3_root, Vector3(9.0, 0.25, 10.2), Vector3(0.0, -0.125, 7.5), tile_mat) # Checkered Lobby Floor
	_add_box(act3_root, Vector3(9.0, 0.25, 10.2), Vector3(0.0, 3.35, 7.5), wall_mat)   # Lobby Ceiling
	_add_box(act3_root, Vector3(0.25, 3.4, 10.2), Vector3(-4.4, 1.65, 7.5), wall_mat)  # Left Wall
	_add_box(act3_root, Vector3(0.25, 3.4, 10.2), Vector3(4.4, 1.65, 7.5), wall_mat)   # Right Wall
	# Back Lobby Side Walls connecting to stairwell front wall (X in [-4.4..-2.3] and [2.3..4.4] at Z = 2.5)
	_add_box(act3_root, Vector3(2.2, 3.4, 0.25), Vector3(-3.3, 1.65, 2.5), wall_mat)
	_add_box(act3_root, Vector3(2.2, 3.4, 0.25), Vector3(3.3, 1.65, 2.5), wall_mat)
	
	# Balcão da Portaria (Empty Security Desk on Left: X = -2.6, Z = 7.0) with riveted metal plaque
	_add_box(act3_root, Vector3(1.1, 1.05, 2.8), Vector3(-2.6, 0.525, 7.0), wood_mat)
	_add_plate_quad(act3_root, Vector2(0.88, 0.24), Vector3(-2.03, 0.72, 7.0), PI * 0.5,
		ProceduralTextures.make_metal_plate_bg_texture(Color(0.08, 0.09, 0.10), Color(0.45, 0.38, 0.24)), 0.0)
	ProceduralTextures.create_sign_label(act3_root, "PORTARIA", Vector3(-2.022, 0.72, 7.0), PI * 0.5, 34, 0.0032, Color(0.86, 0.80, 0.62), false)
	
	# Interactive Security Logbook (Livro de Ocorrências) resting on the Portaria Desk with subtle warm catchlight!
	var book_mat = StandardMaterial3D.new()
	book_mat.albedo_color = Color(0.76, 0.72, 0.58)
	book_mat.emission_enabled = true
	book_mat.emission = Color(0.32, 0.28, 0.18)
	book_mat.emission_energy_multiplier = 0.28
	book_mat.roughness = 0.85
	_add_visual_box(act3_root, Vector3(0.30, 0.04, 0.38), Vector3(-2.45, 1.07, 7.65), book_mat)
	ProceduralTextures.create_ps1_glint_node(act3_root, Vector3(-2.42, 1.19, 7.65), 0.12)
	
	# Physical AM Radio with metal antenna on the Portaria Desk (Interactive toggle!)
	_add_visual_box(act3_root, Vector3(0.14, 0.16, 0.26), Vector3(-2.42, 1.13, 6.62), metal_mat)
	_add_visual_box(act3_root, Vector3(0.015, 0.34, 0.015), Vector3(-2.46, 1.34, 6.55), metal_mat)
	
	# Cool bluish rainy night light spilling inside from the glass front doors for rich PS1 contrast!
	var lobby_rain_spill = OmniLight3D.new()
	lobby_rain_spill.position = Vector3(0.0, 2.2, 11.4)
	lobby_rain_spill.light_color = Color(0.36, 0.52, 0.80)
	lobby_rain_spill.light_energy = 0.78
	lobby_rain_spill.omni_range = 7.8
	act3_root.add_child(lobby_rain_spill)
	
	# Knocked-over security chair behind the desk
	var fallen_chair = _add_visual_box(act3_root, Vector3(0.45, 0.48, 0.45), Vector3(-3.55, 0.24, 6.8), metal_mat)
	fallen_chair.rotation = Vector3(deg_to_rad(78.0), deg_to_rad(25.0), deg_to_rad(18.0))
	
	# Static CRT Security Monitor + Flickering Warm Desk Lamp + Radio Static on Security Desk
	var sec_crt = _add_visual_box(act3_root, Vector3(0.36, 0.34, 0.38), Vector3(-2.65, 1.22, 6.2), metal_mat)
	var sscr = MeshInstance3D.new()
	var ssq = QuadMesh.new()
	ssq.size = Vector2(0.30, 0.24)
	sscr.mesh = ssq
	sscr.position = Vector3(-2.46, 1.23, 6.2)
	sscr.rotation.y = PI * 0.5
	var ssmat = StandardMaterial3D.new()
	ssmat.albedo_texture = ProceduralTextures.get_crt_screen_texture(true)
	ssmat.emission_enabled = true
	ssmat.emission_texture = ProceduralTextures.get_crt_screen_texture(true)
	ssmat.emission_energy_multiplier = 1.3
	ssmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sscr.material_override = ssmat
	act3_root.add_child(sscr)
	
	lobby_desk_lamp = OmniLight3D.new()
	lobby_desk_lamp.position = Vector3(-2.15, 1.75, 7.55)
	lobby_desk_lamp.light_color = Color(1.0, 0.78, 0.46)
	lobby_desk_lamp.light_energy = 1.05
	lobby_desk_lamp.omni_range = 7.8
	act3_root.add_child(lobby_desk_lamp)
	
	# Soft dim entrance light just beyond the Térreo fire door so the checkered lobby invites you in
	var lobby_entry_light = OmniLight3D.new()
	lobby_entry_light.position = Vector3(0.0, 2.85, 4.4)
	lobby_entry_light.light_color = Color(0.68, 0.80, 0.76)
	lobby_entry_light.light_energy = 0.42
	lobby_entry_light.omni_range = 6.2
	act3_root.add_child(lobby_entry_light)
	
	sfx_lobby_radio = AudioSynth.create_player_3d(sec_crt, AudioSynth.make_radio_static(), 3.0, 9.5, "Stairwell", -3.5)
	sfx_lobby_radio.play()
	
	# Mailboxes & Waiting Bench on the Right Lobby Wall
	_add_box(act3_root, Vector3(0.32, 1.25, 2.2), Vector3(4.15, 1.35, 6.2), metal_mat)
	_add_box(act3_root, Vector3(0.55, 0.45, 2.1), Vector3(3.85, 0.225, 9.2), wood_mat)
	
	# Front Storefront Glass Wall at Z = +12.5 with Double Glass Exit Doors (X in [-0.85, +0.85])
	_add_box(act3_root, Vector3(3.55, 3.3, 0.14), Vector3(-2.625, 1.65, 12.5), glass_mat)
	_add_box(act3_root, Vector3(3.55, 3.3, 0.14), Vector3(2.625, 1.65, 12.5), glass_mat)
	_add_box(act3_root, Vector3(1.75, 1.0, 0.18), Vector3(0.0, 2.8, 12.5), metal_mat)
	
	# Hinged Double Glass Exit Doors
	street_door_pivot_l = Node3D.new()
	street_door_pivot_l.position = Vector3(-0.85, 0.0, 12.5)
	act3_root.add_child(street_door_pivot_l)
	_add_visual_box(street_door_pivot_l, Vector3(0.84, 2.28, 0.06), Vector3(0.42, 1.14, 0.0), glass_mat)
	_add_visual_box(street_door_pivot_l, Vector3(0.06, 0.55, 0.12), Vector3(0.76, 1.05, 0.0), metal_mat)
	
	street_door_pivot_r = Node3D.new()
	street_door_pivot_r.position = Vector3(0.85, 0.0, 12.5)
	act3_root.add_child(street_door_pivot_r)
	_add_visual_box(street_door_pivot_r, Vector3(0.84, 2.28, 0.06), Vector3(-0.42, 1.14, 0.0), glass_mat)
	_add_visual_box(street_door_pivot_r, Vector3(0.06, 0.55, 0.12), Vector3(-0.76, 1.05, 0.0), metal_mat)
	
	sfx_street_door_open = AudioSynth.create_player_3d(street_door_pivot_l, AudioSynth.make_door_creak_and_latch(), 6.0, 16.0, "Master", 0.5)
	
	street_door_col = StaticBody3D.new()
	street_door_col.position = Vector3(0.0, 1.15, 12.5)
	var sdc = CollisionShape3D.new()
	var sdb = BoxShape3D.new()
	sdb.size = Vector3(1.75, 2.3, 0.16)
	sdc.shape = sdb
	street_door_col.add_child(sdc)
	act3_root.add_child(street_door_col)
	
	# Unsettling Watcher standing inside the darkened lobby watching you once you step onto the rainy street!
	lobby_watcher_node = Node3D.new()
	lobby_watcher_node.position = Vector3(-1.35, 0.0, 11.45)
	lobby_watcher_node.scale = Vector3(1.0, 1.16, 1.0)
	lobby_watcher_node.visible = false
	act3_root.add_child(lobby_watcher_node)
	var dark_mat = StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.01, 0.01, 0.012)
	var lw_parts = StairwellSegment.build_articulated_dark_figure(lobby_watcher_node, dark_mat)
	var lw_face = MeshInstance3D.new()
	var lwf_q = QuadMesh.new()
	lwf_q.size = Vector2(0.28, 0.35)
	lw_face.mesh = lwf_q
	lw_face.position = Vector3(0.0, 0.0, 0.135)
	var fmat = StandardMaterial3D.new()
	fmat.albedo_texture = ProceduralTextures.get_peeking_face_texture()
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lw_face.material_override = fmat
	lw_parts["head"].add_child(lw_face)
	
	# --- 2. RUA CHUVOSA / CALÇADA EXTERNA (Z in [+12.5, +25.0]) ---
	var wet_asphalt_mat = StandardMaterial3D.new()
	wet_asphalt_mat.albedo_texture = ProceduralTextures.get_concrete_texture()
	wet_asphalt_mat.albedo_color = Color(0.18, 0.20, 0.24)
	wet_asphalt_mat.uv1_triplanar = true
	wet_asphalt_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	wet_asphalt_mat.roughness = 0.16 # Wet rain reflection!
	wet_asphalt_mat.metallic = 0.35
	wet_asphalt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	
	_add_box(act3_root, Vector3(24.0, 0.25, 14.0), Vector3(0.0, -0.15, 19.5), wet_asphalt_mat)
	# Invisible fog boundary walls so player stays on the wet street
	_add_invisible_wall(act3_root, Vector3(24.0, 4.0, 0.4), Vector3(0.0, 2.0, 24.5))
	_add_invisible_wall(act3_root, Vector3(0.4, 4.0, 14.0), Vector3(-9.5, 2.0, 18.5))
	_add_invisible_wall(act3_root, Vector3(0.4, 4.0, 14.0), Vector3(9.5, 2.0, 18.5))
	
	# Tall Dark Building Facade rising above the lobby into the foggy night (with ONE red glowing window high up!)
	_add_visual_box(act3_root, Vector3(11.0, 18.0, 0.6), Vector3(0.0, 12.2, 12.2), wall_mat)
	var eerie_win = MeshInstance3D.new()
	var ew_box = BoxMesh.new()
	ew_box.size = Vector3(1.1, 1.35, 0.12)
	eerie_win.mesh = ew_box
	eerie_win.position = Vector3(1.8, 9.8, 12.52)
	var ew_mat = StandardMaterial3D.new()
	ew_mat.albedo_color = Color(0.95, 0.12, 0.08)
	ew_mat.emission_enabled = true
	ew_mat.emission = Color(0.95, 0.08, 0.05)
	ew_mat.emission_energy_multiplier = 2.6
	eerie_win.material_override = ew_mat
	act3_root.add_child(eerie_win)
	
	# Nostalgic Warm-Orange PS1 Streetlamp on the Sidewalk!
	_add_visual_box(act3_root, Vector3(0.14, 5.2, 0.14), Vector3(3.4, 2.6, 17.4), metal_mat)
	_add_visual_box(act3_root, Vector3(0.95, 0.10, 0.14), Vector3(2.95, 5.15, 17.4), metal_mat)
	var lamp_bulb = _add_visual_box(act3_root, Vector3(0.32, 0.12, 0.20), Vector3(2.55, 5.05, 17.4), StandardMaterial3D.new())
	var lb_mat = StandardMaterial3D.new()
	lb_mat.albedo_color = Color(1.0, 0.65, 0.25)
	lb_mat.emission_enabled = true
	lb_mat.emission = Color(1.0, 0.62, 0.22)
	lb_mat.emission_energy_multiplier = 4.0
	lamp_bulb.material_override = lb_mat
	
	var street_light = OmniLight3D.new()
	street_light.position = Vector3(2.55, 4.75, 17.4)
	street_light.light_color = Color(1.0, 0.64, 0.28)
	street_light.light_energy = 3.2
	street_light.omni_range = 13.5
	act3_root.add_child(street_light)
	
	# Falling PS1 Rain Streaks outside the Lobby!
	rain_streaks_root = Node3D.new()
	act3_root.add_child(rain_streaks_root)
	var rain_mat = StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.75, 0.82, 0.90, 0.35)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rain_mesh = BoxMesh.new()
	rain_mesh.size = Vector3(0.015, 0.65, 0.015)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242
	for _r in range(55):
		var drop = MeshInstance3D.new()
		drop.mesh = rain_mesh
		drop.material_override = rain_mat
		drop.position = Vector3(rng.randf_range(-5.5, 5.5), rng.randf_range(0.0, 6.5), rng.randf_range(13.0, 22.5))
		rain_streaks_root.add_child(drop)
	
	# Crisp Open-Air Street Rain Audio (fades in smoothly when stepping outside!)
	sfx_open_street_rain = AudioSynth.create_player(act3_root, AudioSynth.make_open_street_rain(), "Master", -42.0)
	sfx_open_street_rain.play()

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var sb = StaticBody3D.new()
	sb.position = pos
	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = sz
	col.shape = box
	sb.add_child(col)
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	parent.add_child(sb)

func _add_visual_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.position = pos
	var bm = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_invisible_wall(parent: Node3D, sz: Vector3, pos: Vector3) -> void:
	var sb = StaticBody3D.new()
	sb.position = pos
	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = sz
	col.shape = box
	sb.add_child(col)
	parent.add_child(sb)

func _add_plate_quad(parent: Node3D, sz: Vector2, pos: Vector3, rot_y: float, tex: Texture2D, emission_energy: float) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = sz
	mi.mesh = q
	mi.position = pos
	mi.rotation.y = rot_y
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.85
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission_texture = tex
		mat.emission_energy_multiplier = emission_energy
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _set_led_mesh_texture(mesh_node: MeshInstance3D, txt: String, col: Color, emission_energy: float) -> void:
	if not mesh_node:
		return
	var tex = ProceduralTextures.make_led_display_texture(txt, col)
	var mat = mesh_node.material_override as StandardMaterial3D
	if mat:
		mat.albedo_texture = tex
		mat.emission_texture = tex
		mat.emission_energy_multiplier = emission_energy
