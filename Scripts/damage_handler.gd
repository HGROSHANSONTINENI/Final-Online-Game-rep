extends Node

signal damaged(damage: int, knockback: Vector2)
signal died()
signal combo_hit(count: int)

@export var ghost_duration: float = 0.8
@export var base_stun: float = 0.12
@export var stun_scaling: float = 0.008
@export var ghost_pause_duration: float =  1.0   # Longer combo window
@export var knockback_resistance: float = 1.5
@export var max_health: int = 300
@export var combo_knockback_scale: float = 0.3    # 30% knockback during combos
@export var combo_damage_scale: float = 0.7       # 70% damage during combos

var procent_health: int = 0
var state: int = 0  # 0=normal, 1=stunned, 2=combo_window, 3=ghost
var timer: float = 0.0
var combo_count: int = 0

var parent: RigidBody2D

func _ready():
	parent = get_parent()

func take_damage(damage: int, knockback: Vector2) -> void:
	# Check if we CAN be hit
	if state == 1 or state == 3:  # Stunned or Ghost = no hit
		return
	
	# Check if this is a combo hit (state == 2 = combo window)
	var is_combo = state == 2
	
	if is_combo:
		combo_count += 1
		damage = int(damage * combo_damage_scale)
		print("COMBO x", combo_count, "!")
		combo_hit.emit(combo_count)
	else:
		combo_count = 0
	
	print("CURRENT PROCENT: ", procent_health)
	
	# Change layer during hit
	parent.collision_layer = 4
	parent.collision_mask = 4
	
	# Apply stun (shorter for combos)
	state = 1
	timer = base_stun + (damage * stun_scaling)
	if is_combo:
		timer *= 0.5  # Shorter stun during combos = easier follow-ups
	
	parent.modulate = Color(1, 0.2, 0.2, 0.8)
	
	procent_health = min(procent_health + damage, max_health)
	
	var final_knockback = knockback / knockback_resistance
	
	# GROUNDED - Force airborne! (only first hit)
	if is_on_floor() and not is_combo:
		parent.global_position.y -= 10
		parent.linear_velocity.y = -600
		var up = max(abs(knockback.x) * 2.0, knockback.length() * 1.5)
		final_knockback = Vector2(knockback.x * 0.2, -up)
	
	# Knockback scaling
	var kb_mult = clamp(1.0 + (procent_health / 100.0), 1.0, 3.0)
	
	# Reduce knockback during combos
	if is_combo:
		kb_mult *= combo_knockback_scale
	
	# Remove friction temporarily
	var old_damp = parent.linear_damp
	parent.linear_damp = 0.0
	
	parent.apply_central_impulse(final_knockback * kb_mult)
	damaged.emit(damage, final_knockback * kb_mult)
	
	await get_tree().create_timer(0.15).timeout
	parent.linear_damp = old_damp
	
	if procent_health >= max_health:
		died.emit()

func is_on_floor() -> bool:
	for body in parent.get_colliding_bodies():
		if body is StaticBody2D or body is TileMap or body is RigidBody2D:
			return true
	return false

func update(delta: float) -> void:
	if state == 0:
		return
	
	timer -= delta
	
	match state:
		1:  # Stunned (red)
			if timer <= 0:
				state = 2
				timer = ghost_pause_duration
				parent.modulate = Color(1, 0.8, 0, 0.9)  # Yellow = COMBO ME!
				parent.collision_layer = 2
				parent.collision_mask = 2
		2:  # Combo window (yellow)
			if timer <= 0:
				state = 3
				timer = ghost_duration
				parent.collision_layer = 2
				parent.collision_mask = 2
		3:  # Ghost (blinking)
			parent.modulate.a = 0.4 + sin(Time.get_ticks_msec() * 0.02) * 0.3
			if timer <= 0:
				state = 0
				combo_count = 0
				parent.modulate = Color(1, 1, 1, 1)

func respawn():
	procent_health = 0
	state = 0
	timer = 0.0
	combo_count = 0
	parent.modulate = Color(1, 1, 1, 1)

func is_vulnerable() -> bool:
	return state == 0 or state == 2

func is_in_combo_window() -> bool:
	return state == 2

func get_health_percent() -> int:
	return procent_health

func get_combo_count() -> int:
	return combo_count
