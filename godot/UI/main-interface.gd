extends CanvasLayer

@export var interaction_popup : Control

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
	Events.toggle_interacton_range.connect(_toggleInteractPopup)
	
	_toggleInteractPopup(false)

func _toggleInteractPopup(s : bool):
	interaction_popup.visible = s
	pass
