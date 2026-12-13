extends Node3D
class_name RoadWorld

const SAMPLE_COUNT := 720
const TRACK_RX := 900.0
const TRACK_RZ := 1080.0
const TRACK_HEIGHT := 10.0
const ROAD_HALF_WIDTH := 8.4

var track_length: float = 0.0
var _points: Array[Vector3] = []
var _cumulative: PackedFloat32Array = PackedFloat32Array()
var _random := RandomNumberGenerator.new()

func build() -> void:
	_random.seed = 20261212
	_build_track_samples()
	_build_ocean()
	_build_island()
	_build_road()
	_build_forest()
	_build_palm_line()
	_build_mountains()
	_build_landmarks()

func _build_track_samples() -> void:
	_points.clear()
	_cumulative.clear()
	track_length = 0.0
	for i in range(SAMPLE_COUNT + 1):
		var a := TAU * float(i) / float(SAMPLE_COUNT)
		var x := TRACK_RX * sin(a) + 19.0 * sin(a * 3.0) + 7.0 * sin(a * 7.0)
		var z := TRACK_RZ * cos(a) + 16.0 * cos(a * 2.0) + 5.0 * sin(a * 5.0)
		var p := Vector3(x, TRACK_HEIGHT, z)
		_points.append(p)
		if i == 0:
			_cumulative.append(0.0)
		else:
			track_length += p.distance_to(_points[i - 1])
			_cumulative.append(track_length)

func get_sample(distance: float) -> Dictionary:
	if _points.size() < 3:
		return {"position": Vector3.ZERO, "tangent": Vector3.FORWARD, "side": Vector3.RIGHT}
	var d := fposmod(distance, track_length)
	var lo := 0
	var hi := _cumulative.size() - 2
	while lo < hi:
		var mid := int((lo + hi) / 2)
		if _cumulative[mid + 1] < d:
			lo = mid + 1
		else:
			hi = mid
	var idx := lo
	var next_idx := idx + 1
	var span := maxf(0.001, _cumulative[next_idx] - _cumulative[idx])
	var f := clampf((d - _cumulative[idx]) / span, 0.0, 1.0)
	var p := _points[idx].lerp(_points[next_idx], f)
	var tangent := (_points[min(next_idx + 1, _points.size() - 1)] - _points[maxi(idx - 1, 0)]).normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	return {"position": p, "tangent": tangent, "side": side}

func _build_ocean() -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = "Deep_Blue_Ocean"
	var plane := PlaneMesh.new()
	plane.size = Vector2(5200.0, 5200.0)
	plane.subdivide_width = 72
	plane.subdivide_depth = 72
	ocean.mesh = plane
	ocean.position = Vector3(0.0, -7.8, 0.0)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep_color : source_color = vec4(0.012, 0.105, 0.17, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.035, 0.34, 0.43, 1.0);
void vertex() {
    float wave_a = sin(VERTEX.x * 0.014 + TIME * 0.72) * 0.34;
    float wave_b = cos(VERTEX.z * 0.019 - TIME * 0.51) * 0.22;
    float wave_c = sin((VERTEX.x + VERTEX.z) * 0.009 + TIME * 0.3) * 0.16;
    VERTEX.y += wave_a + wave_b + wave_c;
}
void fragment() {
    float shimmer = 0.5 + 0.5 * sin(UV.x * 105.0 + UV.y * 71.0 + TIME * 1.2);
    ALBEDO = mix(deep_color.rgb, shallow_color.rgb, shimmer * 0.23);
    METALLIC = 0.18;
    ROUGHNESS = 0.19;
    SPECULAR = 0.75;
}
"""
	var ocean_mat := ShaderMaterial.new()
	ocean_mat.shader = shader
	plane.material = ocean_mat
	add_child(ocean)

func _build_island() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 9182
	noise.frequency = 0.003
	noise.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells := 100
	var extent := 1500.0
	var step := (extent * 2.0) / float(cells)
	for z_i in range(cells):
		for x_i in range(cells):
			var x0 := -extent + float(x_i) * step
			var x1 := x0 + step
			var z0 := -extent + float(z_i) * step
			var z1 := z0 + step
			var a: Array = _terrain_vertex(x0, z0, noise)
			var b: Array = _terrain_vertex(x1, z0, noise)
			var c: Array = _terrain_vertex(x0, z1, noise)
			var d: Array = _terrain_vertex(x1, z1, noise)
			st.set_color(a[1])
			st.add_vertex(a[0])
			st.set_color(c[1])
			st.add_vertex(c[0])
			st.set_color(b[1])
			st.add_vertex(b[0])
			st.set_color(c[1])
			st.add_vertex(c[0])
			st.set_color(d[1])
			st.add_vertex(d[0])
			st.set_color(b[1])
			st.add_vertex(b[0])
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "Sculpted_Island"
	terrain.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = mat
	add_child(terrain)

func _terrain_vertex(x: float, z: float, noise: FastNoiseLite) -> Array:
	var n := sqrt(pow(x / 1430.0, 2.0) + pow(z / 1580.0, 2.0))
	var elevation := 9.35 + noise.get_noise_2d(x, z) * 1.8
	if n > 0.69:
		var shore := smoothstep(0.69, 1.0, n)
		elevation = lerpf(elevation, -7.4, shore) + noise.get_noise_2d(x + 210.0, z - 90.0) * 0.9
	if n > 1.0:
		elevation = -8.2
	var color := Color(0.14, 0.31, 0.20)
	if n > 0.62:
		color = Color(0.47, 0.40, 0.27).lerp(Color(0.19, 0.37, 0.34), clampf((1.0 - n) * 7.0, 0.0, 1.0))
	if n > 0.95:
		color = Color(0.10, 0.24, 0.27)
	var variation := noise.get_noise_2d(x * 1.7, z * 1.7) * 0.035
	color = Color(clampf(color.r + variation, 0.0, 1.0), clampf(color.g + variation, 0.0, 1.0), clampf(color.b + variation, 0.0, 1.0))
	return [Vector3(x, elevation, z), color]

func _build_road() -> void:
	_build_road_strip(0.0, ROAD_HALF_WIDTH, _material(Color(0.055, 0.066, 0.078), 0.92), 0.12, "Premium_Asphalt")
	_build_road_strip(9.25, 1.05, _material(Color(0.29, 0.31, 0.31), 0.88), 0.105, "Outer_Shoulder")
	_build_road_strip(-9.25, 1.05, _material(Color(0.29, 0.31, 0.31), 0.88), 0.105, "Inner_Shoulder")
	_build_road_strip(7.75, 0.10, _material(Color(0.94, 0.78, 0.36), 0.7), 0.17, "Coastal_Edge_Line")
	_build_road_strip(-7.75, 0.10, _material(Color(0.94, 0.78, 0.36), 0.7), 0.17, "Island_Edge_Line")
	_build_road_markings()
	_build_guardrails()
	_build_reflectors()

func _build_road_strip(offset: float, half_width: float, material: Material, y_offset: float, object_name: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(SAMPLE_COUNT):
		var s0 := get_sample(_cumulative[i])
		var s1 := get_sample(_cumulative[i + 1])
		var p0: Vector3 = s0["position"] + Vector3.UP * y_offset
		var p1: Vector3 = s1["position"] + Vector3.UP * y_offset
		var side0: Vector3 = s0["side"]
		var side1: Vector3 = s1["side"]
		var a := p0 + side0 * (offset + half_width)
		var b := p0 + side0 * (offset - half_width)
		var c := p1 + side1 * (offset - half_width)
		var d := p1 + side1 * (offset + half_width)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
		st.add_vertex(a)
		st.add_vertex(d)
		st.add_vertex(c)
	st.generate_normals()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = object_name
	mesh_instance.mesh = st.commit()
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _build_road_markings() -> void:
	var gold := _material(Color(0.98, 0.72, 0.22), 0.62, 0.08)
	_build_road_strip(-0.24, 0.075, gold, 0.205, "Double_Golden_Center_Line_Left")
	_build_road_strip(0.24, 0.075, gold, 0.205, "Double_Golden_Center_Line_Right")

func _build_guardrails() -> void:
	var beam := BoxMesh.new()
	beam.size = Vector3(0.22, 0.72, 7.6)
	var mat := _material(Color(0.56, 0.64, 0.66), 0.36, 0.62)
	for side_sign in [-1.0, 1.0]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var amount := ceili(float(int(track_length)) / 8.0)
		mm.mesh = beam
		mm.instance_count = amount
		var idx := 0
		for d in range(0, int(track_length), 8):
			var s := get_sample(float(d))
			var p: Vector3 = s["position"] + s["side"] * side_sign * 10.4 + Vector3.UP * 0.63
			var basis := Basis.looking_at(s["tangent"], Vector3.UP)
			mm.set_instance_transform(idx, Transform3D(basis, p))
			idx += 1
		var rail := MultiMeshInstance3D.new()
		rail.name = "Coastal_Guardrail"
		rail.multimesh = mm
		rail.material_override = mat
		add_child(rail)

func _build_reflectors() -> void:
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.20, 1.18, 0.30)
	var marker_count := maxi(1, int(floor((float(int(track_length) - 25)) / 46.0)) + 1)
	for side_index in range(2):
		var side_sign := -1.0 if side_index == 0 else 1.0
		var markers := _new_multimesh(post_mesh, marker_count)
		var index := 0
		for d in range(24, int(track_length), 46):
			var sample := get_sample(float(d))
			var position: Vector3 = sample["position"] + sample["side"] * side_sign * 9.95 + Vector3.UP * 0.62
			var basis := Basis.looking_at(sample["tangent"], Vector3.UP)
			markers.set_instance_transform(index, Transform3D(basis, position))
			index += 1
		var color := Color(0.96, 0.77, 0.42) if side_index == 0 else Color(0.82, 0.92, 0.96)
		_add_multimesh(markers, _material(color, 0.28, 0.05), "Coastal_Reflectors_%d" % side_index)

func _build_forest() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.34
	trunk_mesh.bottom_radius = 0.62
	trunk_mesh.height = 6.2
	trunk_mesh.radial_segments = 7
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 3.2
	crown_mesh.height = 6.0
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 5
	var crown_small := SphereMesh.new()
	crown_small.radius = 2.35
	crown_small.height = 4.6
	crown_small.radial_segments = 8
	crown_small.rings = 4
	var trunks := _new_multimesh(trunk_mesh, 360)
	var crowns := _new_multimesh(crown_mesh, 360)
	var crowns_b := _new_multimesh(crown_small, 360)
	for i in range(360):
		var d := float(i) * track_length / 360.0 + _random.randf_range(-5.0, 5.0)
		var s := get_sample(d)
		var offset := _random.randf_range(48.0, 245.0)
		var p: Vector3 = s["position"] - s["side"] * offset
		var scale := _random.randf_range(0.72, 1.32)
		var rotation := _random.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rotation).scaled(Vector3(scale, scale, scale))
		trunks.set_instance_transform(i, Transform3D(basis, p + Vector3.UP * (3.1 * scale)))
		crowns.set_instance_transform(i, Transform3D(basis, p + Vector3.UP * (7.1 * scale)))
		var side_basis := Basis(Vector3.UP, rotation + 0.8).scaled(Vector3(scale * 0.82, scale * 0.82, scale * 0.82))
		crowns_b.set_instance_transform(i, Transform3D(side_basis, p + Vector3(1.9 * scale, 6.7 * scale, 0.0)))
	_add_multimesh(trunks, _material(Color(0.25, 0.15, 0.09), 0.95), "Palm_And_Pine_Trunks")
	_add_multimesh(crowns, _material(Color(0.055, 0.24, 0.16), 0.98), "Dense_Coastal_Canopy")
	_add_multimesh(crowns_b, _material(Color(0.075, 0.31, 0.20), 0.98), "Canopy_Highlights")
	_build_boulders()

func _build_boulders() -> void:
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 1.6
	rock.radial_segments = 7
	rock.rings = 4
	var mm := _new_multimesh(rock, 130)
	for i in range(130):
		var s := get_sample(float(i) * track_length / 130.0 + 7.0)
		var p: Vector3 = s["position"] - s["side"] * _random.randf_range(20.0, 80.0)
		var sc := Vector3(_random.randf_range(2.0, 5.5), _random.randf_range(1.2, 3.4), _random.randf_range(2.0, 5.0))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _random.randf_range(0.0, TAU)).scaled(sc), p + Vector3.UP * 1.0))
	_add_multimesh(mm, _material(Color(0.28, 0.32, 0.30), 0.98), "Weathered_Coastal_Rocks")

func _build_palm_line() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 8.0
	trunk_mesh.radial_segments = 7
	var frond_mesh := CylinderMesh.new()
	frond_mesh.top_radius = 0.025
	frond_mesh.bottom_radius = 0.21
	frond_mesh.height = 4.8
	frond_mesh.radial_segments = 5
	var fruit_mesh := SphereMesh.new()
	fruit_mesh.radius = 0.32
	fruit_mesh.height = 0.55
	fruit_mesh.radial_segments = 7
	fruit_mesh.rings = 4
	var palm_count := 58
	var trunks := _new_multimesh(trunk_mesh, palm_count)
	var fronds := _new_multimesh(frond_mesh, palm_count * 6)
	var fruits := _new_multimesh(fruit_mesh, palm_count)
	var f_index := 0
	for i in range(palm_count):
		var d := float(i) * track_length / float(palm_count) + _random.randf_range(-16.0, 16.0)
		var s := get_sample(d)
		var p: Vector3 = s["position"] + s["side"] * _random.randf_range(42.0, 112.0)
		var yaw := _random.randf_range(0.0, TAU)
		var scale := _random.randf_range(0.78, 1.22)
		var trunk_basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale, scale, scale))
		trunks.set_instance_transform(i, Transform3D(trunk_basis, p + Vector3.UP * (4.0 * scale)))
		fruits.set_instance_transform(i, Transform3D(trunk_basis, p + Vector3.UP * (8.0 * scale)))
		for j in range(6):
			var angle := TAU * float(j) / 6.0 + yaw
			var leaf_basis := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, deg_to_rad(59.0))
			leaf_basis = leaf_basis.scaled(Vector3(scale, scale, scale))
			var leaf_position := p + Vector3.UP * (7.8 * scale) + Vector3(sin(angle) * 0.7, 0.0, cos(angle) * 0.7)
			fronds.set_instance_transform(f_index, Transform3D(leaf_basis, leaf_position))
			f_index += 1
	_add_multimesh(trunks, _material(Color(0.34, 0.22, 0.13), 0.96), "Beach_Palm_Trunks")
	_add_multimesh(fronds, _material(Color(0.075, 0.30, 0.17), 0.94), "Beach_Palm_Fronds")
	_add_multimesh(fruits, _material(Color(0.48, 0.30, 0.11), 0.92), "Palm_Crowns")

func _build_mountains() -> void:
	for i in range(32):
		var d := float(i) * track_length / 32.0 + 24.0
		var s := get_sample(d)
		var distance := _random.randf_range(330.0, 620.0)
		var p: Vector3 = s["position"] - s["side"] * distance
		var height := _random.randf_range(54.0, 132.0)
		var radius := height * _random.randf_range(0.48, 0.82)
		var mountain := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.2
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = 7
		mountain.mesh = mesh
		mountain.material_override = _material(Color(0.14, 0.22, 0.20).lerp(Color(0.32, 0.35, 0.31), _random.randf()), 0.98)
		mountain.position = p + Vector3.UP * (height * 0.5 - 1.2)
		mountain.rotation.y = _random.randf_range(0.0, TAU)
		add_child(mountain)
		if i % 2 == 0:
			var near_peak := MeshInstance3D.new()
			var small_mesh := CylinderMesh.new()
			small_mesh.top_radius = 0.0
			small_mesh.bottom_radius = radius * 0.45
			small_mesh.height = height * 0.64
			small_mesh.radial_segments = 7
			near_peak.mesh = small_mesh
			near_peak.material_override = mountain.material_override
			near_peak.position = p + s["side"] * 58.0 + Vector3.UP * (height * 0.32)
			near_peak.rotation.y = _random.randf_range(0.0, TAU)
			add_child(near_peak)

func _build_landmarks() -> void:
	_build_lighthouse(760.0)
	_build_viewpoint(1900.0)
	_build_route_sign(250.0, "AZURELINE  /  COASTAL LOOP", "SCENIC ROUTE  •  6.2 KM")
	_build_route_sign(3150.0, "NORTH SHORE", "SEA LEVEL  •  OPEN ROAD")
	_build_lamp_posts()

func _build_lighthouse(distance: float) -> void:
	var s := get_sample(distance)
	var p: Vector3 = s["position"] + s["side"] * 28.0
	var root := Node3D.new()
	root.name = "Azure_Point_Lighthouse"
	root.position = p
	add_child(root)
	var tower := CylinderMesh.new()
	tower.top_radius = 2.7
	tower.bottom_radius = 3.8
	tower.height = 27.0
	tower.radial_segments = 18
	_add_mesh(root, tower, _material(Color(0.86, 0.89, 0.86), 0.8), Vector3(0.0, 13.5, 0.0))
	var band := CylinderMesh.new()
	band.top_radius = 2.85
	band.bottom_radius = 3.0
	band.height = 2.2
	band.radial_segments = 18
	_add_mesh(root, band, _material(Color(0.78, 0.25, 0.18), 0.7), Vector3(0.0, 8.0, 0.0))
	var top := CylinderMesh.new()
	top.top_radius = 3.4
	top.bottom_radius = 3.4
	top.height = 2.1
	top.radial_segments = 20
	_add_mesh(root, top, _material(Color(0.10, 0.16, 0.20), 0.4, 0.3), Vector3(0.0, 27.8, 0.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 30.0, 0.0)
	lamp.light_color = Color(0.62, 0.91, 1.0)
	lamp.light_energy = 2.4
	lamp.omni_range = 48.0
	root.add_child(lamp)

func _build_viewpoint(distance: float) -> void:
	var s := get_sample(distance)
	var p: Vector3 = s["position"] - s["side"] * 34.0
	var deck := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(35.0, 1.2, 22.0)
	deck.mesh = box
	deck.material_override = _material(Color(0.36, 0.39, 0.36), 0.84)
	deck.position = p + Vector3.UP * 1.0
	add_child(deck)
	for i in range(7):
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.55, 3.1, 0.55)
		post.mesh = pm
		post.material_override = _material(Color(0.22, 0.29, 0.31), 0.74)
		post.position = p + Vector3(-15.0 + i * 5.0, 2.2, -8.8)
		add_child(post)

func _build_route_sign(distance: float, title_text: String, sub_text: String) -> void:
	var s := get_sample(distance)
	var p: Vector3 = s["position"] + s["side"] * 12.8
	var sign_root := Node3D.new()
	sign_root.position = p + Vector3.UP * 3.8
	sign_root.basis = Basis.looking_at(-s["side"], Vector3.UP)
	add_child(sign_root)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(10.0, 2.7, 0.35)
	board.mesh = board_mesh
	board.material_override = _material(Color(0.025, 0.13, 0.18), 0.42, 0.2)
	sign_root.add_child(board)
	var title := Label3D.new()
	title.text = title_text
	title.font_size = 42
	title.pixel_size = 0.012
	title.position = Vector3(0.0, 0.35, -0.22)
	title.modulate = Color(0.76, 0.96, 1.0)
	title.outline_size = 8
	title.outline_modulate = Color(0.02, 0.07, 0.10)
	sign_root.add_child(title)
	var subtitle := Label3D.new()
	subtitle.text = sub_text
	subtitle.font_size = 24
	subtitle.pixel_size = 0.01
	subtitle.position = Vector3(0.0, -0.55, -0.22)
	subtitle.modulate = Color(0.46, 0.83, 0.90)
	subtitle.outline_size = 5
	sign_root.add_child(subtitle)

func _build_lamp_posts() -> void:
	for d in range(70, int(track_length), 125):
		var s := get_sample(float(d))
		var p: Vector3 = s["position"] - s["side"] * 12.6
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.11
		pole_mesh.bottom_radius = 0.17
		pole_mesh.height = 8.6
		pole_mesh.radial_segments = 8
		pole.mesh = pole_mesh
		pole.material_override = _material(Color(0.16, 0.23, 0.26), 0.42, 0.62)
		pole.position = p + Vector3.UP * 4.3
		add_child(pole)
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(2.2, 0.14, 0.16)
		arm.mesh = arm_mesh
		arm.material_override = pole.material_override
		arm.position = p + Vector3(0.8, 8.35, 0.0)
		add_child(arm)
		# Keep only occasional active lamp lights; the poles remain as scenery.
		if int(d / 125.0) % 4 == 0:
			var glow := OmniLight3D.new()
			glow.position = p + Vector3(1.5, 8.15, 0.0)
			glow.light_color = Color(0.67, 0.87, 1.0)
			glow.light_energy = 0.25
			glow.omni_range = 10.0
			add_child(glow)

func _new_multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	return mm

func _add_multimesh(mm: MultiMesh, mat: Material, object_name: String) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.name = object_name
	instance.multimesh = mm
	instance.material_override = mat
	add_child(instance)

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	parent.add_child(instance)
	return instance

func _material(color: Color, rough: float = 0.82, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m
