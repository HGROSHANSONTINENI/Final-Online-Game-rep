extends Sprite2D

@onready var weapon: Marker2D = $"../FinalWeapon/Handle"
@onready var player: RigidBody2D = $".."
@onready var shoulder: Marker2D = $"../Shoulder"

@export var base_length: float = 50.0
@export var shoulder_offset: Vector2 = Vector2(0, -10)
@export var scale_factor: float = 1.0
@export var handle_offset: float = 15.0
@export var max_stretch: float = 300.0

var original_scale: Vector2
var active: bool = true
var Og_position: Vector2
var respawn: bool = false

func _ready() -> void:
	original_scale = scale
	Og_position = global_position

func _physics_process(_delta: float) -> void:
	if not active:
		return

	if respawn:
		respawn = false
		global_position = Og_position

	var shoulder_pos = shoulder.global_position + shoulder_offset.rotated(player.rotation)
	var handle_pos = weapon.global_position - (Vector2.RIGHT.rotated(weapon.rotation) * handle_offset)
	var dist = shoulder_pos.distance_to(handle_pos)

	if dist > max_stretch:
		visible = false
		return
	visible = true

	global_position = shoulder_pos
	look_at(handle_pos)
	scale.x = original_scale.x * (dist / base_length) * scale_factor
	scale.y = original_scale.y * scale_factor
