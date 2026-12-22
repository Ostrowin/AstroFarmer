extends Node
var root:Node3D; var vp:SubViewport; var cv:SubViewport; var ui:Control; var cam:Camera3D
var P:={}      # palette key -> [lit,shade] or StandardMaterial params
var mats:={}; var mode:="flat"; var F:={}  # flat params
var frames:=["A1","A2","A3","B1","B2","B3","C1","C2","C3","D1","D2","D3","E1","E2","E3"]
const V:=Vector3.ZERO
func v3(x,y,z)->Vector3: return Vector3(x,y,z)
func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): frames=Array(a.substr(5).split(","))
	for f in frames:
		var t:=Time.get_ticks_msec()
		_setup(); call(f)
		for i in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		cv.get_texture().get_image().save_png("res://out/%s.png"%f)
		print(f," gpu %.1f + %.1f | "%[RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_gpu(cv.get_viewport_rid())],Time.get_ticks_msec()-t," ms")
		vp.queue_free(); cv.queue_free(); await get_tree().process_frame
	get_tree().quit()
func _setup():
	mats={}; P={}; F={}; mode="flat"; Kit.rng.seed=7; Kit.fn.seed=3; Kit.fn.frequency=1.0; Kit.fn.fractal_octaves=3
	vp=SubViewport.new(); vp.size=Vector2i(1920,1080); vp.own_world_3d=true; vp.msaa_3d=Viewport.MSAA_4X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(vp)
	root=Node3D.new(); vp.add_child(root); cam=Camera3D.new(); cam.far=3000; root.add_child(cam)
	cv=SubViewport.new(); cv.size=Vector2i(1920,1080); cv.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(cv); RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true); RenderingServer.viewport_set_measure_render_time(cv.get_viewport_rid(),true)
func post(sh:String,pr:={}):
	var t:=TextureRect.new(); t.texture=vp.get_texture(); t.size=Vector2(1920,1080); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var m:=ShaderMaterial.new(); m.shader=load(sh); t.material=m
	for k in pr: m.set_shader_parameter(k,pr[k])
	if sh.contains("dither"): m.set_shader_parameter("src",vp.get_texture())
	cv.add_child(t)
func edges(pr:={}):
	var q:=MeshInstance3D.new(); q.mesh=QuadMesh.new(); q.extra_cull_margin=16384; var m:=ShaderMaterial.new(); m.shader=load("edge.gdshader"); m.render_priority=100
	for k in pr: m.set_shader_parameter(k,pr[k])
	q.material_override=m; q.cast_shadow=0; cam.add_child(q); q.position=v3(0,0,-1)
func look(p:Vector3,t:Vector3,fov:=40.0): cam.position=p; cam.look_at_from_position(p,t); cam.fov=fov; cam.current=true
func sun(dir:Vector3,energy:=1.0,col:=Color.WHITE,ang:=0.0,dist:=260.0)->DirectionalLight3D:
	var s:=DirectionalLight3D.new(); root.add_child(s); s.look_at_from_position(dir*10.0,V); s.light_energy=energy; s.light_color=col; s.shadow_enabled=true
	s.light_angular_distance=ang; s.directional_shadow_max_distance=dist; s.shadow_blur=1.0 if ang>0 else 0.4; s.shadow_normal_bias=1.0; s.shadow_bias=0.04; return s
func lamp(p:Vector3,col:Color,e:float,r:float,sh:=true)->OmniLight3D:
	var l:=OmniLight3D.new(); l.position=p; l.light_color=col; l.light_energy=e; l.omni_range=r; l.shadow_enabled=sh; root.add_child(l); return l
func sky(pr:Dictionary,amb:=0.0)->Environment:
	var e:=Environment.new(); e.background_mode=Environment.BG_SKY; var s:=Sky.new(); var m:=ShaderMaterial.new(); m.shader=load("sky.gdshader")
	for k in pr: m.set_shader_parameter(k,Color(pr[k]) if pr[k] is String else pr[k])
	s.sky_material=m; e.sky=s; e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY if amb>0 else Environment.AMBIENT_SOURCE_DISABLED; e.ambient_light_energy=amb
	var w:=WorldEnvironment.new(); w.environment=e; root.add_child(w); return e
func M(k:String)->Material:
	if mats.has(k): return mats[k]
	var p:Array=P.get(k,P.get("def",["#ff00ff","#800080"])); var o:Dictionary=p[2] if p.size()>2 else {}
	if mode=="flat":
		var m:=ShaderMaterial.new(); m.shader=load("flat.gdshader"); m.set_shader_parameter("lit",Color(p[0])); m.set_shader_parameter("shade",Color(p[1]))
		for q in F: m.set_shader_parameter(q,Color(F[q]) if F[q] is String else F[q])
		for q in o: m.set_shader_parameter(q,Color(o[q]) if o[q] is String else o[q])
		mats[k]=m; return m
	var m:=StandardMaterial3D.new(); m.albedo_color=Color(p[0]); m.roughness=float(p[1]); m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if o.has("emit"): m.emission_enabled=true; m.emission=Color(p[0]); m.emission_energy_multiplier=o.emit
	if o.has("metal"): m.metallic=o.metal
	if o.has("bump"):
		var n:=FastNoiseLite.new(); n.frequency=o.get("bf",0.02); n.fractal_octaves=4; if o.has("cell"): n.noise_type=FastNoiseLite.TYPE_CELLULAR
		var t:=NoiseTexture2D.new(); t.width=512; t.height=512; t.seamless=true; t.as_normal_map=true; t.bump_strength=o.get("bs",6.0); t.noise=n
		m.normal_enabled=true; m.normal_texture=t; m.normal_scale=o.bump; m.uv1_triplanar=true; m.uv1_scale=Vector3.ONE*float(o.get("us",0.5))
		if o.get("world",false): m.uv1_world_triplanar=true
	if o.has("sss"): m.subsurf_scatter_enabled=true; m.subsurf_scatter_strength=o.sss
	mats[k]=m; return m
func add(me:Mesh,k:String,p:=V,yaw:=0.0,s:=Vector3.ONE,par:Node3D=null,rx:=0.0,rz:=0.0)->MeshInstance3D:
	var i:=MeshInstance3D.new(); i.mesh=me; i.material_override=M(k); i.position=p; i.rotation=v3(rx,yaw,rz); i.scale=s; (par if par else root).add_child(i); return i
func grp(p:=V,yaw:=0.0,s:=1.0,par:Node3D=null)->Node3D:
	var n:=Node3D.new(); n.position=p; n.rotation.y=yaw; n.scale=Vector3.ONE*s; (par if par else root).add_child(n); return n
func scatter(me:Mesh,k:String,xf:Array,vary:=0.0,shadow:=true):
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=me; mm.instance_count=xf.size()
	for i in xf.size():
		mm.set_instance_transform(i,xf[i]); var g:=1.0+Kit.rng.randf_range(-vary,vary*0.4); mm.set_instance_color(i,Color(g,g,g))
	var n:=MultiMeshInstance3D.new(); n.multimesh=mm; n.material_override=M(k); n.cast_shadow=1 if shadow else 0; root.add_child(n)
	if M(k) is StandardMaterial3D: M(k).vertex_color_use_as_albedo=true
func R(a:float,b:float)->float: return Kit.rng.randf_range(a,b)
func grass(h:Callable,k:String,n:int,area:Rect2,hh:float,w:float,dens:=0.0,skip:=Callable(),per:=7):
	var xf:=[]
	for i in n/per:
		var x:=R(area.position.x,area.end.x); var z:=R(area.position.y,area.end.y)
		if Kit.nz(x,3.0,z,0.05)<dens: continue
		if skip.is_valid() and skip.call(x,z): continue
		var s:=R(0.6,1.25)
		for j in per:
			var a:=R(0,TAU); var r:=R(0.02,0.28)*hh; var q:=v3(x+cos(a)*r,0,z+sin(a)*r); q.y=h.call(q.x,q.z)-0.03
			xf.append(Transform3D((Basis(Vector3.UP,PI/2-a)*Basis(Vector3.RIGHT,R(0.0,0.35))).scaled(Vector3.ONE*s*R(0.6,1.1)),q))
	scatter(Kit.blade(hh,w,hh*0.4),k,xf,0.14,false)

# ---------- farmer. o: legs, bulk, head, hat, pose, lamp
func farmer(p:Vector3,yaw:float,s:=1.0,o:={})->Node3D:
	var g:=grp(p,yaw,s); var L:float=o.get("legs",0.86); var B:float=o.get("bulk",1.0); var H:float=o.get("head",0.2); var HR:float=o.get("hat",0.42); var w:bool=o.get("walk",true)
	var hip:=v3(0,L,0); var c:float=o.get("cell",0.022); var sh:=L+0.52
	var st:=0.26 if w else 0.05
	var kl:=v3(-0.1*B,L*0.52,-st*0.75); var kr:=v3(0.11*B,L*0.5,st*0.15); var al:=v3(-0.11*B,0.12,-st*0.9); var ar:=v3(0.12*B,0.16 if w else 0.12,st*1.35)
	add(Kit.blob([["c",hip+v3(-0.08*B,0,0),kl,0.12*B,0.085*B,0.03],["c",kl,al,0.085*B,0.095*B,0.04],["c",hip+v3(0.08*B,0,0),kr,0.12*B,0.085*B,0.03],["c",kr,ar,0.085*B,0.095*B,0.04],["c",hip,hip+v3(0,0.34,-0.02),0.17*B,0.165*B,0.06]],c),"pants",V,0,Vector3.ONE,g)
	add(Kit.blob([["c",al+v3(0,-0.04,0.02),al+v3(0,-0.055,-0.15),0.078*B,0.07*B,0],["c",al,al+v3(0,0.09,0),0.1*B,0.105*B,0.03],["c",ar+v3(0,-0.04,0.02),ar+v3(0,-0.05,-0.14),0.078*B,0.07*B,0.0],["c",ar,ar+v3(0,0.09,0),0.1*B,0.105*B,0.03]],c),"boot",V,0,Vector3.ONE,g)
	var sl:=v3(-0.2*B,sh-0.04,0); var sr:=v3(0.2*B,sh-0.04,0); var el:=v3(-0.31*B,sh-0.3,0.08); var er:=v3(0.31*B,sh-0.3,0.05); var hl:=v3(-0.33*B,sh-0.52,-0.1); var hr:=v3(0.32*B,sh-0.5,-0.2)
	if o.get("lamp",false): er=v3(0.36*B,sh-0.2,-0.1); hr=v3(0.36*B,sh-0.1,-0.4)
	add(Kit.blob([["c",v3(0,L+0.27,-0.01),v3(0,sh-0.04,0),0.175*B,0.17*B,0],["c",sl,el,0.085*B,0.072*B,0.05],["c",el,hl,0.072*B,0.07*B,0.03],["c",sr,er,0.085*B,0.072*B,0.05],["c",er,hr,0.072*B,0.07*B,0.03]],c),"shirt",V,0,Vector3.ONE,g)
	add(Kit.blob([["e",hl+(hl-el)*0.2,v3(0.075,0.09,0.08)*B,0,0,0],["e",hr+(hr-er)*0.2,v3(0.075,0.085,0.08)*B,0,0,0]],c),"glove",V,0,Vector3.ONE,g)
	# straps, collar
	for x in [-0.1,0.1]: add(Kit.tube([v3(x*B,L+0.3,0.17*B),v3(x*B,sh+0.0,0.17*B),v3(x*B,sh+0.14*B,0.0),v3(x*B,sh-0.02,-0.18*B),v3(x*B,L+0.28,-0.19*B)],0.026,0.026,6),"pants",V,0,Vector3.ONE,g)
	add(Kit.lathe([Vector2(0.10*B,sh+0.05),Vector2(0.15*B,sh+0.08),Vector2(0.15*B,sh+0.14),Vector2(0.1*B,sh+0.16)],24),"metal",V,0,Vector3.ONE,g)
	# tank backpack: a watering barrel with hose
	add(Kit.blob([["b",v3(0,sh-0.17,0.27*B),v3(0.17*B,0.21,0.11),0.07,0,0],["c",v3(-0.13*B,sh+0.06,0.27*B),v3(0.13*B,sh+0.06,0.27*B),0.06,0.06,0.01]],c),"pack",V,0,Vector3.ONE,g)
	add(Kit.lathe([Vector2(0.0,0.3),Vector2(0.03,0.3),Vector2(0.03,0.0)],10),"metal",v3(0.13*B,sh+0.02,0.3*B),0,Vector3.ONE,g)
	add(Kit.tube([v3(-0.16*B,sh-0.3,0.3*B),v3(-0.32*B,sh-0.42,0.25),v3(-0.36*B,sh-0.3,0.0),hl+v3(-0.03,-0.02,0)],0.022,0.022,7),"boot",V,0,Vector3.ONE,g)
	var hc:=v3(0,sh+0.14+H*0.85,-0.01)
	add(Kit.blob([["e",hc,v3(H,H*1.05,H*1.02),0,0,0]],H*0.12),"helmet",V,0,Vector3.ONE,g)
	add(Kit.blob([["e",hc+v3(0,-H*0.05,-H*0.35),v3(H*0.78,H*0.66,H*0.74),0,0,0]],H*0.1),"visor",V,0,Vector3.ONE,g)
	var hy:=hc.y+H*0.42
	add(Kit.lathe([Vector2(0.001,hy+H*1.15),Vector2(H*0.55,hy+H*1.12),Vector2(H*0.86,hy+H*0.95),Vector2(H*1.08,hy+0.05),Vector2(H*1.1,hy+0.0),Vector2(HR*0.7,hy-0.015),Vector2(HR,hy-0.05),Vector2(HR,hy-0.075),Vector2(HR*0.7,hy-0.04),Vector2(H*0.8,hy-0.02)],36,0.03,2.0),"hat",V,0,Vector3.ONE,g,-0.04)
	add(Kit.lathe([Vector2(H*1.13,hy+0.01),Vector2(H*1.08,hy+0.09)],36),"band",V,0,Vector3.ONE,g,-0.04)
	if o.get("lamp",false):
		var q:=hr+v3(0,-0.32,-0.05)
		add(Kit.tube([hr+v3(0,0,-0.03),hr+v3(0,-0.1,-0.05),q+v3(0,0.12,0)],0.012,0.012,5),"metal",V,0,Vector3.ONE,g)
		add(Kit.lathe([Vector2(0.001,0.14),Vector2(0.09,0.09),Vector2(0.09,0.07)],14),"metal",q,0,Vector3.ONE,g); add(Kit.lathe([Vector2(0.09,-0.1),Vector2(0.09,-0.13),Vector2(0.001,-0.13)],14),"metal",q,0,Vector3.ONE,g)
		var li:=add(Kit.lathe([Vector2(0.05,-0.1),Vector2(0.075,-0.04),Vector2(0.075,0.03),Vector2(0.05,0.08)],14),"glow",q,0,Vector3.ONE,g); li.cast_shadow=0
	return g
# ---------- the house: a fallen fuel tank on legs with a lean-to
func house(p:Vector3,yaw:float,s:=1.0,o:={})->Node3D:
	var g:=grp(p,yaw,s); var lg:float=o.get("legs",1.4); var fat:float=o.get("fat",1.0); var r:=1.5*fat; var hl:=2.5; var y:=lg+r
	add(Kit.blob([["c",v3(-hl,y,0),v3(hl,y,0),r,r,0],["C",v3(-0.9,y-0.15,-r-0.15),v3(-0.9,y+0.35,-r-0.15),0.62,0.62,0.05],["C",v3(1.5,y+0.25,-r-0.2),v3(1.5,y+0.25,-r+0.1),0.5,0.5,0.05]],0.11),"hull",V,0,Vector3.ONE,g)
	for x in [-hl,-0.1,hl]:
		add(Kit.lathe([Vector2(r+0.0,-0.13),Vector2(r+0.09,-0.13),Vector2(r+0.09,0.13),Vector2(r,0.13)],48),"hull2",v3(x,y,0),0,Vector3.ONE,g,0,PI/2)
	for x in [-hl*0.95,hl*0.95]:
		for z in [-1,1]:
			add(Kit.tube([v3(x,y-r*0.55,z*r*0.7),v3(x*1.12,lg*0.55,z*r*1.15),v3(x*1.16,0.05,z*r*1.2)],0.13,0.1,8),"wood",V,0,Vector3.ONE,g)
			add(Kit.lathe([Vector2(0.34,0),Vector2(0.3,0.12),Vector2(0.001,0.16)],16),"metal",v3(x*1.16,-0.02,z*r*1.2),0,Vector3.ONE,g)
	# door, window
	add(Kit.lathe([Vector2(0.001,0.0),Vector2(0.6,0.0),Vector2(0.6,-0.08)],24),"door",v3(-0.9,y+0.1,-r-0.04),0,v3(1,1,1.35),g,-PI/2)
	add(Kit.lathe([Vector2(0.5,0),Vector2(0.62,0.03),Vector2(0.62,0.12),Vector2(0.48,0.13)],28),"hull2",v3(1.5,y+0.25,-r-0.02),0,Vector3.ONE,g,-PI/2)
	add(Kit.lathe([Vector2(0.001,0.06),Vector2(0.5,0.05)],28),"window",v3(1.5,y+0.25,-r-0.02),0,Vector3.ONE,g,-PI/2)
	# deck + ladder + awning
	add(Kit.blob([["b",v3(-0.9,lg+0.25,-r-0.55),v3(1.35,0.08,0.7),0.03,0,0]],0.07),"wood",V,0,Vector3.ONE,g)
	for x in [-2.1,0.3]: add(Kit.tube([v3(x,lg+0.25,-r-1.1),v3(x,0,-r-1.1)],0.07,0.07,7),"wood",V,0,Vector3.ONE,g)
	for i in 5: add(Kit.blob([["b",v3(-0.9,lg*(i+0.5)/5.2,-r-1.35-0.13*(5-i)),v3(0.5,0.035,0.13),0.02,0,0]],0.05),"wood",V,0,Vector3.ONE,g)
	var aw:=Kit.leaf(2.0,3.4,0.6,-0.1)
	add(aw,"cloth",v3(-0.9,y+0.85,-r+0.45),PI,v3(1,0.6,1.0),g)
	for x in [-2.0,0.2]: add(Kit.tube([v3(x,lg+0.3,-r-1.05),v3(x,y+0.98,-r-0.75)],0.04,0.04,6),"wood",V,0,Vector3.ONE,g)
	# chimney & roof tank
	add(Kit.lathe([Vector2(0.2,0),Vector2(0.2,1.5),Vector2(0.36,1.55),Vector2(0.36,1.65),Vector2(0.001,1.95)],18),"metal",v3(1.9,y+r-0.15,0.2),0,Vector3.ONE,g,0,-0.06)
	add(Kit.blob([["c",v3(-1.7,y+r+0.35,0.1),v3(-0.3,y+r+0.35,0.1),0.4,0.4,0]],0.07),"cloth",V,0,Vector3.ONE,g)
	add(Kit.tube([v3(-0.1,y+r+0.35,0.1),v3(0.5,y+r+0.4,-0.2),v3(0.55,y+r*0.6,-r*0.85),v3(0.55,lg+0.2,-r*0.5)],0.06,0.06,7),"metal",V,0,Vector3.ONE,g)
	# mast with a rag flag
	add(Kit.tube([v3(-2.6,y+r*0.7,0.5),v3(-2.7,y+r+2.6,0.5)],0.05,0.03,6),"metal",V,0,Vector3.ONE,g)
	add(Kit.leaf(1.5,0.7,0.35),"band",v3(-2.7,y+r+2.4,0.5),1.2,Vector3.ONE,g)
	return g
# ---------- crop: kind 0 lantern bulb, 1 broad cabbage, 2 tall reed ear
func crops(h:Callable,k:int,x0:float,x1:float,z0:float,z1:float,dx:float,dz:float,s:=1.0,rot:=0.0):
	var a:=[]; var b:=[]; var c:=[]
	var x:=x0
	while x<=x1:
		var z:=z0
		while z<=z1:
			var q:=Vector2(x+R(-0.06,0.06),z+R(-0.12,0.12)).rotated(rot); var y:float=h.call(q.x,q.y); var sc:=s*R(0.8,1.15); var B0:=Basis(Vector3.UP,R(0,TAU)).scaled(Vector3.ONE*sc)
			a.append(Transform3D(B0,v3(q.x,y,q.y))); z+=dz
		x+=dx
	var L:Mesh
	if k==0:
		scatter(Kit.tube([V,v3(0,0.45,0),v3(0.03,0.85,0),v3(0.2,1.0,0),v3(0.3,0.86,0)],0.028,0.016,6),"stem",a,0.1)
		scatter(Kit.blob([["e",v3(0.31,0.68,0),v3(0.13,0.17,0.13),0,0,0],["c",v3(0.31,0.55,0),v3(0.31,0.48,0),0.05,0.02,0.05]],0.03),"fruit",a,0.12); L=Kit.leaf(0.5,0.2,0.5)
	elif k==1:
		scatter(Kit.blob([["e",v3(0,0.2,0),v3(0.2,0.2,0.2),0,0,0]],0.05),"fruit2",a,0.12); L=Kit.leaf(0.52,0.4,0.35,0.3)
	else:
		scatter(Kit.tube([V,v3(0.02,0.7,0),v3(0.05,1.3,0.03)],0.022,0.014,5),"stem",a,0.1)
		scatter(Kit.blob([["c",v3(0.05,1.2,0.03),v3(0.09,1.65,0.05),0.07,0.03,0]],0.03),"fruit3",a,0.12); L=Kit.leaf(0.7,0.13,0.5)
	for t in a:
		for i in (6 if k==1 else 4): b.append(t*Transform3D(Basis(Vector3.UP,i*TAU/(6.0 if k==1 else 4.0)+R(-0.3,0.3)),v3(0,0.02,0)))
	scatter(L,"leaf",b,0.16)
# ---------- parasol tree
func tree(p:Vector3,h:float,r:float,n:=3,s:=1.0,kind:=0):
	var g:=grp(p,R(0,TAU),s); var lean:=v3(R(-0.1,0.1),0,R(-0.1,0.1))*h
	add(Kit.tube([V,v3(0,h*0.4,0)+lean*0.6,v3(0,h,0)+lean],h*0.045,h*0.02,9),"bark",V,0,Vector3.ONE,g)
	if kind==0:
		for i in n:
			var t:=1.0-i*0.17; var rr:=r*(0.55+0.45*i/maxf(n-1,1)); var c:=v3(0,h*t,0)+lean*t+v3(R(-0.3,0.3),0,R(-0.3,0.3))*r*0.5
			add(Kit.lathe([Vector2(0.02,-0.06*r),Vector2(rr*0.6,-0.02*r),Vector2(rr,-0.07*r),Vector2(rr*0.98,0.0),Vector2(rr*0.7,0.12*r),Vector2(0.001,0.2*r)],32,0.09,0.5),"crown",c,0,Vector3.ONE,g)
	else:
		var pr:=[]
		for i in n: pr.append(["e",v3(0,h,0)+lean+v3(R(-1,1),R(-0.35,0.5),R(-1,1))*r*0.6,Vector3.ONE*r*R(0.42,0.7),0,0,r*0.12])
		add(Kit.blob(pr,r*0.09,r*0.06,2.0/r),"crown",V,0,Vector3.ONE,g)
# ---------- giant robot, half buried; ~1 unit = 1 "head"
func robot(p:Vector3,yaw:float,s:float,o:={})->Node3D:
	var g:=grp(p,yaw,s); g.rotation.z=o.get("tilt",0.18); g.rotation.x=o.get("nod",0.0); var c:float=o.get("cell",0.05); var r:float=o.get("rough",0.0)
	# skull: a squat bucket, brow overhang, one big lens and one dead one
	var hd:=grp(v3(0,0.95,0),o.get("turn",0.25),1.0,g); hd.rotation.x=o.get("bow",0.12)
	add(Kit.blob([["b",v3(0,0.62,0),v3(0.78,0.6,0.66),0.22,0,0],["B",v3(0,0.5,-0.72),v3(0.6,0.2,0.2),0.08,0,0.03],["b",v3(0,0.83,-0.66),v3(0.72,0.1,0.16),0.05,0,0.02],["B",v3(0,1.25,0),v3(0.05,0.12,0.9),0.02,0,0.02]],c*0.75,r,3.0),"robot",V,0,Vector3.ONE,hd)
	add(Kit.blob([["b",v3(0,0.02,-0.2),v3(0.56,0.17,0.5),0.08,0,0]],c),"robot2",V,0,Vector3.ONE,hd)
	for i in 5: add(Kit.blob([["b",v3(-0.36+i*0.18,0.02,-0.7),v3(0.035,0.13,0.035),0.02,0,0]],0.03),"robot",V,0,Vector3.ONE,hd)
	add(Kit.lathe([Vector2(0.001,0.1),Vector2(0.1,0.08),Vector2(0.15,0.0),Vector2(0.17,0.04),Vector2(0.2,0.04),Vector2(0.2,-0.1)],28),"robot2",v3(-0.3,0.5,-0.55),0,Vector3.ONE,hd,-PI/2)
	add(Kit.lathe([Vector2(0.001,0.12),Vector2(0.09,0.1),Vector2(0.13,0.04)],28),"eye",v3(-0.3,0.5,-0.55),0,Vector3.ONE,hd,-PI/2)
	add(Kit.lathe([Vector2(0.001,-0.02),Vector2(0.1,0.0),Vector2(0.12,0.04),Vector2(0.15,0.04),Vector2(0.15,-0.1)],28),"robot2",v3(0.27,0.5,-0.55),0,Vector3.ONE,hd,-PI/2)
	for x in [-1,1]:
		add(Kit.lathe([Vector2(0.001,0.2),Vector2(0.2,0.2),Vector2(0.24,0.16),Vector2(0.24,0.1),Vector2(0.36,0.1),Vector2(0.36,-0.1)],28),"robot2",v3(0.76*x,0.6,0.05),0,Vector3.ONE,hd,0,-PI/2*x)
	add(Kit.tube([v3(0.82,0.75,0.05),v3(0.9,1.5,0.1),v3(1.05,2.1,0.3)],0.03,0.012,6),"robot2",V,0,Vector3.ONE,hd)
	add(Kit.tube([v3(-0.45,1.1,0.2),v3(-0.45,1.42,0.2)],0.09,0.09,10),"robot2",V,0,Vector3.ONE,hd)
	add(Kit.tube([v3(0,0.2,0.1),v3(0,0.7,0.05),v3(0,1.15,0.0)],0.33,0.33,20),"robot2",V,0,Vector3.ONE,g)
	for i in 4: add(Kit.lathe([Vector2(0.3,0),Vector2(0.4,0.03),Vector2(0.4,0.1),Vector2(0.3,0.13)],32),"robot2",v3(0,0.35+i*0.15,0.05),0,Vector3.ONE,g)
	# chest: slab with collar, hatch and seams
	add(Kit.blob([["b",v3(0,-0.45,0.3),v3(1.35,0.85,0.8),0.28,0,0],["b",v3(0,0.36,0.15),v3(0.62,0.16,0.5),0.1,0,0.06],["B",v3(0.45,-0.35,-0.52),v3(0.5,0.36,0.07),0.04,0,0.02],["B",v3(-0.62,-0.2,-0.52),v3(0.03,0.7,0.06),0.01,0,0.01],["B",v3(0,0.1,-0.5),v3(1.3,0.022,0.06),0.01,0,0.01]],c*0.85,r,3.0),"robot",V,0,Vector3.ONE,g)
	add(Kit.blob([["b",v3(0.45,-0.35,-0.45),v3(0.4,0.27,0.04),0.03,0,0]],c*0.8),"robot2",V,0,Vector3.ONE,g)
	for i in 3: add(Kit.lathe([Vector2(0.001,0.03),Vector2(0.06,0.02),Vector2(0.075,-0.05)],14),"eye" if i==1 else "robot2",v3(-0.95,-0.12-i*0.2,-0.5),0,Vector3.ONE,g,-PI/2)
	for x in [-1,1]:
		add(Kit.blob([["b",v3(1.95*x,-0.02,0.25),v3(0.5,0.58,0.66),0.3,0,0],["B",v3(1.95*x,-0.2,0.25),v3(0.6,0.03,0.8),0.01,0,0.01]],c,r,3.0),"robot",V,0,Vector3.ONE,g)
		add(Kit.tube([v3(1.2*x,0.0,0.25),v3(1.7*x,0.0,0.25)],0.36,0.36,18),"robot2",V,0,Vector3.ONE,g)
		add(Kit.blob([["c",v3(2.05*x,-0.5,0.2),v3(2.2*x,-1.6,-0.1),0.34,0.3,0]],c*1.2),"robot2",V,0,Vector3.ONE,g)
	return g
func hand(p:Vector3,yaw:float,s:float)->Node3D:
	var g:=grp(p,yaw,s); var pr:=[["b",v3(0,0.55,0),v3(0.5,0.5,0.2),0.16,0,0],["c",v3(0,-0.3,0.1),v3(0,0.2,0.02),0.28,0.3,0.1]]
	add(Kit.blob(pr,0.05),"robot",V,0,Vector3.ONE,g)
	for i in 4:
		var x:=-0.37+i*0.25; var l:float=[0.75,0.95,0.9,0.65][i]
		add(Kit.blob([["c",v3(x,1.1,0),v3(x*1.1,1.1+l*0.45,-0.08),0.115,0.105,0]],0.035),"robot",V,0,Vector3.ONE,g)
		add(Kit.blob([["c",v3(x*1.1,1.12+l*0.5,-0.1),v3(x*1.12,1.08+l*0.8,-0.35),0.1,0.095,0]],0.035),"robot2" if i==1 else "robot",V,0,Vector3.ONE,g)
		add(Kit.blob([["c",v3(x*1.12,1.08+l*0.82,-0.4),v3(x*1.1,1.0+l*0.75,-0.68),0.09,0.075,0]],0.035),"robot",V,0,Vector3.ONE,g)
	add(Kit.blob([["c",v3(0.52,0.45,-0.05),v3(0.85,0.75,-0.25),0.14,0.12,0],["c",v3(0.87,0.8,-0.28),v3(0.88,1.05,-0.5),0.115,0.09,0]],0.04),"robot",V,0,Vector3.ONE,g)
	return g
# ---------- strider: tiny body on absurd legs, glowing seed sacs
func strider(p:Vector3,yaw:float,s:float,o:={}):
	var g:=grp(p,yaw,s); var H:float=o.get("h",9.0); var c:float=o.get("cell",0.12)
	add(Kit.blob([["e",v3(0,H,0),v3(1.0,0.95,1.7),0,0,0],["c",v3(0,H+0.1,-1.3),v3(0,H+0.9,-2.5),0.5,0.22,0.6],["c",v3(0,H+0.9,-2.5),v3(0,H+0.55,-3.4),0.24,0.13,0.3],["e",v3(0,H+0.9,0.3),v3(0.75,0.7,1.1),0,0,0.4]],c,0.05,1.5),"beast",V,0,Vector3.ONE,g)
	for i in 5: add(Kit.tube([v3(0,H+1.5-abs(i-2)*0.12,-0.7+i*0.5),v3(R(-0.2,0.2),H+2.2,-0.5+i*0.6),v3(R(-0.4,0.4),H+2.7+R(0,0.4),-0.2+i*0.75)],0.07,0.02,6),"beast2",V,0,Vector3.ONE,g)
	var ph:=[0.0,1.6,-1.4,0.9,-0.7,2.0]
	for i in 6:
		var x:=-1 if i%2==0 else 1; var z:=-1.1+(i/2)*1.1; var f:=v3(x*R(1.9,3.0),0,z*1.6+ph[i])
		var kn:=v3(x*R(1.7,2.3),H*R(0.52,0.66),z*1.2+ph[i]*0.25)
		add(Kit.tube([v3(x*0.7,H-0.1,z),v3(x*1.7,H*0.93,z*1.1),kn],0.26,0.13,8,5),"beast",V,0,Vector3.ONE,g)
		add(Kit.tube([kn+v3(0,0.12,0),kn.lerp(f,0.5)+v3(x*0.12,0,0),f],0.17,0.07,8,5),"beast2",V,0,Vector3.ONE,g)
	for i in 7:
		var q:=v3(R(-0.55,0.55),H-0.95-R(0.2,1.7),R(-1.2,1.2)); var rr:=R(0.13,0.27)
		add(Kit.tube([v3(q.x*0.8,H-0.7,q.z),q+v3(0,rr,0)],0.03,0.02,5),"beast2",V,0,Vector3.ONE,g)
		var l:=add(Kit.blob([["e",q,v3(rr,rr*1.35,rr),0,0,0]],0.06),"glow",V,0,Vector3.ONE,g); l.cast_shadow=0
func mesa(p:Vector3,r:float,h:float,k:="rock",sq:=0.7):
	var pr:=[]; var n:=5
	for i in n:
		var t:=float(i)/n; var q:=r*(1.0-t*0.42)*R(0.93,1.07); pr.append(Vector2(q*1.06,h*t)); pr.append(Vector2(q*0.97,h*(t+0.05))); pr.append(Vector2(q*0.92,h*(t+0.18)))
	pr.append(Vector2(r*0.5,h*1.0)); pr.append(Vector2(0.001,h*1.03)); add(Kit.lathe(pr,56,0.22,0.02),k,p,R(0,6),v3(1,1,sq))
func rocks(h:Callable,n:int,area:Rect2,s0:float,s1:float,k:="rock"):
	for i in 3:
		var m:=Kit.blob([["e",V,v3(1,0.7,0.8),0,0,0],["e",v3(0.5,-0.1,0.3),v3(0.7,0.5,0.6),0,0,0.2]],0.13,0.35,0.9); var xf:=[]
		for j in n/3:
			var x:=R(area.position.x,area.end.x); var z:=R(area.position.y,area.end.y); xf.append(Transform3D(Basis(Vector3.UP,R(0,6)).scaled(Vector3.ONE*lerpf(s0,s1,pow(R(0,1),3))),v3(x,h.call(x,z),z)))
		scatter(m,k,xf,0.12)
func smoke(p:Vector3,s:=1.0,k:="smoke"):
	var pr:=[]; var q:=p
	for i in 7: pr.append(["e",q-p,Vector3.ONE*s*(0.25+i*0.13),0,0,0.2*s]); q+=v3(0.35+i*0.12,0.75,0.05)*s
	add(Kit.blob(pr,0.13*s,0.1*s,1.2/s),k,p).cast_shadow=0

# =============== A: INK
func palA(d:={}):
	F={"ink":"#2b2333","hatch":9.0,"fog_a":70.0,"fog_b":520.0,"fog_max":0.8,"fog_col":"#f3d9b4","soft":0.01,"th":0.1}
	P={"def":["#e9dcc0","#b9a0a0"],"ground":["#eec48c","#cf9382",{"gnd":0.6}],"soil":["#c9785a","#96505a"],"rock":["#e09a78","#a8688a",{"strata":9.0}],"stone":["#d9b49a","#a07f92"],
	"hull":["#f1ead6","#a9a6b8"],"hull2":["#e2604a","#a53f56"],"wood":["#b5805c","#7a5064"],"metal":["#8fb0ac","#5d7288"],"door":["#e2604a","#a53f56"],"window":["#ffe08a","#ffe08a",{"glow":0.01}],"cloth":["#4fa39a","#35697c"],"band":["#e2604a","#a53f56"],"smoke":["#fbf3e0","#e3cdbd",{"hatch":0.0}],
	"pants":["#3f6f8c","#2d4668"],"boot":["#7a4a44","#4f3344"],"shirt":["#f3e8d0","#b8a5ae"],"glove":["#c98a4b","#8c5a50"],"pack":["#d9a441","#a06a4c"],"helmet":["#f7f2e4","#b3b0c0"],"visor":["#2f4858","#22304a"],"hat":["#efc65c","#b98352"],
	"stem":["#5d8f6d","#3c6266"],"leaf":["#7fae78","#46787a"],"fruit":["#f0653f","#b23c50"],"fruit2":["#b8cf8a","#6f9684"],"fruit3":["#f2c14e","#b9814d"],"bark":["#c98a78","#875570"],"crown":["#4fa39a","#35697c"],"grass":["#c9a465","#a97a62"],
	"robot":["#cfe0d4","#86a0ae"],"robot2":["#6f97a0","#4b6480"],"eye":["#2b2333","#2b2333"],"beast":["#f0dcc8","#a88cb0"],"beast2":["#d58a9a","#8a5688"],"glow":["#ffe08a","#ffe08a",{"glow":0.01}]}
	for k in d: P[k]=d[k]
func furrow(x:float,z:float,x0:float,x1:float,z0:float,z1:float,dx:float,a:=0.13)->float:
	var m:=smoothstep(x0-0.8,x0-0.3,x)*smoothstep(x1+0.8,x1+0.3,x)*smoothstep(z0-1.0,z0,z)*smoothstep(z1+1.0,z1,z)
	return m*a*cos((x-x0)/dx*TAU)
func field(h:Callable,x0:float,x1:float,z0:float,z1:float,dx:float,k:="soil"):
	# a separate skin of soil a finger above the ground, ragged edge
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var nx:=int((x1-x0+1.2)/dx*10); var nz_:=int((z1-z0+1.6)*2.5)
	for j in nz_+1:
		for i in nx+1:
			var x:=x0-0.6+i*dx*0.1; var z:=z0-0.8+j/2.5; var e:=Kit.nz(x,9,z,0.9)*0.5
			var ed:=minf(minf(x-x0+0.6,x1+0.6-x)*1.5,minf(z-z0+0.8,z1+0.8-z)); var lift:=clampf(ed*2.0+e-0.15,-0.4,1.0)
			v.append(v3(x,h.call(x,z)+0.05*lift+0.12*maxf(lift,0)*cos((x-x0)/dx*TAU)+Kit.nz(x,1,z,3.0)*0.05,z))
	for j in nz_:
		for i in nx:
			var a:=j*(nx+1)+i; ix.append_array([a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1])
	add(Kit.fin(v,ix),k)
func A1():
	palA(); var h:=func(x,z): return Kit.nz(x,0,z,0.03)*2.2*smoothstep(8,40,absf(x)+absf(z+8))+maxf(0,-z-60)*0.03
	sky({"top":"#7fc4bd","mid":"#f6dcae","bot":"#f7c9a0","bands":7.0,"disc_dir":v3(0.26,0.3,-1),"disc_r":0.17,"disc_col":"#f8ecd2","disc_sh":"#e7a98f","phase":0.4,"ring":1.0})
	sun(v3(-0.75,0.62,0.35)); add(Kit.ground(700,260,h,Vector2(0,-60)),"ground")
	house(v3(-7.4,0,-9),PI-0.45,1.15,{"legs":2.2}); smoke(v3(-10.5,7.6,-8.6),0.9)
	field(h,1.6,7.6,-22,2,1.2); crops(h,0,1.6,4.0,-22,2,1.2,1.0,1.0); crops(h,1,5.2,5.3,-22,2,1.2,0.9,1.0); crops(h,2,6.4,7.7,-22,2,1.2,0.6,1.0)
	farmer(v3(-0.4,h.call(-0.4,0.8),0.8),-0.35,1.0,{"legs":1.0,"bulk":0.85,"head":0.19,"hat":0.5})
	for q in [[17,-40,14],[25,-34,9],[33,-60,17],[-33,-58,15],[-3.5,-66,13]]: tree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[2]*0.36,2)
	mesa(v3(-95,-4,-230),42,62); mesa(v3(-30,-4,-330),30,90); mesa(v3(140,-4,-280),55,48); mesa(v3(60,-4,-420),46,40)
	rocks(h,40,Rect2(-40,-60,80,50),0.2,1.8,"stone"); grass(h,"grass",2600,Rect2(-34,-46,70,52),0.5,0.09,0.12,func(x,z): return x>0.6 and x<8.6 and z>-23.5)
	look(v3(0.6,2.7,9.5),v3(0.9,3.2,-10),46); edges({"ink":Color("#2b2333")}); post("ink.gdshader")
func A2():
	palA({"ground":["#f2dc9a","#c9907a",{"gnd":0.5}],"robot":["#e9e4d0","#8b93b4",{}],"robot2":["#d96a4e","#8f4663"],"rock":["#9cc4b4","#5f83a0",{"strata":11.0}],"grass":["#7aa07c","#567a7c"]}); F.fog_col="#cfe8dc"; F.fog_b=700.0
	var h:=func(x,z): return 5.0*sin(x*0.02+0.5+z*0.012)+3.0*Kit.nz(x,0,z,0.02)+3.4*exp(-pow((z-6+x*0.15)/5.0,2))-3.0
	sky({"top":"#3f9ea6","mid":"#a5dccb","bot":"#f3ecc4","bands":8.0,"cloud":1.0,"cloud_col":"#fbf6e4"})
	sun(v3(0.7,0.55,0.45)); add(Kit.ground(900,300,h,Vector2(0,-80)),"ground")
	robot(v3(13,h.call(12,-56)+3.0,-56),0.3+PI,15.0,{"tilt":0.2,"cell":0.055}); hand(v3(-27,h.call(-27,-44)-1.0,-44),PI-0.5,6.5)
	farmer(v3(-3.6,h.call(-3.6,5.5),5.5),-0.25,1.0,{"legs":1.0,"bulk":0.85,"head":0.19,"hat":0.5})
	mesa(v3(-150,-6,-330),50,70); mesa(v3(-60,-6,-460),40,120); mesa(v3(170,-6,-380),60,60)
	rocks(h,60,Rect2(-60,-80,130,80),0.3,3.0,"stone"); grass(h,"grass",2600,Rect2(-50,-60,100,66),0.9,0.12,0.2)
	look(v3(-2.5,5.0,17.5),v3(1.5,12.5,-40),47); edges({"ink":Color("#2b2333"),"far":420.0}); post("ink.gdshader")
func A3():
	palA({"ground":["#5c6ba6","#39407c",{"gnd":0.6}],"beast":["#d9d2e6","#6a68a8"],"beast2":["#e08aa0","#7d4f96"],"stone":["#8088bd","#4a4c8c"],"rock":["#6d74b4","#454a8a",{"strata":9.0}],"grass":["#4f8fa0","#3a5f90"],"bark":["#7d78b4","#4a478a"],"crown":["#4f8fa0","#35588c"],"shirt":["#e6dfe6","#8683b8"],"hat":["#e9c878","#8c7196"],"pack":["#d6a462","#7f6090"],"pants":["#3d5a98","#2d3a74"],"helmet":["#eceaf2","#8a8abc"]})
	F.ink="#1a1638"; F.fog_col="#7a6fae"; F.fog_a=40.0; F.fog_b=380.0
	var h:=func(x,z): return Kit.nz(x,0,z,0.025)*3.0*smoothstep(6,30,absf(x)+absf(z))
	sky({"top":"#221c52","mid":"#4a4490","bot":"#b77aa8","bands":7.0,"stars":1.0,"disc_dir":v3(-0.42,0.42,-1),"disc_r":0.11,"disc_col":"#f6ecc8","disc_sh":"#6a5a9c","phase":0.55})
	sun(v3(-0.6,0.6,-0.1)); add(Kit.ground(600,240,h,Vector2(0,-60)),"ground")
	strider(v3(5.5,h.call(5.5,-14),-14),0.9,1.15,{"h":10.5}); strider(v3(-17,h.call(-17,-48),-48),0.7,1.2,{"h":12.0}); strider(v3(27,h.call(27,-80),-80),1.1,1.3,{"h":12.0})
	farmer(v3(-2.2,h.call(-2.2,1),1),-0.75,1.0,{"legs":1.0,"bulk":0.85,"head":0.19,"hat":0.5,"lamp":true,"walk":false}); lamp(v3(-1.6,1.4,0.4),Color("#ffb040"),2.6,7.0,false); lamp(v3(5.5,9.2,-13),Color("#ffd070"),4.0,14.0,false)
	mesa(v3(-120,-4,-260),50,54); mesa(v3(90,-4,-330),46,72); rocks(h,50,Rect2(-40,-60,90,58),0.3,2.2,"stone"); grass(h,"grass",3200,Rect2(-40,-60,80,64),0.6,0.09,0.05)
	look(v3(-1.0,2.0,10.5),v3(1.4,5.4,-14),50); edges({"ink":Color("#1a1638")}); post("ink.gdshader")

# =============== B: LOW-RES DITHER, four inks per place
func palB(ink:="#000000"):
	vp.size=Vector2i(480,270); vp.msaa_3d=Viewport.MSAA_DISABLED
	F={"ink":ink,"fog_a":30.0,"fog_b":200.0,"fog_max":0.85,"fog_col":"#b0b0b0","soft":0.35,"th":0.35}
	P={"def":["#d0d0d0","#505050"],"ground":["#9a9a9a","#3a3a3a",{"gnd":0.9}],"soil":["#5c5c5c","#1c1c1c"],"rock":["#a0a0a0","#3c3c3c",{"strata":6.0}],"stone":["#b8b8b8","#383838"],"hull":["#f4f4f4","#606060"],"hull2":["#707070","#202020"],"wood":["#8a8a8a","#262626"],"metal":["#a8a8a8","#303030"],"door":["#484848","#181818"],"window":["#ff5a20","#ff5a20",{"glow":0.01}],"cloth":["#7a7a7a","#282828"],"band":["#ff5a20","#a03010"],"smoke":["#e8e8e8","#a8a8a8"],
	"pants":["#585858","#141414"],"boot":["#303030","#0c0c0c"],"shirt":["#e8e8e8","#707070"],"glove":["#404040","#101010"],"pack":["#a0a0a0","#303030"],"helmet":["#ffffff","#808080"],"visor":["#101010","#080808"],"hat":["#ffffff","#8c8c8c"],"stem":["#d0d0d0","#707070"],"leaf":["#c8c8c8","#505050"],"fruit":["#ff5a20","#d04010"],"fruit2":["#dcdcdc","#606060"],"fruit3":["#ffffff","#808080"],"bark":["#585858","#141414"],"crown":["#909090","#202020"],"grass":["#d8d8d8","#707070"],"robot":["#dadada","#383838"],"robot2":["#787878","#141414"],"eye":["#ff5a20","#ff5a20",{"glow":0.01}],"beast":["#e0e0e0","#303030"],"beast2":["#a0a0a0","#181818"],"glow":["#ff5a20","#ff5a20",{"glow":0.01}]}
func dith(a,b,c,d,acc,gain:=1.0,lift:=0.0):
	var f:=func(s): var q:=Color(s); return Vector3(q.r,q.g,q.b)
	post("dither.gdshader",{"p0":f.call(a),"p1":f.call(b),"p2":f.call(c),"p3":f.call(d),"acc":f.call(acc),"gain":gain,"lift":lift})
func B1():
	palB(); F.fog_col="#d8d8d8"
	var h:=func(x,z): return Kit.nz(x,0,z,0.04)*2.5*smoothstep(7,30,absf(x)+absf(z+6))+maxf(0,-z-40)*0.05
	sky({"top":"#8c8c8c","mid":"#c4c4c4","bot":"#ffffff","disc_dir":v3(0.36,0.36,-1),"disc_r":0.1,"disc_col":"#ffffff","disc_sh":"#ffffff","phase":0.0,"cloud":0.8,"cloud_col":"#ffffff"})
	sun(v3(0.65,0.5,-0.25)); add(Kit.ground(400,200,h,Vector2(0,-40)),"ground")
	house(v3(4.6,0,-6.5),PI+0.5,1.05,{"legs":1.5}); smoke(v3(2.6,7.0,-7.5),0.7)
	field(h,-6.4,-1.0,-14,2.2,1.35); crops(h,0,-6.4,-3.6,-14,2.2,1.35,0.95,1.15); crops(h,1,-2.4,-0.9,-14,2.2,1.35,0.9,1.15)
	farmer(v3(0.9,0,1.4),0.5,1.05,{"legs":0.72,"bulk":1.15,"head":0.25,"hat":0.52})
	for q in [[-14,-22,9],[-20,-30,13],[27,-26,11],[-6,-38,13],[27,-40,17]]: tree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[2]*0.3,4)
	mesa(v3(-50,-3,-130),26,34); mesa(v3(40,-3,-160),30,26); grass(h,"grass",2400,Rect2(-24,-26,48,30),0.5,0.09,0.0,func(x,z): return x>-7.6 and x<0.1 and z>-15.5); rocks(h,24,Rect2(-24,-34,48,26),0.2,1.4,"stone")
	look(v3(-0.4,2.3,8.6),v3(0.2,2.2,-8),48); edges({"ink":Color("#000000"),"width":1.0,"wobble":0.0,"far":90.0}); dith("#1d2b2a","#4d6b4f","#a9b665","#f4eecb","#e2552f",1.0,-0.03)
func B2():
	palB(); F.fog_a=18.0; F.fog_b=95.0; F.fog_col="#e4e4e4"; P.ground=["#ffffff","#8c8c8c"]; P.robot=["#c4c4c4","#282828"]; P.stone=["#909090","#202020"]
	var h:=func(x,z): return Kit.nz(x,0,z,0.04)*2.6+2.5*smoothstep(-6,-26,z)-0.4*exp(-x*x*0.1)
	sky({"top":"#707070","mid":"#b0b0b0","bot":"#f0f0f0"})
	sun(v3(-0.8,0.5,0.1)); add(Kit.ground(300,220,h,Vector2(0,-30)),"ground"); robot(v3(4.5,h.call(4.5,-20)+0.5,-20),PI-0.3,6.2,{"tilt":-0.2,"cell":0.05,"bow":0.2}); hand(v3(-10.5,h.call(-10.5,-13)-0.6,-13),PI+0.5,3.2)
	farmer(v3(-2.2,h.call(-2.2,2.2),2.2),-0.25,1.0,{"legs":0.72,"bulk":1.2,"head":0.25,"hat":0.52,"lamp":true})
	rocks(h,30,Rect2(-30,-40,60,38),0.3,2.4,"stone"); mesa(v3(-46,-3,-90),18,44); mesa(v3(34,-3,-100),22,56); 
	look(v3(-2.4,2.0,9.6),v3(-0.1,5.3,-14),50); edges({"ink":Color("#000000"),"width":1.0,"wobble":0.0,"far":120.0}); dith("#1b2038","#3f5d8a","#8fb8cc","#f2f6ee","#ff6b3d",1.0,-0.05)
func B3():
	palB(); F.fog_a=9.0; F.fog_b=48.0; F.fog_col="#a4a4a4"; P.ground=["#606060","#141414",{"gnd":0.9}]; P.grass=["#a0a0a0","#303030"]
	var h:=func(x,z): return Kit.nz(x,0,z,0.05)*1.6
	sky({"top":"#4c4c4c","mid":"#8a8a8a","bot":"#c4c4c4"},0)
	sun(v3(0.2,0.75,-0.7)); add(Kit.ground(240,200,h,Vector2(0,-30)),"ground")
	strider(v3(3.4,0,-7.5),1.15,0.95,{"h":7.6,"cell":0.09}); farmer(v3(-2.6,h.call(-2.6,1.6),1.6),-0.8,1.05,{"legs":0.72,"bulk":1.15,"head":0.25,"hat":0.52,"lamp":true,"walk":false})
	lamp(v3(-2.0,1.4,1.0),Color(1,1,1),3.0,6.0,false); lamp(v3(3.6,5.4,-9),Color(1,1,1),4.0,10.0,false)
	for i in 26: 
		var x:=R(-30,30); var z:=R(-46,-14); if absf(x-3)<7.5: continue
		tree(v3(x,-0.3,z),R(13,20),R(2.5,4),2)
	tree(v3(-8.5,-0.3,-3),15,4,1); tree(v3(11,-0.3,-2),16,4,1)
	grass(h,"grass",3200,Rect2(-18,-26,36,32),0.6,0.1,-0.1); rocks(h,24,Rect2(-18,-26,36,30),0.2,1.2,"stone")
	look(v3(-1.0,1.7,8.8),v3(0.8,3.9,-8),52); edges({"ink":Color("#000000"),"width":1.0,"wobble":0.0,"far":70.0}); dith("#120c1c","#4a2348","#a3476a","#f3c9a5","#ffe45c",1.15,0.0)

# =============== C: SILENCE. Almost no colour, one warm thing.
func palC(g:="#3b444a"):
	mode="pbr"
	P={"def":["#2c3236",0.9],"ground":[g,0.95],"soil":["#15181a",0.9],"rock":["#30383d",0.95],"stone":["#22282c",0.9],"hull":["#5a656a",0.6,{"metal":0.3}],"hull2":["#2a3034",0.6],"wood":["#1a1d1f",0.9],"metal":["#252b2f",0.5,{"metal":0.5}],"door":["#22282b",0.7],"window":["#ffb45a",0.5,{"emit":5.0}],"cloth":["#23292c",0.95],"band":["#e0a32e",0.9],"smoke":["#4c565b",1.0],"pants":["#14181b",0.9],"boot":["#0d0f10",0.9],"shirt":["#2b3236",0.9],"glove":["#0f1112",0.9],"pack":["#1c2022",0.8],"helmet":["#6a7579",0.35],"visor":["#0a0c0d",0.1],"hat":["#f0b030",0.9],"stem":["#171b1c",0.9],"leaf":["#1b2123",0.9],"fruit":["#ffb45a",0.6,{"emit":1.6}],"fruit2":["#2c3436",0.8],"fruit3":["#4a5254",0.9],"bark":["#141719",0.95],"crown":["#181c1e",0.95],"grass":["#262d30",1.0],"robot":["#434d52",0.7,{"metal":0.35,"bump":0.7,"bf":0.03,"us":0.8}],"robot2":["#1c2124",0.6,{"metal":0.5}],"eye":["#ffb45a",0.3,{"emit":6.0}],"beast":["#1b2022",0.8],"beast2":["#131618",0.8],"glow":["#ffb45a",0.4,{"emit":7.0}]}
func fogC(e:Environment,col:String,d:float,l:float,aniso:=0.5,df:=0.012,hf:=-200.0):
	e.volumetric_fog_enabled=true; e.volumetric_fog_density=d; e.volumetric_fog_albedo=Color(col); e.volumetric_fog_length=l; e.volumetric_fog_anisotropy=aniso; e.volumetric_fog_temporal_reprojection_enabled=true; e.volumetric_fog_ambient_inject=0.35; e.volumetric_fog_sky_affect=0.0
	e.fog_enabled=true; e.fog_light_color=Color(col); e.fog_density=df; e.fog_sky_affect=0.0; e.ssao_enabled=true; e.ssao_intensity=2.0; e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.glow_enabled=true; e.glow_intensity=0.5; e.glow_bloom=0.03; e.glow_hdr_threshold=1.2
func C1():
	palC(); var h:=func(x,z): return Kit.nz(x,0,z,0.03)*1.5*smoothstep(-6,-20,z)+Kit.nz(x,0,0,0.05)*0.5
	var e:=sky({"top":"#a3b0b1","mid":"#b9c4c3","bot":"#cdd5d2"},0.6); fogC(e,"#aab6b7",0.004,90.0,0.6,0.009)
	sun(v3(-0.5,0.42,-0.8),1.6,Color("#dfe8e8"),1.0,120); add(Kit.ground(400,220,h,Vector2(0,-60)),"ground")
	house(v3(8.0,0,-6),PI-0.12,1.2,{"legs":3.0}); smoke(v3(5.6,10.2,-5.8),0.8); lamp(v3(6.2,5.3,-3.2),Color("#ffb45a"),3.5,8.0)
	field(h,-15.0,-0.5,-9,-1.4,1.3); crops(h,2,-15,-0.4,-9,-1.2,0.62,0.9,1.25)
	farmer(v3(-1.4,h.call(-1.4,0.2),0.2),-PI/2-0.1,1.0,{"legs":0.95,"bulk":0.85,"head":0.19,"hat":0.42,"cell":0.02})
	for q in [[-24,-30,17],[-16,-44,24],[-33,-52,26],[-4,-62,28],[20,-40,20],[33,-58,30],[12,-80,36]]: tree(v3(q[0],-0.5,q[1]),q[2],q[2]*0.17,2)
	for q in [[-19,-16],[-10,-19],[26,-20]]: # power poles
		add(Kit.tube([v3(q[0],-0.5,q[1]),v3(q[0]+0.3,9,q[1])],0.14,0.1,7),"bark"); add(Kit.tube([v3(q[0]-1.3,8.3,q[1]),v3(q[0]+1.7,8.4,q[1])],0.08,0.08,6),"bark")
	add(Kit.tube([v3(-20,8.4,-16),v3(-14,6.9,-17.5),v3(-9.7,8.4,-19)],0.03,0.03,5),"bark"); add(Kit.tube([v3(-9.7,8.4,-19),v3(8,5.6,-19.5),v3(26,8.4,-20)],0.03,0.03,5),"bark"); add(Kit.tube([v3(-40,8.8,-13),v3(-29,6.9,-15),v3(-20,8.4,-16)],0.03,0.03,5),"bark")
	grass(h,"grass",5000,Rect2(-22,-14,46,16),0.55,0.05,-0.2,func(x,z): return x<0 and x>-15.6 and z<-0.8 and z>-9.6)
	look(v3(0.4,3.0,17.5),v3(0.4,4.3,-6),38); post("film.gdshader",{"vig":0.65,"grain":0.05,"sat":0.85})
func C2():
	palC("#8c979b"); var h:=func(x,z): return Kit.nz(x,0,z,0.03)*2.0+1.8*exp(-pow((x+9)/7.0,2))
	P.stone=["#3a4347",0.9]
	var e:=sky({"top":"#3f4c52","mid":"#7f8f94","bot":"#c9d3d3","halo":0.9,"disc_dir":v3(0.15,0.24,-1),"disc_col":"#dfe8e6"},0.55); fogC(e,"#a9b6b9",0.014,130.0,0.75,0.011)
	sun(v3(0.15,0.24,-1.0),2.6,Color("#eef4f2"),0.8,220); add(Kit.ground(500,240,h,Vector2(0,-60)),"ground")
	robot(v3(7,3.2,-34),PI-0.55,10.0,{"tilt":0.12,"cell":0.045,"bow":0.3});
	farmer(v3(-8.0,h.call(-8.0,0),0),-PI/2+0.5,1.0,{"legs":0.95,"bulk":0.85,"head":0.19,"hat":0.42,"cell":0.02})
	for q in [[-26,-26,9],[-30,-40,12],[-19,-52,14],[30,-30,8],[37,-46,12]]: # dead poles
		add(Kit.tube([v3(q[0],-1,q[1]),v3(q[0]+R(-1,1),q[2]*0.6,q[1]),v3(q[0]+R(-1.5,1.5),q[2],q[1])],0.22,0.04,7),"bark")
	var fl:=[]; for i in 700: fl.append(Transform3D(Basis().scaled(Vector3.ONE*R(0.3,1.1)),v3(R(-22,22),R(-1,18),R(-26,12))))
	P["snow"]=["#dfe6e6",1.0,{"emit":0.35}]; scatter(Kit.blob([["e",V,Vector3.ONE*0.05,0,0,0]],0.04),"snow",fl,0,false); rocks(h,30,Rect2(-34,-50,70,48),0.3,2.2,"stone")
	look(v3(-2.0,2.6,17.0),v3(0.6,8.4,-20),46); post("film.gdshader",{"vig":0.7,"grain":0.055,"sat":0.8})
func C3():
	palC("#20262a"); var h:=func(x,z): return Kit.nz(x,0,z,0.05)*0.9
	var e:=sky({"top":"#2c4048","mid":"#4a656d","bot":"#6f8d94"},0.35); fogC(e,"#4a636b",0.012,80.0,0.7,0.016)
	sun(v3(0.35,0.75,-0.75),2.6,Color("#a9cbd4"),0.5,110); add(Kit.ground(300,200,h,Vector2(0,-40)),"ground")
	strider(v3(5.6,0,-9),1.0,1.05,{"h":9.0,"cell":0.1}); lamp(v3(5.6,8.0,-9),Color("#ffb45a"),7.0,13.0)
	farmer(v3(-4.4,h.call(-4.4,0),0),-PI/2+0.25,1.0,{"legs":0.95,"bulk":0.85,"head":0.19,"hat":0.42,"lamp":true,"walk":false,"cell":0.02}); lamp(v3(-3.9,1.25,-0.05),Color("#ffb45a"),2.2,6.5)
	for i in 46:
		var x:=R(-44,44); var z:=R(-62,-13); if absf(x-5.6)<5.5 and z>-22: continue
		add(Kit.tube([v3(x,-1,z),v3(x+R(-0.8,0.8),12,z),v3(x+R(-1.5,1.5),34,z)],R(0.35,1.0),0.3,10),"bark")
	add(Kit.tube([v3(-10.5,-1,5.5),v3(-10.0,8,5.5),v3(-10.6,20,5.5)],0.9,0.7,14),"bark"); add(Kit.tube([v3(11.5,-1,4),v3(11.2,8,4),v3(11.9,20,4)],0.7,0.6,14),"bark")
	grass(h,"grass",6000,Rect2(-20,-18,42,22),0.7,0.06,-0.15); rocks(h,24,Rect2(-20,-22,42,20),0.2,1.3,"stone")
	look(v3(0.2,2.5,16.5),v3(0.6,4.9,-6),42); post("film.gdshader",{"vig":0.75,"grain":0.05,"sat":0.9})

# =============== D: HANDMADE MINIATURE
func palD():
	mode="pbr"; var cl:={"bump":0.8,"bf":0.012,"bs":10.0,"us":0.9}; var fe:={"bump":1.1,"bf":0.09,"bs":14.0,"us":1.2,"world":true}
	P={"def":["#d8cbb5",0.75,cl],"ground":["#7f9a56",1.0,fe],"cut":["#7a5238",0.95,{"bump":1.0,"bf":0.02,"bs":14.0,"us":0.5}],"cut2":["#c49a63",0.95,cl],"soil":["#5b3a2b",1.0,fe],"stone":["#a79f94",0.8,cl],"rock":["#a79f94",0.8,cl],"hull":["#eadfc8",0.55,cl],"hull2":["#c8553d",0.6,cl],"wood":["#a8774a",0.8,{"bump":1.0,"bf":0.03,"bs":12.0,"us":0.8}],"metal":["#7d8c8e",0.4,{"metal":0.5}],"door":["#c8553d",0.6,cl],"window":["#ffd27a",0.4,{"emit":1.5}],"cloth":["#3f7f78",0.95,fe],"band":["#c8553d",0.9],"smoke":["#f3efe6",1.0,fe],
	"pants":["#41658a",0.95,fe],"boot":["#6b4230",0.6,cl],"shirt":["#efe3cb",0.95,fe],"glove":["#a86a3b",0.7,cl],"pack":["#d49a35",0.6,cl],"helmet":["#f2ede0",0.3,cl],"visor":["#1f2d33",0.12],"hat":["#e2b75a",0.95,fe],"stem":["#5f8a4c",0.7,cl],"leaf":["#6f9c52",0.8,cl],"fruit":["#dd5a35",0.4,cl],"fruit2":["#b4c98a",0.6,cl],"fruit3":["#e8b84a",0.7,cl],"bark":["#8b6148",0.85,cl],"crown":["#3f7f6b",0.95,fe],"grass":["#93ab5c",1.0],"robot":["#8fb0a6",0.5,cl],"robot2":["#c07a45",0.5,cl],"eye":["#ffcf6a",0.3,{"emit":2.5}],"beast":["#d9b8a8",0.65,cl],"beast2":["#8d5b7c",0.65,cl],"glow":["#ffd27a",0.4,{"emit":3.0}],"table":["#cdb79a",0.85]}
func stage(w:float,d:float,h:Callable,back:String,e_sun:=1.5,amb:=0.55,col:="#fff0d8"):
	# a slab with rounded, hand-cut edge
	var e:=sky({"top":back,"mid":back,"bot":back},amb); e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; e.ssao_enabled=true; e.ssao_radius=1.2; e.ssao_intensity=3.0; e.ssil_enabled=true; e.ssil_intensity=0.9; e.glow_enabled=true; e.glow_intensity=0.25; e.glow_hdr_threshold=1.3
	P.table=[back,0.9]; add(Kit.lathe([Vector2(200,-3.2),Vector2(0.001,-3.2)],40),"table")
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var n:=120
	for j in n+1:
		for i in n+1:
			var a:=float(i)/n*2-1; var b:=float(j)/n*2-1; var x:=a*w; var z:=b*d; var m:=maxf(absf(a),absf(b)); var r:=pow(pow(absf(a),7)+pow(absf(b),7),1/7.0); if r>0: x*=m/r; z*=m/r
			var wob:=1.0+0.03*Kit.nz(x,0,z,0.35)*smoothstep(0.8,1,m); v.append(v3(x*wob,h.call(x,z)-smoothstep(0.95,1.0,m)*0.25,z*wob))
	for j in n:
		for i in n: var a:=j*(n+1)+i; ix.append_array([a,a+1,a+n+1,a+1,a+n+2,a+n+1])
	add(Kit.fin(v,ix),"ground")
	add(Kit.blob([["b",v3(0,-1.25,0),v3(w*0.985,0.85,d*0.985),0.6,0,0]],0.22,0.14,1.4),"cut"); add(Kit.blob([["b",v3(0,-2.5,0),v3(w*1.0,0.8,d*1.0),0.5,0,0]],0.22,0.12,1.4),"cut2")
	sun(v3(-0.6,0.75,0.35),e_sun,Color(col),2.5,90)
func dof(d:float,near:float,far:float,amt:=0.09):
	var c:=CameraAttributesPractical.new(); c.dof_blur_far_enabled=true; c.dof_blur_far_distance=d+far; c.dof_blur_far_transition=far*2.0; c.dof_blur_near_enabled=true; c.dof_blur_near_distance=d-near; c.dof_blur_near_transition=near*1.5; c.dof_blur_amount=amt; cam.attributes=c
const FD:={"legs":0.6,"bulk":1.35,"head":0.33,"hat":0.62,"cell":0.026}
func D1():
	palD(); var h:=func(x,z): return Kit.nz(x,0,z,0.12)*0.35
	stage(9.5,7.5,h,"#d99a78",1.15,0.5); house(v3(-4.2,0,-2.6),PI-0.5,0.95,{"legs":0.9,"fat":1.12}); smoke(v3(-6.2,5.3,-2.0),0.55)
	field(h,1.2,6.6,-4.2,4.4,1.35); crops(h,0,1.2,2.6,-4,4.2,1.35,1.1,1.25); crops(h,1,3.9,4.0,-4,4.2,1.35,1.05,1.35); crops(h,2,5.25,6.7,-4,4.2,1.35,0.7,1.0)
	farmer(v3(-0.6,h.call(-0.6,3.0),3.0),PI-0.5,1.25,FD); P.crown=["#d9694a",0.85,P.cloth[2]]; tree(v3(-7.6,0,2.4),3.4,1.5,2); tree(v3(-0.6,0,-5.8),5.2,1.9,3); tree(v3(8.2,0,-5.9),3.6,1.3,2)
	grass(h,"grass",1500,Rect2(-9,-7,18,14),0.32,0.07,0.0,func(x,z): return x>0.3 and x<7.5 and absf(z)<5.2); rocks(h,14,Rect2(-9,-7,9,14),0.15,0.6,"stone")
	look(v3(3.2,13.0,23.5),v3(0,0.5,-0.2),32); dof(24.0,3.6,4.0,0.16); post("film.gdshader",{"vig":0.35,"grain":0.02,"sat":1.0})
func D2():
	palD(); P.ground=["#eef0ec",0.95,{"bump":0.5,"bf":0.05,"bs":8.0,"us":0.8,"world":true}]; P.cut=["#a9cbd6",0.4,P.cut[2]]; P.cut2=["#6f9db5",0.4,P.cut2[2]]; P.crown=["#e6ebe6",0.95,P.crown[2]]; P.bark=["#6a4a3c",0.9]
	var h:=func(x,z): return Kit.nz(x,0,z,0.12)*0.7+1.0*exp(-((x-2)*(x-2)+(z+3)*(z+3))/16.0)
	stage(9.5,7.5,h,"#7fa6b4",0.95,0.42,"#fff0dc"); robot(v3(2.0,1.0,-2.8),PI-0.3,2.35,{"tilt":0.2,"cell":0.05,"bow":0.2}); hand(v3(-4.6,0.0,-0.8),PI-0.5,1.35)
	farmer(v3(-1.6,h.call(-1.6,4.4),4.4),-0.45,1.25,FD.merged({"lamp":true})); lamp(v3(-0.9,1.6,3.8),Color("#ffb45a"),1.2,4.0)
	for q in [[-7.8,-4.6,3.6],[-6.0,-6.0,2.8],[8.1,-5.6,3.8],[8.2,3.6,2.6],[-8.0,4.8,2.2]]: tree(v3(q[0],0,q[1]),q[2],q[2]*0.42,4)
	rocks(h,12,Rect2(1.5,0,7,6),0.2,0.6,"stone")
	# footprints leading in
	look(v3(-4.0,12.0,23.5),v3(0,1.4,-0.4),32); dof(24.0,3.6,4.0,0.16); post("film.gdshader",{"vig":0.4,"grain":0.02})
func D3():
	palD(); P.ground=["#4a5a4c",1.0,P.ground[2]]; P.crown=["#7a3f66",0.8,P.hull[2]]; P.bark=["#d6c3b0",0.7,P.hull[2]]; P.grass=["#5f7d68",1.0]
	var h:=func(x,z): return Kit.nz(x,0,z,0.12)*0.5
	stage(9.5,7.5,h,"#27304e",0.5,0.4,"#9fb4ff"); strider(v3(2.4,0,-1.2),0.9,0.62,{"h":8.6,"cell":0.11}); lamp(v3(2.4,4.2,-1.0),Color("#ffb45a"),4.0,8.0)
	farmer(v3(-2.6,h.call(-2.6,3.4),3.4),-0.9,1.25,FD.merged({"lamp":true,"walk":false})); lamp(v3(-1.9,1.7,3.1),Color("#ffb45a"),2.4,5.5)
	for q in [[-7.4,-3.6,5.6],[-4.6,-5.6,4.2],[7.6,-5.0,5.4],[8.0,1.6,3.2],[-8.0,2.6,2.6],[5.4,5.6,1.5],[-1.0,-6.3,3.0]]: tree(v3(q[0],0,q[1]),q[2],q[2]*0.42,1)
	grass(h,"grass",1700,Rect2(-9,-7,18,14),0.34,0.07,-0.1); rocks(h,16,Rect2(-9,-7,18,14),0.15,0.6,"stone")
	look(v3(-3.4,11.0,24.0),v3(0,2.0,0),33); dof(24.0,3.6,4.0,0.16); post("film.gdshader",{"vig":0.5,"grain":0.025})

# =============== E: GOUACHE
func palE(d:={}):
	F={"ink":"#1f2a3a","fog_a":18.0,"fog_b":330.0,"fog_max":0.92,"fog_col":"#f6cf9c","soft":0.06,"th":0.12,"brush":0.55}
	P={"def":["#e8d3a8","#7a6a80"],"ground":["#c9b45a","#4f6a5c",{"gnd":0.7}],"soil":["#9a5a3c","#4c3a4c"],"rock":["#e3a077","#7c6c8e",{"strata":14.0}],"stone":["#d9b48e","#6a6680"],"hull":["#fbeccb","#8d8ba6"],"hull2":["#d9603f","#6e3f5c"],"wood":["#b87a4a","#4f3f52"],"metal":["#a9b0a0","#4e5a72"],"door":["#d9603f","#6e3f5c"],"window":["#fff0a8","#ffe08a",{"glow":0.01}],"cloth":["#e0a03c","#7a5a5a"],"band":["#d9603f","#6e3f5c"],"smoke":["#fff0d2","#d8b6a4"],
	"pants":["#4d7390","#2b3f5c"],"boot":["#7c4a38","#3c2c3c"],"shirt":["#fff0d0","#9690a8"],"glove":["#b8743c","#5c4048"],"pack":["#d88a34","#6c4648"],"helmet":["#fff6e0","#9ea0b8"],"visor":["#2f4454","#1f2c40"],"hat":["#ffd873","#a07850"],"stem":["#7f9a4c","#35564e"],"leaf":["#a3b653","#3f6a56"],"fruit":["#ff7a45","#a83f4c"],"fruit2":["#cfd88a","#5c8468"],"fruit3":["#ffd267","#a8764c"],"bark":["#a86a4c","#4a3a50"],"crown":["#e0843c","#8a4a56"],"grass":["#e6cf6c","#7d9058"],"robot":["#c9d6b4","#56748a"],"robot2":["#c9824c","#5a4a62"],"eye":["#ffe9a0","#ffe9a0",{"glow":0.01}],"beast":["#f0d8c0","#5a5078"],"beast2":["#d07a6a","#4a3a62"],"glow":["#fff0a0","#fff0a0",{"glow":0.01}]}
	for k in d: P[k]=d[k]
func E1():
	palE(); var h:=func(x,z): return Kit.nz(x,0,z,0.022)*3.5*smoothstep(8,40,absf(x)+absf(z+8))-maxf(0,-z-26)*0.05+4.0*smoothstep(12,40,x)
	sky({"top":"#5a93a8","mid":"#f3cf9a","bot":"#ffdf9e","disc_dir":v3(-0.32,0.16,-1),"disc_r":0.055,"disc_col":"#fffbe0","disc_sh":"#fffbe0","phase":0.0,"halo":0.35,"cloud":0.85,"cloud_col":"#ffe9c4"})
	sun(v3(-0.55,0.36,-0.55)); add(Kit.ground(900,260,h,Vector2(0,-80)),"ground")
	house(v3(6.8,0.1,-7),PI+0.35,1.15,{"legs":1.5,"fat":1.05}); smoke(v3(5.2,7.6,-7),0.8)
	field(h,-7.0,-1.6,-20,3.0,1.3); crops(h,2,-7,-4.3,-20,3,0.65,0.5,1.05); crops(h,0,-3.1,-1.5,-20,3,1.3,0.95,1.15)
	farmer(v3(1.0,h.call(1.0,1.2),1.2),0.35,1.0,{"legs":0.82,"bulk":0.95,"head":0.22,"hat":0.48})
	for q in [[-20,-34,9],[-27,-44,12],[36,-34,13],[31,-26,9],[-10,-56,12],[2,-70,14]]: tree(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[2]*0.34,3)
	mesa(v3(-110,-14,-250),40,64); mesa(v3(20,-14,-330),46,86); mesa(v3(110,-14,-260),44,50); mesa(v3(-30,-14,-460),80,70)
	grass(h,"grass",16000,Rect2(-32,-40,66,46),0.6,0.07,-0.12,func(x,z): return x>-8 and x<-0.8 and z>-21.5); rocks(h,24,Rect2(-32,-40,66,38),0.2,1.6,"stone")
	look(v3(0.2,2.6,9.5),v3(0.3,2.9,-10),46); post("gouache.gdshader")
func E2():
	palE({"ground":["#b9cf74","#3f7a6c",{"gnd":0.7}],"grass":["#dbe690","#62a07a"],"robot":["#f0dcae","#5f86a0"],"robot2":["#e08a58","#6a5a86"],"crown":["#8fc07a","#3f7378"],"flower":["#ff8f7a","#c85a78"],"flower2":["#fff3d0","#c8b8c8"]}); F.fog_col="#cfe6da"; F.fog_b=420.0
	var h:=func(x,z): return Kit.nz(x,0,z,0.02)*5.0+4.0*smoothstep(-20,-60,z)+0.6*exp(-pow((z-3)/4.0,2))
	sky({"top":"#3f86b8","mid":"#8fcbd0","bot":"#f2efcf","cloud":1.0,"cloud_col":"#fffaf0"})
	sun(v3(0.75,0.5,0.1)); add(Kit.ground(900,280,h,Vector2(0,-80)),"ground")
	robot(v3(9,h.call(9,-40)+1.5,-40),PI-0.45,9.5,{"tilt":0.22,"cell":0.05,"bow":0.18}); hand(v3(-16,h.call(-16,-26)-0.8,-26),PI-0.5,4.4)
	farmer(v3(-3.0,h.call(-3.0,2.4),2.4),-0.3,1.0,{"legs":0.82,"bulk":0.95,"head":0.22,"hat":0.48})
	for q in [[-30,-46,11],[-38,-60,15],[34,-50,14],[42,-66,18],[-12,-74,13]]: tree(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[2]*0.36,3)
	tree(v3(5.5,h.call(9,-40)+15.6,-39.5),5.0,2.2,2)
	grass(h,"grass",22000,Rect2(-38,-42,78,50),0.75,0.08,-0.1)
	for k in ["flower","flower2"]:
		var xf:=[]; for i in 900:
			var x:=R(-34,36); var z:=R(-36,5); if Kit.nz(x,30.0 if k=="flower" else 60.0,z,0.05)<0.02: continue
			xf.append(Transform3D(Basis().scaled(Vector3.ONE*R(0.7,1.3)),v3(x,h.call(x,z)+R(0.45,0.75),z)))
		scatter(Kit.blob([["e",V,v3(0.12,0.08,0.12),0,0,0]],0.06),k,xf,0.1,false)
	mesa(v3(-120,-8,-300),44,80); mesa(v3(90,-8,-380),60,100); look(v3(-2.0,h.call(-2.0,11.5)+3.0,11.5),v3(0.6,7.6,-24),48); post("gouache.gdshader")
func E3():
	palE({"ground":["#c4574a","#4a2f56",{"gnd":0.7}],"grass":["#f08a5a","#7c3f62"],"beast":["#ffd9a8","#3a2a52"],"beast2":["#f08a5a","#33244a"],"rock":["#d8685a","#6c4270",{"strata":14.0}],"stone":["#e08a64","#4c305a"],"crown":["#c4574a","#3c2850"],"bark":["#a84a4a","#33244a"]}); F.fog_col="#f2935c"; F.ink="#241a38"; F.fog_b=260.0
	var h:=func(x,z): return Kit.nz(x,0,z,0.025)*3.0
	sky({"top":"#4a3a74","mid":"#d8627a","bot":"#ffc06a","disc_dir":v3(0.12,0.17,-1),"disc_r":0.15,"disc_col":"#fff0b0","disc_sh":"#fff0b0","phase":0.0,"halo":0.4,"cloud":0.9,"cloud_col":"#ff9a78"})
	sun(v3(0.4,0.3,-0.75)); add(Kit.ground(700,240,h,Vector2(0,-60)),"ground")
	strider(v3(4.8,h.call(4.8,-17),-17),1.2,1.25,{"h":10.0}); strider(v3(-15,h.call(-15,-52),-52),1.0,1.2,{"h":11.5}); strider(v3(25,h.call(25,-84),-84),1.0,1.4,{"h":12.0})
	farmer(v3(-3.0,h.call(-3.0,1.5),1.5),-0.6,1.0,{"legs":0.82,"bulk":0.95,"head":0.22,"hat":0.48,"walk":false,"lamp":true}); lamp(v3(-2.4,1.4,1.0),Color("#ffd890"),2.0,5.0,false)
	for q in [[-24,-30,10],[-33,-40,14],[27,-32,11]]: tree(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[2]*0.36,3)
	mesa(v3(-110,-8,-250),40,56); mesa(v3(100,-8,-280),50,76); grass(h,"grass",15000,Rect2(-32,-40,66,46),0.7,0.075,-0.12); rocks(h,30,Rect2(-32,-40,66,38),0.2,1.8,"stone")
	look(v3(-0.6,2.2,10.5),v3(1.0,5.6,-14),50); post("gouache.gdshader")
