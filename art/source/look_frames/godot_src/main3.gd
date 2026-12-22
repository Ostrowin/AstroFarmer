extends "res://main2.gd"
func _init(): frames=["R1","R2","R3","S1","S2","S3","S4","V1","V2","V3"]
var ntex:ImageTexture
var MO:={}   # current mood
const MOOD:={
"A":{"top":"#0b3238","mid":"#2f6a44","gl":"#a8d452","haze":"#33786a","disc":"#fff6a0","cl":"#1f5a48","up":"#4a9a7c","dn":"#0c2a2c","sun":"#e6ff8a","tint":"#5fd07a","acc":"#ff3aa8","scum":"#7fd02a","deep":"#08302c","fly":"#eaff80"},
"B":{"top":"#0a0f38","mid":"#26327e","gl":"#7d9cf0","haze":"#4a4cb0","disc":"#eef4ff","cl":"#222a78","up":"#4a5cc0","dn":"#0e1038","sun":"#b8ccff","tint":"#6f86ff","acc":"#ff3ab8","scum":"#2a9aee","deep":"#0a1244","fly":"#8ff0ff"},
"C":{"top":"#34104a","mid":"#9a2850","gl":"#f58a34","haze":"#a03e4c","disc":"#ffe48a","cl":"#7a1f50","up":"#a8485a","dn":"#2c0c28","sun":"#ffb45a","tint":"#ff7a50","acc":"#ff6a14","scum":"#e8401c","deep":"#3a0c28","fly":"#ffc060"},
"D":{"top":"#4a9ad0","mid":"#a8dce0","gl":"#fff0a8","haze":"#bfe0c8","disc":"#fffbe0","cl":"#f4fbf4","up":"#a8d0d8","dn":"#4a5a58","sun":"#fff0c0","tint":"#d8f0b0","acc":"#ff5a8a","scum":"#8ad050","deep":"#1f7a90","fly":"#fff4b0"},
"E":{"top":"#4660a8","mid":"#d88e8c","gl":"#f8c070","haze":"#cf9a90","disc":"#fff2c0","cl":"#d87a8a","up":"#b08aa8","dn":"#4a3040","sun":"#ffd08a","tint":"#ffc080","acc":"#ff5a6a","scum":"#c8a040","deep":"#4a3a60","fly":"#fff0a0"}}
func mk_noise():
	if ntex: return
	var im:=Image.create(256,256,false,Image.FORMAT_RGB8); var ch:=[]
	for i in 3:
		var f:=FastNoiseLite.new(); f.seed=11+i*5; f.frequency=[0.012,0.03,0.05][i]; f.fractal_octaves=[4,3,2][i]
		if i==1: f.noise_type=FastNoiseLite.TYPE_CELLULAR; f.cellular_return_type=FastNoiseLite.RETURN_DISTANCE
		ch.append(f.get_seamless_image(256,256))
	for y in 256:
		for x in 256: im.set_pixel(x,y,Color(ch[0].get_pixel(x,y).r,ch[1].get_pixel(x,y).r,ch[2].get_pixel(x,y).r))
	im.generate_mipmaps(); ntex=ImageTexture.create_from_image(im)
var sdir:=Vector3(0,0.3,-1)
var PG:={}
func pt(k:String,a:String,b:String,o:={}):
	var q:={"a":a,"b":b,"nt":ntex,"sd":sdir,"sunc":MO.sun,"up":MO.up,"dn":MO.dn,"haze":MO.haze,"gl":MO.gl,"tint":MO.tint}; q.merge(PG,true); q.merge(o,true); sm(k,"paint.gdshader",q)
func lite():
	if not "lite" in OS.get_cmdline_user_args(): return
	RenderingServer.directional_shadow_atlas_set_size(4096,true); RenderingServer.directional_soft_shadow_filter_set_quality(2); vp.msaa_3d=Viewport.MSAA_DISABLED; vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	for n in root.find_children("*","DirectionalLight3D",true,false): n.light_angular_distance=0.0; n.directional_shadow_mode=1; n.directional_shadow_max_distance=60
	for n in root.find_children("*","MultiMeshInstance3D",true,false):
		if n.material_override in [mats.get("grass"),mats.get("leaf")]: n.cast_shadow=0
	if "q75" in OS.get_cmdline_user_args(): vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale=0.75
func mood(k:String,sd:Vector3,r:=0.12,g:={},skyo:={},se:=1.0):
	mk_noise(); MO=pick_mood(k); sdir=sd; PG=g; PG["sune"]=se
	var e:=Environment.new(); e.background_mode=Environment.BG_SKY; var s:=Sky.new(); var m:=ShaderMaterial.new(); m.shader=load("sky3.gdshader")
	for q in ["top","mid","gl","haze","disc","cl"]: m.set_shader_parameter(q,Color(MO[q]))
	m.set_shader_parameter("sd",sd); m.set_shader_parameter("r",r)
	for q in skyo: m.set_shader_parameter(q,skyo[q])
	s.sky_material=m; e.sky=s; var w:=WorldEnvironment.new(); w.environment=e; root.add_child(w)
	var l:=sun(sd.normalized()*Vector3(1,1,1)+v3(0,0.12,0),1.0,Color.WHITE,1.2,110)
	l.shadow_blur=1.5
	pt("bark","#8a6248","#3c2630",{"s":0.35,"sq":Vector2(1.6,0.28),"mossy":0.6,"moss":"#5a9a3a","base":1.2,"con":1.3}); pt("wood","#b07a4a","#5a3428",{"s":0.6,"sq":Vector2(1.0,0.3),"con":1.4}); pt("rock","#8a8a92","#3a3c50",{"s":0.14,"mossy":0.9,"moss":"#5fa03a","con":1.4}); pt("ground","#6aa040","#2c5a30",{"s":0.09,"con":1.5}); pt("path","#c09a6a","#7a5a40",{"s":0.2}); pt("soil","#7a4a32","#40242a",{"s":0.4,"con":1.3})
	pt("leafs","#7ac048","#2c7a40",{"s":0.3,"trans":1.0,"con":0.7}); pt("grass","#8ac850","#3a8a3c",{"s":0.12,"trans":0.6,"base":0.35}); pt("leaf","#8ad050","#2f8040",{"trans":0.9,"s":0.8}); pt("stem","#5a9a48","#2a5a38",{}); pt("cap","#3cc0b0","#1f6a80",{"s":0.4}); pt("capb","#f4e4c4","#b89a88",{"s":0.5,"sq":Vector2(3,0.4)}); pt("spot","#fff4d8","#e8d0b0",{}); pt("vine","#4a8a3a","#24502c",{}); pt("curl","#9a6ac0","#4a3080",{"s":0.5})
	pt("wall","#ecd8b0","#b08a70",{"s":0.4,"base":0.8}); pt("roof","#c85a3a","#7a2c38",{"s":0.6,"sq":Vector2(1,2.0),"con":1.6}); pt("win","#ffd870","#ffd870",{"glow":0.4}); pt("lampg","#ffe08a","#ffe08a",{"glow":0.6}); pt("acc",MO.acc,MO.acc,{"glow":0.25,"grade":0.0}); pt("accs",MO.acc,Color(MO.acc).darkened(0.45).to_html(false).insert(0,"#"),{"grade":0.0,"trans":1.2,"rim":1.2,"con":0.8,"s":1.6})
	var h:={"grade":0.12,"rim":1.1,"f0":30.0}
	for q in [["pants","#3f78b8","#234a80"],["boot","#9a5a34","#5a3024"],["shirt","#f8ecd0","#c0a890"],["glove","#e8a04a","#a86030"],["pack","#d88a34","#8a4c28"],["metal","#c0c4c0","#6a7080"],["helmet","#f8f8f0","#a8b0c0"],["visor","#2a4860","#182838"],["hat","#ffd454","#c08a34"],["band","#e04040","#a02838"]]: pt(q[0],q[1],q[2],h.merged({"s":1.2,"con":0.6}))
	pt("glow","#fff0a8","#fff0a8",{"glow":0.8,"grade":0.0}); pt("robot","#a8b4a0","#5a6a70",{"s":0.12,"mossy":0.8,"moss":"#5a9838","con":1.3}); pt("robot2","#b8703c","#5c3430",{"s":0.2,"mossy":0.4,"moss":"#4a8838","con":1.4}); pt("eye",MO.gl,MO.gl,{"glow":0.8,"grade":0.0}); pt("beast","#5a5478","#2a2444",{"s":0.2,"con":1.2}); pt("beast2","#8a5a88","#40284c",{"s":0.3}); pt("fruit","#ff5a3c","#c02a4a",{"trans":0.5,"grade":0.05}); pt("fruit3","#ffc83c","#e08a30",{"grade":0.05}); pt("fruit2","#c8e080","#6aa050",{}); pt("smoke","#ffffff","#e0e0e0",{})
func quad(p:Vector3,s:Vector2,col:String,al:float,kind:int,bill:=true,rot:=Vector3.ZERO):
	var q:=MeshInstance3D.new(); q.mesh=QuadMesh.new(); q.mesh.size=Vector2(2,2); var m:=ShaderMaterial.new(); m.shader=load("soft.gdshader"); m.set_shader_parameter("col",Color(col)); m.set_shader_parameter("al",al); m.set_shader_parameter("kind",kind); m.set_shader_parameter("bill",bill)
	q.material_override=m; q.cast_shadow=0; q.scale=v3(s.x*0.5,s.y*0.5,1); q.position=p; q.rotation=rot; root.add_child(q)
func motes(n:int,box:AABB,s0:float,s1:float,col:String,al:=1.0):
	var qm:=QuadMesh.new(); qm.size=Vector2(2,2); var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=qm; mm.instance_count=n
	for i in n:
		var g:=R(0.6,1.0); mm.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*lerpf(s0,s1,pow(R(0,1),3))),box.position+v3(R(0,1),R(0,1),R(0,1))*box.size)); mm.set_instance_color(i,Color(g,g,g))
	var m:=ShaderMaterial.new(); m.shader=load("soft.gdshader"); m.set_shader_parameter("col",Color(col)); m.set_shader_parameter("al",al); m.set_shader_parameter("kind",3)
	var k:=MultiMeshInstance3D.new(); k.multimesh=mm; k.material_override=m; k.cast_shadow=0; root.add_child(k)
func mist(n:int,area:Rect2,y:float,w:float,al:=0.35,col:=""):
	for i in n: quad(v3(R(area.position.x,area.end.x),y+R(-0.3,0.8),R(area.position.y,area.end.y)),Vector2(w*R(0.7,1.4),w*R(0.12,0.24)),col if col else MO.haze,al,1)
func shafts(c:Vector3,n:int,w:float,l:float,al:float,ang:float):
	for i in n: quad(c+v3(R(-1,1)*w*2.2,0,R(-3,3)),Vector2(w*R(0.5,1.3),l),MO.gl,al*R(0.5,1.0),2,false,v3(0,0,ang+R(-0.05,0.05)))
func bend(me:Mesh,f:Callable)->ArrayMesh:
	var a:=me.surface_get_arrays(0); var v:PackedVector3Array=a[0]
	for i in v.size(): v[i]=f.call(v[i])
	return Kit.fin(v,a[Mesh.ARRAY_INDEX])
var leafm:ArrayMesh
func clump(c:Vector3,r:Vector3,n:int,ls:float,out:Array):
	for i in n:
		var d:=v3(R(-1,1),R(-0.75,1),R(-1,1)).normalized(); var p:=c+d*r*pow(R(0.35,1),0.5)
		var y:=(d+v3(R(-0.5,0.5),R(-0.2,0.6),R(-0.5,0.5))).normalized(); var x:=y.cross(v3(R(-1,1),R(-1,1),R(-1,1))).normalized(); out.append(Transform3D(Basis(x,y,x.cross(y)).scaled(Vector3.ONE*ls*R(0.6,1.25)),p))
func flat_leaf()->ArrayMesh:
	if not leafm: leafm=Kit.fin(PackedVector3Array([v3(0,0,0),v3(-0.24,0.05,0.35),v3(0.24,0.05,0.35),v3(-0.2,0.0,0.72),v3(0.2,0.0,0.72),v3(0,-0.15,1.1)]),PackedInt32Array([0,1,2,1,3,2,2,3,4,3,5,4]))
	return leafm
# gnarled fairy-tale tree with roots, crooked arms, clumps and hanging vines
func gtree(p:Vector3,h:float,r:float,o:={}):
	var lv:=[]; var g:=grp(p); var w:float=o.get("wob",1.0); var lean:float=o.get("lean",R(-0.12,0.12)); var seg:int=o.get("seg",12); var pts:=[]
	for i in 7:
		var t:=i/6.0; pts.append(v3(sin(t*4.0+p.x)*0.09*h*w*t+lean*h*t*t,h*t-0.4,cos(t*3.3+p.z)*0.06*h*w*t))
	add(Kit.tube(pts,r,r*0.38,seg,7),"bark",V,0,Vector3.ONE,g); add(Kit.lathe([Vector2(r*1.7,-0.5),Vector2(r*1.25,r*0.5),Vector2(r*1.02,r*1.5),Vector2(r*0.9,r*2.6)],seg,0.15,0.6),"bark",V,0,Vector3.ONE,g)
	for i in o.get("roots",6):
		var a:float=TAU*i/6.0+R(-0.3,0.3); var l:=r*R(2.4,4.4); var d:=v3(cos(a),0,sin(a)); var s:=v3(-sin(a),0,cos(a))*R(-0.8,0.8)*r
		add(Kit.tube([v3(0,r*1.5,0),d*r*1.35+v3(0,r*0.55,0),d*l*0.7+s+v3(0,r*0.22,0),d*l+s*1.6+v3(0,-1.3,0)],r*0.42,r*0.12,8,5),"bark",V,0,Vector3.ONE,g)
	var fine:=Kit.smooth(pts,7)
	for i in o.get("arms",7):
		var t:float=0.45+0.55*i/6.0; var b:Vector3=fine[int(t*(fine.size()-1))]; var a:float=i*2.4+p.x; var l:float=h*R(0.28,0.5)*(1.25-t*0.6); var d:=v3(cos(a),0,sin(a)); var tip:Vector3=b+d*l+v3(0,l*R(0.15,0.55),0)
		add(Kit.tube([b,b+d*l*0.35+v3(0,l*0.02,0),b+d*l*0.7+v3(0,l*0.32,0),tip],r*0.36,r*0.1,8,5),"bark",V,0,Vector3.ONE,g)
		if o.get("leaves",true):
			for q in 3: clump(p+tip+v3(R(-1,1),R(-0.3,0.6),R(-1,1))*l*0.38,v3(1.0,0.5,1.0)*l*R(0.4,0.6),o.get("n",90),o.get("ls",0.09)*h*0.5,lv)
		for q in o.get("vines",2):
			var c:=b.lerp(tip,R(0.4,1.0)); var vl:=h*R(0.12,0.35); add(Kit.tube([c,c+v3(R(-0.2,0.2),-vl*0.5,0),c+v3(R(-0.3,0.3),-vl,0)],0.035,0.02,5,4),"vine",V,0,Vector3.ONE,g)
			if o.get("beads",false) and R(0,1)<0.5: add(Kit.blob([["e",V,v3(0.13,0.18,0.13),0,0,0]],0.06),"acc",c+v3(0,-vl,0),0,Vector3.ONE,g).cast_shadow=0; quad(p+c+v3(0,-vl,0),Vector2(1.1,1.1),MO.acc,0.35,0)
	if o.get("leaves",true): scatter(flat_leaf(),o.get("lk","leafs"),lv,0.3)
func shroom(p:Vector3,h:float,r:float,k:="cap",tilt:=0.12):
	var g:=grp(p,R(0,TAU)); var top:=v3(h*tilt,h,0)
	add(Kit.tube([V,v3(-h*tilt*0.6,h*0.45,0),top],r*0.3,r*0.17,14,6),"capb",V,0,Vector3.ONE,g); var c:=grp(top,0,1,g); c.rotation.z=-tilt*1.6
	add(Kit.lathe(sm2([Vector2(r*0.16,-r*0.05),Vector2(r*0.6,-r*0.16),Vector2(r*0.98,-r*0.2)]),36),"capb",V,0,Vector3.ONE,c); add(Kit.lathe(sm2([Vector2(r*0.98,-r*0.21),Vector2(r*1.04,-r*0.1),Vector2(r*0.86,r*0.26),Vector2(r*0.45,r*0.52),Vector2(0.001,r*0.62)]),36,0.03),k,V,0,Vector3.ONE,c)
	for i in 9:
		var a:=i*2.4; var q:=0.2+0.085*i; var y:=0.62-0.75*q*q; add(Kit.blob([["e",V,v3(1,0.4,1)*r*R(0.07,0.13),0,0,0]],r*0.04),"spot",v3(cos(a)*q*r,y*r,sin(a)*q*r),0,Vector3.ONE,c,sin(a)*q*0.9,-cos(a)*q*0.9)
func curl(p:Vector3,h:float,r:float,yaw:float,k:="curl"):
	var pts:=[V,v3(h*0.06,h*0.35,0),v3(-h*0.03,h*0.75,0)]
	for i in 12:
		var t:=i/11.0; var a:=PI-t*TAU*1.45; var q:=h*0.24*(1.0-t*0.86); pts.append(v3(h*0.21+cos(a)*q,h*0.92+sin(a)*q,0))
	add(Kit.tube(pts,r,r*0.3,10,4),k,p,yaw)
func bridge(a:Vector3,b:Vector3,w:float,sag:float,rope:=true)->Callable:
	var L:=a.distance_to(b); var n:=int(L/0.36); var d:=(b-a).normalized(); var yaw:=atan2(d.x,d.z); var f:=func(t): return a.lerp(b,t)-v3(0,sag*4.0*t*(1.0-t),0)
	for i in n+1: add(Kit.blob([["b",V,v3(w*0.5*R(0.9,1.12),0.05,0.14),0.03,0,0]],0.06),"wood",f.call(float(i)/n)+v3(0,R(-0.02,0.03),0),yaw+R(-0.07,0.07),Vector3.ONE,null,R(-0.04,0.04),R(-0.04,0.04))
	var sv:=v3(d.z,0,-d.x)*w*0.52
	for sd in [-1,1]:
		var up:=[]; var m:=maxi(int(L/2.2),2)
		for i in m+1:
			var q:Vector3=f.call(float(i)/m)+sv*sd; var ph:=R(0.95,1.25); add(Kit.tube([q+v3(0,-0.5,0),q+v3(R(-0.06,0.06),ph,R(-0.06,0.06))],0.07,0.055,7),"wood"); up.append(q+v3(0,ph-0.12,0))
			if i<m: up.append((q+f.call(float(i+1)/m)+sv*sd)*0.5+v3(0,0.62,0))
		if rope: add(Kit.tube(up,0.03,0.03,6,4),"vine")
	return f
func chute(p:Vector3,w:float,h:float,yaw:=0.0):
	var v:=PackedVector3Array(); var uv:=PackedVector2Array(); var ix:=PackedInt32Array(); var nn:=PackedVector3Array()
	for j in 13:
		for i in 9:
			var t:=j/12.0; var x:=(i/8.0-0.5)*w*(1.0+t*0.25); v.append(v3(x,-h*t,0.6*sin(minf(t*6.0,1.57))-0.1*absf(x))); uv.append(Vector2(i/8.0,t*h/w)); nn.append(v3(0,0,1))
	for j in 12:
		for i in 8:
			var a:=j*9+i; ix.append_array([a,a+1,a+9,a+1,a+10,a+9])
	var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[0]=v; ar[1]=nn; ar[Mesh.ARRAY_TEX_UV]=uv; ar[Mesh.ARRAY_INDEX]=ix; var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	sm("fall","fall.gdshader",{"a":Color(MO.mid).lightened(0.15),"b":Color(MO.gl).lerp(Color.WHITE,0.7)}); add(m,"fall",p,yaw); mist(4,Rect2(p.x-w*0.5,p.z-0.5,w,2),p.y-h+0.3,w*1.6,0.7,"#ffffff")
func isle(p:Vector3,r:float,d:float):
	add(Kit.lathe([Vector2(0.05,-d),Vector2(r*0.25,-d*0.72),Vector2(r*0.5,-d*0.42),Vector2(r*0.86,-d*0.14),Vector2(r*1.03,-0.2)],26,0.2,0.4),"rock",p,R(0,6)); add(Kit.lathe([Vector2(r*1.03,-0.35),Vector2(r*1.07,-0.05),Vector2(r*0.95,0.15),Vector2(r*0.5,0.35),Vector2(0.001,0.4)],26,0.1,0.4),"ground",p)
# stump house with a bent witch-hat roof
func stump(p:Vector3,yaw:float,s:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; add(Kit.lathe(sm2([Vector2(2.4,-0.3),Vector2(1.95,0.6),Vector2(1.7,1.8),Vector2(1.75,3.0),Vector2(1.95,3.4)]),30,0.07,0.8),"wall",V,0,O,g)
	for i in 7:
		var a:=TAU*i/7.0+0.35; var d:=v3(cos(a),0,sin(a)); add(Kit.tube([d*1.7+v3(0,1.5,0),d*2.1+v3(0,0.6,0),d*3.0+v3(0,0.12,0),d*3.8+v3(0.3,-0.3,0)],0.34,0.12,9,5),"bark",V,0,O,g)
	var rf:=Kit.lathe(sm2([Vector2(1.8,3.15),Vector2(2.95,2.85),Vector2(3.05,3.0),Vector2(2.2,3.9),Vector2(1.25,5.3),Vector2(0.6,6.7),Vector2(0.25,7.9),Vector2(0.02,8.6)]),34,0.05,1.0)
	add(bend(rf,func(q): return q+v3(maxf(q.y-4.0,0)*maxf(q.y-4.0,0)*0.11,-maxf(q.y-6.0,0)*0.3,0)),"roof",V,0,O,g)
	add(Kit.blob([["c",v3(0,0.65,-1.82),v3(0,1.35,-1.72),0.62,0.6,0]],0.09),"wood",V,0,O,g); add(Kit.tube([v3(-0.78,0,-1.98),v3(-0.8,1.4,-1.86),v3(0,2.2,-1.8),v3(0.8,1.4,-1.86),v3(0.78,0,-1.98)],0.13,0.13,8),"bark",V,0,O,g)
	for q in [[1.05,2.35,-1.32,-0.65],[-1.1,2.5,-1.3,0.7]]:
		add(Kit.lathe([Vector2(0.001,0.08),Vector2(0.36,0.06)],20),"win",v3(q[0],q[1],q[2]),q[3],O,g,-PI/2); add(Kit.lathe([Vector2(0.34,0),Vector2(0.36,0.14),Vector2(0.48,0.14),Vector2(0.5,0)],20),"wood",v3(q[0],q[1],q[2]),q[3],O,g,-PI/2)
	add(Kit.tube([v3(-1.5,4.0,0.4),v3(-1.9,5.2,0.4),v3(-1.6,6.2,0.4)],0.26,0.22,10),"metal",V,0,O,g)
	return g
const FT:={"legs":0.62,"bulk":1.2,"head":0.27,"hat":0.6}
func tgrass(h:Callable,n:int,area:Rect2,hh:float,skip:=Callable(),dens:=-0.3,k:="grass"): grass(h,k,n,area,hh,hh*0.16,dens,skip,6)
func waterp(y:float,c:=Vector2(0,-30),sz:=140.0,sc:=0.5,cut_:=0.55):
	var q:=QuadMesh.new(); q.size=Vector2(sz,sz); q.orientation=PlaneMesh.FACE_Y; sm("water","water.gdshader",{"deep":MO.deep,"mid":Color(MO.haze).lerp(Color(MO.mid),0.4),"gl":MO.gl,"haze":MO.haze,"scum":MO.scum,"sd":sdir,"sc":sc,"cut":cut_}); add(q,"water",v3(c.x,y,c.y)).cast_shadow=0
func ferns(h:Callable,n:int,area:Rect2,s:float,skip:=Callable()):
	var xf:=[]
	for i in n:
		var x:=R(area.position.x,area.end.x); var z:=R(area.position.y,area.end.y)
		if skip.is_valid() and skip.call(x,z): continue
		var q:=s*R(0.6,1.3)
		for j in 8: xf.append(Transform3D(Basis(Vector3.UP,j*TAU/8+R(-0.2,0.2)).scaled(Vector3.ONE*q*R(0.8,1.1)),v3(x,h.call(x,z),z)))
	scatter(Kit.leaf(1.2,0.3,0.55),"leaf",xf,0.25)
func spots(h:Callable,k:String,n:int,area:Rect2,s:float,skip:=Callable()):
	var a:=[]; var b:=[]
	for i in n:
		var x:=R(area.position.x,area.end.x); var z:=R(area.position.y,area.end.y)
		if Kit.nz(x,20,z,0.08)<0.0 or (skip.is_valid() and skip.call(x,z)): continue
		var t:=Transform3D(Basis(Vector3.UP,R(0,6)).scaled(Vector3.ONE*s*R(0.6,1.3)),v3(x,h.call(x,z),z)); a.append(t); b.append(t)
	scatter(Kit.tube([V,v3(0.05,0.35,0),v3(0,0.65,0)],0.025,0.015,5,2),"stem",a,0.1,false); scatter(Kit.lathe([Vector2(0.02,0.6),Vector2(0.2,0.62),Vector2(0.17,0.74),Vector2(0.001,0.82)],9),k,b,0.1,false)

# ================= R: chunky painted platformer =================
func R1():
	mood("D",v3(-0.55,0.62,-0.7),0.08,{"grade":0.12,"f0":14.0,"f1":120.0,"fm":0.85,"hf":0.0,"rim":0.35},{"cloud":1.0,"puffy":1.0},1.15)
	var hh:=func(x,z): return Kit.nz(x,0,z,0.07)*1.1
	isle(v3(4.5,0,-9),9.0,15.0); isle(v3(-9.5,-1.6,-3.5),4.6,9.0); isle(v3(-2.2,-0.8,3.6),3.0,6.0)
	isle(v3(-20,5,-34),8,14); isle(v3(24,8,-40),9,17); isle(v3(3,13,-58),10,18); isle(v3(-38,-4,-60),12,20)
	var g0:=func(_x,_z): return 0.32
	stump(v3(6.2,0.3,-11),PI+0.35,1.1); smoke(v3(4.4,7.5,-11),0.55)
	for r in 3:
		for i in 6:
			var a:=1.0+r*0.62; var x:=0.6+i*1.25; var z:=-7.4+r*1.7; add(Kit.blob([["e",V,v3(0.55,0.22,0.5),0,0,0]],0.12),"soil",v3(x,0.3,z));
	crops(g0,0,0.6,3.2,-7.4,-7.0,1.25,1.7,1.5); crops(g0,1,0.6,7.0,-5.7,-5.4,1.25,1.7,1.7); crops(g0,0,0.6,7.0,-4.0,-3.9,1.25,1.7,1.5)
	var f:=bridge(v3(-1.6,-0.45,1.4),v3(0.2,0.25,-2.6),1.7,0.15); bridge(v3(-4.6,-0.6,2.6),v3(-7.2,-1.25,-0.6),1.4,0.25)
	farmer(f.call(0.42)+v3(0,0.06,0),-0.42,1.05,FT)
	gtree(v3(-10.5,-1.4,-5.0),9.0,0.85,{"seg":8,"n":70}); gtree(v3(11.6,0.1,-13.5),10.5,0.95,{"seg":8,"n":70,"lean":0.12}); gtree(v3(-21,5.2,-35),11,1.1,{"seg":8,"n":50}); gtree(v3(25,8.2,-41),12,1.1,{"seg":8,"n":50}); gtree(v3(2,13.2,-59),12,1.2,{"seg":8,"n":50})
	shroom(v3(-8.2,-1.3,-2.0),2.4,1.5); shroom(v3(-6.6,-1.3,-3.6),1.4,0.9,"cap",-0.2); shroom(v3(11.4,0.2,-4.6),3.0,1.7,"curl"); shroom(v3(-3.6,-0.5,4.8),0.9,0.6,"curl")
	curl(v3(-0.6,0.1,-9.5),4.2,0.26,0.4); curl(v3(-12.6,-1.4,-2.2),3.4,0.22,2.4,"stem"); curl(v3(9.4,0.2,-3.0),2.2,0.15,0.2,"stem"); curl(v3(-1.0,-0.5,5.4),1.5,0.1,2.8,"stem")
	chute(v3(-9.2,-1.75,0.7),1.6,14); chute(v3(24,7.8,-31.2),3.0,30); chute(v3(-20,4.8,-26.4),2.4,28)
	for i in 7:
		var p:=v3(-3.5+i*0.95,1.9+sin(i*0.52)*1.5,1.2-i*0.9); add(Kit.blob([["e",V,v3(0.17,0.17,0.17),0,0,0]],0.05),"acc",p).cast_shadow=0; quad(p,Vector2(1.3,1.3),"#ffb0d0",0.55,0)
	tgrass(g0,900,Rect2(-2,-15,14,13),0.4,func(x,z): return Vector2(x-4.5,z+9).length()>8.4 or (x>-0.2 and x<8 and z>-8.4 and z<-3.2))
	look(v3(-4.4,3.7,9.6),v3(1.9,1.6,-5),52); lite(); post("tale.gdshader",{"amt":0.35,"soft":0.1,"vig":0.25,"sat":1.12,"grain":0.0})
func R2():
	mood("A",v3(0.35,0.36,-1),0.17,{"grade":0.32,"f0":9.0,"f1":70.0,"rim":0.5},{"cloud":0.8},1.3)
	waterp(-0.75,Vector2(0,-30),160,0.45,0.56); var h:=func(x,z): return -1.4+2.3*smoothstep(5.5,11,absf(x+sin(z*0.12)*3.0)+Kit.nz(x,0,z,0.12)*3.0)
	add(Kit.ground(150,200,h,Vector2(0,-40)),"ground"); mats["ground"].set_shader_parameter("a",Color("#5a8a34")); mats["ground"].set_shader_parameter("b",Color("#23452a"))
	var f:=bridge(v3(-2.4,0.1,6.0),v3(1.4,0.2,-3.6),1.9,0.12); bridge(v3(1.4,0.2,-3.8),v3(-2.6,0.5,-12.5),1.7,0.15); bridge(v3(-2.6,0.5,-12.7),v3(3.6,1.3,-22),1.6,0.2)
	farmer(f.call(0.5)+v3(0,0.06,0),-0.3,1.1,FT)
	for q in [[-9.5,-6,13,1.6],[9.8,-8,14,1.8],[-12,-18,16,1.7],[13,-21,17,1.9],[-7.5,-30,17,1.6],[9,-36,19,1.8],[-20,-34,20,2],[22,-40,22,2]]: gtree(v3(q[0],0.3,q[1]),q[2],q[3]*0.8,{"seg":8,"n":60,"vines":3,"beads":true,"wob":1.6})
	add(Kit.tube([v3(-11,-1,4),v3(-7.4,5.0,2.6),v3(-1.5,7.3,1.6),v3(4.6,6.6,1.0),v3(9.5,2.6,1.6),v3(11,-1,2)],0.9,0.75,12,8),"bark")
	for i in 14:
		var x:=-6.5+i*1.05; add(Kit.tube([v3(x,6.7-absf(x)*0.12,1.6),v3(x+0.1,5.7,1.6),v3(x+R(-0.2,0.2),6.4-R(0.8,2.6),1.6)],0.04,0.025,5,4),"vine")
	shroom(v3(-6.4,0.0,-1.4),2.2,1.4); shroom(v3(7.0,0.2,-3.6),3.0,1.8,"curl"); shroom(v3(5.6,-0.2,-0.4),1.3,0.8); shroom(v3(-6.8,0.2,-11),3.2,2.0,"curl"); curl(v3(6.6,0,1.6),3.0,0.2,2.6,"stem"); curl(v3(-6.0,0,2.2),2.4,0.16,0.4,"stem"); curl(v3(6.0,0.2,-11),4.0,0.26,0.2,"stem")
	for i in 8:
		var t:=i/7.0; var p:=v3(lerpf(0.6,1.9,t)-3.4*maxf(t-0.5,0),2.1+sin(t*PI)*1.0,0.4-t*12.0); add(Kit.blob([["e",V,v3(0.19,0.19,0.19),0,0,0]],0.05),"acc",p).cast_shadow=0; quad(p,Vector2(1.5,1.5),MO.acc,0.55,0)
	ferns(h,46,Rect2(-13,-22,26,26),1.0,func(x,z): return h.call(x,z)<-0.5); tgrass(h,2200,Rect2(-16,-26,32,31),0.55,func(x,z): return h.call(x,z)<-0.6)
	mist(6,Rect2(-14,-34,28,26),0.1,9,0.4); shafts(v3(1.5,6.5,-10),3,2.0,17,0.2,-0.35); motes(120,AABB(v3(-10,0,-22),v3(20,6,24)),0.05,0.16,MO.fly)
	look(v3(-2.5,2.6,9.4),v3(0.6,2.2,-6),54); lite(); post("tale.gdshader",{"amt":0.3,"soft":0.1,"vig":0.4,"sat":1.1,"grain":0.0})
func guard(p:Vector3,yaw:float,s:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; add(Kit.lathe(sm2([Vector2(0.4,1.0),Vector2(0.95,1.3),Vector2(1.15,2.1),Vector2(0.95,2.9),Vector2(0.5,3.2)]),16),"robot2",V,0,O,g); add(Kit.lathe([Vector2(1.13,1.6),Vector2(1.2,1.62),Vector2(1.2,1.78),Vector2(1.14,1.8)],16),"metal",V,0,O,g); add(Kit.lathe([Vector2(1.06,2.5),Vector2(1.14,2.52),Vector2(1.12,2.66),Vector2(1.04,2.7)],16),"metal",V,0,O,g)
	add(Kit.blob([["b",v3(0,3.55,-0.15),v3(0.55,0.42,0.5),0.12,0,0],["b",v3(0,3.3,-0.5),v3(0.45,0.14,0.3),0.08,0,0.05]],0.08),"robot",V,0,O,g); add(Kit.lathe(sm2([Vector2(1.0,3.86),Vector2(0.62,3.95),Vector2(0.55,4.35),Vector2(0.001,4.6)]),18),"beast",V,0,O,g)
	for x in [-1,1]:
		add(Kit.blob([["e",v3(0.24*x,3.62,-0.62),v3(0.13,0.13,0.08),0,0,0]],0.04),"eye",V,0,O,g).cast_shadow=0
		add(Kit.tube([v3(0.35*x,1.15,0),v3(0.5*x,0.6,0),v3(0.5*x,0.2,0)],0.16,0.14,8),"metal",V,0,O,g); add(Kit.blob([["b",v3(0.5*x,0.14,-0.14),v3(0.28,0.15,0.42),0.1,0,0]],0.07),"robot",V,0,O,g)
	add(Kit.tube([v3(-1.05,2.6,0),v3(-1.7,2.3,-0.2),v3(-1.8,1.6,-0.7)],0.17,0.15,9),"metal",V,0,O,g); add(Kit.blob([["e",v3(-1.82,1.4,-0.85),v3(0.3,0.3,0.3),0,0,0]],0.08),"robot",V,0,O,g)
	add(Kit.tube([v3(1.05,2.6,0),v3(1.7,2.7,-0.3),v3(1.95,2.5,-1.0)],0.17,0.15,9),"metal",V,0,O,g); add(Kit.tube([v3(1.95,2.5,-1.0),v3(1.95,2.4,-1.5),v3(2.1,2.0,-1.9),v3(2.0,1.7,-1.6),v3(1.9,1.8,-1.35)],0.1,0.05,8),"metal",V,0,O,g)
func tower(p:Vector3,h:float,yaw:float):
	var g:=grp(p,yaw); var O:=Vector3.ONE
	for x in [-1,1]:
		for z in [-1,1]: add(Kit.tube([v3(1.5*x,-3,1.5*z),v3(1.05*x,h*0.5,1.05*z),v3(1.2*x,h+2.4,1.2*z)],0.16,0.13,7),"wood",V,0,O,g)
	for i in int(h/1.6): add(Kit.tube([v3(-1.3,i*1.6,1.3),v3(1.3,i*1.6+1.3,1.3)] if i%2==0 else [v3(1.3,i*1.6,1.3),v3(-1.3,i*1.6+1.3,1.3)],0.08,0.08,6),"wood",V,0,O,g)
	for i in 8: add(Kit.blob([["b",V,v3(0.2,0.07,1.8),0.03,0,0]],0.07),"wood",v3(-1.6+i*0.45,h,0),R(-0.05,0.05),O,g)
	add(bend(Kit.lathe([Vector2(2.3,h+2.2),Vector2(1.6,h+3.0),Vector2(0.6,h+4.6),Vector2(0.02,h+6.2)],7,0.06),func(q): return q+v3(maxf(q.y-h-3.0,0)*0.35,0,0)),"roof",V,0,O,g); add(Kit.blob([["e",v3(0,h+1.7,0),v3(0.25,0.32,0.25),0,0,0]],0.07),"lampg",V,0,O,g).cast_shadow=0; quad(p+v3(0,h+1.7,0),Vector2(5,5),MO.fly,0.6,0)
func R3():
	mood("C",v3(0.1,0.3,-1),0.24,{"grade":0.25,"f0":12.0,"f1":95.0,"rim":0.6},{"cloud":0.9},1.35)
	pt("rock","#b0584a","#4a1f3c",{"s":0.11,"con":1.7,"mossy":0.8,"moss":"#c87a3a"}); pt("ground","#c8783c","#6a2c3c",{"s":0.12,"con":1.5}); pt("grass","#ffb04a","#b04a3a",{"trans":0.8,"base":0.35}); pt("leafs","#ff8a3a","#a82c44",{"trans":1.0})
	for q in [[-9,-2,5.4,18],[10.5,-9,6.4,20],[-15,-26,7,26],[17,-34,8,30],[-2,-46,8,30],[-34,-50,12,40],[38,-56,12,40]]: add(Kit.lathe([Vector2(q[2]*1.25,-q[3]),Vector2(q[2]*0.8,-q[3]*0.6),Vector2(q[2]*0.72,-q[3]*0.3),Vector2(q[2]*0.98,-1.2),Vector2(q[2]*1.05,-0.3)],24,0.22,0.25),"rock",v3(q[0],0,q[1]),R(0,6)); add(Kit.lathe([Vector2(q[2]*1.05,-0.4),Vector2(q[2]*1.06,0.0),Vector2(q[2]*0.8,0.25),Vector2(0.001,0.35)],24,0.22,0.25),"ground",v3(q[0],0,q[1]))
	var f:=bridge(v3(-5.2,0.3,-1.2),v3(5.4,0.3,-7.0),1.8,1.0); bridge(v3(5.6,0.3,-13),v3(-9,0.3,-24),1.6,1.6)
	farmer(f.call(0.2)+v3(0,0.06,0),-1.08,1.15,FT.merged({"walk":false,"lamp":true})); guard(v3(8.6,0.3,-8.2),1.05+0.35,1.35)
	tower(v3(12.6,0.3,-12),6.0,0.3); tower(v3(-15,0.3,-27),8.0,0.6); tower(v3(17,0.3,-35),9.0,0.1); gtree(v3(-11.6,0.2,-5.5),11,1.0,{"seg":8,"n":60,"lean":0.2,"wob":1.8}); gtree(v3(20,0.2,-31),13,1.2,{"seg":8,"n":45}); gtree(v3(-2,0.2,-47),14,1.3,{"seg":8,"n":45})
	sm("lava","fall.gdshader",{"a":"#ff5a1c","b":"#ffd050"}); var lq:=QuadMesh.new(); lq.size=Vector2(260,260); lq.orientation=PlaneMesh.FACE_Y; add(lq,"lava",v3(0,-15,-60)); mist(16,Rect2(-24,-60,48,54),-6.0,16,0.6,"#ff7a3a")
	var hh:=func(_x,_z): return 0.25
	tgrass(hh,900,Rect2(-14,-7,9,9),0.5,func(x,z): return Vector2(x+9,z+2).length()>5.0); shroom(v3(-6.6,0.2,1.4),1.6,1.0); curl(v3(-7.4,0.2,-4.4),3.6,0.24,0.3); curl(v3(6.6,0.2,-4.6),2.6,0.18,2.5)
	for i in 6:
		var p:Vector3=f.call(0.36+i*0.1)+v3(0,1.3,0); add(Kit.blob([["e",V,v3(0.18,0.18,0.18),0,0,0]],0.05),"lampg",p).cast_shadow=0; quad(p,Vector2(1.4,1.4),"#ffe08a",0.6,0)
	motes(160,AABB(v3(-14,-4,-24),v3(28,13,26)),0.04,0.13,"#ffb050"); look(v3(-7.4,3.3,5.8),v3(1.6,1.7,-6.5),54); lite(); post("tale.gdshader",{"amt":0.3,"soft":0.08,"vig":0.35,"sat":1.1,"grain":0.0})

# ================= S: storybook film =================
func S1():
	mood("A",v3(-0.28,0.5,-1),0.1,{"grade":0.3,"f0":10.0,"f1":95.0,"rim":0.8,"hf":2.0},{"cloud":0.7},1.7)
	var h:=func(x,z): return Kit.nz(x,0,z,0.06)*1.6+0.02*maxf(absf(x)-5,0)*absf(x)+0.8*smoothstep(-8,-18,z)
	add(Kit.ground(120,220,h,Vector2(0,-30)),"ground"); mats["ground"].set_shader_parameter("a",Color("#54803a")); mats["ground"].set_shader_parameter("b",Color("#1f3a2a"))
	robot(v3(3.6,1.0,-13.5),PI-0.25,4.4,{"tilt":0.2,"cell":0.03,"bow":0.26,"rough":0.004}); hand(v3(-5.4,h.call(-5.4,-9)-0.4,-9),PI-0.6,2.0); lamp(v3(1.0,7.5,-7.0),Color("#d8ff9a"),5.0,12.0,false)
	var lv:=[]
	for q in [[2.6,11.4],[5.0,11.0],[0.8,11.0],[-1.8,4.6],[9.0,5.4]]: clump(v3(q[0],q[1]-0.9,-15),v3(1.6,0.5,1.6),150,0.42,lv)
	scatter(flat_leaf(),"leafs",lv,0.3)
	for i in 12:
		var x:=R(-0.6,7.4); add(Kit.tube([v3(x,10.3,-12.4),v3(x+R(-0.3,0.3),8.8,-12.0),v3(x+R(-0.4,0.4),10.3-R(1.5,5.5),-11.9)],0.05,0.025,5,4),"vine")
	for q in [[-8.6,-2,15,1.1],[9.6,-4,16,1.2],[-13,-13,19,1.3],[13.5,-15,20,1.4],[-7,-25,21,1.2],[11,-29,22,1.4],[-20,-27,24,1.6],[22,-29,24,1.6],[0,-38,24,1.4]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],{"n":110,"vines":3,"ls":0.075,"wob":1.5})
	farmer(v3(-2.3,h.call(-2.3,2.0),2.0),-0.42,1.0,FT.merged({"walk":false,"lamp":true})); lamp(v3(-1.7,h.call(-2.3,2)+1.0,1.5),Color("#ffe08a"),2.6,6.0,false); quad(v3(-1.72,h.call(-2.3,2)+0.85,1.45),Vector2(1.8,1.8),"#ffe9a0",0.5,0)
	tgrass(h,16000,Rect2(-14,-20,28,28),0.5); ferns(h,70,Rect2(-13,-16,26,22),0.95,func(x,z): return absf(x+1.5)<2.4 and z>-6); spots(h,"accs",260,Rect2(-10,-12,20,17),0.8); shroom(v3(-6.2,h.call(-6.2,1.4),1.4),1.0,0.6); shroom(v3(-6.9,h.call(-6.9,0.4),0.4),1.6,0.9); shroom(v3(5.9,h.call(5.9,2.0),2.0),0.9,0.55)
	shafts(v3(-1.0,7.0,-7),4,1.7,18,0.26,-0.3); mist(6,Rect2(-12,-26,24,18),0.8,9,0.35); motes(260,AABB(v3(-9,0.2,-15),v3(18,7,19)),0.03,0.12,MO.fly)
	look(v3(-1.4,2.2,8.6),v3(0.7,3.9,-9),50); lite(); post("tale.gdshader",{"amt":0.4,"soft":0.2,"vig":0.55})
func S2():
	mood("B",v3(0.32,0.3,-1),0.16,{"grade":0.45,"f0":9.0,"f1":80.0,"rim":0.9,"hf":1.6},{"cloud":0.85,"stars":1.0},1.5)
	waterp(0.0,Vector2(0,-30),220,0.35,0.62); var h:=func(x,z): return -0.9+1.8*smoothstep(-3.0,4.5,z+Kit.nz(x,0,z,0.1)*3.0+x*0.25-3.0)+1.6*smoothstep(13,24,absf(x-2)+Kit.nz(x,5,z,0.1)*5)+Kit.nz(x,2,z,0.3)*0.15
	add(Kit.ground(150,240,h,Vector2(0,-40)),"ground"); mats["ground"].set_shader_parameter("a",Color("#5a7a78")); mats["ground"].set_shader_parameter("b",Color("#26304a"))
	pt("beast","#6a70a8","#262850",{"s":0.2,"con":1.2,"rim":1.3}); pt("beast2","#7a5aa8","#30204c",{"rim":1.3}); strider(v3(4.2,-0.4,-13),0.95,1.0,{"h":9.0,"cell":0.09}); strider(v3(-9.5,-0.4,-30),0.7,1.0,{"h":10.0}); strider(v3(16,-0.4,-46),1.1,1.1,{"h":10.5})
	for q in [[4.2,7.2,-13,6.0],[-9.5,8.2,-30,6.0],[16,9.0,-46,6.0]]: quad(v3(q[0],q[1],q[2]+0.4),Vector2(q[3],q[3]),"#ffe0a0",0.5,0)
	lamp(v3(4.2,6.6,-13),Color("#ffd890"),6.0,12.0,false); quad(v3(4.2,0.03,-11.8),Vector2(5,1.2),"#ffdf98",0.45,0)
	farmer(v3(-2.7,h.call(-2.7,3.2),3.2),-0.6,1.0,FT.merged({"walk":false,"lamp":true})); lamp(v3(-2.0,h.call(-2.7,3.2)+1.0,2.8),Color("#ffd890"),2.6,6.0,false); quad(v3(-2.1,h.call(-2.7,3.2)+0.85,2.75),Vector2(1.8,1.8),"#ffe9a0",0.5,0)
	for q in [[-9.5,3.4,14,1.1],[12.5,-2,15,1.2],[-16,-16,18,1.4],[21,-22,20,1.5],[-24,-36,22,1.6],[30,-44,24,1.6]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],{"n":100,"vines":4,"beads":true,"ls":0.075,"wob":1.6})
	tgrass(h,9000,Rect2(-13,-3,26,12),0.55,func(x,z): return h.call(x,z)<0.05); ferns(h,34,Rect2(-11,0,24,7),0.9,func(x,z): return h.call(x,z)<0.2 or absf(x+2)<2.0); spots(h,"accs",220,Rect2(-11,-1,24,8),0.8,func(x,z): return h.call(x,z)<0.1)
	var rd:=[]
	for i in 260:
		var x:=R(-14,16); var z:=R(-8,3)
		if h.call(x,z)>-0.1 or h.call(x,z)<-0.75: continue
		rd.append(Transform3D(Basis(Vector3.UP,R(0,6)).scaled(Vector3.ONE*R(0.7,1.3)),v3(x,-0.3,z)))
	scatter(Kit.tube([V,v3(0.02,1.0,0),v3(0.1,1.9,0)],0.022,0.012,5,2),"stem",rd,0.1,false); scatter(Kit.blob([["c",v3(0.09,1.7,0),v3(0.11,2.1,0),0.06,0.05,0]],0.04),"bark",rd,0.1,false)
	for i in 26:
		var x:=R(-9,11); var z:=R(-16,-1); add(Kit.lathe([Vector2(0.001,0.02),Vector2(R(0.35,0.8),0.0)],20,0.1),"leaf",v3(x,0.03,z))
	mist(18,Rect2(-18,-42,38,38),0.7,13,0.42); motes(240,AABB(v3(-10,0.1,-18),v3(20,6,22)),0.03,0.13,MO.fly); look(v3(-1.4,2.2,9.8),v3(1.2,3.9,-9),50); lite(); post("tale.gdshader",{"amt":0.45,"soft":0.2,"vig":0.5})
func S3():
	mood("C",v3(0.14,0.2,-1),0.24,{"grade":0.42,"f0":9.0,"f1":85.0,"rim":0.9,"hf":1.5},{"cloud":0.95},1.7)
	var h:=func(x,z): return Kit.nz(x,0,z,0.05)*1.6+5.2*exp(-(pow((x-3)/11.0,2)+pow((z+27)/8.0,2)))
	add(Kit.ground(170,240,h,Vector2(0,-50)),"ground"); mats["ground"].set_shader_parameter("a",Color("#8a4a38")); mats["ground"].set_shader_parameter("b",Color("#3a1a2c"))
	pt("bone","#f0d0a8","#a8705a",{"s":0.4,"rim":1.2}); pt("grass","#ff9a48","#8a3038",{"trans":1.0,"base":0.4}); pt("leafs","#ff7a34","#9a2440",{"trans":1.2}); pt("leaf","#e86a34","#7a2438",{"trans":1.0})
	for i in 9:
		var x:=-3.0+i*1.55; var hh:=6.2-absf(i-3.2)*0.75; var y:float=h.call(x,-26); add(Kit.tube([v3(x,y-0.6,-25),v3(x-0.7,y+hh*0.55,-24.4),v3(x+0.2,y+hh,-26.4),v3(x+1.0,y+hh*0.94,-28.0)],0.34,0.12,9,6),"bone")
	add(Kit.tube([v3(-13,-1,3.0),v3(-9.6,5.2,1.4),v3(-3.8,8.6,0.4),v3(3.4,8.4,-0.4),v3(9.0,4.6,-0.6),v3(11.8,-1,0.2)],1.35,0.9,16,9),"bark"); add(Kit.tube([v3(-12,-1,0),v3(-9.2,3.6,-0.4),v3(-6.6,8.0,-0.2)],0.7,0.4,12,8),"bark")
	for i in 16:
		var x:=-8.0+i*1.0; var y:=8.3-0.055*(x+0.4)*(x+0.4); add(Kit.tube([v3(x,y-0.7,0.2),v3(x+0.1,y-1.6,0.2),v3(x+R(-0.3,0.3),y-R(1.6,3.6),0.2)],0.045,0.02,5,4),"vine")
	farmer(v3(-1.4,h.call(-1.4,1.8),1.8),-0.2,1.0,FT)
	for q in [[-13,-13,14,1.1],[17,-15,15,1.2],[-22,-30,18,1.4],[27,-34,20,1.4]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],{"n":70,"vines":3,"ls":0.075,"wob":1.9})
	for q in [[-7,-20,8],[8.5,-13,9],[13,-24,10],[-15,-22,9]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],0.35,{"leaves":false,"vines":1,"wob":2.0})
	tgrass(h,15000,Rect2(-15,-24,30,31),0.6); ferns(h,34,Rect2(-13,-8,26,13),0.9,func(x,z): return absf(x+1)<2.2); spots(h,"accs",260,Rect2(-11,-12,22,17),0.85); mist(14,Rect2(-18,-40,36,34),1.0,13,0.4); motes(420,AABB(v3(-11,0.1,-20),v3(22,9,24)),0.03,0.12,"#ffb040")
	look(v3(-0.8,2.1,9.0),v3(0.7,3.5,-10),50); lite(); post("tale.gdshader",{"amt":0.4,"soft":0.18,"vig":0.5})
func S4():
	mood("E",v3(-0.4,0.26,-1),0.13,{"grade":0.2,"f0":14.0,"f1":130.0,"rim":0.9},{"cloud":0.9,"puffy":0.6},1.35)
	pt("ground","#a8b850","#5a7a40",{"s":0.09,"con":1.4}); pt("grass","#e8d870","#7a9a48",{"trans":0.9,"base":0.35}); pt("leafs2","#f0905a","#a83a50",{"s":0.3,"trans":1.0,"con":0.7}); pt("leafs3","#6ac0a0","#2a7078",{"s":0.3,"trans":1.0,"con":0.7})
	var h:=func(x,z): return Kit.nz(x,0,z,0.04)*2.0*smoothstep(6,22,absf(x)+absf(z+4))+5.0*smoothstep(-22,-60,z)*(0.7+Kit.nz(x,3,z,0.03))
	add(Kit.ground(260,240,h,Vector2(0,-70)),"ground")
	stump(v3(5.6,0,-7.5),PI+0.35,1.2); smoke(v3(3.4,8.2,-7.5),0.6); lamp(v3(4.6,2.2,-4.0),Color("#ffd080"),3.0,7.0,false); quad(v3(4.2,2.9,-5.4),Vector2(3,3),"#ffe8a0",0.35,0)
	field(h,-7.6,-2.2,-15,2.6,1.35); crops(h,0,-7.6,-6.2,-15,2.4,1.35,1.0,1.5); crops(h,1,-4.9,-4.8,-15,2.4,1.35,0.95,1.7); crops(h,2,-3.55,-2.2,-15,2.4,1.35,0.7,1.25)
	farmer(v3(0.2,h.call(0.2,2.0),2.0),0.45,1.05,FT)
	for q in [[13.5,-10,12,1.1],[-13,-13,13,1.1],[19,-24,15,1.3],[-21,-27,16,1.3],[3,-34,15,1.2],[-34,-46,18,1.4],[33,-48,18,1.4]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],{"n":100,"vines":1,"ls":0.075,"lk":["leafs","leafs2","leafs3"][int(absf(q[0]))%3]})
	shroom(v3(9.8,0,-3.2),2.0,1.2); shroom(v3(10.8,0,-4.6),3.0,1.7); curl(v3(-9.4,0,-1.2),3.0,0.2,0.4); curl(v3(-10.2,0,-3.8),4.2,0.26,0.7); curl(v3(8.4,0,0.6),1.8,0.12,2.6,"stem")
	tgrass(h,15000,Rect2(-16,-22,34,30),0.42,func(x,z): return (x>-8.6 and x<-1.2 and z>-16) or Vector2(x-5.6,z+7.5).length()<3.0); spots(h,"accs",240,Rect2(-14,-16,30,23),0.7,func(x,z): return x>-8.8 and x<-1.0); spots(h,"fruit3",240,Rect2(0,-16,16,23),0.7)
	isle(v3(-15,16,-62),7,12); isle(v3(17,21,-78),9,15); gtree(v3(-15,16.2,-62),9,0.9,{"n":40}); chute(v3(17,20.8,-69),2.4,22)
	mist(8,Rect2(-20,-46,40,28),1.4,16,0.4); motes(160,AABB(v3(-10,0.2,-12),v3(20,6,18)),0.03,0.1,MO.fly); look(v3(-0.4,2.6,9.2),v3(0.5,2.9,-7),50); lite(); post("tale.gdshader",{"amt":0.35,"soft":0.15,"vig":0.38})
# ================= V: print-dot comic in motion =================
func ve(k:String,l:String,m:String,s:String,o:={}):
	var q:={"lit":l,"mid":m,"shade":s}; q.merge(PG,true); q.merge(o,true); sm(k,"verse.gdshader",q)
func verse(sk:Dictionary,g:Dictionary,sd:Vector3):
	PG=g; var e:=Environment.new(); e.background_mode=Environment.BG_SKY; var s:=Sky.new(); s.radiance_size=Sky.RADIANCE_SIZE_64; var m:=ShaderMaterial.new(); m.shader=load("vsky.gdshader")
	for q in sk: m.set_shader_parameter(q,Color(sk[q]) if sk[q] is String else sk[q])
	s.sky_material=m; e.sky=s; var w:=WorldEnvironment.new(); w.environment=e; root.add_child(w); sun(sd,1.0,Color.WHITE,0.0,200)
	for q in [["pants","#2f7bff","#1c3fd0","#1a1470"],["boot","#ff7a2a","#c03a30","#4a1048"],["shirt","#fff4d8","#ffb48a","#a0489a"],["glove","#ffd23a","#ff8a2a","#a02a5a"],["pack","#ff5a3a","#d01f5a","#5a1070"],["metal","#d8f0ff","#7a9ae0","#3a2a90"],["helmet","#ffffff","#a8d8ff","#5a5ad0"],["visor","#2a1a5a","#1a1040","#0c0628"],["hat","#ffe83a","#ffa01f","#c02a5a"],["band","#ff2a6a","#c0105a","#5a0a50"],
		["ground","#ff8a5a","#d8407a","#5a1a80"],["soil","#8a2a6a","#5a1a6a","#2a0c4a"],["rock","#ff7aa0","#a83aa8","#3a1a80"],["stone","#ffa0a0","#b04aa0","#4a1a80"],["hull","#fff0dc","#ff9ab0","#8a3ac0"],["hull2","#20e0e0","#1a80d8","#2a2a98"],["wood","#ffb04a","#d0506a","#5a1a70"],["door","#ffe83a","#ff8a2a","#a01f6a"],["cloth","#ff2a7a","#b01a8a","#4a1078"],["stem","#30f0a0","#10a0a0","#1a3a90"],["leaf","#5affa0","#10b0a8","#1a3a90"],["fruit","#ffee3a","#ff9a2a","#e02a6a"],["fruit2","#a0ff6a","#20c090","#1a4a98"],["fruit3","#ff6ad0","#d02ab0","#5a1a90"],["bark","#c05ad0","#6a2ab0","#2a1068"],["crown","#ff5ab0","#c02ab8","#4a1a98"],["grass","#ffb06a","#e84a8a","#6a1a88"],["robot","#e8f4ff","#8a9aff","#3a2ab0"],["robot2","#ff6a3a","#d02a6a","#5a1478"],["beast","#b0f4ff","#5a7aff","#3a1aa0"],["beast2","#ff5ac0","#a02ad0","#3a108a"],["smoke","#fff0e8","#ffb8c8","#c87ad8"]]: ve(q[0],q[1],q[2],q[3],{"brush":0.35 if q[0] in ["ground","rock","crown","stone"] else 0.0,"patch_":1.0 if q[0]=="ground" else 0.0})
	ve("window","#fff06a","#fff06a","#fff06a",{"glow":0.2}); ve("glow","#fff06a","#fff06a","#fff06a",{"glow":0.3}); ve("eye","#30ffe8","#30ffe8","#30ffe8",{"glow":0.3}); ve("jet","#60fff8","#60fff8","#60fff8",{"glow":0.3}); ve("white","#ffffff","#ffffff","#ffffff",{"glow":0.1}); ve("blk","#08031a","#08031a","#08031a",{"glow":0.001})
func vedge(w:=2.6): edges({"ink":Color("#0a0420"),"width":w,"wobble":1.6,"far":170.0,"ncut":0.45})
func dutch(a:float): cam.rotate_object_local(Vector3.BACK,a)
const FV:={"legs":1.02,"bulk":0.9,"head":0.21,"hat":0.52}
func rect(p:Rect2,c:Color,rot:=0.0,par:Node=null)->ColorRect:
	var r:=ColorRect.new(); r.position=p.position; r.size=p.size; r.color=c; r.rotation=rot; (par if par else cv).add_child(r); return r
func boom(t:String,p:Vector2,sz:int,c:Color,rot:float):
	var f:=SystemFont.new(); f.font_names=PackedStringArray(["Impact"]); f.font_italic=false
	for i in 3:
		var l:=Label.new(); l.text=t; l.add_theme_font_override("font",f); l.add_theme_font_size_override("font_size",sz); l.rotation=rot; l.position=p+[Vector2(12,12),Vector2(-7,3),Vector2.ZERO][i]; l.add_theme_color_override("font_color",[Color("#0a0420"),Color("#20e8f0"),c][i])
		if i==2: l.add_theme_color_override("font_outline_color",Color("#0a0420")); l.add_theme_constant_override("outline_size",int(sz*0.12))
		cv.add_child(l)
func V1():
	verse({"a":"#ff5a3a","b":"#ff2a8a","c":"#4a1ab0","disc":"#ffe83a","sd":v3(0.24,0.26,-1),"r":0.34,"k1":"#20e8f0","k2":"#0a0420"},{"fog0":"#c02aa0","fog1":"#ff6a4a","f0":18.0,"f1":160.0,"rimc":"#fff06a","rd":v3(0.4,0.3,-0.8)},v3(-0.75,0.6,0.5))
	var h:=func(x,z): return Kit.nz(x,0,z,0.035)*2.4*smoothstep(7,28,absf(x)+absf(z+8))
	add(Kit.ground(500,220,h,Vector2(0,-80)),"ground")
	house(v3(7.6,0,-8.5),PI+0.45,1.35,{"legs":2.0}); smoke(v3(4.2,8.6,-9),0.95); field(h,-7.4,-1.8,-26,3.4,1.4); crops(h,0,-7.4,-4.4,-26,3.2,1.4,1.1,1.4); crops(h,2,-3.2,-1.8,-26,3.2,1.4,0.75,1.25)
	farmer(v3(-0.9,0,3.0),0.25,1.2,FV)
	for q in [[-17,-26,15],[-26,-40,22],[18,-32,20],[27,-44,26],[-9,-58,24],[-40,-60,30]]: tree(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[2]*0.32,3)
	mesa(v3(-70,-6,-170),24,64); mesa(v3(-36,-6,-210),20,90); mesa(v3(76,-6,-190),28,70); rocks(h,30,Rect2(-28,-44,60,42),0.3,1.8,"stone"); grass(h,"grass",2200,Rect2(-22,-34,46,38),0.65,0.11,0.0,func(x,z): return x>-8.6 and x<-0.8)
	look(v3(-1.6,0.75,8.6),v3(0.9,3.1,-6),66); dutch(-0.13); vedge(); post("vpost.gdshader",{"ca":6.0,"foc":Vector2(0.55,0.62)})
func V2():
	verse({"a":"#20d8f0","b":"#3a5aff","c":"#1a0a5a","disc":"#ff3a9a","sd":v3(-0.35,0.42,-1),"r":0.26,"k1":"#ffe83a","k2":"#ff3a9a"},{"fog0":"#2a3ad0","fog1":"#28c8e8","f0":22.0,"f1":150.0,"rimc":"#ff4ab0","rd":v3(-0.8,0.2,-0.4)},v3(0.75,0.55,0.55))
	for q in [["ground","#c8f0ff","#6a9aff","#3a2ab8"],["stone","#a0d8ff","#5a6af0","#2a1a90"],["grass","#5affd0","#2a9ae0","#2a2aa0"],["rock","#8ad8ff","#5a5af0","#2a1a98"],["robot","#fff0b0","#ff9a4a","#d02a7a"],["robot2","#ff3a6a","#a01f9a","#3a1078"]]: ve(q[0],q[1],q[2],q[3],{"brush":0.35 if q[0]!="robot2" else 0.0,"patch_":1.0 if q[0]=="ground" else 0.0})
	var h:=func(x,z): return Kit.nz(x,0,z,0.04)*2.4+2.0*smoothstep(-8,-24,z)
	add(Kit.ground(420,220,h,Vector2(0,-70)),"ground")
	robot(v3(8.0,2.4,-17),PI-0.4,7.4,{"tilt":-0.16,"cell":0.04,"bow":0.36}); hand(v3(-7.4,h.call(-7.4,-7)-0.5,-7),PI+0.55,3.0)
	farmer(v3(-2.4,h.call(-2.4,3.4),3.4),-0.55,1.25,FV.merged({"walk":false,"lamp":true}))
	for q in [[-22,-34,20],[24,-38,24],[-34,-52,28],[34,-60,30]]: tree(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[2]*0.3,3)
	mesa(v3(-60,-4,-150),20,70); mesa(v3(60,-4,-170),24,84); rocks(h,40,Rect2(-24,-36,50,36),0.3,2.4,"stone"); grass(h,"grass",1600,Rect2(-20,-24,42,28),0.7,0.12,0.05)
	look(v3(-3.0,0.95,8.4),v3(0.9,6.6,-9),68); dutch(0.1); vedge(); post("vpost.gdshader",{"ca":7.0,"foc":Vector2(0.4,0.65)})
func V3():
	verse({"a":"#ffe83a","b":"#ff6a2a","c":"#d01f7a","disc":"#fff8d0","sd":v3(0.1,0.42,-1),"r":0.3,"k1":"#20e8f0","k2":"#0a0420"},{"fog0":"#ff4a5a","fog1":"#ffb03a","f0":26.0,"f1":150.0,"rimc":"#fff8b0","rd":v3(0.5,0.3,-0.6)},v3(-0.6,0.7,0.6))
	var h:=func(x,z): return Kit.nz(x,0,z,0.04)*2.0
	add(Kit.ground(400,200,h,Vector2(0,-70)),"ground")
	strider(v3(4.6,0,-10),2.3,1.15,{"h":8.6,"cell":0.08}); var g:=farmer(v3(-3.6,3.5,1.6),-1.0,1.35,FV.merged({"lamp":false})); g.rotation=v3(-0.5,-1.1,0.35)
	var p0:=v3(-2.75,4.7,0.9); var p1:=v3(3.4,8.6,-9.2); add(Kit.tube([p0,p0.lerp(p1,0.35)+v3(0,1.3,0),p0.lerp(p1,0.7)+v3(0,1.2,0),p1],0.09,0.62,14,10),"jet"); add(Kit.tube([p0,p0.lerp(p1,0.35)+v3(0.02,1.36,0.12),p0.lerp(p1,0.7)+v3(0,1.3,0.35),p1+v3(0,0.2,0.5)],0.035,0.26,10,10),"white")
	var st:=star(1.7,3.6,13); var t:=Geometry2D.triangulate_polygon(st)
	for i in 3:
		var v:=PackedVector3Array()
		for q in st: v.append(v3(q.x,q.y,0)*[1.0,0.74,0.42][i])
		add(Kit.fin(v,t),["hat","band","white"][i],p1+v3(0,0,1.2+i*0.25),-0.1,Vector3.ONE,null,0,i*0.3).cast_shadow=0
	for i in 60:
		var d:=v3(R(-1,1),R(-0.6,1),R(-0.4,1)).normalized()*R(1.5,6.0); add(Kit.blob([["e",V,Vector3.ONE*R(0.06,0.28),0,0,0]],0.07),"jet",p1+d).cast_shadow=0
	for q in [[-18,-28,16],[-26,-42,22],[20,-32,20],[30,-46,26]]: tree(v3(q[0],-0.3,q[1]),q[2],q[2]*0.32,3)
	mesa(v3(-60,-4,-150),20,60); mesa(v3(66,-4,-160),24,70); rocks(h,40,Rect2(-24,-36,50,34),0.3,2.4,"stone"); grass(h,"grass",1500,Rect2(-20,-24,42,28),0.7,0.12,0.0)
	look(v3(-1.4,1.1,10.0),v3(0.8,5.0,-6),66); dutch(-0.17); vedge(3.0); post("vpost.gdshader",{"ca":9.0,"foc":Vector2(0.6,0.36),"speed":0.5,"sc":"#fff8d0"})
	# inset panels: same moment, two close-ups, printed over the page
	var cams:=[[v3(-5.6,5.6,5.0),v3(-3.4,5.2,1.6),34.0,Rect2(48,40,430,300),-0.03],[v3(10.8,6.8,-1.6),v3(4.9,8.6,-10),34.0,Rect2(1440,700,430,330),0.035]]
	for q in cams:
		var s:=SubViewport.new(); s.size=Vector2i(q[3].size)*2; s.world_3d=vp.world_3d if vp.world_3d else vp.find_world_3d(); s.msaa_3d=Viewport.MSAA_4X; s.render_target_update_mode=SubViewport.UPDATE_ALWAYS; vp.add_child(s)
		var c:=Camera3D.new(); s.add_child(c); c.look_at_from_position(q[0],q[1]); c.fov=q[2]; c.current=true
		var fr:=rect(Rect2(q[3].position-Vector2(12,12),q[3].size+Vector2(24,24)),Color("#0a0420"),q[4]); rect(Rect2(5,5,q[3].size.x+14,q[3].size.y+14),Color("#fff8e8"),0.0,fr)
		var tr:=TextureRect.new(); tr.texture=s.get_texture(); tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; tr.size=q[3].size; tr.position=Vector2(12,12); fr.add_child(tr)
	boom("KRSHHH!",Vector2(1130,70),150,Color("#ffe83a"),-0.1)

func pick_mood(k:String)->Dictionary: return MOOD[k]
