extends "res://brain/brain_base.gd"

# ─────────────────────────────────────────────
# WORLD STATE — o que o NPC sabe sobre o mundo
# ─────────────────────────────────────────────
var world_state: Dictionary = {
	"player_spotted":    false,
	"item_missing":      false,
	"alert_sent":        false,
	"player_confronted": false,
}

# ─────────────────────────────────────────────
# OBJETIVO — o que o NPC quer alcançar
# ─────────────────────────────────────────────
var goal: Dictionary = {
	"player_confronted": true
}

# ─────────────────────────────────────────────
# AÇÕES DISPONÍVEIS
# Cada ação tem: preconditions, effects, cost
# ─────────────────────────────────────────────
var actions: Array = [
	{
		"name": "investigar_area",
		"pre":  {"player_spotted": true},
		"eff":  {"item_missing": true},
		"cost": 1,
	},
	{
		"name": "alertar_aliados",
		"pre":  {"item_missing": true},
		"eff":  {"alert_sent": true},
		"cost": 1,
	},
	{
		"name": "confrontar_jogador",
		"pre":  {"alert_sent": true},
		"eff":  {"player_confronted": true},
		"cost": 1,
	},
	{
		"name": "confrontar_direto",
		"pre":  {"player_spotted": true, "item_missing": true},
		"eff":  {"player_confronted": true},
		"cost": 2,
	},
]

# ─────────────────────────────────────────────
# PLANO ATUAL
# ─────────────────────────────────────────────
var current_plan: Array = []
var current_action_index: int = 0
var action_timer: float = 0.0

# Mapeamento de ação → estado legível
const ACTION_STATE_NAME = {
	"":                  "PATRULHANDO",
	"investigar_area":   "INVESTIGANDO",
	"alertar_aliados":   "ALERTANDO",
	"confrontar_jogador":"CONFRONTANDO",
	"confrontar_direto": "CONFRONTANDO",
}

# ─────────────────────────────────────────────
# PROCESS
# ─────────────────────────────────────────────
func _process(delta):
	if current_plan.is_empty(): return
	_tick_plan(delta)

func _tick_plan(delta):
	if current_action_index >= current_plan.size():
		return
	var action = current_plan[current_action_index]
	action_timer += delta

	match action["name"]:
		"investigar_area":
			if action_timer > 1.5:
				_apply_effects(action)
				_next_action()
		"alertar_aliados":
			if action_timer > 0.6:
				npc.propagate_alert()
				_apply_effects(action)
				_next_action()
		"confrontar_jogador", "confrontar_direto":
			pass  # movimento tratado por get_movement_mode()

# ─────────────────────────────────────────────
# PLANEJADOR A* SIMPLES
# ─────────────────────────────────────────────
func _replan():
	current_plan = _astar(world_state.duplicate(), goal)
	current_action_index = 0
	action_timer = 0.0

	if current_plan.is_empty():
		npc.main.log_event("NPC %s: sem plano possível." % npc.npc_id)
	else:
		var names = current_plan.map(func(a): return a["name"])
		npc.main.log_event("NPC %s plano: %s" % [npc.npc_id, " → ".join(names)])

func _astar(state: Dictionary, goal: Dictionary) -> Array:
	# Nó de busca: {state, plan, cost}
	var open = [{"state": state, "plan": [], "cost": 0}]
	var visited = []

	while not open.is_empty():
		# Pega nó de menor custo
		open.sort_custom(func(a, b): return a["cost"] < b["cost"])
		var current = open.pop_front()

		# Checa se atingiu o objetivo
		if _satisfies(current["state"], goal):
			return current["plan"]

		# Evita revisitar estados
		var state_key = str(current["state"])
		if state_key in visited:
			continue
		visited.append(state_key)

		# Expande ações aplicáveis
		for action in actions:
			if _satisfies(current["state"], action["pre"]):
				var new_state = current["state"].duplicate()
				_apply_dict(new_state, action["eff"])
				open.append({
					"state": new_state,
					"plan":  current["plan"] + [action],
					"cost":  current["cost"] + action["cost"],
				})

	return []  # sem plano

func _satisfies(state: Dictionary, conditions: Dictionary) -> bool:
	for key in conditions:
		if not state.has(key) or state[key] != conditions[key]:
			return false
	return true

func _apply_dict(state: Dictionary, effects: Dictionary):
	for key in effects:
		state[key] = effects[key]

func _apply_effects(action: Dictionary):
	_apply_dict(world_state, action["eff"])

func _next_action():
	current_action_index += 1
	action_timer = 0.0

# ─────────────────────────────────────────────
# EVENTOS DE PERCEPÇÃO
# ─────────────────────────────────────────────
func on_player_spotted():
	if world_state["player_spotted"]: return
	world_state["player_spotted"] = true
	npc.main.log_event("NPC %s viu jogador! Replanejando..." % npc.npc_id)
	_replan()

func on_item_missing():
	if world_state["item_missing"]: return
	world_state["item_missing"] = true
	npc.main.log_event("NPC %s soube do item. Replanejando..." % npc.npc_id)
	_replan()

func on_alert_received(from_id: String):
	if world_state["alert_sent"]: return
	world_state["alert_sent"] = true
	npc.main.log_event("NPC %s recebeu alerta de %s. Replanejando..." % [npc.npc_id, from_id])
	_replan()

# ─────────────────────────────────────────────
# INTERFACE — movimento
# ─────────────────────────────────────────────
func get_movement_mode() -> String:
	if current_plan.is_empty(): return "patrol"
	if current_action_index >= current_plan.size(): return "idle"
	var action = current_plan[current_action_index]["name"]
	if action in ["confrontar_jogador", "confrontar_direto"]:
		return "follow"
	if action == "investigar_area":
		return "idle"
	return "patrol"

# ─────────────────────────────────────────────
# INTERFACE — visual
# ─────────────────────────────────────────────
func get_body_color(base_color: Color) -> Color:
	if current_plan.is_empty(): return base_color
	if current_action_index >= current_plan.size(): return base_color
	match current_plan[current_action_index]["name"]:
		"investigar_area":    return Color(1.0, 0.8, 0.0)
		"alertar_aliados":    return Color(1.0, 0.4, 0.0)
		"confrontar_jogador", "confrontar_direto": return Color(1.0, 0.1, 0.1)
	return base_color

func get_cone_color() -> Color:
	var c = get_body_color(npc.npc_color)
	return Color(c.r, c.g, c.b, 0.22)

# ─────────────────────────────────────────────
# INTERFACE — HUD
# ─────────────────────────────────────────────
func get_state_name() -> String:
	if current_plan.is_empty(): return "PATRULHANDO"
	if current_action_index >= current_plan.size(): return "OBJETIVO ATINGIDO"
	return ACTION_STATE_NAME.get(current_plan[current_action_index]["name"], "?")

func get_suspicion_level() -> float:
	var s = 0.0
	if world_state["player_spotted"]: s += 0.4
	if world_state["item_missing"]:   s += 0.4
	if world_state["alert_sent"]:     s += 0.2
	return min(s, 1.0)

func get_memory_flags() -> Dictionary:
	return {
		"saw_player":   world_state["player_spotted"],
		"item_missing": world_state["item_missing"],
		"alert_from":   "sim" if world_state["alert_sent"] else "",
	}

# ─────────────────────────────────────────────
# RESET
# ─────────────────────────────────────────────
func reset():
	world_state = {
		"player_spotted":    false,
		"item_missing":      false,
		"alert_sent":        false,
		"player_confronted": false,
	}
	current_plan = []
	current_action_index = 0
	action_timer = 0.0
