extends CharacterBody3D

var marker = preload("res://scripts/components/contact_marker.gd").new()
var boosts = preload("res://scripts/systems/boosts.gd").new()

const WALK_SPEED = 3.5
const RUN_SPEED = 6.0
const NITRO_SPEED = 10.0
const NITRO_DURATION = 2.0
const NITRO_COOLDOWN = 8.0

var nitro_remaining: float = 0.0
var nitro_cooldown_remaining: float = 0.0
var nitro_key_was_pressed: bool = false
var touch_nitro_requested: bool = false
const ROLL_SPEED = 2.25
const ROLL_DURATION = 0.50
const ROLL_COOLDOWN = 1.2

var terrain_motion: Callable
var touch_direction = Vector2.ZERO
var touch_run = false

var action_remaining: float = 0.0
var active_action: String = ""

var roll_direction = Vector3.ZERO
var roll_cooldown_remaining: float = 0.0
var roll_key_was_pressed: bool = false

@onready var model: Node3D = $ASH
@onready var animation: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer

func _physics_process(delta: float) -> void:

    if nitro_remaining > 0.0:
        nitro_remaining = maxf(nitro_remaining - delta, 0.0)

        if nitro_remaining == 0.0:
            nitro_cooldown_remaining = NITRO_COOLDOWN
            print("NITRO FINISHED!")
    elif nitro_cooldown_remaining > 0.0:
        nitro_cooldown_remaining = maxf(
            nitro_cooldown_remaining - delta - boosts.recharge(delta), 0.0
        )

        if nitro_cooldown_remaining == 0.0:
            print("NITRO READY!")

    boosts.tick(delta)
    var nitro_key = Input.is_physical_key_pressed(KEY_Q)
    var nitro_pressed = (
        (nitro_key and not nitro_key_was_pressed)
        or touch_nitro_requested
    )

    nitro_key_was_pressed = nitro_key
    touch_nitro_requested = false

    roll_cooldown_remaining = maxf(
        roll_cooldown_remaining - delta, 0.0
    )

    var roll_key = false
    var roll_pressed = roll_key and not roll_key_was_pressed
    roll_key_was_pressed = roll_key

    if not is_on_floor():
        velocity.y -= 9.8 * delta
    else:
        velocity.y = 0.0

    if action_remaining > 0.0:
        action_remaining = maxf(action_remaining - delta, 0.0)

        if active_action == "ash_actions/roll_in_place":
            velocity.x = roll_direction.x * ROLL_SPEED
            velocity.z = roll_direction.z * ROLL_SPEED
        else:
            velocity.x = 0.0
            velocity.z = 0.0

        move_and_slide()

        if active_action == "ash_actions/roll_in_place" and is_on_wall():
            action_remaining = 0.0
            velocity.x = 0.0
            velocity.z = 0.0

        return

    active_action = ""

    var direction = Vector3.ZERO

    if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
        direction.z -= 1

    if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
        direction.z += 1

    if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
        direction.x -= 1

    if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
        direction.x += 1

    direction = direction.normalized() if direction != Vector3.ZERO else Vector3(touch_direction.x, 0.0, touch_direction.y)

    if roll_pressed and roll_cooldown_remaining <= 0.0:

        if direction.length() > 0.0:
            roll_direction = direction.normalized()
        else:
            roll_direction = Vector3(
                sin(model.rotation.y),
                0.0,
                cos(model.rotation.y)
            )

        if start_action("ash_actions/roll_in_place", ROLL_DURATION):
            model.rotation.y = atan2(
                roll_direction.x,
                roll_direction.z
            )

            roll_cooldown_remaining = ROLL_COOLDOWN
            move_and_slide()
            return

    if nitro_pressed and nitro_remaining <= 0.0 and nitro_cooldown_remaining <= 0.0:
        if direction.length() > 0.0:
            nitro_remaining = NITRO_DURATION
            marker.highlight(Color("#FFB329"), NITRO_DURATION, 5)
            print("NITRO ACTIVATED!")

    var nitro_active = nitro_remaining > 0.0

    var running = Input.is_physical_key_pressed(KEY_SHIFT) or touch_run or nitro_active
    var speed = NITRO_SPEED if nitro_active else (RUN_SPEED if running else WALK_SPEED)

    if not nitro_active:
        speed *= boosts.speed_factor()
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    if terrain_motion.is_valid():
        velocity = terrain_motion.call(velocity, delta)

    if direction.length() > 0:
        var target_angle = atan2(direction.x, direction.z)

        model.rotation.y = lerp_angle(
            model.rotation.y,
            target_angle,
            minf(delta * 12.0, 1.0)
        )

        play_animation("Running" if running else "walking_2_inplace")
    else:
        play_animation("Idle")

    move_and_slide()

func start_action(animation_name: String, duration: float, interrupt: bool = false) -> bool:

    if action_remaining > 0.0 and not interrupt:
        return false

    if animation == null or not animation.has_animation(animation_name):
        return false

    active_action = animation_name
    action_remaining = duration

    velocity.x = 0.0
    velocity.z = 0.0

    var clip: Animation = animation.get_animation(animation_name)
    var playback_speed = maxf(clip.length / duration, 0.01)

    animation.play(animation_name, 0.1, playback_speed)

    return true

func play_animation(animation_name: String) -> void:

    if animation and animation.has_animation(animation_name):

        if animation.current_animation != animation_name or not animation.is_playing():
            animation.play(animation_name, 0.11 if animation_name == "Running" else 0.18, 1.0)


func _ready() -> void:
    add_child(preload("res://scripts/components/nitro_effects.gd").new())
    marker.attach(self, 0.0, 0.48, Color("#6FFFE4"))
    prepare_roll_animation()


func prepare_roll_animation() -> void:
    if animation == null:
        return

    var original: Animation = animation.get_animation(
        "Forward_Roll_and_Fire"
    )

    if original == null:
        return

    var clip: Animation = original.duplicate(true) as Animation
    var corrected_tracks: int = 0

    for track in range(clip.get_track_count()):

        if clip.track_get_type(track) != Animation.TYPE_POSITION_3D:
            continue

        var path: NodePath = clip.track_get_path(track)

        if path.get_subname_count() > 0:
            var bone_name: String = String(
                path.get_subname(0)
            ).to_lower()

            if not ("hips" in bone_name or "root" in bone_name or "pelvis" in bone_name):
                continue

        if clip.track_get_key_count(track) == 0:
            continue

        if clip.track_is_compressed(track):
            push_warning("ROLL: compressed animation track.")
            return

        var initial: Vector3 = clip.track_get_key_value(track, 0)

        for key in range(clip.track_get_key_count(track)):
            var point: Vector3 = clip.track_get_key_value(track, key)

            point.x = initial.x
            point.z = initial.z

            clip.track_set_key_value(track, key, point)

        corrected_tracks += 1

    if corrected_tracks == 0:
        push_warning("ROLL: no root position tracks found.")
        return

    clip.loop_mode = Animation.LOOP_NONE

    var library = AnimationLibrary.new()
    library.add_animation("roll_in_place", clip)
    animation.add_animation_library("ash_actions", library)

    print("ROLL IN PLACE READY: ", corrected_tracks)