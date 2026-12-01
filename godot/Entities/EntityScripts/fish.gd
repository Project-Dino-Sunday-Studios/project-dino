class_name EnvironmentFish
extends RigidBody3D

enum FishState {
	IDLE,
	FISHING,
	FAIL
}
signal fish_remove

@export var fish_mesh: MeshInstance3D
@export var reel_collision: CollisionShape3D
@export var fish_boost: PackedScene
@export var fish_boost_detector: Area3D
@export var capture_detector: Area3D
@export var fight_timer: Timer
@export var fishing_UI: CanvasLayer
@export var stamina_bar: ProgressBar

@export var fish_data: FishData

var current_player: CharacterBody3D
var target_position: Vector3
var direction_to_target_position: Vector3

var boost_interval: float = 2.5
var boost_spacing: float = 2.3
var boost_horizontal_variance: float = 3.5
var constant_velocity_dampening: float = .7
var stamina_drain_rate: float = 20.0
var minimum_fishing_distance: float = -1

## Player fishing variables
var max_stamina: float = -1
var current_stamina: float = -1
var effective_reel_power: float = -1
var boost_power: float = -1
var boost_stamina: float = -1
var player_boost_cost: float = -1


@onready var current_state: FishState = FishState.IDLE


func _ready() -> void:
	fish_boost_detector.area_entered.connect(
		func(boost):
			if boost is FishBoost:
				var got_boost: FishBoost = boost
				got_boost.queue_free()
				activate_boost()
	)
	
	capture_detector.area_entered.connect(
		func(_fish_catcher):
			end_fishing()
	)
	
	fight_timer.timeout.connect(_fight_back)
	mass = fish_data.mass
	minimum_fishing_distance = fish_data.minimum_fishing_distance


func _physics_process(delta: float) -> void:
	if current_state == FishState.FISHING:
		if not current_player:
			push_error("Player is not defined for fishing!!")
			return
		look_at(target_position)
		direction_to_target_position = global_position.direction_to(target_position)
		
		#global_position = global_position.move_toward(target_position, reel_speed * delta)
		
		if Input.is_action_pressed("move_left"):
			global_position += global_basis.x.normalized() * effective_reel_power * delta
		if Input.is_action_pressed("move_right"):
			global_position += -global_basis.x.normalized() * effective_reel_power * delta
		
		if Input.is_action_just_pressed("fish"):
			_manual_boost()
		
		_change_stamina_bar(delta)
	
	elif current_state == FishState.FAIL:
		global_position = global_position.lerp(global_position - Vector3(0,10,0), delta*1.5)
		fish_mesh.lod_bias = lerp(fish_mesh.lod_bias, 0.0, delta*40)
		await get_tree().create_timer(.25).timeout
		end_fishing()
		


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if current_state == FishState.FISHING:
		if(effective_reel_power == -1):
			assert(false, "Fish's reel power variable was never set from player's reel power!")
		
		## Reel in the fish, proportional to the player's reel power, inversely proportional to mass
		var constant_reeling_velocity: Vector3 = direction_to_target_position * effective_reel_power
		state.linear_velocity = state.linear_velocity.move_toward(constant_reeling_velocity, constant_velocity_dampening)


func _change_stamina_bar(delta: float) -> void:
	current_stamina -= stamina_drain_rate * delta
	stamina_bar.value = current_stamina
	
	if stamina_bar.value <= 0:
		current_state = FishState.FAIL


func _set_up_UI() -> void:
	stamina_bar.max_value = max_stamina


func _fight_back() -> void:
	# How often this is checked depends on the fish_data.fight_check_frequency
	if randf_range(1, 100) < fish_data.erraticism:
		var fight_angle: float = randf_range(fish_data.min_fight_angle, fish_data.max_fight_angle)
		var fight_direction: Vector3 = direction_to_target_position.rotated(Vector3.UP, deg_to_rad(fight_angle))
		apply_central_impulse(fight_direction * fish_data.fight_power)


func _manual_boost() -> void:
	apply_central_impulse(direction_to_target_position * boost_power)
	current_stamina -= player_boost_cost


func activate_boost() -> void:
	if boost_power == -1 or boost_stamina == -1:
		assert(false, "One of Fish's boost variables was never set from player's boost power!")
	apply_central_impulse(direction_to_target_position * boost_power)
	current_stamina += boost_stamina


func activate_fishing(player: CharacterBody3D) -> void:
	if current_state == FishState.FISHING:
		return
	
	current_state = FishState.FISHING
	Global.current_player_state = Global.PlayerState.FISH
	fight_timer.wait_time = fish_data.fight_check_frequency
	fight_timer.start()
	fishing_UI.visible = true
	current_player = player
	max_stamina = PlayerStats.max_stamina
	current_stamina = max_stamina
	boost_power = PlayerStats.boost_power
	boost_stamina = PlayerStats.boost_stamina
	player_boost_cost = PlayerStats.manual_boost_cost
	
	_set_up_UI()
	effective_reel_power = PlayerStats.reel_strength * 1/mass ## Make effective reel power inversely proportional to fish's mass
	
	target_position = current_player.global_position - Vector3(0, 0, 0)
	look_at(target_position)
	
	var distance_to_player: float = global_position.distance_to(player.global_position)
	
	if minimum_fishing_distance != -1 and distance_to_player < minimum_fishing_distance:
		var vector_to_min_location: Vector3 = (minimum_fishing_distance - distance_to_player) * -global_position.direction_to(player.global_position)
		vector_to_min_location.y = 0.0
		var min_distance_location: Vector3 = global_position + vector_to_min_location
		#TODO: Make fish dash away when the player hooks too close to the fish?
		var tween: Tween = create_tween()
		tween.tween_property(self, "global_position", min_distance_location, 0.3)
		await tween.finished
		
		distance_to_player = minimum_fishing_distance
	
	capture_detector.process_mode = Node.PROCESS_MODE_INHERIT
	
	var num_boosts: int = int(distance_to_player / boost_interval)
	for i in range(1, num_boosts+1):
		var boost: FishBoost = fish_boost.instantiate()
		add_child(boost)
		boost.global_position = global_position + (-global_basis.z * i * boost_spacing)
		boost.global_position += global_basis.x.normalized() * randf_range(-boost_horizontal_variance, boost_horizontal_variance)


func end_fishing() -> void:
	fish_remove.emit()
	if current_state != FishState.FAIL:
		Global.current_player_state = Global.PlayerState.ARRANGE_INVENTORY
		var fish_type := Fish.FishType.values().pick_random() as Fish.FishType
		Events.catch_fish.emit(fish_type)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Global.current_player_state = Global.PlayerState.AIM
	queue_free()
	# Signal for after fishing
