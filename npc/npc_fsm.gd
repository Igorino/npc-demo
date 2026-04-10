extends Node2D

var facing_angle: float = 0.0

# Exportáveis — definidos pelo main ao criar o NPC
var npc_id: String = "?"
var npc_color: Color = Color.WHITE
var main: Node = null

# ── FSM ──
enum State { PATROLLING, SUSPICIOUS, ALERTING, ACCUSING }
var current_state: State = State.PATROLLING

# ── Memória ──
var saw_player_in_restricted: bool = false
var knows_item_missing: bool = false
var received_alert_from: String = ""
var suspicion_level: float = 0.0
var state_reason: String = "Iniciando patrulha."

# ── Patrulha ──
var patrol_points: Array = []
var patrol_index: int = 0
var state_timer: float = 0.0
const PATROL_SPEED = 60.0
const VISION_RADIUS = 180.0

func _ready():
	match npc_id:
		"A": patrol_points = [Vector2(200,140),Vector2(400,140),Vector2(400,280),Vector2(200,280)]
		"B": patrol_points = [Vector2(420,440),Vector2(640,440),Vector2(640,340),Vector2(420,340)]
		"C": patrol_points = [Vector2(180,470),Vector2(440,470),Vector2(440,530),Vector2(180,530)]

func _process(delta):
	if main == null: return
	_update_vision()
	_run_fsm(delta)
	_update_color()
	queue_redraw()

func _update_vision():
	if main == null: return
	var to_player = main.player.position - position
	var dist = to_player.length()
	if dist > VISION_RADIUS: return

	# Verifica se o jogador está dentro do cone
	var angle_to_player = to_player.angle()
	var half_angle = PI / 4.0
	var diff = abs(angle_difference(facing_angle, angle_to_player))
	if diff > half_angle: return

	# Está no cone — detecta
	if main.player_in_restricted_area() and not saw_player_in_restricted:
		saw_player_in_restricted = true
		main.log_event("NPC %s viu jogador na área restrita!" % npc_id)
		_evaluate()
func _run_fsm(delta):
	match current_state:
		State.PATROLLING: _patrol(delta)
		State.SUSPICIOUS: _suspicious(delta)
		State.ALERTING:   _alerting(delta)
		State.ACCUSING:   _accusing(delta)

func _patrol(delta):
	if patrol_points.is_empty(): return
	var target = patrol_points[patrol_index]
	var dir = (target - position).normalized()
	if dir.length() > 0.01:
		facing_angle = dir.angle()
	position += dir * PATROL_SPEED * delta
	if position.distance_to(target) < 6.0:
		patrol_index = (patrol_index + 1) % patrol_points.size()

func _suspicious(delta):
	state_timer += delta
	if state_timer > 1.5:
		state_timer = 0.0
		if suspicion_level >= 0.8:
			_go_to(State.ALERTING, "Suspeita alta — alertando outros NPCs.")
		else:
			_go_to(State.PATROLLING, "Suspeita baixa — retomando patrulha.")

func _alerting(delta):
	state_timer += delta
	if state_timer > 0.6:
		state_timer = 0.0
		_propagate_alert()
		_go_to(State.ACCUSING, "Alerta propagado — confrontando jogador.")

func _accusing(delta):
	var dir = (main.player.position - position).normalized()
	if dir.length() > 0.01:
		facing_angle = dir.angle()
	position += dir * PATROL_SPEED * 1.5 * delta

func _evaluate():
	suspicion_level = 0.0
	if saw_player_in_restricted:
		suspicion_level += 0.5
	if knows_item_missing:
		suspicion_level += 0.4
	if received_alert_from != "":
		suspicion_level += 0.3
	suspicion_level = min(suspicion_level, 1.0)
	main.log_event("NPC %s: suspeita = %.0f%%" % [npc_id, suspicion_level * 100])
	if suspicion_level >= 0.4:
		_go_to(State.SUSPICIOUS, _build_reason())

func _build_reason() -> String:
	var r = ""
	if saw_player_in_restricted: r += "Regra 1: viu jogador (+50%)\n"
	if knows_item_missing:        r += "Regra 2: item sumiu (+40%)\n"
	if received_alert_from != "": r += "Regra 3: alerta de NPC %s (+30%%)" % received_alert_from
	return r.strip_edges()

func _propagate_alert():
	for npc in main.npcs:
		if npc != self and npc.current_state != State.ACCUSING:
			if position.distance_to(npc.position) < 320.0:
				npc.receive_alert(npc_id)

func notify_item_missing():
	knows_item_missing = true
	main.log_event("NPC %s soube que item sumiu." % npc_id)
	_evaluate()

func receive_alert(from_id: String):
	if received_alert_from == "":
		received_alert_from = from_id
		main.log_event("NPC %s recebeu alerta de NPC %s!" % [npc_id, from_id])
		_evaluate()

func _go_to(s: State, reason: String):
	current_state = s
	state_reason = reason
	state_timer = 0.0

func get_state_name() -> String:
	match current_state:
		State.PATROLLING: return "PATRULHANDO"
		State.SUSPICIOUS: return "SUSPEITO"
		State.ALERTING:   return "ALERTANDO"
		State.ACCUSING:   return "ACUSANDO"
	return "?"

func _update_color():
	var c = npc_color
	match current_state:
		State.SUSPICIOUS: c = Color(1.0, 0.8, 0.0)
		State.ALERTING:   c = Color(1.0, 0.4, 0.0)
		State.ACCUSING:   c = Color(1.0, 0.1, 0.1)
	$Body.color = c

func _draw():
	_draw_vision_cone()

func _draw_vision_cone():
	var cone_color = Color(npc_color.r, npc_color.g, npc_color.b, 0.18)
	match current_state:
		State.SUSPICIOUS: cone_color = Color(1.0, 0.8, 0.0, 0.28)
		State.ALERTING:   cone_color = Color(1.0, 0.4, 0.0, 0.33)
		State.ACCUSING:   cone_color = Color(1.0, 0.1, 0.1, 0.38)

	# Direção do cone — aponta para o jogador se existir, senão para frente
	# Usa a direção de movimento em vez de apontar pro jogador
	var dir_angle = facing_angle
	#if main != null:
		#var to_player = main.player.position - position
		#if to_player.length() > 1.0:
			#dir_angle = to_player.angle()

	# Ângulo de abertura do cone (90 graus)
	var half_angle = PI / 4.0
	var steps = 16

	# Monta os pontos do cone como polígono
	var points = PackedVector2Array()
	points.append(Vector2.ZERO)  # vértice no NPC
	for i in range(steps + 1):
		var a = dir_angle - half_angle + (half_angle * 2.0 * i / steps)
		points.append(Vector2(cos(a), sin(a)) * VISION_RADIUS)

	draw_colored_polygon(points, cone_color)

	# Borda
	var border = Color(cone_color.r, cone_color.g, cone_color.b, 0.6)
	for i in range(1, points.size() - 1):
		draw_line(points[i], points[i+1], border, 1.0)
	draw_line(Vector2.ZERO, points[1], border, 1.0)
	draw_line(Vector2.ZERO, points[-1], border, 1.0)

func reset():
	saw_player_in_restricted = false
	knows_item_missing = false
	received_alert_from = ""
	suspicion_level = 0.0
	state_reason = "Reiniciado."
	_go_to(State.PATROLLING, "Reiniciado.")
	patrol_index = 0
