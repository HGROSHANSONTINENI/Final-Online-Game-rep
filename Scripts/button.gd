extends Button

@onready var line_edit = $"../LineEdit"

func _ready():
	pressed.connect(_on_button_pressed)

func _on_button_pressed():
	var game_name = line_edit.text.strip_edges()
	
	if game_name != "":
		# Call create_room in the lobby script instead
		var lobby = get_tree().current_scene.find_child("Creation")  # Or whatever your lobby node is called
		
		if lobby and lobby.has_method("create_room"):
			print("Creating room")
			lobby.create_room(game_name)
			line_edit.clear()
			
