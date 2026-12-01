extends CanvasLayer

@export var leave_button: Button

@export var name_object : RichTextLabel
@export var character_sprite : Sprite2D
@export var background : TextureRect

@export var shop_menu : Control
@export var quest_menu : Control

@export var animator : AnimationPlayer

func _setup_interaction(npc : NPC.NPCData):
	name_object.text = npc.name
	character_sprite.texture = npc.sprite
	#background.texture = npc.background_sprite
	match npc.type:
		NPC.NPC_type.SHOP: #enable shop UI
			shop_menu.show()
			quest_menu.hide()
			pass
		NPC.NPC_type.QUEST: #enable quest UI
			shop_menu.hide()
			quest_menu.show()
			pass
	pass
	
func _ready() -> void:
	Events.start_interaction.connect(_start_interact)
	hide()

func _physics_process(_delta: float) -> void:
	#if Input.is_action_just_pressed("interact"):
		#_start_interact()
		#
	pass

func _start_interact(npc : NPC.NPCData):
	_setup_interaction(npc)
	animator.play("open")
	_toggle_interact(true)
	pass
	
func _toggle_interact(state: bool) -> void:
	visible = state
	
	if(visible):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_leave_button_pressed() -> void:
	animator.play("close")
	await animator.animation_finished
	hide()
	_toggle_interact(false)
	

func _on_button_pressed() -> void:
	Events.clear_inventory.emit()
	pass # Replace with function body.
