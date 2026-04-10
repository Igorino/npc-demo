extends Node2D

var main: Node = null

func _ready():
	await get_tree().process_frame
	main = get_parent().get_parent()

func _process(_delta):
	queue_redraw()

func _draw():
	if main == null or main.npcs.is_empty():
		return

	var font = ThemeDB.fallback_font
	var x = 0.0
	var y = 10.0
	var w = 360.0

	# Título
	draw_string(font, Vector2(x+4, y+14), "PAINEL EXPLICATIVO — FSM", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6,0.7,0.9))
	y += 28
	_line(x, y, w)
	y += 10

	# Controles
	draw_string(font, Vector2(x+4, y+12), "WASD: mover   E: pegar item   R: reiniciar", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5,0.6,0.7))
	y += 24
	_line(x, y, w)
	y += 10

	# Painel de cada NPC
	for npc in main.npcs:
		y = _draw_npc(npc, x, y, w, font)
		y += 6

	_line(x, y, w)
	y += 10

	# Log
	draw_string(font, Vector2(x+4, y+12), "LOG DE EVENTOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5,0.6,0.7))
	y += 18
	for line in main.event_log:
		draw_string(font, Vector2(x+4, y+12), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7,0.9,0.7))
		y += 14

func _draw_npc(npc, x, y, w, font) -> float:
	# Fundo
	var bg = Color(0.1, 0.12, 0.14)
	match npc.current_state:
		1: bg = Color(0.18,0.16,0.07)
		2: bg = Color(0.20,0.12,0.05)
		3: bg = Color(0.20,0.07,0.07)
	draw_rect(Rect2(x, y, w, 118), bg)
	draw_rect(Rect2(x, y, w, 118), Color(0.25,0.25,0.3), false, 1)

	var fy = y + 15
	# Nome e estado
	draw_string(font, Vector2(x+8, fy), "NPC %s  —  %s" % [npc.npc_id, npc.get_state_name()], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, npc.npc_color)
	fy += 18

	# Barra de suspeita
	draw_string(font, Vector2(x+8, fy), "Suspeita:", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7,0.7,0.7))
	fy += 13
	var bw = w - 60
	draw_rect(Rect2(x+8, fy, bw, 9), Color(0.2,0.2,0.2))
	draw_rect(Rect2(x+8, fy, bw * npc.suspicion_level, 9), _sus_color(npc.suspicion_level))
	draw_string(font, Vector2(x+8+bw+4, fy+9), "%.0f%%" % (npc.suspicion_level*100), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	fy += 16

	# Flags
	var flags = [
		["✓" if npc.saw_player_in_restricted else "✗", "viu jogador na área restrita"],
		["✓" if npc.knows_item_missing else "✗", "sabe que item sumiu"],
		["✓" if npc.received_alert_from != "" else "✗",
			"alerta de NPC %s" % npc.received_alert_from if npc.received_alert_from != "" else "sem alertas recebidos"],
	]
	for f in flags:
		var col = Color(0.4,0.9,0.5) if f[0] == "✓" else Color(0.5,0.5,0.55)
		draw_string(font, Vector2(x+8, fy), "%s %s" % [f[0], f[1]], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		fy += 13

	return y + 118

func _sus_color(v: float) -> Color:
	if v < 0.4: return Color(0.2,0.7,0.3)
	if v < 0.7: return Color(0.9,0.7,0.1)
	return Color(0.9,0.2,0.2)

func _line(x, y, w):
	draw_line(Vector2(x,y), Vector2(x+w,y), Color(0.22,0.22,0.27), 1)
