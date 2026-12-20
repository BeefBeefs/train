extends Node3D
class_name MidnightWilderness
const G = preload("res://geometry.gd")
const M = preload("res://materials.gd")

var rng := RandomNumberGenerator.new()
var g: MidnightGeometry
var snow: Material
var terrain_snow: Material
var mountain_surface: Material
var ice: Material
var rock: Material
var pine: StandardMaterial3D
var pine_mesh: ArrayMesh
var trunk: Material
var terrain_chunks: Array[Node3D]=[]
var far_chunks: Array[Node3D]=[]
var snowflakes: MultiMeshInstance3D
var flakes: Array[Vector3]=[]
var speed: Array[float]=[]
const CHUNK_LENGTH := 100.0
const CHUNK_COUNT := 8
var journey := 0.0

func _ready() -> void:
	rng.seed=87662
	g=G.new(self)
	snow=M.solid(Color("#a4bdd5"),.89)
	terrain_snow=M.alpine_surface(false)
	mountain_surface=M.alpine_surface(true)
	ice=M.solid(Color("#3f748e"),.18,.24)
	rock=M.solid(Color("#3a526e"),.91)
	pine=M.solid(Color.WHITE,.96)
	pine.vertex_color_use_as_albedo=true
	pine_mesh=create_pine_mesh()
	trunk=M.solid(Color("#394044"),.95)
	for i in range(CHUNK_COUNT):
		var chunk := Node3D.new()
		chunk.position.z=(i-4)*CHUNK_LENGTH
		add_child(chunk)
		terrain_chunks.append(chunk)
		create_chunk(chunk,i)
	for i in range(5):
		var n := Node3D.new()
		n.position.z=(i-2)*250
		add_child(n)
		far_chunks.append(n)
		for s in [-1,1]:
			for j in range(7):
				var width := rng.randf_range(28,75)
				var h := rng.randf_range(42,102)
				var x: float=s*rng.randf_range(83,145)
				var z: float=-125+j*43+rng.randf_range(-12,12)
				mountain(n,Vector3(x,-11,z),width,h)
	# Snow passes in front of and behind the evergreens.
	var m := MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var sphere := SphereMesh.new()
	sphere.radius=.5
	sphere.height=1
	sphere.radial_segments=5
	sphere.rings=3
	m.mesh=sphere
	m.instance_count=800
	snowflakes=MultiMeshInstance3D.new()
	snowflakes.multimesh=m
	snowflakes.material_override=M.solid(Color("#d8ecff"),.9,0,.18)
	snowflakes.cast_shadow=0
	add_child(snowflakes)
	for i in range(m.instance_count):
		flakes.append(Vector3(rng.randf_range(-15,15),rng.randf_range(-2,10),rng.randf_range(-35,35)))
		speed.append(rng.randf_range(.55,2.1))

func terrain_height(x: float,z: float,variant: int) -> float:
	var d := absf(x)
	var edge := smoothstep(2.2,15.0,d)
	var rolling := sin(x*.12+variant)*2.1+sin(z*.09+variant*.7)*1.35+sin(z*.21+x*.17)*.5
	if variant%4==2:
		return -1.2-edge*(8.0+rolling)
	return -1.18+edge*(rolling-1.6)

func create_chunk(n: Node3D,variant: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for xi in range(36):
		for zi in range(25):
			for p in [Vector2i(xi,zi),Vector2i(xi+1,zi),Vector2i(xi+1,zi+1),Vector2i(xi,zi),Vector2i(xi+1,zi+1),Vector2i(xi,zi+1)]:
				var x: float = -72+p.x*4.0
				var z: float = -50+p.y*4.0
				st.add_vertex(Vector3(x,terrain_height(x,z,variant),z))
	st.generate_normals()
	var terrain := g.object(st.commit(),terrain_snow,Vector3.ZERO,Vector3.ZERO,n)
	terrain.cast_shadow=0
	# Raised ballast and iron rails, with repeated sleepers.
	g.box(Vector3(0,-.84,0),Vector3(3.3,.45,100),rock,Vector3.ZERO,n)
	for s in [-1,1]:
		g.box(Vector3(s*.72,-.45,0),Vector3(.091,.10,100),M.solid(Color("#798a99"),.28,.8),Vector3.ZERO,n)
	for i in range(100):
		g.box(Vector3(0,-.57,-49.5+i),Vector3(2.3,.13,.18),trunk,Vector3.ZERO,n)
	if variant%4==2:
		for i in range(5):
			var z := -40+i*20
			g.box(Vector3(0,-5.0,z),Vector3(2.8,9.0,1.8),rock,Vector3.ZERO,n)
			for s in [-1,1]:
				g.box(Vector3(s*1.46,-.66,z),Vector3(.3,.4,2.1),rock,Vector3.ZERO,n)
		for s in [-1,1]:
			g.box(Vector3(s*34,-9.0,0),Vector3(58,.08,95),ice,Vector3.ZERO,n)
	# Instanced, continuous canopies include snow on the branches themselves.
	var bark_mesh := CylinderMesh.new()
	bark_mesh.top_radius=.08
	bark_mesh.bottom_radius=.14
	bark_mesh.height=1
	bark_mesh.radial_segments=6
	var bases: Array[Transform3D]=[]
	var crowns: Array[Transform3D]=[]
	for i in range(150 if variant%4!=2 else 42):
		var s := -1 if i%2==0 else 1
		var x: float=s*rng.randf_range(6.5,62.0)
		if variant%4==2: x=s*rng.randf_range(40,68)
		if variant%4==3 and absf(x)<16: continue
		var z := rng.randf_range(-49,49)
		var h := rng.randf_range(3.2,10.0)
		var root := Vector3(x,terrain_height(x,z,variant),z)
		var tilt := rng.randf_range(-.07,.07)
		bases.append(Transform3D(Basis(Vector3.FORWARD,tilt).scaled(Vector3(h*.18,h*.88,h*.18)),root+Vector3(0,h*.44,0)))
		var w := h*rng.randf_range(.16,.24)
		var rot := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.FORWARD,tilt)
		crowns.append(Transform3D(rot.scaled(Vector3(w,h,w)),root))
	batch(n,bark_mesh,trunk,bases)
	batch(n,pine_mesh,pine,crowns)
	# Near mountain foothills and occasional isolated chalet.
	for s in [-1,1]:
		for j in range(3):
			mountain(n,Vector3(s*rng.randf_range(43,67),-4,-35+j*37),rng.randf_range(13,25),rng.randf_range(14,32))
	if variant%4==3:
		cabin(n,Vector3(-12,terrain_height(-12,8,variant),8))
		cabin(n,Vector3(24,terrain_height(24,-23,variant),-23))
	# Layered volumetric-looking banks of translucent mist.
	for i in range(4):
		var mat := M.solid(Color(.43,.55,.72,.10),1)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var p := g.ball(Vector3((-1 if i%2==0 else 1)*rng.randf_range(32,65),-2.5,rng.randf_range(-40,40)),Vector3(35,2.5,42),mat,n)
		p.cast_shadow=0

func create_pine_mesh() -> ArrayMesh:
	const SEGMENTS := 20
	const TIERS := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3]=[]
	var colors: Array[Color]=[]
	var needles := Color("#25434a")
	var branch_snow := Color("#a5c3db")
	# Each tier has a dark underside, drooping branch tips and a snowy upper slope.
	var profile := [Vector3(0.0,.50,0.0),Vector3(.025,1.0,.06),Vector3(.055,.87,.85),Vector3(.095,.64,1.0),Vector3(.115,.50,.68)]
	for tier in range(TIERS):
		var base_y := .14+tier*.119
		var width := pow(1.0-float(tier)/TIERS,.79)
		for ring in range(profile.size()):
			var section: Vector3=profile[ring]
			for j in range(SEGMENTS):
				var angle := TAU*j/SEGMENTS+tier*.41
				var branch := sin(j*TAU/4.0+tier*1.9)
				var irregularity := .93+.11*branch+.07*sin(j*2.9+tier)
				var radius := width*section.y*irregularity
				var y := base_y+section.x-.023*width*branch*section.y
				points.append(Vector3(cos(angle)*radius,y,sin(angle)*radius))
				var snow_cover := clampf(section.z+.19*sin(j*1.7+tier*2.1),0,1)
				colors.append(needles.lerp(branch_snow,snow_cover))
	# Close the canopy with a narrow, snow-covered tip.
	for j in range(SEGMENTS):
		points.append(Vector3(0,1.03,0))
		colors.append(branch_snow)
	for ring in range(TIERS*profile.size()):
		for j in range(SEGMENTS):
			var curr := ring*SEGMENTS+j
			var next := ring*SEGMENTS+(j+1)%SEGMENTS
			for idx in [curr,next,next+SEGMENTS,curr,next+SEGMENTS,curr+SEGMENTS]:
				st.set_color(colors[idx])
				st.add_vertex(points[idx])
	st.generate_normals()
	st.index()
	return st.commit()

func batch(n: Node3D,mesh: Mesh,mat: Material,transforms: Array[Transform3D]) -> void:
	var m := MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=mesh
	m.instance_count=transforms.size()
	for i in range(transforms.size()):
		m.set_instance_transform(i,transforms[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh=m
	inst.material_override=mat
	inst.cast_shadow=0
	n.add_child(inst)

func mountain(n: Node3D,p: Vector3,width: float,height: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3]=[]
	const RINGS := 9
	const SEGMENTS := 22
	var ridge: Array[float]=[]
	for j in range(SEGMENTS):
		ridge.append(rng.randf_range(.65,1.28))
	var peak := Vector3(rng.randf_range(-width*.28,width*.28),height,rng.randf_range(-width*.24,width*.24))
	for r in range(RINGS+1):
		var f := r/float(RINGS)
		for j in range(SEGMENTS):
			var a := j*TAU/SEGMENTS
			var radius := width*pow(1.0-f,.83)*ridge[j]
			var pos := Vector3(cos(a)*radius,height*f,sin(a)*radius)+Vector3(peak.x*f,0,peak.z*f)
			if r>0 and r<RINGS:
				pos.y+=rng.randf_range(-1,1)*height*.07
			points.append(pos)
	for r in range(RINGS):
		for j in range(SEGMENTS):
			var curr := r*SEGMENTS+j
			var next := r*SEGMENTS+(j+1)%SEGMENTS
			for idx in [curr,next,next+SEGMENTS,curr,next+SEGMENTS,curr+SEGMENTS]:
				var v := points[idx]
				st.add_vertex(v)
	st.generate_normals()
	g.object(st.commit(),mountain_surface,p,Vector3.ZERO,n).cast_shadow=0

func cabin(n: Node3D,p: Vector3) -> void:
	var mat := M.solid(Color("#563b32"),.9)
	g.box(p+Vector3(0,.85,0),Vector3(2.8,1.7,2.6),mat,Vector3.ZERO,n)
	for s in [-1,1]:
		g.box(p+Vector3(s*.76,2.0,0),Vector3(1.85,.24,3.0),snow,Vector3(0,0,-s*.53),n)
		g.box(p+Vector3(s*1.41,1.08,0),Vector3(.025,.62,.58),M.solid(Color("#ffc36c"),.8,0,2.2),Vector3.ZERO,n)
		g.box(p+Vector3(s*1.43,1.08,0),Vector3(.035,.035,.58),mat,Vector3.ZERO,n)
	g.box(p+Vector3(.7,2.35,.52),Vector3(.35,.9,.36),rock,Vector3.ZERO,n)

func animate(dt: float,t: float) -> void:
	var velocity := 13.0
	journey+=dt*velocity
	for n in terrain_chunks:
		n.position.z+=velocity*dt
		if n.position.z>400: n.position.z-=CHUNK_LENGTH*CHUNK_COUNT
	for n in far_chunks:
		n.position.z+=velocity*.12*dt
		if n.position.z>625: n.position.z-=1250
	for i in range(flakes.size()):
		var p := flakes[i]
		p.z+=dt*(velocity+speed[i]*2)
		p.y-=dt*speed[i]
		p.x+=dt*sin(t*.8+i*.29)*.75
		if p.z>35: p.z-=70
		if p.y<-2: p.y+=12
		if absf(p.x)<1.85 and absf(p.z)<10.0: p.x=signf(p.x)*1.9
		flakes[i]=p
		var sz: float=.018+speed[i]*.012
		snowflakes.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3(sz,sz,sz*1.65)),p))
