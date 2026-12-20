extends Node3D
class_name MidnightCarriage

const G = preload("res://geometry.gd")
const M = preload("res://materials.gd")
var g: MidnightGeometry
var wood: Material
var darkwood: Material
var brass: Material
var darkbrass: Material
var velvet: Material
var curtain: Material
var linen: Material
var porcelain: Material
var blue: Material
var gold: Material
var glass: StandardMaterial3D
var window_glass: StandardMaterial3D
var lightshade: StandardMaterial3D
var flame_mat: Material
var flames: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var steam: Array[Node3D] = []
var curtains: Array[Node3D] = []
var pendants: Array[Node3D] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed=19091
	g=G.new(self)
	wood=M.surface(0,Color("#784129"),Vector3(1,1,1))
	darkwood=M.surface(0,Color("#43231c"))
	brass=M.surface(2,Color("#c99342"))
	darkbrass=M.solid(Color("#765023"),.4,.6)
	velvet=M.surface(1,Color("#175447"))
	curtain=M.surface(1,Color("#234a40"))
	linen=M.surface(3,Color("#eee1bf"))
	porcelain=M.solid(Color("#f0e2c1"),.22)
	blue=M.solid(Color("#122a4c"),.28,.2)
	gold=M.solid(Color("#e6b66b"),.39,.45,.07)
	lightshade=M.solid(Color("#ffe0a2"),.8,0,1.0)
	flame_mat=M.solid(Color("#ffb44f"),.5,0,4)
	glass=M.solid(Color("#bedbe0"),.1,.05)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a=.25
	glass.rim_enabled=true
	glass.rim=.5
	window_glass=M.solid(Color("#a6c7d6"),.24,.0)
	window_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	window_glass.albedo_color.a=.065
	window_glass.metallic_specular=.16
	architecture()
	for i in range(5):
		var z := -7.2+i*3.6
		for side in [-1,1]:
			window_bay(side,z)
			dining_bay(side,z,i)
	ceiling_details()
	for sign_z in [-1,1]:
		end_wall(sign_z)
	# Under-seat amber bounce, and a cool palette of indirect window light.
	for z in [-7.2,-3.6,0.0,3.6,7.2]:
		light(Vector3(0,.42,z),Color("#d69b67"),.16,2.4,false)
		light(Vector3(0,2.5,z),Color("#87a6dc"),.25,3.1,false)

func architecture() -> void:
	g.box(Vector3(0,-.14,0),Vector3(3.46,.28,19.3),darkwood)
	g.box(Vector3(0,.015,0),Vector3(.91,.035,19.1),M.surface(4,Color("#712e3d")))
	for s in [-1,1]:
		g.box(Vector3(s*1.06,.012,0),Vector3(1.22,.025,19.1),wood)
		for k in range(48):
			g.box(Vector3(s*1.06,.028,k*.4-9.4),Vector3(1.22,.004,.012),darkwood)
		for y in [.08,.78,.91,2.34,2.48]:
			g.box(Vector3(s*1.67,y,0),Vector3(.12,.065,19.3),wood)
			g.box(Vector3(s*1.596,y+.035,0),Vector3(.022,.012,19.3),brass)
		g.box(Vector3(s*1.72,.44,0),Vector3(.19,.78,19.3),darkwood)
		g.box(Vector3(s*1.72,2.44,0),Vector3(.19,.28,19.3),wood)
		for i in range(10):
			var z := -8.1+i*1.8
			g.box(Vector3(s*1.60,.43,z),Vector3(.045,.53,1.65),wood)
			for zz in [z-.79,z+.79]:
				g.box(Vector3(s*1.564,.43,zz),Vector3(.065,.54,.039),darkwood)
			for yy in [.19,.67]:
				g.box(Vector3(s*1.564,yy,z),Vector3(.065,.04,1.61),darkwood)
		# Brass luggage rack, above the windows.
		for j in range(4):
			var x: float = s*(1.15+j*.13)
			g.rod(Vector3(x,2.32,-9.1),Vector3(x,2.32,9.1),.014,brass)
		for i in range(11):
			var z := -9.0+i*1.8
			g.rod(Vector3(s*1.12,2.32,z),Vector3(s*1.63,2.32,z),.024,brass)
			g.rod(Vector3(s*1.12,2.32,z),Vector3(s*1.65,2.56,z),.012,brass)
	# Vaulted roof: connected facets, paneled by ribs.
	for i in range(32):
		var a: float = PI*i/32
		var b: float = PI*(i+1)/32
		var p := Vector3(cos(a)*1.75,2.51+sin(a)*.52,0)
		var q := Vector3(cos(b)*1.75,2.51+sin(b)*.52,0)
		var seg := g.box((p+q)*.5,Vector3(p.distance_to(q)+.018,.10,19.35),blue,Vector3(0,0,atan2(q.y-p.y,q.x-p.x)))
		seg.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if i%4==0:
			g.rod(p+Vector3(0,-.06,-9.62),p+Vector3(0,-.06,9.62),.012,brass)
	for z in [-9.55,-9.0,-5.4,-1.8,1.8,5.4,9.0,9.55]:
		var path := PackedVector3Array()
		for i in range(33):
			var a: float = PI*i/32
			path.append(Vector3(1.71*cos(a),2.48+.50*sin(a),z))
		g.path(path,.029,wood)
		g.path(path,.013,gold)

func window_bay(s: int,z: float) -> void:
	# Tall broad windows with dark reveals and layered metal mouldings.
	for zz in [z-1.8,z+1.8]:
		g.box(Vector3(s*1.72,1.61,zz),Vector3(.2,1.6,.42),darkwood)
		g.box(Vector3(s*1.60,1.62,zz),Vector3(.10,1.55,.30),wood)
		for dz in [-.10,.10]:
			g.box(Vector3(s*1.53,1.62,zz+dz),Vector3(.035,1.50,.022),brass)
	for zz in [z-1.30,z+1.30]:
		g.box(Vector3(s*1.65,1.61,zz),Vector3(.19,1.48,.14),wood)
		g.box(Vector3(s*1.53,1.61,zz),Vector3(.025,1.44,.024),gold)
	for y in [.89,2.31]:
		g.box(Vector3(s*1.65,y,z),Vector3(.23,.13,2.75),wood)
		g.box(Vector3(s*1.50,y,z),Vector3(.028,.025,2.77),brass)
	g.box(Vector3(s*1.72,1.60,z),Vector3(.012,1.36,2.52),window_glass).cast_shadow=0
	g.box(Vector3(s*1.64,1.60,z),Vector3(.04,1.42,.045),darkwood)
	# Fine translucent ice crystals at the corners.
	var frost := M.solid(Color(.50,.74,.90,.22),.85)
	frost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	for j in range(18):
		var d: float = 1.16-rng.randf()*.16
		var y := .97+rng.randf()*.15
		if j%3==0: y=2.22-rng.randf()*.12
		var zz: float = z+d*(1 if j%2==0 else -1)
		g.ball(Vector3(s*1.70,y,zz),Vector3(.009,rng.randf_range(.018,.09),rng.randf_range(.012,.07)),frost).cast_shadow=0
	# Two tied-back, draped velvet curtains with real folds.
	for d in [-1,1]:
		var node := Node3D.new()
		node.position=Vector3(s*1.43,2.28,z+d*1.26)
		add_child(node)
		curtains.append(node)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in range(20):
			for c in range(32):
				for ij in [Vector2i(c,r),Vector2i(c+1,r),Vector2i(c+1,r+1),Vector2i(c,r),Vector2i(c+1,r+1),Vector2i(c,r+1)]:
					var u: float=ij.x/32.0
					var v: float=ij.y/20.0
					var width: float=.42-.25*exp(-pow((v-.62)*5.3,2.0))
					var p := Vector3(s*(.025+.038*cos(u*TAU*5.0+v*1.3)), -v*1.28, -d*u*width+d*.06*sin(v*PI))
					st.add_vertex(p)
		st.generate_normals()
		var cm := curtain.duplicate()
		# Surface is shown from both sides, including at the folds.
		if cm is ShaderMaterial:
			var sh := Shader.new()
			sh.code=curtain.shader.code.replace("render_mode diffuse_burley","render_mode cull_disabled, diffuse_burley")
			cm.shader=sh
		g.object(st.commit(),cm,Vector3.ZERO,Vector3.ZERO,node)
		g.rod(Vector3(s*1.43,1.49,z+d*1.26),Vector3(s*1.43,1.49,z+d*1.06),.025,gold)
		g.ball(Vector3(s*1.40,1.41,z+d*1.07),Vector3(.035,.13,.035),gold)
	g.rod(Vector3(s*1.40,2.32,z-1.46),Vector3(s*1.40,2.32,z+1.46),.022,brass)
	for d in [-1,1]:
		g.ball(Vector3(s*1.40,2.32,z+d*1.49),Vector3(.077,.077,.077),gold)

func dining_bay(s: int,z: float,index: int) -> void:
	var x: float=s*1.06
	for d in [-1,1]:
		var seatz: float=z+d*.98
		g.box(Vector3(x,.23,seatz),Vector3(.97,.40,.58),darkwood)
		g.cushion(Vector3(x,.47,seatz),Vector3(.98,.19,.62),velvet)
		g.cushion(Vector3(x,.82,seatz+d*.28),Vector3(1.04,.83,.22),velvet)
		g.cushion(Vector3(x,1.18,seatz+d*.29),Vector3(1.09,.13,.23),velvet)
		for row in range(3):
			for i in range(5):
				var px: float=x-.36+i*.18+(row%2)*.025
				var py: float=.63+row*.19
				g.ball(Vector3(px,py,seatz+d*.155),Vector3(.035,.035,.025),darkbrass)
				if i<4 and row<2:
					g.rod(Vector3(px,py,seatz+d*.156),Vector3(px+.09,py+.095,seatz+d*.153),.005,velvet)
		for side in [-1,1]:
			g.cushion(Vector3(x+side*.50,.66,seatz),Vector3(.11,.15,.60),velvet)
			g.cylinder(Vector3(x+side*.45,.19,seatz-d*.18),.035,.052,.30,wood)
		g.rod(Vector3(x-.47,.56,seatz-d*.29),Vector3(x+.47,.56,seatz-d*.29),.014,gold)
	# Pedestal and soft draped tablecloth.
	g.cylinder(Vector3(x,.36,z),.085,.13,.67,darkwood)
	g.cylinder(Vector3(x,.11,z),.21,.25,.08,brass)
	g.cushion(Vector3(x,.83,z),Vector3(.94,.13,1.12),darkwood)
	tablecloth(x,z)
	for d in [-1,1]:
		setting(x,z+d*.31,d,s)
	var lampx: float=x+s*.28
	var lampz: float=z+.01
	var root := Node3D.new()
	root.position=Vector3(lampx,.91,lampz)
	add_child(root)
	g.cylinder(Vector3(0,.028,0),.095,.12,.05,brass,Vector3.ZERO,root)
	g.cylinder(Vector3(0,.13,0),.018,.035,.20,brass,Vector3.ZERO,root)
	g.ball(Vector3(0,.23,0),Vector3(.075,.06,.075),brass,root)
	g.cylinder(Vector3(0,.34,0),.075,.145,.19,lightshade,Vector3.ZERO,root).cast_shadow=0
	g.ring(Vector3(0,.247,0),.145,.007,brass,Vector3.ZERO,root)
	g.ring(Vector3(0,.435,0),.077,.006,brass,Vector3.ZERO,root)
	g.ball(Vector3(0,.45,0),Vector3(.045,.045,.045),brass,root)
	var lamp := light(Vector3(lampx,1.28,lampz),Color("#ffd097"),.75,2.45,index%2==0)
	lamps.append(lamp)
	light(Vector3(lampx,.96,lampz),Color("#ffd7aa"),.30,1.35,false)
	if (index+s)%3==0:
		book(x-s*.12,z)
	elif (index+s)%3==1:
		chess(x-s*.12,z)
	else:
		g.box(Vector3(x-s*.12,.92,z),Vector3(.20,.015,.15),linen,Vector3(0,.24,0))
		g.box(Vector3(x-s*.12,.929,z),Vector3(.14,.008,.09),porcelain,Vector3(0,-.26,0))
		for j in range(4):
			g.box(Vector3(x-s*.12,.934,z-.028+j*.015),Vector3(.09,.001,.002),darkwood)
		g.cylinder(Vector3(x-s*.28,.96,z+.09),.041,.041,.025,brass)
		g.ring(Vector3(x-s*.28,.975,z+.09),.033,.004,gold)
		g.rod(Vector3(x-s*.28,.978,z+.09),Vector3(x-s*.28+.019,.978,z+.10),.002,darkwood)
	# One candle, independently flickering.
	var cx: float=x-s*.27
	g.cylinder(Vector3(cx,.94,z-.08),.046,.055,.035,brass)
	g.cylinder(Vector3(cx,1.0,z-.08),.024,.026,.10,porcelain)
	var f := g.ball(Vector3(cx,1.072,z-.08),Vector3(.022,.058,.023),flame_mat)
	flames.append(f)
	light(Vector3(cx,1.09,z-.08),Color("#ff9c4c"),.10,.65,false)

func tablecloth(x: float,z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(x,.903,z)
	for i in range(64):
		var a := TAU*i/64.0
		var b := TAU*(i+1)/64.0
		for k in range(6):
			for ij in [Vector2i(i,k),Vector2i(i+1,k+1),Vector2i(i+1,k),Vector2i(i,k),Vector2i(i,k+1),Vector2i(i+1,k+1)]:
				var ang: float = TAU*ij.x/64.0
				var t: float = ij.y/6.0
				var v := Vector2(cos(ang),sin(ang))
				v=Vector2(signf(v.x)*pow(absf(v.x),.27)*.465,signf(v.y)*pow(absf(v.y),.27)*.56)
				var horizontal := minf(1,t*2.0)
				var drop := maxf(0,t*2.0-1.0)
				st.add_vertex(center+Vector3(v.x*(horizontal+.018*sin(ang*17.0)*drop),-.23*drop+.025*sin(ang*18.0)*drop,v.y*(horizontal+.018*sin(ang*17.0)*drop)))
	st.generate_normals()
	var fabric := linen.duplicate() as ShaderMaterial
	var sh := Shader.new()
	sh.code=linen.shader.code.replace("render_mode diffuse_burley","render_mode cull_disabled, diffuse_burley")
	fabric.shader=sh
	g.object(st.commit(),fabric,Vector3.ZERO)

func setting(x: float,z: float,d: int,s: int) -> void:
	g.cylinder(Vector3(x,.914,z),.145,.13,.014,porcelain)
	g.ring(Vector3(x,.927,z),.128,.006,gold)
	g.cylinder(Vector3(x,.93,z),.095,.085,.014,porcelain)
	g.ring(Vector3(x,.943,z),.085,.004,blue)
	for off in [-1,1]:
		var xx: float=x+off*.19
		g.rod(Vector3(xx,.918,z-.09),Vector3(xx,.918,z+.082),.009,brass)
		if off==1:
			g.ball(Vector3(xx,.922,z+.09),Vector3(.027,.009,.055),brass)
		else:
			for k in range(3):
				g.rod(Vector3(xx+(k-1)*.008,.921,z+.074),Vector3(xx+(k-1)*.008,.921,z+.115),.003,brass)
	var gx: float=x+s*.25
	var gz: float=z-d*.09
	g.cylinder(Vector3(gx,.915,gz),.04,.045,.012,glass)
	g.cylinder(Vector3(gx,.975,gz),.008,.008,.11,glass)
	g.lathe(PackedVector2Array([Vector2(.008,0),Vector2(.024,.015),Vector2(.040,.052),Vector2(.043,.081),Vector2(.036,.107),Vector2(.033,.107),Vector2(.040,.081),Vector2(.037,.052),Vector2(.020,.019),Vector2(.004,.004)]),glass,Vector3(gx,1.004,gz)).cast_shadow=0
	g.ring(Vector3(gx,1.11,gz),.037,.004,glass).cast_shadow=0
	if d==1:
		var tx: float=x-s*.23
		g.cylinder(Vector3(tx,.923,gz),.065,.058,.014,porcelain)
		g.lathe(PackedVector2Array([Vector2(.0,0),Vector2(.030,0),Vector2(.038,.009),Vector2(.047,.059),Vector2(.045,.068),Vector2(.041,.068),Vector2(.043,.058),Vector2(.034,.012),Vector2(0,.008)]),porcelain,Vector3(tx,.93,gz))
		g.cylinder(Vector3(tx,.989,gz),.041,.041,.006,M.solid(Color("#843d16"),.24))
		g.ring(Vector3(tx,.998,gz),.046,.004,gold)
		g.ring(Vector3(tx-s*.050,.966,gz),.025,.007,porcelain,Vector3(PI*.5,0,0))
		var n := Node3D.new()
		n.position=Vector3(tx,1.02,gz)
		add_child(n)
		steam.append(n)
		for j in range(5):
			var m := M.solid(Color(.72,.80,.88,.063),1)
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			var puff := g.ball(Vector3.ZERO,Vector3(.04,.10,.04),m,n)
			puff.cast_shadow=0

func book(x: float,z: float) -> void:
	for s in [-1,1]:
		g.box(Vector3(x+s*.065,.924,z),Vector3(.13,.017,.20),darkwood,Vector3(0,0,s*.13))
		g.box(Vector3(x+s*.062,.941,z),Vector3(.122,.018,.185),linen,Vector3(0,0,s*.13))
		for i in range(11):
			g.box(Vector3(x+s*.063,.951,z-.073+i*.014),Vector3(.084,.002,.0025),darkwood,Vector3(0,0,s*.13))

func chess(x: float,z: float) -> void:
	g.box(Vector3(x,.918,z),Vector3(.27,.025,.27),darkwood)
	for i in range(8):
		for j in range(8):
			var p := Vector3(x+(i-3.5)*.030,.933,z+(j-3.5)*.030)
			g.box(p,Vector3(.030,.004,.030),porcelain if (i+j)%2==0 else darkwood)
			if (j==0 or j==7) or (j==1 or j==6) and (i+j)%3!=0:
				var m := porcelain if j<4 else darkwood
				g.cylinder(p+Vector3(0,.012,0),.008,.012,.02,m)
				g.ball(p+Vector3(0,.027,0),Vector3(.015,.02,.015),m)

func ceiling_details() -> void:
	for z in [-7.2,-3.6,0.0,3.6,7.2]:
		var n := Node3D.new()
		n.position=Vector3(0,2.92,z)
		add_child(n)
		pendants.append(n)
		g.cylinder(Vector3(0,-.075,0),.055,.035,.15,brass,Vector3.ZERO,n)
		g.ring(Vector3(0,-.19,0),.19,.017,brass,Vector3.ZERO,n)
		g.ball(Vector3(0,-.19,0),Vector3(.21,.22,.21),lightshade,n)
		for i in range(6):
			var a := i*TAU/6
			var p := Vector3(cos(a)*.22,-.19,sin(a)*.22)
			g.rod(Vector3(0,-.12,0),p,.012,brass,n)
			g.ball(p,Vector3(.082,.105,.082),lightshade,n)
		light(Vector3(0,2.60,z),Color("#f8c48a"),1.45,3.9,true)
		for side in [-1,1]:
			var points := PackedVector3Array()
			for i in range(7):
				var x: float=side*rng.randf_range(.31,1.37)
				var y: float=2.46+.49*sqrt(maxf(0,1.0-pow(x/1.75,2)))
				var p := Vector3(x,y,z+rng.randf_range(-1.45,1.45))
				points.append(p)
				g.ball(p,Vector3(.031,.013,.031),gold)
			for i in range(5):
				g.rod(points[i],points[i+1],.004,gold)

func end_wall(s: int) -> void:
	var z: float=s*9.55
	g.box(Vector3(0,1.25,z),Vector3(3.45,2.5,.18),darkwood)
	for x in [-1.17,1.17]:
		g.box(Vector3(x,1.28,z-s*.11),Vector3(.78,1.9,.055),wood)
		for xx in [x-.37,x+.37]:
			g.box(Vector3(xx,1.28,z-s*.15),Vector3(.045,1.95,.06),brass)
	g.box(Vector3(0,1.25,z-s*.14),Vector3(1.05,2.32,.14),wood)
	for x in [-.49,.49]:
		g.box(Vector3(x,1.25,z-s*.23),Vector3(.055,2.32,.05),brass)
	g.box(Vector3(0,1.69,z-s*.235),Vector3(.76,.95,.03),blue)
	var colors := [Color("#207c8f"),Color("#435b9e"),Color("#bf704c"),Color("#a9c69e")]
	for i in range(12):
		var a := TAU*i/12.0
		var m := M.solid(colors[i%4],.25,.13,.3)
		var p := Vector3(cos(a)*.25,1.69+sin(a)*.32,z-s*.262)
		g.ball(p,Vector3(.13,.18,.025),m)
		g.rod(Vector3(0,1.69,z-s*.28),p,.009,brass)
	g.ring(Vector3(0,1.69,z-s*.28),.34,.016,gold,Vector3(PI*.5,0,0))
	g.ball(Vector3(0,1.69,z-s*.3),Vector3(.14,.14,.045),gold)
	g.ball(Vector3(.34,1.01,z-s*.25),Vector3(.08,.08,.08),brass)
	g.box(Vector3(0,.57,z-s*.23),Vector3(.76,.57,.04),darkwood)
	light(Vector3(0,2.25,z-s*.55),Color("#ecb56f"),.70,2.2,false)

func light(pos: Vector3,color: Color,energy: float,reach: float,shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position=pos
	l.light_color=color
	l.light_energy=energy
	l.omni_range=reach
	l.omni_attenuation=1.4
	l.shadow_enabled=shadow
	l.shadow_bias=.065
	l.shadow_normal_bias=.6
	add_child(l)
	return l

func animate(t: float) -> void:
	for i in range(flames.size()):
		var n := flames[i]
		n.scale=Vector3(.9+.12*sin(t*9+i*1.7),.9+.15*sin(t*12+i*3.1),.94)
		n.rotation.z=.16*sin(t*6+i)
	for i in range(lamps.size()):
		lamps[i].light_energy=.75+.025*sin(t*2.8+i*2.1)+.018*sin(t*6+i)
	for i in range(steam.size()):
		for j in range(steam[i].get_child_count()):
			var n := steam[i].get_child(j) as Node3D
			var phase := fposmod(t*.22+j*.2+i*.11,1)
			n.position=Vector3(sin(phase*8+i)*.035,phase*.36,cos(phase*6+i)*.028)
			n.scale=Vector3.ONE*(.45+phase*1.4)*(sin(phase*PI)*.8+.2)
	for i in range(curtains.size()):
		curtains[i].rotation.z=.004*sin(t*1.8+i*.8)
	for i in range(pendants.size()):
		pendants[i].rotation.z=.017*sin(t*1.7+i*.37)

# Merge identical static ornament meshes by bay, without touching animated objects,
# lights or transparent window/glass surfaces (which need independent sorting).
func batch_static() -> void:
	var groups := {}
	for child in get_children():
		if not child is MeshInstance3D or flames.has(child):
			continue
		var mesh_node := child as MeshInstance3D
		var mat := mesh_node.material_override
		if mat is BaseMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if mesh_node.mesh==null or mat==null:
			continue
		var key := str([mesh_node.mesh.get_instance_id(),mat.get_instance_id(),mesh_node.cast_shadow,floori(mesh_node.position.z/3.6)])
		if not groups.has(key): groups[key]=[]
		groups[key].append(mesh_node)
	for key in groups:
		var nodes: Array=groups[key]
		if nodes.size()<3: continue
		var first := nodes[0] as MeshInstance3D
		var mult := MultiMesh.new()
		mult.transform_format=MultiMesh.TRANSFORM_3D
		mult.mesh=first.mesh
		mult.instance_count=nodes.size()
		for i in range(nodes.size()):
			mult.set_instance_transform(i,nodes[i].transform)
		var inst := MultiMeshInstance3D.new()
		inst.multimesh=mult
		inst.material_override=first.material_override
		inst.cast_shadow=first.cast_shadow
		add_child(inst)
		for n in nodes:
			remove_child(n)
			n.queue_free()
