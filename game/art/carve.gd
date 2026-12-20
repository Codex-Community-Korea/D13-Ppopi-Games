extends RefCounted

# One vertex-painted mesh for each moving piece. All measures in metres.
static var cloth: StandardMaterial3D
static var woven: StandardMaterial3D
static var cache: Dictionary = {}
var pos: PackedVector3Array = PackedVector3Array()
var norm: PackedVector3Array = PackedVector3Array()
var tint: PackedColorArray = PackedColorArray()
var node: MeshInstance3D
var key: String

func begin(target: MeshInstance3D, tag: String) -> bool:
	if cache.has(tag):
		target.mesh = cache[tag]
		return false
	node = target
	key = tag
	return true

func _fabric() -> StandardMaterial3D:
	if woven: return woven
	woven=cloth.duplicate()
	var burlap=Image.create(128,128,false,Image.FORMAT_RGB8)
	var rng=RandomNumberGenerator.new()
	rng.seed=241117
	for i in 128:
		for j in 128:
			var yarn=0.86+0.046*sin((i+j-0.31*cos(i*0.66))*PI*0.5)+0.036*sin((i-j)*PI*0.25)
			var stain=sin((i*2+j*3)*TAU/128.0)*cos((i*5-j*2)*TAU/128.0)
			var value=clampf(yarn+rng.randf_range(-0.07,0.08)-maxf(stain-0.31,0)*0.16,0.47,1.0)
			burlap.set_pixel(i,j,Color(value+0.017,value,value-0.013))
	burlap.generate_mipmaps()
	woven.albedo_texture=ImageTexture.create_from_image(burlap)
	return woven

func finish() -> void:
	if not cloth:
		cloth = StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		cloth.roughness = 0.91
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		cloth.metallic_specular = 0.17
	var mesh = ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = norm
	var textile = not (key.ends_with("/face") or key.ends_with("/eyes") or "/hand" in key)
	if textile:
		var uv=PackedVector2Array()
		uv.resize(pos.size())
		for i in range(0,pos.size(),3):
			var direction=norm[i].abs().max_axis_index()
			for j in range(i,i+3):
				var p=pos[j]
				if direction==0: uv[j]=Vector2(p.z,p.y)*2.8
				elif direction==1: uv[j]=Vector2(p.x,p.z)*2.8
				else: uv[j]=Vector2(p.x,p.y)*2.8
				var col=tint[j]*1.105
				col.a=1.0
				tint[j]=col
		arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR] = tint
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_fabric() if textile else cloth)
	node.mesh = mesh
	cache[key] = mesh
	pos = PackedVector3Array()
	norm = PackedVector3Array()
	tint = PackedColorArray()

func triangle(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var n = (c-a).cross(b-a).normalized()
	tri(a,b,c,n,n,n,color)

func tri(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,color: Color) -> void:
	pos.append(a)
	pos.append(b)
	pos.append(c)
	norm.append(na)
	norm.append(nb)
	norm.append(nc)
	tint.append(color)
	tint.append(color)
	tint.append(color)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	triangle(a,b,c,col)
	triangle(a,c,d,col)

# rows [height, width radius, depth radius, centre z, centre x, brightness].
# Edge power < 1 gives squared-off sections such as bags, boots and jawlines.
func loft(rows: Array,color: Color,n: int=12,power: float=1.0,soft: float=0.47) -> void:
	var rings=[]
	var centerlines=[]
	for row in rows:
		var center = Vector3(row[4] if row.size()>4 else 0.0,row[0],row[3] if row.size()>3 else 0.0)
		centerlines.append(center)
		var ring=PackedVector3Array()
		for i in range(n):
			var r = TAU*float(i)/n
			ring.append(center+Vector3(signf(sin(r))*pow(absf(sin(r)),power)*row[1],0,-signf(cos(r))*pow(absf(cos(r)),power)*row[2]))
		rings.append(ring)
	for j in range(rows.size()):
		var row=rows[j]
		var paint = color * (row[5] if row.size()>5 else 1.0)
		paint.a = 1.0
		var cur: PackedVector3Array=rings[j]
		if j>0:
			var prev: PackedVector3Array=rings[j-1]
			var before: PackedVector3Array=rings[maxi(j-2,0)]
			var after: PackedVector3Array=rings[mini(j+1,rows.size()-1)]
			for i in range(n):
				var k = (i+1)%n
				var a = prev[i]
				var b = prev[k]
				var c = cur[k]
				var d = cur[i]
				var across = b-a+c-d
				var edge = d-a+c-b
				var nf = edge.cross(across).normalized()
				var u=(i+n-1)%n
				var v=(k+1)%n
				var na=nf.lerp((d-before[i]).cross(b-prev[u]).normalized(),soft).normalized()
				var nb=nf.lerp((c-before[k]).cross(prev[v]-a).normalized(),soft).normalized()
				var nc=nf.lerp((after[k]-b).cross(cur[v]-d).normalized(),soft).normalized()
				var nd=nf.lerp((after[i]-a).cross(c-cur[u]).normalized(),soft).normalized()
				var shade = paint * (1.0+0.015*sin(i*18.73+j*9.31))
				shade.a=1.0
				tri(a,b,c,na,nb,nc,shade)
				tri(a,c,d,na,nc,nd,shade)
		if j==0 or j==rows.size()-1:
			for i in range(n):
				if j==0: triangle(cur[(i+1)%n],cur[i],centerlines[j],paint)
				else: triangle(cur[i],cur[(i+1)%n],centerlines[j],paint)

# Curved tapered bundles. Orient the same frame along each arc to avoid broken highlights.
func lock(path: Array, width: float, thick: float, color: Color, n: int=7) -> void:
	var axis = Vector3.ZERO
	var prev: PackedVector3Array
	var curve=PackedVector3Array()
	for i in range(path.size()-1):
		var a: Vector3=path[i]
		var b: Vector3=path[i+1]
		var c: Vector3=path[maxi(i-1,0)]
		var d: Vector3=path[mini(i+2,path.size()-1)]
		curve.append(a)
		curve.append(a.cubic_interpolate(b,c,d,0.5))
	curve.append(path.back())
	for i in range(curve.size()):
		var p=curve[i]
		var t=float(i)/(curve.size()-1)
		var tangent=(curve[mini(i+1,curve.size()-1)]-curve[maxi(i-1,0)]).normalized()
		if i==0:
			var out = (p-Vector3(0,0.122,0)).normalized()
			axis=tangent.cross(out).normalized()
		var side=axis.cross(tangent).normalized()
		axis=tangent.cross(side).normalized()
		var ring=PackedVector3Array()
		var w = (0.9+0.29*sin(t*PI))*(1.0-t*t*t*0.985)
		for j in range(n):
			var f=TAU*float(j)/n
			ring.append(p+w*(axis*cos(f)*width+side*sin(f)*thick))
		if i>0:
			for j in range(n):
				var k=(j+1)%n
				var col=color*(0.955+0.09*cos((j*1.7)+0.23))
				col.a=1.0
				quad(prev[j],prev[k],ring[k],ring[j],col)
		prev=ring

func oval(p: Vector3,r: Vector3,col: Color,n: int=10,m: int=5) -> void:
	var rows = []
	for j in range(m+1):
		var a = lerpf(-1.49,1.49,float(j)/m)
		rows.append([p.y+sin(a)*r.y,cos(a)*r.x,cos(a)*r.z,p.z,p.x])
	loft(rows,col,n,1.0,0.73)

func block(center: Vector3,size: Vector3,col: Color,rot: Vector3=Vector3.ZERO) -> void:
	var r = Basis.from_euler(rot)
	var x = r.x*size.x*0.5
	var y = r.y*size.y*0.5
	var z = r.z*size.z*0.5
	for i in range(3):
		var a = center-y
		var b = center+y
		quad(a-z+x,a-z-x,a+z-x,a+z+x,col)
		quad(b-z-x,b-z+x,b+z+x,b+z-x,col)
		var temp=x
		x=y
		y=z
		z=temp

func line(a: Vector3,b: Vector3,width: float,col: Color,w2: float=-1,n: int=5) -> void:
	var d = (b-a).normalized()
	if d.is_zero_approx(): return
	var align = Vector3.UP if absf(d.y)<0.85 else Vector3.FORWARD
	var x = d.cross(align).normalized()
	var z = x.cross(d)
	var tip = w2 if w2 >= 0 else width
	var prev = x
	for i in range(1,n+1):
		var t = float(i)*TAU/n
		var v = x*cos(t)+z*sin(t)
		var normal = (prev+v).normalized()
		tri(a+prev*width,a+v*width,b+v*tip,normal,normal,normal,col)
		tri(a+prev*width,b+v*tip,b+prev*tip,normal,normal,normal,col)
		prev=v

func stroke(points: Array,width: float,col: Color,end: float=-1,n: int=5) -> void:
	for i in range(1,points.size()):
		var w1: float = width
		var w2: float = width
		if end>=0:
			w1 = lerpf(width,end,float(i-1)/(points.size()-1))
			w2 = lerpf(width,end,float(i)/(points.size()-1))
		line(points[i-1],points[i],w1,col,w2,n)
