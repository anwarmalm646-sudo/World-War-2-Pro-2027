
extends Node3D

const ENEMY_COUNT := 6
const MOVE_SPEED := 5.0
const LOOK_SENSITIVITY := 0.003

var health := 100
var ammo := 30
var score := 0
var enemies: Array[Node3D] = []

var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var move_vector := Vector2.ZERO
var fire_requested := false

var hud: Label
var health_label: Label
var ammo_label: Label

func _ready():
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    create_world()
    create_player()
    create_enemies()
    create_hud()

func create_world():
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.55, 0.55)
    environment.environment = env
    add_child(environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -30, 0)
    sun.light_energy = 1.2
    add_child(sun)

    var ground := StaticBody3D.new()
    var ground_mesh := MeshInstance3D.new()
    var plane := BoxMesh.new()
    plane.size = Vector3(80, 1, 80)
    ground_mesh.mesh = plane
    ground_mesh.position.y = -0.5

    var ground_material := StandardMaterial3D.new()
    ground_material.albedo_color = Color(0.22, 0.25, 0.19)
    ground_mesh.material_override = ground_material
    ground.add_child(ground_mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(80, 1, 80)
    collision.shape = shape
    collision.position.y = -0.5
    ground.add_child(collision)
    add_child(ground)

    for i in range(12):
        var wall := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(3, randf_range(1.5, 4.0), 2)
        wall.mesh = mesh
        wall.position = Vector3(
            randf_range(-30, 30),
            mesh.size.y / 2.0,
            randf_range(-30, 30)
        )
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.28, 0.27, 0.23)
        wall.material_override = material
        add_child(wall)

func create_player():
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.6, 0)
    camera.current = true
    camera.fov = 75
    add_child(camera)

func create_enemies():
    for i in range(ENEMY_COUNT):
        var enemy := Node3D.new()
        enemy.position = Vector3(
            randf_range(-20, 20),
            0,
            randf_range(-25, -8)
        )

        var body := MeshInstance3D.new()
        var mesh := CapsuleMesh.new()
        mesh.radius = 0.4
        mesh.height = 1.8
        body.mesh = mesh

        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.35, 0.12, 0.09)
        body.material_override = material
        body.position.y = 0.9
        enemy.add_child(body)

        add_child(enemy)
        enemies.append(enemy)

func create_hud():
    var layer := CanvasLayer.new()
    add_child(layer)

    hud = Label.new()
    hud.position = Vector2(20, 20)
    hud.add_theme_font_size_override("font_size", 24)
    hud.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(hud)

    health_label = Label.new()
    health_label.position = Vector2(20, 60)
    health_label.add_theme_font_size_override("font_size", 22)
    health_label.add_theme_color_override("font_color", Color.GREEN)
    layer.add_child(health_label)

    ammo_label = Label.new()
    ammo_label.position = Vector2(20, 95)
    ammo_label.add_theme_font_size_override("font_size", 22)
    ammo_label.add_theme_color_override("font_color", Color.YELLOW)
    layer.add_child(ammo_label)

    var fire_button := Button.new()
    fire_button.text = "FIRE"
    fire_button.position = Vector2(900, 540)
    fire_button.size = Vector2(130, 90)
    layer.add_child(fire_button)
    fire_button.pressed.connect(shoot)

    update_hud()

func update_hud():
    hud.text = "WORLD WAR 2: PRO 2027 | SCORE: " + str(score)
    health_label.text = "HEALTH: " + str(health)
    ammo_label.text = "AMMO: " + str(ammo)

func _input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * LOOK_SENSITIVITY
        pitch -= event.relative.y * LOOK_SENSITIVITY
        pitch = clamp(pitch, -1.2, 1.2)
        rotation.y = yaw
        camera.rotation.x = pitch

    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta):
    var direction := Vector3.ZERO

    if Input.is_key_pressed(KEY_W):
        direction -= transform.basis.z
    if Input.is_key_pressed(KEY_S):
        direction += transform.basis.z
    if Input.is_key_pressed(KEY_A):
        direction -= transform.basis.x
    if Input.is_key_pressed(KEY_D):
        direction += transform.basis.x

    if direction.length() > 0:
        position += direction.normalized() * MOVE_SPEED * delta

    for enemy in enemies:
        if is_instance_valid(enemy):
            var distance := enemy.global_position.distance_to(global_position)
            if distance < 25.0:
                enemy.look_at(global_position, Vector3.UP)
                enemy.global_position = enemy.global_position.move_toward(
                    global_position,
                    1.2 * delta
                )

func shoot():
    if ammo <= 0:
        return

    ammo -= 1

    var space := get_world_3d().direct_space_state
    var origin := camera.global_position
    var end := origin + (-camera.global_transform.basis.z * 60.0)

    var query := PhysicsRayQueryParameters3D.create(origin, end)
    var result := space.intersect_ray(query)

    if not result.is_empty():
        var hit := result.collider
        for enemy in enemies:
            if is_instance_valid(enemy) and (
                hit == enemy or enemy.is_ancestor_of(hit)
            ):
                enemy.queue_free()
                enemies.erase(enemy)
                score += 100
                break

    update_hud()

