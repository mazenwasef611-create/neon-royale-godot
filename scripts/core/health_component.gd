extends Node
class_name HealthComponent
## مكون قابل لإعادة الاستخدام لإدارة الصحة والدرع لكل من اللاعب والبوتات.

signal health_changed(current: float, maximum: float)
signal shield_changed(current: float, maximum: float)
signal damaged(amount: float, attacker: Node, bypass_shield: bool)
signal died(attacker: Node)

@export var max_health: float = 100.0
@export var max_shield: float = 100.0
@export var starting_shield: float = 50.0

var health: float = 100.0
var shield: float = 50.0
var is_dead: bool = false


func _ready() -> void:
	health = max_health
	shield = clampf(starting_shield, 0.0, max_shield)
	health_changed.emit(health, max_health)
	shield_changed.emit(shield, max_shield)


func take_damage(amount: float, attacker: Node = null, bypass_shield: bool = false) -> void:
	if is_dead or amount <= 0.0:
		return

	var remaining: float = amount
	if not bypass_shield and shield > 0.0:
		var absorbed: float = minf(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
		shield_changed.emit(shield, max_shield)

	if remaining > 0.0:
		health = maxf(0.0, health - remaining)
		health_changed.emit(health, max_health)

	damaged.emit(amount, attacker, bypass_shield)

	if health <= 0.0 and not is_dead:
		is_dead = true
		died.emit(attacker)


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var old_health := health
	health = minf(max_health, health + amount)
	var gained := health - old_health
	if gained > 0.0:
		health_changed.emit(health, max_health)
	return gained


func add_shield(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var old_shield := shield
	shield = minf(max_shield, shield + amount)
	var gained := shield - old_shield
	if gained > 0.0:
		shield_changed.emit(shield, max_shield)
	return gained
