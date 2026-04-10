extends "res://brain/brain_base.gd"


# ─────────────────────────────────────────────
# FSM — ESTADOS
# ─────────────────────────────────────────────
enum State { PATROLLING, SUSPICIOUS, ALERTING, ACCUSING }
var current_state: State = State.PATROLLING
var state_timer: float = 0.0

# ─────────────────────────────────────────────
# MEMÓRIA
# ─────────────────────────────────────────────
var saw_player: bool = false
var item_missing: bool = false
var alert_from: String = ""
var suspicion_level: float = 0.0

# ─────────────────────────────────────────────
# PROCESS — roda a FSM a cada frame
# ─────────────────────────────────────────────
func _process(delta):
	match current_state:
		State.SUSPICIOUS: _tick_suspicious(delta)
		State.ALERTING:   _tick_alerting(delta)

func _tick_suspicious(delta):
	state_timer += delta
	if state_timer > 1.5:
		state_timer = 0.0
		if suspicion_level >= 0.8:
			_go_to(State.ALERTING)
		else:
			_go_to(State.PATROLLING)

func _tick_alerting(delta):
	state_timer += delta
	if state_timer > 0.6:
		state_timer = 0.0
		npc.propagate_alert()
		_go_to(State.ACCUSING)

# ─────────────────────────────────────────────
# EVENTOS DE PERCEPÇÃO
# ─────────────────────────────────────────────
func on_player_spotted():
	if saw_player: return
	saw_player = true
	npc.main.log_event("NPC %s viu jogador na área restrita!" % npc.npc_id)
	_evaluate()

func on_item_missing():
	if item_missing: return
	item_missing = true
	npc.main.log_event("NPC %s soube que item sumiu." % npc.npc_id)
	_evaluate()

func on_alert_received(from_id: String):
	if alert_from != "": return
	alert_from = from_id
	npc.main.log_event("NPC %s recebeu alerta de NPC %s!" % [npc.npc_id, from_id])
	_evaluate()

# ─────────────────────────────────────────────
# AVALIAÇÃO DE SUSPEITA
# ─────────────────────────────────────────────
func _evaluate():
	suspicion_level = 0.0
	if saw_player:    suspicion_level += 0.5
	if item_missing:  suspicion_level += 0.4
	if alert_from != "": suspicion_level += 0.3
	suspicion_level = min(suspicion_level, 1.0)
	npc.main.log_event("NPC %s: suspeita = %.0f%%" % [npc.npc_id, suspicion_level * 100])
	if suspicion_level >= 0.4:
		_go_to(State.SUSPICIOUS)

func _go_to(s: State):
	current_state = s
	state_timer = 0.0

# ─────────────────────────────────────────────
# INTERFACE — movimento
# ─────────────────────────────────────────────
func get_movement_mode() -> String:
	match current_state:
		State.ACCUSING: return "follow"
		State.ALERTING: return "idle"
	return "patrol"

# ─────────────────────────────────────────────
# INTERFACE — visual
# ─────────────────────────────────────────────
func get_body_color(base_color: Color) -> Color:
	match current_state:
		State.SUSPICIOUS: return Color(1.0, 0.8, 0.0)
		State.ALERTING:   return Color(1.0, 0.4, 0.0)
		State.ACCUSING:   return Color(1.0, 0.1, 0.1)
	return base_color

func get_cone_color() -> Color:
	match current_state:
		State.SUSPICIOUS: return Color(1.0, 0.8, 0.0, 0.25)
		State.ALERTING:   return Color(1.0, 0.4, 0.0, 0.30)
		State.ACCUSING:   return Color(1.0, 0.1, 0.1, 0.35)
	return Color(npc.npc_color.r, npc.npc_color.g, npc.npc_color.b, 0.18)

# ─────────────────────────────────────────────
# INTERFACE — HUD
# ─────────────────────────────────────────────
func get_state_name() -> String:
	match current_state:
		State.PATROLLING: return "PATRULHANDO"
		State.SUSPICIOUS: return "SUSPEITO"
		State.ALERTING:   return "ALERTANDO"
		State.ACCUSING:   return "ACUSANDO"
	return "?"

func get_suspicion_level() -> float:
	return suspicion_level

func get_memory_flags() -> Dictionary:
	return {
		"saw_player": saw_player,
		"item_missing": item_missing,
		"alert_from": alert_from
	}

# ─────────────────────────────────────────────
# RESET
# ─────────────────────────────────────────────
func reset():
	saw_player = false
	item_missing = false
	alert_from = ""
	suspicion_level = 0.0
	_go_to(State.PATROLLING)
