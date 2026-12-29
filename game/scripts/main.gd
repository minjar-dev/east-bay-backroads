extends Node3D

@export var ground_size: float = 2000.0

func _ready() -> void:
    _build_ground()
    _load_road()
    _spawn_car()

func _build_ground() -> void:
    var ground: StaticBody3D = StaticBody3D.new()
    ground.name = "ground"
    add_child(ground)

    var collision: CollisionShape3D = CollisionShape3D.new()
    collision.name = "collision"
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(ground_size, 1.0, ground_size)
    collision.shape = shape
    ground.add_child(collision)

    var mesh: MeshInstance3D = MeshInstance3D.new()
    mesh.name = "mesh"
    var plane: PlaneMesh = PlaneMesh.new()
    plane.size = Vector2(ground_size, ground_size)
    mesh.mesh = plane
    ground.add_child(mesh)

func _load_road() -> void:
    var road_scene: PackedScene = load("res://assets/m1_road.gltf")
    if road_scene == null:
        push_warning("Could not load res://assets/m1_road.gltf")
        return
    var road_instance: Node3D = road_scene.instantiate()
    road_instance.name = "road"
    add_child(road_instance)

func _spawn_car() -> void:
    var car: CharacterBody3D = CharacterBody3D.new()
    car.name = "car"

    # Attach driving script BEFORE entering tree so _ready uses it
    var car_script: Script = load("res://scripts/car.gd")
    car.set_script(car_script)

    # Car mesh (box)
    var car_mesh: MeshInstance3D = MeshInstance3D.new()
    car_mesh.name = "car_mesh"
    var box: BoxMesh = BoxMesh.new()
    box.size = Vector3(2.0, 1.0, 4.0)
    car_mesh.mesh = box
    car.add_child(car_mesh)

    # Camera pivot (follows car)
    var pivot: Node3D = Node3D.new()
    pivot.name = "camera_pivot"
    car.add_child(pivot)

    # Chase camera (position set by car.gd _ready)
    var cam: Camera3D = Camera3D.new()
    cam.name = "chase_camera"
    var cam_t: Transform3D = cam.transform
    cam_t.origin = Vector3(0.0, 4.0, -7.0)
    cam.transform = cam_t
    pivot.add_child(cam)

    # Add car to tree LAST so car._ready() runs with all children present
    add_child(car)
