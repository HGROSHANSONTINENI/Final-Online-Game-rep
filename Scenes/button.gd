extends Button

func _ready() -> void:
	pressed.connect(_on_back_to_menu_pressed)

	gui_input.connect(_on_gui_input)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_on_back_to_menu_pressed()

func _on_back_to_menu_pressed() -> void:
	multiplayer.multiplayer_peer = null
	get_tree().change_scene_to_file("res://Scenes/Menu.tscn")
