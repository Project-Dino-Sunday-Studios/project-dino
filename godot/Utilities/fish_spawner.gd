extends Node3D

const FISH_OBJ = preload("res://Entities/fish.tscn")
@export var timer : Timer
@export var collider : CollisionShape3D
@export var area : Area3D
var xzBounds : Vector4

@export_range(1,10) var max_fish : float = 4
var current_fish : float = 0
@export_range(1,30) var fish_spawn_interval : float = 5

@export_range(0,5) var rising_time : float = 2

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	xzBounds = bounds()
	timer.start(0.5)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	

func spawn_fish():
	if (FISH_OBJ == null): #null check!
		return
		
	if (current_fish > max_fish + 1):#if over max amt, skip
		return
	
	var f = FISH_OBJ.instantiate() as EnvironmentFish
	f.fish_remove.connect(remove_fish)
	get_tree().current_scene.add_child(f)
	var randomX = randf_range(xzBounds.x, xzBounds.y)
	var randomZ = randf_range(xzBounds.z, xzBounds.w)
	var position_to_move = Vector3(randomX, global_position.y, randomZ)
	
	#rising animation
	var tween = create_tween().set_parallel()
	f.scale = Vector3.ONE / 2
	f.global_position = position_to_move - Vector3(0,3,0)
	tween.tween_property(f, "global_position:y", global_position.y, rising_time)
	tween.tween_property(f, "scale", Vector3.ONE, rising_time)
	
	print("spawning fish, current fish: ",current_fish)
	current_fish += 1
	
	timer.start(fish_spawn_interval)
	pass
	
func bounds() -> Vector4:
	var half_size = collider.shape.size / 2
	var origin = collider.global_position
	var bounds = Vector4(origin.x - half_size.x, origin.x + half_size.x, origin.z - half_size.z, origin.z + half_size.z)
	return bounds
	
func remove_fish():
	current_fish -= 1
	print("removing fish, current fish: ",current_fish)

func _on_timer_timeout() -> void:
	if (current_fish < max_fish):
		spawn_fish()
