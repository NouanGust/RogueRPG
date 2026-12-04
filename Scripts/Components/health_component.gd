class_name HealthComponent
extends Node

signal health_changed(current: int, maximum: int)
signal shield_changed(current_shield: int)
signal died

var current_hp: int = 1
var max_hp: int = 1
var shield: int = 0

func setup(value: int) -> void:
	max_hp = max(1, value)
	current_hp = max_hp
	shield = 0
	health_changed.emit(current_hp, max_hp)
	shield_changed.emit(shield)

func add_shield(amount: int) -> void:
	if amount <= 0 or current_hp <= 0:
		return
	shield += amount
	shield_changed.emit(shield)

func clear_shield() -> void:
	if shield != 0:
		shield = 0
		shield_changed.emit(shield)

func take_damage(amount: int) -> void:
	if current_hp <= 0 or amount <= 0:
		return
	var remaining := amount
	if shield > 0:
		var absorbed := mini(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
		shield_changed.emit(shield)
	if remaining <= 0:
		return
	current_hp = max(0, current_hp - remaining)
	health_changed.emit(current_hp, max_hp)
	
	if current_hp <= 0:
		died.emit()

func heal(amount: int) -> void:
	if current_hp <= 0 or amount <= 0:
		return
	current_hp = min(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)

func revive(amount: int) -> int:
	if amount <= 0:
		amount = 1
	current_hp = clampi(amount, 1, max_hp)
	health_changed.emit(current_hp, max_hp)
	return current_hp

func increase_max_hp(amount: int) -> void:
	max_hp = maxi(1, max_hp + amount)
	current_hp = clampi(current_hp + maxi(0, amount), 0, max_hp)
	health_changed.emit(current_hp, max_hp)

func set_max_hp(new_max: int, keep_missing: bool = false) -> void:
	var old_max := max_hp
	max_hp = maxi(1, new_max)
	if keep_missing:
		var delta := max_hp - old_max
		if delta > 0:
			current_hp = mini(max_hp, current_hp + delta)
		else:
			current_hp = mini(max_hp, current_hp)
	else:
		current_hp = mini(max_hp, current_hp)
	health_changed.emit(current_hp, max_hp)
