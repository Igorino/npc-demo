extends Node2D

# ─────────────────────────────────────────────
# CONFIGURAÇÃO — injetada pelo main
# ─────────────────────────────────────────────
var npc_id: String = "?"
var npc_color: Color = Color.WHITE
var main: Node = null

# ─────────────────────────────────────────────
# CÉREBRO — troque aqui para mudar o algoritmo
# ─────────────────────────────────────────────
var brain: Node = null

# ─────────────────────────────────────────────
# MOVIMENTO
# ─────────────────────────────────────────────
var patrol_points: Array = []
var patrol_index: int = 0
var facing_angle: float = 0.0
const PATROL_SPEED = 60.0
const VISION_RADIUS = 180.0
const CONE_HALF_ANGLE = PI / 4.0

func _ready():
	match npc_id:
		"A": patrol_points = [Vector2(200,140),Vector2(400,140),Vector2(400,280),Vector2(200,280)]
		"B": patrol_points = [Vector2(420,440),Vector2(640,440),Vector2(640,340),Vector2(420,340)]
		"C": patrol_points = [Vector2(180,470),Vector2(440,470),Vector2(440,530),Vector2(180,530)]

func _process(delta):
	if main == null or brain == null: return
	_update_vision()
	_move(delta)
	queue_redraw()

# ─────────────────────────────────────────────
# VISÃO — detecta jogador no cone
# ─────────────────────────────────────────────
func _update_vision():
	var to_player = main.player.position - position
	if to_player.length() > VISION_RADIUS: return
	var diff = abs(angle_difference(facing_angle, to_player.angle()))
	if diff > CONE_HALF_ANGLE: return
	if main.player_in_restricted_area():
		brain.on_player_spotted()

# ─────────────────────────────────────────────
# MOVIMENTO — delegado ao cérebro
# ─────────────────────────────────────────────
func _move(delta):
	match brain.get_movement_mode():
		"patrol":  _do_patrol(delta)
		"follow":  _do_follow(delta)
		"idle":    pass

func _do_patrol(delta):
	if patrol_points.is_empty(): return
	var target = patrol_points[patrol_index]
	var dir = (target - position).normalized()
	if dir.length() > 0.01:
		facing_angle = dir.angle()
	position += dir * PATROL_SPEED * delta
	if position.distance_to(target) < 6.0:
		patrol_index = (patrol_index + 1) % patrol_points.size()

func _do_follow(delta):
	var dir = (main.player.position - position).normalized()
	if dir.length() > 0.01:
		facing_angle = dir.angle()
	position += dir * PATROL_SPEED * 1.5 * delta

# ─────────────────────────────────────────────
# NOTIFICAÇÕES EXTERNAS → repassa ao cérebro
# ─────────────────────────────────────────────
func notify_item_missing():
	brain.on_item_missing()

func receive_alert(from_id: String):
	brain.on_alert_received(from_id)

# ─────────────────────────────────────────────
# VISUAL
# ─────────────────────────────────────────────
func _draw():
	_draw_cone()
	_update_body_color()

func _draw_cone():
	var base_color = brain.get_cone_color()
	var steps = 16
	var points = PackedVector2Array()
	points.append(Vector2.ZERO)
	for i in range(steps + 1):
		var a = facing_angle - CONE_HALF_ANGLE + (CONE_HALF_ANGLE * 2.0 * i / steps)
		points.append(Vector2(cos(a), sin(a)) * VISION_RADIUS)
	draw_colored_polygon(points, base_color)
	var border = Color(base_color.r, base_color.g, base_color.b, 0.6)
	for i in range(1, points.size() - 1):
		draw_line(points[i], points[i+1], border, 1.0)
	draw_line(Vector2.ZERO, points[1], border, 1.0)
	draw_line(Vector2.ZERO, points[-1], border, 1.0)

func _update_body_color():
	if has_node("Body"):
		$Body.color = brain.get_body_color(npc_color)

# ─────────────────────────────────────────────
# PROPAGAÇÃO DE ALERTA
# ─────────────────────────────────────────────
func propagate_alert():
	for npc in main.npcs:
		if npc != self:
			if position.distance_to(npc.position) < 320.0:
				npc.receive_alert(npc_id)

# ─────────────────────────────────────────────
# GETTERS para o HUD
# ─────────────────────────────────────────────
func get_state_name() -> String:
	return brain.get_state_name()

func get_suspicion_level() -> float:
	return brain.get_suspicion_level()

func get_memory_flags() -> Dictionary:
	return brain.get_memory_flags()

# ─────────────────────────────────────────────
# RESET
# ─────────────────────────────────────────────
func reset():
	patrol_index = 0
	facing_angle = 0.0
	brain.reset()
