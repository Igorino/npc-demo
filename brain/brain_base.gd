extends Node


# ─────────────────────────────────────────────
# REFERÊNCIAS — injetadas pelo npc_base
# ─────────────────────────────────────────────
var npc: Node = null  # referência ao npc_base pai

# ─────────────────────────────────────────────
# INTERFACE — todo cérebro deve implementar
# ─────────────────────────────────────────────

# Eventos de percepção
func on_player_spotted() -> void:
	pass

func on_item_missing() -> void:
	pass

func on_alert_received(from_id: String) -> void:
	pass

# Movimento — retorna "patrol", "follow" ou "idle"
func get_movement_mode() -> String:
	return "patrol"

# Visual
func get_body_color(base_color: Color) -> Color:
	return base_color

func get_cone_color() -> Color:
	return Color(0.5, 0.5, 0.5, 0.15)

# HUD
func get_state_name() -> String:
	return "?"

func get_suspicion_level() -> float:
	return 0.0

func get_memory_flags() -> Dictionary:
	return {
		"saw_player": false,
		"item_missing": false,
		"alert_from": ""
	}

# Reset
func reset() -> void:
	pass
