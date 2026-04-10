extends Node2D

# ─────────────────────────────────────────────
# CONFIGURAÇÃO DO MUNDO
# ─────────────────────────────────────────────
const WORLD_W = 900
const WORLD_H = 600
const RESTRICTED_RECT = Rect2(560, 60, 260, 220)

# ─────────────────────────────────────────────
# REFERÊNCIAS
# ─────────────────────────────────────────────
var player: Node2D
var npcs: Array = []
var item_node: ColorRect
var item_label: Label
var event_log: Array = []
var item_present: bool = true

# Scripts dos algoritmos — troque aqui para mudar todos os NPCs
const NPC_SCRIPT = preload("res://npc/npc_fsm.gd")

func _ready():
	get_window().size = Vector2i(1280, 600)
	_build_world()
	_build_player()
	_build_npcs()
	_build_hud()
	_set_main_scene()
	log_event("Sistema iniciado. NPCs patrulhando...")

# ─────────────────────────────────────────────
# CONSTRUÇÃO DO MUNDO
# ─────────────────────────────────────────────
func _build_world():
	# Fundo
	var bg = ColorRect.new()
	bg.size = Vector2(WORLD_W, WORLD_H)
	bg.color = Color(0.12, 0.13, 0.15)
	add_child(bg)

	# Área restrita
	var ra = ColorRect.new()
	ra.position = RESTRICTED_RECT.position
	ra.size = RESTRICTED_RECT.size
	ra.color = Color(0.5, 0.1, 0.1, 0.35)
	add_child(ra)

	var ra_label = Label.new()
	ra_label.text = "[ ÁREA RESTRITA ]"
	ra_label.position = RESTRICTED_RECT.position + Vector2(4, 4)
	ra_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	add_child(ra_label)

	# Item (quadrado amarelo)
	item_node = ColorRect.new()
	item_node.position = Vector2(680, 150)
	item_node.size = Vector2(24, 24)
	item_node.color = Color(1.0, 0.85, 0.1)
	add_child(item_node)

	item_label = Label.new()
	item_label.text = "item"
	item_label.position = Vector2(678, 176)
	item_label.add_theme_color_override("font_color", Color(1, 0.85, 0.1))
	add_child(item_label)

	# Bordas
	for border in [
		Rect2(0, 0, WORLD_W, 6),
		Rect2(0, WORLD_H-6, WORLD_W, 6),
		Rect2(0, 0, 6, WORLD_H),
		Rect2(WORLD_W-6, 0, 6, WORLD_H)
	]:
		var wall = ColorRect.new()
		wall.position = border.position
		wall.size = border.size
		wall.color = Color(0.3, 0.3, 0.35)
		add_child(wall)

func _build_player():
	player = Node2D.new()
	player.position = Vector2(150, 300)
	player.set_script(preload("res://player.gd"))

	var body = ColorRect.new()
	body.size = Vector2(24, 24)
	body.position = Vector2(-12, -12)
	body.color = Color(0.2, 0.6, 1.0)
	player.add_child(body)

	var lbl = Label.new()
	lbl.text = "VOCÊ"
	lbl.position = Vector2(-16, -30)
	lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	player.add_child(lbl)

	add_child(player)

func _build_npcs():
	var configs = [
		{"id": "A", "pos": Vector2(200, 140), "color": Color(0.2, 0.8, 0.4)},
		{"id": "B", "pos": Vector2(420, 440), "color": Color(0.9, 0.6, 0.1)},
		{"id": "C", "pos": Vector2(180, 470), "color": Color(0.8, 0.3, 0.8)},
	]
	for cfg in configs:
		var npc = Node2D.new()
		npc.position = cfg["pos"]
		npc.set_script(NPC_SCRIPT)
		npc.npc_id = cfg["id"]
		npc.npc_color = cfg["color"]

		var body = ColorRect.new()
		body.name = "Body"
		body.size = Vector2(24, 24)
		body.position = Vector2(-12, -12)
		body.color = cfg["color"]
		npc.add_child(body)

		var lbl = Label.new()
		lbl.name = "Label"
		lbl.text = "NPC " + cfg["id"]
		lbl.position = Vector2(-20, -30)
		lbl.add_theme_color_override("font_color", cfg["color"])
		npc.add_child(lbl)

		add_child(npc)
		npcs.append(npc)

func _build_hud():
	var canvas = CanvasLayer.new()
	add_child(canvas)

	var panel = ColorRect.new()
	panel.position = Vector2(905, 0)
	panel.size = Vector2(375, 600)
	panel.color = Color(0.08, 0.09, 0.11)
	canvas.add_child(panel)

	var hud = Node2D.new()
	hud.set_script(preload("res://hud/hud.gd"))
	hud.position = Vector2(910, 0)
	canvas.add_child(hud)

func _set_main_scene():
	# Injeta referência do main em cada NPC
	for npc in npcs:
		npc.main = self

# ─────────────────────────────────────────────
# LÓGICA DO MUNDO
# ─────────────────────────────────────────────
func player_in_restricted_area() -> bool:
	return RESTRICTED_RECT.has_point(player.position)

func take_item():
	if item_present and player_in_restricted_area():
		item_present = false
		item_node.visible = false
		item_label.visible = false
		log_event("⚠ Item desapareceu!")
		for npc in npcs:
			npc.notify_item_missing()

func log_event(text: String):
	var t = "%.1fs" % (Time.get_ticks_msec() * 0.001)
	event_log.append("[%s] %s" % [t, text])
	if event_log.size() > 7:
		event_log.pop_front()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_E:
			take_item()
		if event.keycode == KEY_R:
			_reset()

func _reset():
	item_present = true
	item_node.visible = true
	item_label.visible = true
	for npc in npcs:
		npc.reset()
	event_log.clear()
	log_event("Reiniciado.")
