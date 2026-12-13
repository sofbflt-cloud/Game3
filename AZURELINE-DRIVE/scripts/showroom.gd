extends Node3D
class_name AzurelineShowroom

const FLOOR_Y := 9.82

func build() -> void:
	_build_floor()
	_build_backdrop()
	_build_architecture()
	_build_display_platform()
	_build_lighting()
	_build_brand_details()

func _build_floor() -> void:
	var floor_mat := _material(Color(0.035, 0.055, 0.067), 0.25, 0.62)
	_add_box("Polished_Showroom_Floor", Vector3(42.0, 0.46, 34.0), Vector3(0.0, 9.59, 0.0), floor_mat)
	var inset_mat := _material(Color(0.07, 0.13, 0.16), 0.30, 0.78)
	_add_box("Floor_Inlay_Left", Vector3(0.055, 0.018, 25.0), Vector3(-14.6, 9.83, 0.0), inset_mat)
	_add_box("Floor_Inlay_Right", Vector3(0.055, 0.018, 25.0), Vector3(14.6, 9.83, 0.0), inset_mat)
	_add_box("Floor_Inlay_Front", Vector3(28.0, 0.018, 0.055), Vector3(0.0, 9.83, 11.2), inset_mat)

func _build_backdrop() -> void:
	var glass := _material(Color(0.055, 0.16, 0.19, 0.40), 0.10, 0.34)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box("Panoramic_Tinted_Glass", Vector3(34.0, 7.3, 0.18), Vector3(0.0, 14.1, -13.0), glass)
	var dark := _material(Color(0.012, 0.025, 0.032), 0.32, 0.45)
	_add_box("Rear_Header", Vector3(38.0, 0.55, 0.72), Vector3(0.0, 18.0, -13.0), dark)
	_add_box("Rear_Sill", Vector3(38.0, 0.48, 0.72), Vector3(0.0, 10.5, -13.0), dark)
	var frame := _material(Color(0.10, 0.20, 0.23), 0.26, 0.82)
	for i in range(13):
		var x := -16.0 + float(i) * 2.67
		_add_box("Glass_Mullion_%02d" % i, Vector3(0.075, 7.4, 0.34), Vector3(x, 14.1, -12.92), frame)
	var horizon := _material(Color(0.06, 0.29, 0.34), 0.22, 0.72)
	horizon.emission_enabled = true
	horizon.emission = Color(0.015, 0.12, 0.16)
	_add_box("Horizon_Light_Line", Vector3(33.0, 0.035, 0.05), Vector3(0.0, 11.15, -12.76), horizon)

func _build_architecture() -> void:
	var structure := _material(Color(0.018, 0.034, 0.044), 0.36, 0.60)
	var trim := _material(Color(0.12, 0.22, 0.25), 0.24, 0.86)
	for x in [-17.0, 17.0]:
		for z in [-11.0, 10.0]:
			_add_box("Showroom_Pillar_%s_%s" % [str(x), str(z)], Vector3(0.62, 8.2, 0.72), Vector3(x, 13.9, z), structure)
		_add_box("Side_Beam_%s" % str(x), Vector3(0.72, 0.42, 25.0), Vector3(x, 18.05, 0.0), trim)
	_add_box("Front_Ceiling_Beam", Vector3(35.0, 0.48, 0.7), Vector3(0.0, 18.0, 11.2), structure)
	_add_box("Rear_Ceiling_Beam", Vector3(35.0, 0.48, 0.7), Vector3(0.0, 18.0, -12.0), structure)
	var slat_mat := _material(Color(0.025, 0.050, 0.062), 0.44, 0.30)
	var slat_mesh := BoxMesh.new()
	slat_mesh.size = Vector3(0.055, 5.8, 0.14)
	var slats := MultiMesh.new()
	slats.transform_format = MultiMesh.TRANSFORM_3D
	slats.mesh = slat_mesh
	slats.instance_count = 19
	for i in range(19):
		var x := -11.8 + float(i) * 1.31
		slats.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 14.0, -11.95)))
	var slat_instance := MultiMeshInstance3D.new()
	slat_instance.name = "Rear_Acoustic_Slats"
	slat_instance.multimesh = slats
	slat_instance.material_override = slat_mat
	add_child(slat_instance)
	var cyan := _material(Color(0.10, 0.68, 0.76), 0.24, 0.45)
	cyan.emission_enabled = true
	cyan.emission = Color(0.03, 0.28, 0.35)
	_add_box("Left_Architectural_Light", Vector3(0.07, 6.3, 0.06), Vector3(-16.58, 14.2, 0.0), cyan)
	_add_box("Right_Architectural_Light", Vector3(0.07, 6.3, 0.06), Vector3(16.58, 14.2, 0.0), cyan)

func _build_display_platform() -> void:
	var base_mat := _material(Color(0.025, 0.038, 0.046), 0.22, 0.74)
	var platform := MeshInstance3D.new()
	platform.name = "Rotating_Display_Plinth"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 5.5
	cylinder.bottom_radius = 5.72
	cylinder.height = 0.30
	cylinder.radial_segments = 96
	platform.mesh = cylinder
	platform.material_override = base_mat
	platform.position = Vector3(0.0, 9.99, 0.0)
	add_child(platform)
	var ring_mat := _material(Color(0.10, 0.72, 0.80), 0.22, 0.48)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.02, 0.24, 0.30)
	_add_ring_instances(5.28, 64, ring_mat, "Plinth_Inner_Light_Ring")
	_add_ring_instances(5.58, 64, ring_mat, "Plinth_Outer_Light_Ring")
	var centre_mat := _material(Color(0.055, 0.075, 0.084), 0.20, 0.66)
	_add_box("Vehicle_Alignment_Mark", Vector3(0.035, 0.018, 8.2), Vector3(0.0, 10.16, 0.0), centre_mat)

func _build_lighting() -> void:
	var key := SpotLight3D.new()
	key.name = "Hero_Vehicle_Key_Light"
	key.position = Vector3(0.0, 19.0, 4.5)
	key.rotation.x = deg_to_rad(-90.0)
	key.light_color = Color(0.78, 0.91, 1.0)
	key.light_energy = 4.2
	key.spot_range = 25.0
	key.spot_angle = 62.0
	key.shadow_enabled = true
	add_child(key)
	for side in [-1.0, 1.0]:
		var fill := SpotLight3D.new()
		fill.name = "Vehicle_Fill_%s" % str(side)
		fill.position = Vector3(side * 8.0, 16.5, 1.0)
		fill.rotation = Vector3(deg_to_rad(-74.0), deg_to_rad(side * 25.0), 0.0)
		fill.light_color = Color(0.30, 0.72, 0.82) if side < 0.0 else Color(1.0, 0.58, 0.34)
		fill.light_energy = 2.1
		fill.spot_range = 19.0
		fill.spot_angle = 48.0
		fill.shadow_enabled = false
		add_child(fill)
	var soft := OmniLight3D.new()
	soft.name = "Showroom_Soft_Fill"
	soft.position = Vector3(0.0, 15.0, 2.0)
	soft.light_color = Color(0.46, 0.69, 0.76)
	soft.light_energy = 0.65
	soft.omni_range = 24.0
	add_child(soft)

func _build_brand_details() -> void:
	var logo_line := _material(Color(0.88, 0.96, 0.98), 0.28, 0.36)
	logo_line.emission_enabled = true
	logo_line.emission = Color(0.12, 0.30, 0.34)
	_add_box("Azureline_Sign_Backplate", Vector3(7.4, 1.15, 0.22), Vector3(0.0, 17.0, -12.62), _material(Color(0.012, 0.027, 0.035), 0.35, 0.52))
	var sign := Label3D.new()
	sign.name = "Azureline_Showroom_Sign"
	sign.text = "AZURELINE"
	sign.position = Vector3(0.0, 16.78, -12.48)
	sign.font_size = 72
	sign.pixel_size = 0.012
	sign.modulate = Color(0.80, 0.94, 0.98)
	sign.outline_size = 6
	sign.outline_modulate = Color(0.012, 0.026, 0.034)
	add_child(sign)
	_add_box("Brand_Accent_Left", Vector3(0.07, 0.55, 0.07), Vector3(-3.45, 17.0, -12.45), logo_line)
	_add_box("Brand_Accent_Right", Vector3(0.07, 0.55, 0.07), Vector3(3.45, 17.0, -12.45), logo_line)

func _add_ring_instances(radius: float, count: int, material: Material, object_name: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.14, 0.025, 0.035)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var position := Vector3(cos(angle) * radius, 10.155, sin(angle) * radius)
		var basis := Basis(Vector3.UP, -angle)
		multimesh.set_instance_transform(i, Transform3D(basis, position))
	var instance := MultiMeshInstance3D.new()
	instance.name = object_name
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)

func _add_box(object_name: String, dimensions: Vector3, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = object_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.rotation = rotation
	add_child(instance)
	return instance

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
