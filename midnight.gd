extends Node3D

const M=preload("res://materials.gd")
const Carriage=preload("res://carriage.gd")
const Wilderness=preload("res://wilderness.gd")
var carriage: MidnightCarriage
var wilderness: MidnightWilderness
var rig := Node3D.new()
var camera := Camera3D.new()
var moon: DirectionalLight3D
var clock := 0.0
var tour := true
var paused := false
var yaw := 0.0
var pitch := 0.0
var hint := Label.new()
var hint_timeout := 8.0
var seated := false
var capturing := false
var seat_index := 0
var optics := CameraAttributesPractical.new()
var shot_time := 0.0
var shot := 0
var dust: MultiMeshInstance3D
var dust_positions: Array[Vector3]=[]
var dust_rng := RandomNumberGenerator.new()

# Each cinematic setup is composed in carriage-local coordinates.
const SHOTS := [
	[Vector3(.10,1.48,7.85),Vector3(-.12,1.34,1.1),54.0,Vector3(-.20,1.50,5.7),Vector3(-.30,1.40,-.7),15.0],
	[Vector3(.14,1.32,3.35),Vector3(-1.17,1.30,3.65),42.0,Vector3(.0,1.30,2.9),Vector3(-1.45,1.40,3.7),14.0],
	[Vector3(-.35,1.10,.53),Vector3(-1.03,1.02,.05),43.0,Vector3(-.22,1.19,.37),Vector3(-1.24,1.17,-.18),13.0],
	[Vector3(-.78,1.39,-3.22),Vector3(-8.5,3.7,-7.2),58.0,Vector3(-.90,1.47,-3.36),Vector3(-13.0,5.0,-9.1),19.0],
	[Vector3(-.02,1.74,-7.8),Vector3(.08,1.62,-1.1),57.0,Vector3(.06,1.56,-5.3),Vector3(.22,1.38,1.2),15.0],
	[Vector3(-.18,1.36,6.6),Vector3(1.27,1.13,7.2),45.0,Vector3(-.09,1.50,6.91),Vector3(1.45,1.42,7.3),13.0]
]

func _ready() -> void:
	setup_environment()
	wilderness=Wilderness.new()
	wilderness.name="Snowbound Wilderness"
	add_child(wilderness)
	carriage=Carriage.new()
	carriage.name="Celestial Dining Car"
	add_child(carriage)
	carriage.batch_static()
	carriage.add_child(rig)
	rig.add_child(camera)
	camera.current=true
	camera.near=.045
	camera.far=450
	camera.fov=54
	camera.attributes=optics
	create_dust()
	var ui := CanvasLayer.new()
	add_child(ui)
	var finish := ColorRect.new()
	finish.mouse_filter=Control.MOUSE_FILTER_IGNORE
	finish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var film := Shader.new()
	film.code="""
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p=UV-.5;
	float vignette=smoothstep(.28,.72,length(p*vec2(.86,1.0)))*.13;
	float grain=fract(sin(dot(FRAGCOORD.xy+floor(TIME*24.)*17.,vec2(12.9898,78.233)))*43758.5453);
	COLOR=vec4(vec3(grain*.15),vignette+grain*.017);
}
"""
	var finish_material := ShaderMaterial.new()
	finish_material.shader=film
	finish.material=finish_material
	ui.add_child(finish)
	hint.text="THE MIDNIGHT EXPRESS     •     F  Explore / cinematic     •     V  Window seat     •     WASD  Walk     •     Mouse  Look     •     Space  Pause scenery     •     H  Hide controls"
	hint.add_theme_color_override("font_color",Color("#e6d3b1"))
	hint.add_theme_color_override("font_shadow_color",Color(0,0,0,.9))
	hint.add_theme_constant_override("shadow_offset_x",1)
	hint.add_theme_constant_override("shadow_offset_y",2)
	hint.add_theme_font_size_override("font_size",15)
	hint.position=Vector2(22,20)
	ui.add_child(hint)
	update_camera(0)
	print("Midnight Express initialized. ", carriage.get_child_count(), " carriage objects; ", wilderness.get_child_count(), " landscape groups.")
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("smoke_test")
	elif "--capture" in OS.get_cmdline_user_args():
		call_deferred("capture_views")
	elif "--capture-details" in OS.get_cmdline_user_args():
		call_deferred("capture_details")

func setup_environment() -> void:
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=M.sky()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#9cabc8")
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.08
	env.tonemap_white=3.2
	env.glow_enabled=true
	env.glow_intensity=.45
	env.glow_strength=.65
	env.glow_bloom=.05
	env.glow_hdr_threshold=1.3
	env.fog_enabled=true
	env.fog_light_color=Color("#6d83a8")
	env.fog_light_energy=.30
	env.fog_density=.004
	env.fog_sky_affect=.10
	env.adjustment_enabled=true
	env.adjustment_brightness=1.02
	env.adjustment_contrast=1.035
	env.adjustment_saturation=.96
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssao_enabled=true
		env.ssao_radius=1.6
		env.ssao_intensity=1.4
		env.ssil_enabled=true
		env.ssil_radius=2.0
		env.ssil_intensity=.9
		env.ssr_enabled=true
		env.volumetric_fog_enabled=true
		env.volumetric_fog_density=.003
	var world := WorldEnvironment.new()
	world.environment=env
	add_child(world)
	moon=DirectionalLight3D.new()
	moon.rotation_degrees=Vector3(-35,-65,0)
	moon.light_color=Color("#adc9ff")
	moon.light_energy=.48
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=42
	moon.directional_shadow_split_1=.12
	moon.directional_shadow_split_2=.3
	moon.directional_shadow_split_3=.65
	add_child(moon)

func create_dust() -> void:
	dust_rng.seed=1281
	var m := MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var sphere := SphereMesh.new()
	sphere.radius=.5
	sphere.height=1
	sphere.radial_segments=4
	sphere.rings=2
	m.mesh=sphere
	m.instance_count=100
	dust=MultiMeshInstance3D.new()
	dust.multimesh=m
	var mat := M.solid(Color(.95,.74,.47,.25),1,0,.1)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.material_override=mat
	dust.cast_shadow=0
	carriage.add_child(dust)
	for i in range(m.instance_count):
		dust_positions.append(Vector3(dust_rng.randf_range(-1.4,1.4),dust_rng.randf_range(.4,2.7),dust_rng.randf_range(-9,9)))

func _process(dt: float) -> void:
	if not is_instance_valid(carriage) or not is_instance_valid(wilderness): return
	clock+=dt
	if not paused:
		wilderness.animate(dt,clock)
		carriage.animate(clock)
		carriage.rotation.z=sin(clock*1.25)*.0026+sin(clock*.37)*.002
		carriage.position.y=sin(clock*4.6)*.007
		moon.light_energy=.48+.055*sin(clock*.9)+.025*sin(clock*3.2)
	for i in range(dust_positions.size()):
		var p := dust_positions[i]+Vector3(sin(clock*.3+i)*.06,sin(clock*.4+i*1.2)*.14,cos(clock*.26+i)*.1)
		dust.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*(.006+.005*(i%3))),p))
	if capturing:
		return
	if seated:
		rig.rotation=Vector3(pitch,yaw,0)
	elif tour:
		shot_time+=dt
		if shot_time>=float(SHOTS[shot][5]):
			shot=(shot+1)%SHOTS.size()
			shot_time=0
		update_camera(shot_time)
	else:
		var input := Vector3.ZERO
		if Input.is_physical_key_pressed(KEY_W): input.z-=1
		if Input.is_physical_key_pressed(KEY_S): input.z+=1
		if Input.is_physical_key_pressed(KEY_A): input.x-=1
		if Input.is_physical_key_pressed(KEY_D): input.x+=1
		var movement := Basis(Vector3.UP,yaw)*input.normalized()*dt*(2.2 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.15)
		var next := rig.position+movement
		next.z=clampf(next.z,-9.05,9.05)
		# Walk the aisle, step into a bay beside a table, but don't pass through furniture.
		var bay_z := fposmod(next.z+7.2+1.8,3.6)-1.8
		var limit := .38
		if absf(bay_z)>.55 and absf(bay_z)<.70: limit=.96
		if absf(rig.position.x)>.42 and absf(bay_z)>.35 and absf(bay_z)<.86: limit=.96
		next.x=clampf(next.x,-limit,limit)
		next.y=lerpf(next.y,1.54,dt*3)
		rig.position=next
		rig.rotation=Vector3(pitch,yaw,0)
	hint_timeout-=dt
	if hint_timeout<=0: hint.hide()

func update_camera(t: float) -> void:
	var s: Array=SHOTS[shot]
	var f := smoothstep(0.0,1.0,t/float(s[5]))
	var start: Vector3=s[0]
	var finish: Vector3=s[3]
	var target: Vector3=s[1]
	var target_finish: Vector3=s[4]
	rig.position=start.lerp(finish,f)
	rig.look_at(carriage.to_global(target.lerp(target_finish,f)),Vector3.UP)
	camera.fov=s[2]
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		optics.dof_blur_far_enabled=shot==2
		optics.dof_blur_far_distance=2.5
		optics.dof_blur_far_transition=3.5
		optics.dof_blur_amount=.055

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				seated=false
				tour=not tour
				optics.dof_blur_far_enabled=false
				if not tour:
					yaw=rig.rotation.y
					pitch=rig.rotation.x
					Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
					camera.fov=65
				else:
					Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
				hint.show()
				hint_timeout=4
			KEY_V:
				tour=false
				seated=true
				var side: float=-1.0 if seat_index%2==0 else 1.0
				var bay: int=(seat_index/2)%5
				rig.position=Vector3(side*.89,1.16,-7.2+bay*3.6+.72)
				yaw=-side*PI*.5
				pitch=-.05
				camera.fov=60
				optics.dof_blur_far_enabled=false
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
				seat_index=(seat_index+1)%10
			KEY_ESCAPE:
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			KEY_SPACE:
				paused=not paused
			KEY_H:
				hint.visible=not hint.visible
				hint_timeout=9999 if hint.visible else 0
			KEY_N:
				shot=(shot+1)%SHOTS.size()
				shot_time=0
			KEY_F11:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if not tour and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*.0022
		pitch=clampf(pitch-event.relative.y*.0022,-1.25,1.25)
	if not tour and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func smoke_test() -> void:
	for i in range(8):
		await get_tree().process_frame
	assert(carriage.get_child_count()>100)
	assert(wilderness.terrain_chunks.size()==8)
	assert(camera.current)
	for i in range(SHOTS.size()):
		shot=i
		update_camera(0.5)
		assert(rig.position.is_finite())
		assert(rig.rotation.is_finite())
	for i in range(3):
		wilderness.animate(1.0,clock+i)
		carriage.animate(clock+i)
	print("SMOKE TEST PASS — all cinematic cameras, landscape and carriage animation.")
	get_tree().quit()

func capture_views() -> void:
	capturing=true
	paused=true
	tour=false
	hint.hide()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://render"))
	for i in range(SHOTS.size()):
		shot=i
		update_camera(float(SHOTS[i][5])*.45)
		for frame in range(12):
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "res://render/view_%02d.png" % (i+1)
		var error := img.save_png(ProjectSettings.globalize_path(path))
		print("Capture ",path,": ",error)
	get_tree().quit()

func capture_details() -> void:
	capturing=true
	paused=true
	tour=false
	hint.hide()
	optics.dof_blur_far_enabled=false
	camera.fov=64
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://render"))
	for bay in range(5):
		var z := -7.2+bay*3.6
		for side in [-1,1]:
			rig.position=Vector3(-side*.20,1.76,z+.12)
			rig.look_at(carriage.to_global(Vector3(side*1.06,1.12,z)),Vector3.UP)
			for frame in range(12):
				await RenderingServer.frame_post_draw
			var path := "res://render/detail_%02d_%s.png" % [bay+1,"left" if side<0 else "right"]
			var error := get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
			print("Capture ",path,": ",error)
	get_tree().quit()
