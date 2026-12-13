extends RefCounted
class_name CarFactory

const CAR_MODEL = preload("res://assets/models/porsche_911_gt3rs_custom.glb")

static func create_car(paint: Color = Color(0.96, 0.72, 0.12), car_name: String = "AZ-911") -> Node3D:
	var root := Node3D.new()
	root.name = car_name
	var model := CAR_MODEL.instantiate()
	model.name = "GT3_RS_INSPIRED_VISUAL"
	root.add_child(model)
	var paint_nodes: Array[MeshInstance3D] = []
	for node_name in ["Painted_Bodywork"]:
		var mesh_node := model.find_child(node_name, true, false) as MeshInstance3D
		if mesh_node:
			paint_nodes.append(mesh_node)
	var wheel_nodes: Array[Node3D] = []
	var steer_nodes: Array[Node3D] = []
	for code in ["FL", "FR", "RL", "RR"]:
		var pivot := model.find_child("Wheel_%s" % code, true, false) as Node3D
		if pivot:
			wheel_nodes.append(pivot)
			if code in ["FL", "FR"]:
				steer_nodes.append(pivot)
	root.set_meta("wheel_nodes", wheel_nodes)
	root.set_meta("front_wheel_nodes", steer_nodes)
	root.set_meta("wheel_spin_axis", Vector3.RIGHT)
	root.set_meta("paint_nodes", paint_nodes)
	root.set_meta("wheel_steer", 0.0)
	set_paint(root, paint)
	_add_headlights(root)
	_add_brake_glow(root)
	_add_license_plates(root)
	return root

# Traffic is deliberately simplified to preserve the GPU budget for the hero car.
static func create_traffic_car(paint: Color, car_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = car_name
	var body_mat := _material(paint, 0.28, 0.62)
	var glass_mat := _material(Color(0.025, 0.075, 0.095), 0.16, 0.32)
	var trim_mat := _material(Color(0.075, 0.09, 0.105), 0.48, 0.12)
	var lamp_mat := _material(Color(0.80, 0.92, 1.0), 0.2, 0.1)
	var tail_mat := _material(Color(0.86, 0.10, 0.065), 0.25, 0.05)
	_add_box(root, "Traffic_Body", Vector3(1.94, 0.62, 4.3), Vector3(0.0, 0.68, 0.0), body_mat)
	_add_box(root, "Traffic_Bonnet", Vector3(1.82, 0.20, 1.22), Vector3(0.0, 1.01, -1.32), body_mat)
	_add_box(root, "Traffic_Cabin", Vector3(1.52, 0.78, 1.82), Vector3(0.0, 1.25, 0.20), glass_mat)
	_add_box(root, "Traffic_Roof", Vector3(1.38, 0.12, 1.05), Vector3(0.0, 1.68, 0.22), body_mat)
	_add_box(root, "Traffic_Front_Bumper", Vector3(1.84, 0.18, 0.20), Vector3(0.0, 0.43, -2.18), trim_mat)
	_add_box(root, "Traffic_Rear_Bumper", Vector3(1.84, 0.18, 0.20), Vector3(0.0, 0.43, 2.18), trim_mat)
	for x in [-0.67, 0.67]:
		_add_box(root, "Traffic_Headlamp", Vector3(0.34, 0.15, 0.06), Vector3(x, 0.82, -2.18), lamp_mat)
		_add_box(root, "Traffic_TailLamp", Vector3(0.34, 0.15, 0.06), Vector3(x, 0.82, 2.18), tail_mat)
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.39
	wheel_mesh.bottom_radius = 0.39
	wheel_mesh.height = 0.28
	wheel_mesh.radial_segments = 16
	var wheel_nodes: Array[Node3D] = []
	for x in [-0.99, 0.99]:
		for z in [-1.37, 1.37]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Traffic_Wheel"
			wheel.mesh = wheel_mesh
			wheel.material_override = trim_mat
			wheel.position = Vector3(x, 0.40, z)
			wheel.rotation.z = PI * 0.5
			root.add_child(wheel)
			wheel_nodes.append(wheel)
	root.set_meta("wheel_nodes", wheel_nodes)
	root.set_meta("wheel_spin_axis", Vector3.UP)
	return root

static func set_paint(car: Node3D, color: Color) -> void:
	if not car.has_meta("paint_nodes"):
		return
	var nodes: Array = car.get_meta("paint_nodes")
	for node in nodes:
		if not is_instance_valid(node):
			continue
		var source := node.get_active_material(0) as StandardMaterial3D
		if source:
			var material := source.duplicate() as StandardMaterial3D
			material.albedo_color = color
			material.metallic = 0.82
			material.roughness = 0.20
			material.clearcoat_enabled = true
			material.clearcoat = 0.9
			node.set_surface_override_material(0, material)

static func set_wheel_spin(car: Node3D, amount: float) -> void:
	if not car.has_meta("wheel_nodes"):
		return
	var wheels: Array = car.get_meta("wheel_nodes")
	var axis: Vector3 = car.get_meta("wheel_spin_axis", Vector3.RIGHT)
	for wheel in wheels:
		if is_instance_valid(wheel):
			wheel.rotate_object_local(axis, amount)

static func set_wheel_steer(car: Node3D, amount: float) -> void:
	if not car.has_meta("front_wheel_nodes"):
		return
	var previous := float(car.get_meta("wheel_steer", 0.0))
	var delta_angle := clampf(amount, -1.0, 1.0) * deg_to_rad(25.0) - previous
	var wheels: Array = car.get_meta("front_wheel_nodes")
	for wheel in wheels:
		if is_instance_valid(wheel):
			wheel.rotate_y(delta_angle)
	car.set_meta("wheel_steer", clampf(amount, -1.0, 1.0) * deg_to_rad(25.0))

static func set_license_plate_visible(car: Node3D, enabled: bool) -> void:
	if car.has_meta("license_plates"):
		var plates := car.get_meta("license_plates") as Node3D
		if is_instance_valid(plates):
			plates.visible = enabled

static func _add_license_plates(root: Node3D) -> void:
	var group := Node3D.new()
	group.name = "License_Plates"
	root.add_child(group)
	var plate_material := StandardMaterial3D.new()
	plate_material.albedo_color = Color(0.012, 0.020, 0.027)
	plate_material.metallic = 0.22
	plate_material.roughness = 0.32
	for is_rear in [false, true]:
		var plate := MeshInstance3D.new()
		plate.name = "Rear_Plate" if is_rear else "Front_Plate"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.82, 0.19, 0.035)
		plate.mesh = mesh
		plate.material_override = plate_material
		plate.position = Vector3(0.0, 0.64, 2.40 if is_rear else -2.43)
		plate.rotation.y = PI if is_rear else 0.0
		group.add_child(plate)
		var text := Label3D.new()
		text.name = "Plate_Text"
		text.text = "AZURELINE"
		text.position = Vector3(0.0, 0.64, 2.421 if is_rear else -2.451)
		text.rotation.y = PI if is_rear else 0.0
		text.font_size = 34
		text.pixel_size = 0.003
		text.modulate = Color(0.90, 0.96, 0.98)
		text.outline_size = 3
		text.outline_modulate = Color(0.005, 0.012, 0.018)
		group.add_child(text)
	root.set_meta("license_plates", group)

static func _add_headlights(root: Node3D) -> void:
	for x in [-0.58, 0.58]:
		var light := SpotLight3D.new()
		light.position = Vector3(x, 0.83, -2.38)
		light.light_color = Color(0.70, 0.87, 1.0)
		light.light_energy = 1.2
		light.spot_range = 48.0
		light.spot_angle = 24.0
		root.add_child(light)

static func _add_brake_glow(root: Node3D) -> void:
	for x in [-0.56, 0.56]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, 0.78, 2.42)
		light.light_color = Color(1.0, 0.025, 0.015)
		light.light_energy = 0.0
		light.omni_range = 5.0
		light.name = "Brake_Light_%s" % str(x)
		root.add_child(light)

static func set_brake_lights(car: Node3D, enabled: bool) -> void:
	for child in car.get_children():
		if child is OmniLight3D and String(child.name).begins_with("Brake_Light_"):
			(child as OmniLight3D).light_energy = 1.8 if enabled else 0.0

static func _add_box(parent: Node3D, object_name: String, dimensions: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = object_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

static func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
