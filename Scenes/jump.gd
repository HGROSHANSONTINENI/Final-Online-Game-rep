extends TouchScreenButton

func _ready() -> void:
	pressed.connect(_on_pressed)
	released.connect(_on_released)
	
	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		visible = false
		return
	
	get_tree().root.size_changed.connect(_update_position)
	_update_position()

func _update_position() -> void:
	var screen_size = get_viewport().get_visible_rect().size

	position.x = screen_size.x * 0.01 
	position.y = screen_size.y * 0.85  

func _on_pressed() -> void:
	modulate = Color(0.5, 0.5, 0.5, 1)

func _on_released() -> void:
	modulate = Color(1, 1, 1, 1)
