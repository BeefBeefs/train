extends RefCounted
class_name MidnightGeometry

var meshes := {}
var parent: Node3D

func _init(root: Node3D) -> void:
	parent = root

func object(mesh: Mesh, material: Material, pos: Vector3, rotation: Vector3 = Vector3.ZERO, target: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	n.rotation = rotation
	(target if target != null else parent).add_child(n)
	return n

func box(pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, target: Node3D = null) -> MeshInstance3D:
	var key := "box"+str(size)
	if not meshes.has(key):
		if minf(size.x,minf(size.y,size.z)) >= .035:
			meshes[key] = bevel_box(size,minf(.018,minf(size.x,minf(size.y,size.z))*.24))
		else:
			var m := BoxMesh.new()
			m.size = size
			meshes[key] = m
	return object(meshes[key],mat,pos,rot,target)

func ball(pos: Vector3, size: Vector3, mat: Material, target: Node3D = null) -> MeshInstance3D:
	if not meshes.has("ball"):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 20
		m.rings = 12
		meshes["ball"] = m
	var n := object(meshes["ball"],mat,pos,Vector3.ZERO,target)
	n.scale = size
	return n

func cylinder(pos: Vector3, r1: float, r2: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, target: Node3D = null) -> MeshInstance3D:
	var key := "cyl"+str([r1,r2,height])
	if not meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = r1
		m.bottom_radius = r2
		m.height = height
		m.radial_segments = 24
		meshes[key] = m
	return object(meshes[key],mat,pos,rot,target)

func ring(pos: Vector3, radius: float, tube: float, mat: Material, rot: Vector3 = Vector3.ZERO, target: Node3D = null) -> MeshInstance3D:
	var key := "ring"+str([radius,tube])
	if not meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = maxf(radius-tube,.001)
		m.outer_radius = radius+tube
		m.rings = 24
		m.ring_segments = 8
		meshes[key]=m
	return object(meshes[key],mat,pos,rot,target)

func rod(a: Vector3,b: Vector3,radius: float,mat: Material,target: Node3D = null) -> MeshInstance3D:
	var n := cylinder((a+b)*.5,radius,radius,a.distance_to(b),mat,Vector3.ZERO,target)
	var axis := (b-a).normalized()
	n.basis=Basis(Quaternion(Vector3.UP,axis))
	return n

func path(points: PackedVector3Array, radius: float, mat: Material, target: Node3D = null) -> void:
	for i in range(points.size()-1):
		rod(points[i],points[i+1],radius,mat,target)

func cushion(pos: Vector3, size: Vector3, mat: Material, target: Node3D = null) -> MeshInstance3D:
	# Superellipsoid: a rounded rectangular, softly stuffed upholstery form.
	var key := "cushion"+str(size)
	if not meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in range(12):
			for x in range(24):
				var vertices: Array[Vector3] = []
				for ij in [Vector2i(x,y),Vector2i(x+1,y),Vector2i(x+1,y+1),Vector2i(x,y),Vector2i(x+1,y+1),Vector2i(x,y+1)]:
					var a: float = TAU*ij.x/24.0
					var b: float = PI*ij.y/12.0-PI*.5
					var v := Vector3(cos(b)*cos(a),sin(b),cos(b)*sin(a))
					v = Vector3(signf(v.x)*pow(absf(v.x),.44),signf(v.y)*pow(absf(v.y),.44),signf(v.z)*pow(absf(v.z),.44))*size*.5
					vertices.append(v)
				for v in vertices:
					st.add_vertex(v)
		st.generate_normals()
		meshes[key]=st.commit()
	return object(meshes[key],mat,pos,Vector3.ZERO,target)

func bevel_box(size: Vector3,r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size*.5
	var inner := half-Vector3.ONE*r
	for n in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		var u: Vector3=Vector3.UP.cross(n).normalized() if absf(n.y)<.5 else Vector3.RIGHT
		var v: Vector3=n.cross(u)
		var hw: float=absf(u.dot(half))
		var hh: float=absf(v.dot(half))
		var xs := [-hw,-hw+r,hw-r,hw]
		var ys := [-hh,-hh+r,hh-r,hh]
		for i in range(3):
			for j in range(3):
				for ij in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
					var p: Vector3=n*absf(n.dot(half))+u*xs[ij.x]+v*ys[ij.y]
					var clamped := p.clamp(-inner,inner)
					var normal := (p-clamped).normalized()
					st.set_normal(normal)
					st.set_uv(Vector2((xs[ij.x]+hw)/(2*hw),(ys[ij.y]+hh)/(2*hh)))
					st.add_vertex(clamped+normal*r)
	return st.commit()

func lathe(profile: PackedVector2Array,mat: Material,pos: Vector3,target: Node3D=null) -> MeshInstance3D:
	var key := "lathe"+str(profile)
	if not meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(profile.size()-1):
			for j in range(32):
				for p in [Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i+1,j),Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
					var a: float=TAU*p.y/32.0
					var q := profile[p.x]
					st.add_vertex(Vector3(cos(a)*q.x,q.y,sin(a)*q.x))
		st.generate_normals()
		meshes[key]=st.commit()
	return object(meshes[key],mat,pos,Vector3.ZERO,target)
