extends RefCounted
class_name MidnightMaterials

static func solid(color: Color, roughness: float = 0.6, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metal
	if emit > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m

static func surface(kind: int, color: Color, scale: Vector3 = Vector3.ONE) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform int kind = 0;
uniform vec4 base_color : source_color = vec4(0.3,0.2,0.1,1);
uniform vec3 grain_scale = vec3(1.0);
varying vec3 local;
varying vec3 world_normal;
float hash(vec3 p){ return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise(vec3 p){
	vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){ local=VERTEX*grain_scale; }
void fragment(){
	vec3 p=local;
	float n=noise(p*28.0), detail=noise(p*180.0);
	ALBEDO=base_color.rgb; ROUGHNESS=0.65; METALLIC=0.0;
	if(kind==0){
		float grain=sin(p.y*38.0+noise(p*vec3(2,13,13))*8.0+sin(p.x*3.0)*2.0);
		float fine=sin(p.y*130.0+noise(p*vec3(2,30,30))*5.0);
		ALBEDO*=0.78+grain*.13+fine*.055+n*.28;
		ROUGHNESS=.29+n*.15; SPECULAR=.65;
	}else if(kind==1){
		float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.0);
		ALBEDO*=.76+n*.35+detail*.14+rim*.65;
		ROUGHNESS=.83; RIM=.34; RIM_TINT=.65;
	}else if(kind==2){
		ALBEDO*=.81+n*.28+detail*.09;
		METALLIC=.75; ROUGHNESS=.27+n*.2;
	}else if(kind==3){
		float weave=sin(p.x*350.0)*sin(p.z*380.0);
		ALBEDO*=.91+n*.12+weave*.045; ROUGHNESS=.9;
	}else if(kind==4){
		vec2 q=vec2(p.x,p.z);
		float edge=abs(q.x);
		vec2 t=vec2(q.x*3.2,q.y*2.5);
		float petal=cos(t.x*6.283)*cos(t.y*6.283);
		float vine=abs(sin(t.y*6.283+sin(t.x*4.0)*2.2));
		vec3 gold=vec3(.48,.21,.065), dark=base_color.rgb*.5;
		float motif=smoothstep(.73,.82,petal);
		ALBEDO=mix(base_color.rgb,gold,motif*.75);
		ALBEDO=mix(ALBEDO,dark,smoothstep(.89,.96,vine)*.65);
		if(edge>.32) ALBEDO=mix(dark,gold,smoothstep(.75,.9,cos(q.x*105.0))*.85);
		ALBEDO*=.87+n*.18+detail*.16; ROUGHNESS=.96;
	}else{
		ALBEDO*=.9+n*.1; ROUGHNESS=.84;
	}
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("kind",kind)
	m.set_shader_parameter("base_color",color)
	m.set_shader_parameter("grain_scale",scale)
	return m

static func alpine_surface(mountain: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform bool mountain = false;
varying vec3 local_position;
varying vec3 local_normal;
float hash(vec3 p){ return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise(vec3 p){
	vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){ local_position=VERTEX; local_normal=NORMAL; }
void fragment(){
	vec3 p=local_position;
	float snow_drift=noise(p*vec3(.24,.07,.24));
	float detail=noise(p*2.5);
	vec3 snow=vec3(.33,.47,.63)*(.83+snow_drift*.23+detail*.08);
	ALBEDO=snow;
	if(mountain){
		float slope=normalize(local_normal).y;
		float ridges=noise(p*vec3(.30,.035,.30));
		float cover=smoothstep(.26,.66,slope+snow_drift*.19-ridges*.14);
		vec3 stone=vec3(.11,.17,.24)*(.72+ridges*.65+detail*.19);
		ALBEDO=mix(stone,snow,cover);
	}
	ROUGHNESS=.94;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("mountain",mountain)
	return mat

static func sky() -> Sky:
	var shader := Shader.new()
	shader.code = """
shader_type sky;
float hash(vec2 x){return fract(sin(dot(x,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void sky(){
	vec3 d=normalize(EYEDIR);
	float h=max(d.y,0.);
	vec3 c=mix(vec3(.028,.047,.095),vec3(.003,.008,.027),pow(h,.42));
	vec2 uv=vec2(atan(d.z,d.x),asin(d.y));
	vec2 grid=uv*vec2(170.,160.);
	vec2 cell=floor(grid); vec2 fracp=fract(grid)-.5;
	float star=step(.975,hash(cell))*exp(-dot(fracp,fracp)*48.)*smoothstep(.0,.15,h);
	c+=star*vec3(.65,.82,1.0)*(.65+hash(cell+14.)*.6);
	vec3 moon_dir=normalize(vec3(-.78,.46,-.34));
	float ang=acos(clamp(dot(d,moon_dir),-1.,1.));
	float disc=1.-smoothstep(.025,.028,ang);
	float crater=noise(uv*180.)*.13;
	c+=disc*vec3(.94,.92,.76)*(1.0-crater);
	c+=exp(-ang*20.)*vec3(.21,.29,.40);
	float a=uv.x;
	float ribbon=.22+.08*sin(a*2.6+TIME*.035)+.04*sin(a*6.0-TIME*.027);
	float curtain=exp(-abs(uv.y-ribbon)*13.);
	float folds=.42+.35*sin(a*44.+sin(a*12.)*2.+TIME*.11)+.18*sin(a*93.-TIME*.07);
	float gate=smoothstep(-.9,-.2,sin(a+1.3))*smoothstep(.025,.16,h);
	c+=vec3(.018,.43,.28)*curtain*gate*folds;
	float ribbon2=.40+.09*sin(a*2.1+1.8+TIME*.028);
	c+=vec3(.035,.16,.26)*exp(-abs(uv.y-ribbon2)*18.)*gate*(.5+.5*sin(a*35.+TIME*.05));
	float cloud=noise(vec2(a*4.+TIME*.015,uv.y*24.))+noise(vec2(a*9.+TIME*.025,uv.y*41.))*.35;
	c=mix(c,vec3(.065,.10,.17),smoothstep(.93,1.22,cloud)*exp(-abs(uv.y-.17)*5.)*.55);
	COLOR=c;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var sky_resource := Sky.new()
	sky_resource.sky_material = material
	sky_resource.radiance_size = Sky.RADIANCE_SIZE_256
	sky_resource.process_mode = Sky.PROCESS_MODE_REALTIME
	return sky_resource
