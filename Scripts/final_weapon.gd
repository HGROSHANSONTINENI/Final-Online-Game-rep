extends RigidBody2D

@onready var player = $".."
@onready var spring = $"../PinJoint2D"
@onready var no_clip_check = $NoclipCheck
@onready var hitbox = $AttackHitbox
@onready var SoundManager = $SoundManager

@export var rotation_stiffness: float = 1000000.0
@export var rotation_damping: float = 100000.0
@export var linear_force_multiplier: float = 1.0
@export var unstuck_force: float = 1000.0
@export var force: float = 1000.0
@export var knockback_multyplier: float = 10.0
@export var max_velocity: float = 100000.0
@export var max_angular: float = 450.0
@export var block_power: float = 600.0
@export var block_stun_time: float = 1.0
@export var charge_multyplier: float = 0.2
@export var min_reach: float = 30.0  
@onready var wind_sound:= $Wind 
@export var min_wind_speed: float = 0.0
@export var max_wind_volume: float = 0.0
@export var min_wind_volume: float = -20

var throw_force: float = 300.0
var grounded: bool
var charging: bool
var charge: float
var charge_power: float = 20.0
var max_charge: float = 10.0
var original_scale: Vector2
var last_angle = 0.0
var deffered_mode: bool = false
var throwing: bool = false
var vulnerable: bool = false
var timer: float = 0
var natural_joint_length: float = 100.0

var prev_collision



func _ready() -> void:
	

	natural_joint_length = global_position.distance_to(player.global_position)
	prev_collision = collision_layer
	var sync = $MultiplayerSynchronizer
	var config = SceneReplicationConfig.new()
	
	# Syncing multyplayer properties
	config.add_property(":global_position")
	config.add_property(":rotation")
	config.add_property(":scale")
	config.add_property(":linear_velocity")
	config.add_property(":angular_velocity")
	sync.replication_config = config
	sync.replication_interval = 0.0

	var physics_material = PhysicsMaterial.new()
	physics_material.friction = 3.0
	physics_material.bounce = 0.0
	physics_material.rough = true
	set_physics_material_override(physics_material)

	original_scale = scale
	
	mass = 5
	contact_monitor = true
	max_contacts_reported = 4
	add_collision_exception_with(player)
	can_sleep = false
	sleeping = false

	hitbox.collision_mask = 2
	hitbox.body_entered.connect(Sound_Player)
	no_clip_check.body_entered.connect(_on_water_entered)
	no_clip_check.body_exited.connect(_on_water_exited)
	
	angular_damp = 10000.0
	await get_tree().process_frame

func check_on_floor() -> bool: # function to manually check if the player is touching floor
	for body in get_colliding_bodies():
		if body is StaticBody2D or body is TileMap or body is RigidBody2D:
			return true
	return false

func _input(event: InputEvent) -> void:
	if not player.is_multiplayer_authority():
		return
	if throwing:
		return

	if event.is_action_pressed("JumpCharge"):
		if grounded:
			var hammer_direction = (global_position - player.global_position).normalized()
			player.apply_central_impulse(hammer_direction * force * charge)
			charging = true
			charge = 0.0

	elif event.is_action_released("JumpCharge"):
		if charging:
			charging = false
			var hammer_direction = (player.global_position - global_position).normalized()
			
			var saved_a = spring.node_a
			var saved_b = spring.node_b
			spring.node_a = NodePath("")
			spring.node_b = NodePath("")
			
			player.apply_central_impulse(hammer_direction * force * charge * charge_multyplier)
			charge = 0.0
			scale = original_scale
			
			await get_tree().physics_frame
			spring.node_a = saved_a
			spring.node_b = saved_b


	if event.is_action_pressed("Noclip"):

		if !deffered_mode:
			deffered_mode = true
			collision_layer = 0
			collision_mask = 0
			hitbox.monitoring = false

		else:
			await get_tree().physics_frame
			if no_clip_check.has_overlapping_bodies():
				for body in no_clip_check.get_overlapping_bodies():
					if body is StaticBody2D or body is TileMap:
						return
			deffered_mode = false

			collision_layer = prev_collision
			collision_mask = prev_collision
			hitbox.monitoring = true

	if event.is_action_pressed("CoolAbility"):
		throw()

func _physics_process(delta: float) -> void:
	grounded = check_on_floor()

	if not player.is_multiplayer_authority():
		return

	mass = 4.0 if grounded else 1.0
	player.mass = 1.0 if grounded else 10.0


	if charging and grounded:
		charge = min(charge + delta * charge_power, max_charge)
		var t = charge / max_charge
		scale = original_scale * (1.0 + t * 0.12) # taking the total scale and increasing procent based
	else:
		scale = original_scale
	timer += delta
	if timer >= block_stun_time and vulnerable and not deffered_mode:
		timer = 0
		vulnerable = false
		modulate = Color(1, 1, 1, 1)
		collision_layer = prev_collision
		collision_mask = prev_collision
	update_wind_sound()

func update_wind_sound() -> void:
	if not wind_sound:
		return


	var speed = linear_velocity.length()
	
	if speed < min_wind_speed:

		wind_sound.volume_db = -80.0  # wind based on speed

		return
	
	# some AI speed wind ratio thingy. Which scales speed to wind sound.
	var speed_ratio = clamp((speed - min_wind_speed) / 3000.0, 0.0, 1.0)
	var volume = lerp(min_wind_volume, max_wind_volume, speed_ratio)
	wind_sound.volume_db = volume
	

	wind_sound.pitch_scale = 0.8 + speed_ratio * 0.4  
func throw() -> void:
	if deffered_mode:
		return
	throwing = true
	spring.node_a = NodePath("")
	spring.node_b = NodePath("")
	$"../Hands".active = false
	$"../Hands2".active = false

	var throw_direction = (get_global_mouse_position() - global_position).normalized()
	apply_central_impulse(throw_direction * throw_force)
	apply_torque_impulse(randf_range(-20000, 20000))


	await get_tree().create_timer(3).timeout

	freeze = true
	

	var mouse_dir = (get_global_mouse_position() - player.global_position).normalized()
	global_position = player.global_position + mouse_dir * natural_joint_length
	rotation = (get_global_mouse_position() - player.global_position).angle()


	await get_tree().physics_frame

	$"../Hands".active = true
	$"../Hands2".active = true
	spring.node_a = $"..".get_path()
	spring.node_b = $".".get_path()

	await get_tree().physics_frame
	freeze = false
	throwing = false
func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if not player.is_multiplayer_authority():
		return
	if charging or throwing:
		return
	if vulnerable:
		collision_mask = 0
		collision_layer = 0
		return
	elif not deffered_mode:
		hitbox.monitoring = true
		collision_layer = prev_collision
		collision_mask = prev_collision

	# Clamp velocity
	state.linear_velocity = state.linear_velocity.limit_length(max_velocity)
	state.angular_velocity = clamp(state.angular_velocity, -max_angular, max_angular)

	var mouse_global_pos = get_global_mouse_position()
	var target_angle = (mouse_global_pos - player.global_position).angle()
	var current_angle = state.transform.get_rotation()
	var angle_diff = angle_difference(current_angle, target_angle)
	
	var current_dist = state.transform.origin.distance_to(player.global_position)
	var direction = (state.transform.origin - player.global_position).normalized()
	var spring_force = (current_dist - natural_joint_length) * 500.0
	state.apply_central_force(-direction * spring_force)

	var torque = (angle_diff * rotation_stiffness) - (state.angular_velocity * rotation_damping)
	state.apply_torque(torque)

	var angular_change = current_angle - last_angle
	var swing_force = angular_change * linear_force_multiplier
	var force_direction = Vector2.RIGHT.rotated(current_angle)
	state.apply_central_force(force_direction * swing_force)

	# dampen when stuck on another weapon
	var stuck_on_weapon = false
	for i in state.get_contact_count():
		var collider = state.get_contact_collider_object(i)
		if collider is RigidBody2D and collider.has_method("take_damage"):
			stuck_on_weapon = true
			break
	
	if stuck_on_weapon:
		state.linear_velocity *= 0.8
		state.angular_velocity *= 0.8

	var damaged_this_frame = []


	for i in state.get_contact_count():
		var collider = state.get_contact_collider_object(i)
		
		if (collider is StaticBody2D or collider is TileMap) and abs(state.angular_velocity) < 0.5:

			var normal = state.get_contact_local_normal(i)
			state.apply_central_force(normal * unstuck_force)
			break
		# checking if we hit a player
		if collider is RigidBody2D and collider.has_method("take_damage") and not collider in damaged_this_frame:
			damaged_this_frame.append(collider)
			
			var linear_speed = state.linear_velocity.length()
			var angular_speed = abs(state.angular_velocity)
			var total_speed = linear_speed + (angular_speed * 0.5)
			var damage = sqrt(total_speed / 3000.0) * 10.0 # damage calculation where i divided total speed with 3000 because way too high number otherwise
			damage = clamp(damage, 0.0, 50.0)

			var knockback_direction = state.linear_velocity.normalized()
			if knockback_direction == Vector2.ZERO:
				knockback_direction = (collider.global_position - global_position).normalized()

			var upward_bias = 0.7
			knockback_direction = knockback_direction.lerp(Vector2.UP, upward_bias).normalized()

			var collider_speed = collider.linear_velocity.length()
			var knockback_force = total_speed + (state.linear_velocity.length() - collider_speed)
			knockback_force *= knockback_multyplier
			knockback_force = clamp(knockback_force, 0, 10000)

			if state.linear_velocity.length() > collider_speed:
				# Disconnect joint briefly so knockback 
					
					collider.take_damage(damage, knockback_direction * knockback_force)
					player.apply_central_impulse(-knockback_direction * knockback_force * 0.5)
			else:
				if collider_speed- state.linear_velocity.length() > block_power:
					modulate = Color(1, 0.9, 0.2, 1) 
					vulnerable = true
	last_angle = current_angle
	
	
func Sound_Player(body) -> void:
	# Sound effects, all tilemaps have a metadata string type which maps what type of object they are
	var speed = self.linear_velocity.length()
	
	
	if body is RigidBody2D or body is TileMap or body is StaticBody2D:
		var is_metal = body.has_meta("Type") and body.get_meta("Type") == "Metall"
		var is_brick = body.has_meta("Type") and body.get_meta("Type") == "Stone"
		var is_wood = body.has_meta("Type") and body.get_meta("Type") == "Wood"
		for sound in SoundManager.get_children():
			if sound and sound.playing:
				return


		
		if is_metal:
			if speed < 5:
				return  
			elif speed < 20:
				SoundManager.find_child("Metal1").play()
			elif speed < 30:
				SoundManager.find_child("Metal2").play()
			elif speed < 60:
				SoundManager.find_child("Metal3").play()
			else:
				SoundManager.find_child("Metal4").play()
			return
			
		if is_brick:
			if speed < 5:
				return  
			elif speed < 20:
				SoundManager.find_child("Brick1").play()
			elif speed < 30:
				SoundManager.find_child("Brick2").play()
			elif speed < 60:
				SoundManager.find_child("Brick3").play()
			else:
				SoundManager.find_child("Brick4").play()
			return
		
		if is_wood:
			if speed < 5:
				return  
			elif speed < 20:
				SoundManager.find_child("Wood1").play()
			elif speed < 30:
				SoundManager.find_child("Wood2").play()
			elif speed < 60:
				SoundManager.find_child("Wood3").play()
			else:
				SoundManager.find_child("Wood4").play()
			return			
			
		if speed < 5:
			return  
		elif speed < 20:
			SoundManager.find_child("CardBoard1").play()
		elif speed < 30:
			SoundManager.find_child("CardBoard3").play()
		elif speed < 60:
			SoundManager.find_child("CardBoard2").play()
		else:
			SoundManager.find_child("CardBoard4").play()

			
var in_water: bool = false




func _on_water_entered(body) -> void:
	if body is TileMap and body.has_meta("Type") and body.get_meta("Type") == "Water":
		in_water = true
		linear_damp = 10.0
		gravity_scale = 0.3
		player.linear_damp = 100
		player.mass *=1.2
		player.gravity_scale = 0.1

func _on_water_exited(body) -> void:
	if body is TileMap and body.has_meta("Type") and body.get_meta("Type") == "Water":
		in_water = false
		linear_damp = 0.0
		gravity_scale = 1
		player.linear_damp = 0.35
		player.gravity_scale = 1.5
		player.mass /= 1.2

func angle_difference(from: float, to: float) -> float: # AI function. asked it to make a function to calculate angle difference
	var diff = fmod(to - from, TAU)
	return fmod(2.0 * diff, TAU) - diff
