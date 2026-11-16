extends Node

signal boss_cast_started(cast_name: String, duration: float)
signal boss_health_changed
signal boss_died
signal player_health_changed
signal player_died
signal battle_loading_finished
signal loadout_confirmed

signal upgrade_selected

signal loadout_requested
signal selected_skill
signal hovered_skill

func emit_upgrade_selected(selection: Node3D) -> void:
	upgrade_selected.emit(selection)

func emit_loadout_requested(opening_loadout: bool) -> void:
	loadout_requested.emit(opening_loadout)

func emit_selected_skill(skill: SkillResource) -> void:
	selected_skill.emit(skill)

func emit_hovered_skill(skill: SkillResource) -> void:
	hovered_skill.emit(skill)

func emit_boss_cast_started(cast_name: String, duration: float) -> void:
	boss_cast_started.emit(cast_name, duration)

func emit_boss_health_changed() -> void:
	boss_health_changed.emit()

func emit_boss_died() -> void:
	boss_died.emit()

func emit_player_health_changed() -> void:
	player_health_changed.emit()

func emit_player_died() -> void:
	player_died.emit()

func emit_battle_loading_finished() -> void:
	battle_loading_finished.emit()

func emit_loadout_confirmed() -> void:
	loadout_confirmed.emit()
