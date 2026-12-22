extends "res://main4.gd"
# Meadow look frame: one scene, three palettes. ME_A coral, ME_B honey, ME_C cobalt.
func _init(): frames=["ME_A","ME_B","ME_C"]
const MM:={
"A":{"top":"#2a86d8","mid":"#8fc4ea","gl":"#ffd9a0","haze":"#d8b0d0","disc":"#fffbe8","cl":"#ffe6dc","up":"#b8a4d0","dn":"#4a2c62","sun":"#ffe6c0","tint":"#ffc8b8","acc":"#2fe0d8","scum":"#ff9a80","deep":"#5a2850","fly":"#fff0d0"},
"B":{"top":"#2f9ab8","mid":"#9ad8d4","gl":"#ffeaa8","haze":"#e8cfa8","disc":"#fffdf0","cl":"#fff6e0","up":"#c0b4b0","dn":"#40305a","sun":"#ffeab8","tint":"#ffe0a8","acc":"#4a5cff","scum":"#f2b640","deep":"#5a3a28","fly":"#fffae0"},
"C":{"top":"#3a5cd0","mid":"#c0a8ec","gl":"#ffd8a0","haze":"#c4a8e0","disc":"#fffce0","cl":"#ffe4ec","up":"#94a4e0","dn":"#221c60","sun":"#ffeccc","tint":"#b8c0ff","acc":"#ffd23f","scum":"#3f6be0","deep":"#1a1a5a","fly":"#fff6c0"}}
const PM:={
"A":{"ground":["#f4866e","#b84c74"],"grass":["#ff8a74","#b04468"],"grass2":["#b088f4","#5c46b4"],"grass3":["#ffcf78","#d0803c"],"grassd":["#c8608c","#5a2a64"],"glade":["#fff0d8","#e8c0b4"],"bark":["#5c4478","#2a1c44"],"rib":["#f0709c","#983c88"],"rib2":["#ffb08c","#d86c70"],"ribB":["#9a78f0","#4c3aa8"],"ribB2":["#d09cf8","#7850c0"],"ane":["#ffd060","#e08038"],"tip":["#ff7a5c","#c84058"],"par":["#3aa4b8","#1f5a84"],"curl":["#4a62c8","#262a78"],"rock":["#6c68a4","#34305e"],"arch":["#a88cd0","#6450a0"],"far":["#a89cdc","#6c64b0"],"hoop":["#5a3c90","#2a1c50"],"body":["#fff0d0","#e0a898"],"fl1":["#ffe070","#e09a30"],"fl2":["#5a90f0","#2c48b0"]},
"B":{"ground":["#eeb040","#b46c34"],"grass":["#f8c044","#b46c30"],"grass2":["#f0788c","#9c3860"],"grass3":["#58c0b0","#1f7080"],"grassd":["#b87038","#543044"],"glade":["#fff6dc","#e8cca0"],"bark":["#44488c","#1e2050"],"rib":["#e85a70","#8c2c58"],"rib2":["#ff9a6c","#c4504c"],"ribB":["#ffc84c","#c87430"],"ribB2":["#ffe69a","#dc9a48"],"ane":["#58c8c0","#22789c"],"tip":["#ffe08a","#e0a040"],"par":["#8a5ad0","#442c84"],"curl":["#3c8ca0","#1c4870"],"rock":["#746c9c","#38325c"],"arch":["#c89cb0","#806488"],"far":["#a4a0c8","#6c6c9c"],"hoop":["#40408c","#1e1e50"],"body":["#fff2d0","#dcb488"],"fl1":["#ff6a60","#c03050"],"fl2":["#a080f0","#5840b0"]},
"C":{"ground":["#4c78e4","#2c3090"],"grass":["#4c80f0","#282c88"],"grass2":["#e07cd0","#803898"],"grass3":["#48c8d0","#1c6898"],"grassd":["#4848b8","#201c58"],"glade":["#fff0e0","#d0b8dc"],"bark":["#543a74","#241840"],"rib":["#f078b8","#8c3498"],"rib2":["#ffa8b4","#d05c94"],"ribB":["#4c90f4","#2c40a8"],"ribB2":["#7cd0f4","#3c74c8"],"ane":["#ffa850","#d85c48"],"tip":["#ffe080","#f0a040"],"par":["#d84c80","#742868"],"curl":["#30a8b0","#184c7c"],"rock":["#6870b4","#303468"],"arch":["#a890d8","#6454a8"],"far":["#90a0e0","#5c68b4"],"hoop":["#403080","#1c1444"],"body":["#fff0e4","#c8a4d0"],"fl1":["#ff8a5c","#d04c50"],"fl2":["#ffe070","#e0a030"]}}
func pick_mood(k:String)->Dictionary: return NIGHT if ngt else MM[k]
const NIGHT:={"top":"#040820","mid":"#0b1c40","gl":"#3a7490","haze":"#10233e","disc":"#ffeec4","cl":"#12264a","up":"#27325e","dn":"#0a081c","sun":"#6a86c4","tint":"#90a8d8","acc":"#6f86ff","scum":"#f2b640","deep":"#0a0a20","fly":"#ffdc8a"}
# key: [mode, colour, strength, b0, b1]; only tips, undersides and ripples glow, the masses stay dark
const BIO:={"grass":[1,"#38e6e0",1.5,0.12,0.5],"grass2":[1,"#5aa0ff",1.4,0.12,0.5],"grass3":[1,"#46ffd0",1.6,0.12,0.5],"grassd":[1,"#38e6e0",1.1,0.2,0.7],"ground":[2,"#1fb8c8",0.5,0,1],"glade":[2,"#7cf0ff",0.55,0,1],"rib":[7,"#ffae3c",1.7,-0.3,-1.0],"rib2":[7,"#ffd06a",1.7,-0.3,-1.0],"ribB":[7,"#3ce8d8",1.5,-0.35,-1.0],"ribB2":[7,"#8affea",1.5,-0.35,-1.0],"tip":[4,"#ffc45a",1.15,0,1],"par":[5,"#7a6cff",1.5,0,1],"curl":[3,"#40f0e0",1.1,0,1],"arch":[6,"#58d8ff",1.5,0,1],"fl1":[4,"#ff5a9a",0.75,0,1],"fl2":[4,"#7a8cff",0.9,0,1]}
func bio():
	for k in BIO:
		var m:ShaderMaterial=mats[k]; var q:Array=BIO[k]; m.shader=load("paint_bio.gdshader")
		m.set_shader_parameter("bm",q[0]); m.set_shader_parameter("bio",Color(q[1])); m.set_shader_parameter("ba",q[2]); m.set_shader_parameter("b0",q[3]); m.set_shader_parameter("b1",q[4])
var drift:=[]
# Drifter: soft bell, thick trailing arms, bright core
func drifter(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); drift.append([g,p]); add(Kit.lathe(sm2([Vector2(0.9,-0.12),Vector2(1.06,-0.02),Vector2(1.0,0.3),Vector2(0.62,0.72),Vector2(0.001,0.86)]),34,0.03),"dbell",V,0,Vector3.ONE,g); add(Kit.lathe(sm2([Vector2(0.98,-0.05),Vector2(0.5,0.12),Vector2(0.001,0.16)]),34),"dcore",V,0,Vector3.ONE,g).cast_shadow=0
	for i in 7:
		var a:=TAU*i/7.0; var d:=v3(cos(a),0,sin(a))*0.68; add(Kit.tube([d,d*1.15+v3(0.1,-0.7,0),d*0.85+v3(-0.12,-1.4,0.1),d*1.0+v3(0.16,-2.0-0.4*(i%3),0)],0.12,0.03,8,5),"darm",V,0,Vector3.ONE,g)
	quad(p+v3(0,0.1,0.2),Vector2.ONE*s*5.0,"#5ad8ff",0.34,0)
var out_dir:="res://out/"
func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): frames=Array(a.substr(5).split(","))
	for f in frames:
		drift=[]; _setup(); call(f)
		for i in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		cv.get_texture().get_image().save_png(out_dir+"%s.png"%f); print(f," gpu %.1f"%RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		if f=="ME_N" and "loop" in OS.get_cmdline_user_args():
			for i in 60:
				var t:=i/60.0
				for k in BIO: mats[k].set_shader_parameter("tm",t)
				for q in drift: q[0].position=q[1]+v3(0,sin(t*TAU+q[1].x)*0.25,0)
				for w in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im:=cv.get_texture().get_image(); im.resize(1280,720,Image.INTERPOLATE_BILINEAR); im.convert(Image.FORMAT_RGB8); im.save_jpg(out_dir+"loop_%02d.jpg"%i,0.92)
			print("loop done")
		vp.queue_free(); cv.queue_free(); await get_tree().process_frame
	get_tree().quit()
var ngt:=false
func ME_N(): ngt=true; ME("B"); ngt=false
func ME_A(): ME("A")
func ME_B(): ME("B")
func ME_C(): ME("C")
# irregular pale clearing lying on the ground
func glade(h:Callable,c:Vector2,r:float,sx:=1.0):
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var A:=96; var N:=14
	for j in N+1:
		for i in A:
			var a:=TAU*i/A; var q:float=r*float(j)/N*gr(c,a); var x:=c.x+cos(a)*q*sx; var z:=c.y+sin(a)*q; v.append(v3(x,h.call(x,z)+0.05-0.05*pow(float(j)/N,6.0)+0.03,z))
	for j in N:
		for i in A: var i2:=(i+1)%A; ix.append_array([j*A+i,j*A+i2,(j+1)*A+i,j*A+i2,(j+1)*A+i2,(j+1)*A+i])
	add(Kit.fin(v,ix),"glade").cast_shadow=0
func gr(c:Vector2,a:float)->float: return 1.0+0.42*Kit.nz(cos(a)*1.6+c.x,c.y,sin(a)*1.6,0.7)*1.6
func in_glade(g:Array,x:float,z:float)->bool:
	for q in g:
		var d:=Vector2((x-q[0])/q[3],z-q[1]); if d.length()<q[2]*gr(Vector2(q[0],q[1]),d.angle())*0.97: return true
	return false
# one broad hanging ribbon: out, over and down; unit length
var ribm:ArrayMesh
func rib()->ArrayMesh:
	if ribm: return ribm
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var c:=[]
	c=Kit.smooth([v3(0,0,0),v3(0,0.10,0.16),v3(0,0.02,0.34),v3(0,-0.28,0.42),v3(0,-0.64,0.43),v3(0,-1.0,0.50)],4)
	for i in c.size():
		var t:=float(i)/(c.size()-1); var w:=0.062*(0.45+0.55*smoothstep(0.0,0.3,t))*(1.0-0.85*smoothstep(0.82,1.0,t)); var tw:=sin(t*5.0)*0.5
		v.append(c[i]+v3(-w,0.0,-w*tw)); v.append(c[i]+v3(0,0.0,0.02)); v.append(c[i]+v3(w,0.0,w*tw))
	for i in c.size()-1:
		var a:=i*3; ix.append_array([a,a+3,a+1,a+1,a+3,a+4,a+1,a+4,a+2,a+2,a+4,a+5])
	ribm=Kit.fin(v,ix); return ribm
func weeper(p:Vector3,h:float,r:float,o:={}):
	var g:=grp(p); var ln:float=o.get("lean",0.1); var n:int=o.get("n",64)
	var pts:=[v3(0,-0.5,0),v3(-ln*h*0.7,h*0.28,0.1),v3(ln*h*0.3,h*0.6,-0.1),v3(ln*h,h*0.9,0)]
	add(Kit.tube(pts,r*1.1,r*0.6,16,7),"bark",V,0,Vector3.ONE,g); add(Kit.lathe([Vector2(r*2.1,-0.5),Vector2(r*1.5,r*0.4),Vector2(r*1.12,r*1.5),Vector2(r*0.95,r*2.4)],16,0.18,0.6),"bark",V,0,Vector3.ONE,g)
	for i in 5:
		var a:=TAU*i/5.0+p.x; var d:=v3(cos(a),0,sin(a)); add(Kit.tube([v3(0,r*1.2,0),d*r*1.8+v3(0,r*0.5,0),d*r*3.6+v3(0,-0.5,0)],r*0.5,r*0.14,9,5),"bark",V,0,Vector3.ONE,g)
	var top:Vector3=p+pts[3]; var x1:=[]; var x2:=[]
	for i in 5:
		var a:=TAU*i/5.0+0.7+p.z; var d:=v3(cos(a),0,sin(a)); var b:Vector3=top+d*h*0.22+v3(0,h*0.1,0); add(Kit.tube([top-v3(0,h*0.16,0),top+d*h*0.1,b],r*0.5,r*0.22,10,5),"bark")
	for i in n:
		var a:=i*2.39996; var t:=float(i)/n; var q:=h*0.24*sqrt(t); var L:=h*lerpf(0.66,0.86,R(0,1))*(1.0 if t>0.4 else 0.75); var b:=top+v3(cos(a)*q,h*(0.17-0.13*t),sin(a)*q)
		var xf:=Transform3D(Basis(Vector3.UP,PI/2-a+R(-0.25,0.25)).scaled(v3(h*0.74,L,h*0.62)),b); (x2 if i%3==0 else x1).append(xf)
	var k1:String=o.get("k","rib"); scatter(rib(),k1,x1,0.22); scatter(rib(),k1+"2",x2,0.2)
	add(Kit.lathe(sm2([Vector2(h*0.29,h*0.02),Vector2(h*0.27,h*0.1),Vector2(h*0.16,h*0.18),Vector2(0.001,h*0.21)]),26,0.1,1.0),k1,top)
func anemone(p:Vector3,h:float,r:float):
	var g:=grp(p,p.x); add(Kit.lathe(sm2([Vector2(r*1.9,-0.5),Vector2(r*1.15,h*0.14),Vector2(r*0.95,h*0.36),Vector2(r*1.5,h*0.56),Vector2(r*1.7,h*0.62),Vector2(0.001,h*0.6)]),26,0.07,0.6),"bark",V,0,Vector3.ONE,g)
	for i in 17:
		var a:=i*2.39996; var q:=sqrt(float(i)/17.0); var d:=v3(cos(a),0,sin(a)); var b:=d*r*1.35*q+v3(0,h*0.58,0); var l:=h*R(0.34,0.46)*(1.0-0.2*q)
		add(Kit.tube([b,b+d*l*0.2*q+v3(0,l*0.4,0),b+d*l*(0.35+0.5*q)+v3(0,l*0.8,0),b+d*l*(0.3+0.9*q)+v3(0,l*0.98,0)],r*0.24,r*0.3,10,5),"ane",V,0,Vector3.ONE,g); add(Kit.blob([["e",V,v3(1,1,1)*r*0.34,0,0,0]],r*0.12),"tip",b+d*l*(0.3+0.9*q)+v3(0,l*0.98,0),0,Vector3.ONE,g)
func parasol(p:Vector3,h:float,r:float):
	var g:=grp(p,p.z); var top:=v3(h*0.06,h,0); add(Kit.tube([v3(0,-0.5,0),v3(-h*0.05,h*0.45,0),top],r*0.17,r*0.1,14,7),"bark",V,0,Vector3.ONE,g); add(Kit.lathe([Vector2(r*0.4,-0.4),Vector2(r*0.24,r*0.14),Vector2(r*0.16,r*0.5)],16,0.15,0.6),"bark",V,0,Vector3.ONE,g)
	add(Kit.lathe(sm2([Vector2(r*0.12,-r*0.02),Vector2(r*0.7,-r*0.12),Vector2(r*1.0,-r*0.24),Vector2(r*1.04,-r*0.16),Vector2(r*0.7,r*0.14),Vector2(r*0.3,r*0.26),Vector2(0.001,r*0.3)]),40,0.05),"par",top,0,Vector3.ONE,g)
	for i in 6:
		var a:=TAU*i/6.0; var d:=v3(cos(a),0,sin(a))*r*0.84; var dl:=r*(0.3+0.14*(i%3)); add(Kit.tube([top+d-v3(0,r*0.18,0),top+d-v3(0,r*0.18+dl,0)],0.05,0.04,6,2),"bark",V,0,Vector3.ONE,g)
		add(Kit.blob([["e",V,v3(0.17,0.24,0.17)*r*0.42,0,0,0]],0.07),"acc",top+d-v3(0,r*0.2+dl,0),0,Vector3.ONE,g).cast_shadow=0; halo(p+(top+d-v3(0,r*0.2+dl,0)).rotated(Vector3.UP,p.z),r*0.62,MO.acc,0.3)
func crystals(p:Vector3,s:float,n:int):
	for i in n:
		var a:=i*2.4; var q:=0.0 if i==0 else R(0.3,0.6); var l:=s*(1.0 if i==0 else R(0.4,0.75)); add(Kit.lathe([Vector2(l*0.15,-0.2),Vector2(l*0.21,l*0.62),Vector2(0.001,l)],6),"cry",p+v3(cos(a)*q*s*0.6,0,sin(a)*q*s*0.6),a,Vector3.ONE,null,sin(a)*q*0.9,-cos(a)*q*0.9)
	halo(p+v3(0,s*0.5,0.2),s*2.4,MO.acc,0.26)
# Muncher: a rolling hoop with its soft body slung in the middle
func hoop(p:Vector3,r:float,yaw:float,tilt:float,rot:float):
	var g:=grp(p+v3(0,r*1.12,0),yaw); g.rotation.z=tilt; var pr:=[]
	for i in 11: pr.append(Vector2(r+cos(TAU*i/10.0)*r*0.17,sin(TAU*i/10.0)*r*0.24))
	add(Kit.lathe(pr,36),"hoop",V,0,Vector3.ONE,g,PI/2)
	if ngt:
		var ng:=[]
		for i in 7: ng.append(Vector2(r*0.84+cos(TAU*i/6.0)*r*0.03,sin(TAU*i/6.0)*r*0.05))
		add(Kit.lathe(ng,36),"nring",V,0,Vector3.ONE,g,PI/2).cast_shadow=0
	for i in 9:
		var a:=TAU*i/9.0+rot; add(Kit.blob([["e",V,v3(0.17,0.11,0.25)*r,0,0,0]],r*0.06),"rib2",v3(cos(a)*r*1.13,sin(a)*r*1.13,0),0,Vector3.ONE,g,0,a+PI/2)
	for i in 3:
		var a:=TAU*i/3.0+rot; add(Kit.tube([V,v3(cos(a+0.3)*r*0.5,sin(a+0.3)*r*0.5,0),v3(cos(a)*r*0.92,sin(a)*r*0.92,0)],r*0.13,r*0.08,9,5),"body",V,0,Vector3.ONE,g)
	add(Kit.blob([["e",V,v3(0.42,0.4,0.36)*r,0,0,0]],r*0.07),"body",V,0,Vector3.ONE,g); add(Kit.blob([["e",V,v3(0.17,0.17,0.12)*r,0,0,0]],r*0.04),"acc",v3(0.05*r,0.05*r,r*0.33),0,Vector3.ONE,g).cast_shadow=0
# Pollenbug: a glowing sack under two thick fins
func sack(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); add(Kit.lathe(sm2([Vector2(0.001,-0.62),Vector2(0.3,-0.52),Vector2(0.46,-0.2),Vector2(0.34,0.14),Vector2(0.16,0.3),Vector2(0.001,0.34)]),24,0.05),"body",V,0,Vector3.ONE,g); add(Kit.blob([["e",V,v3(0.2,0.2,0.12),0,0,0]],0.05),"acc",v3(0,-0.24,0.38),0,Vector3.ONE,g).cast_shadow=0
	for q in [-1.0,1.0]: add(Kit.blob([["e",v3(q*0.5,0.5,0),v3(0.55,0.1,0.26),0,0,0]],0.06),"par",V,0,Vector3.ONE,g,0,q*0.32)
	halo(p+v3(0,-0.2*s,0.3),s*1.9,MO.acc,0.28)
func stone_arch(p:Vector3,w:float,h:float,r:float):
	var me:=Kit.tube([v3(-w*1.12,-8,0),v3(-w*0.98,h*0.4,0),v3(-w*0.62,h*0.86,0),v3(w*0.1,h*1.0,0),v3(w*0.74,h*0.8,0),v3(w*1.02,h*0.36,0),v3(w*1.22,-8,0)],r,r*1.15,30,14)
	var c:=v3(0,h*0.45,0); add(bend(me,func(q):
		var foot:=1.0+0.75*pow(clampf(1.0-q.y/(h*0.55),0,1),2.0); var k:float=1.0+0.22*Kit.nz(q.x,q.y,q.z,0.06)+0.035*sin(q.y*0.9+Kit.nz(q.x,0,q.z,0.05)*5.0)
		var side:=signf(q.x)*w*1.05; return v3(side+(q.x-side)*foot*k,q.y,q.z*foot*k) if q.y<h*0.55 else v3(c.x+(q.x-c.x)*(1.0+(k-1.0)*0.5),c.y+(q.y-c.y)*(1.0+(k-1.0)*0.5),q.z*k)),"arch",p)
func ME(k:String):
	RM=false; MX=true; VIV=0.9
	mood4(k,v3(0.125,0.185,-1),0.085,{"grade":0.05,"f0":20.0,"f1":200.0,"rim":0.95,"fm":0.8},{"cloud":0.45 if ngt else 0.75,"puffy":0.7,"stars":1.0 if ngt else 0.0},0.62 if ngt else 1.35)
	var c:Dictionary=PM[k]; var pp:=func(n:String,o:={}): pt(n,c[n][0],c[n][1],o)
	pp.call("ground",{"s":0.07,"con":1.2,"rim":0.12,"f0":26.0}); pp.call("glade",{"s":0.16,"con":0.7,"grade":0.05,"rim":0.2}); pp.call("grass",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("grass2",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("grassd",{"trans":0.5,"base":0.4,"rim":0.12}); pp.call("bark",{"s":0.3,"sq":Vector2(1.6,0.28),"con":1.3,"base":1.0}); pp.call("rib",{"trans":1.3,"s":0.3,"con":0.8}); pp.call("rib2",{"trans":1.3,"s":0.3,"con":0.8}); for q in ["ribB","ribB2"]: pp.call(q,{"trans":1.3,"s":0.3,"con":0.8})
	pp.call("grass3",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("tip",{"trans":0.9,"s":0.6}); pp.call("fl1",{"trans":1.0,"s":1.4,"con":0.7}); pp.call("fl2",{"trans":1.0,"s":1.4,"con":0.7}); pp.call("ane",{"trans":0.9,"s":0.4}); pp.call("par",{"trans":0.6,"s":0.25,"con":1.2}); pp.call("curl",{"s":0.5}); pp.call("rock",{"s":0.22,"con":1.4,"mossy":0.55,"moss":c["grass"][0]}); pp.call("arch",{"s":0.03,"con":1.5,"fm":0.5,"rim":0.7}); pp.call("far",{"s":0.03,"con":1.2,"fm":0.76}); pp.call("hoop",{"s":0.8,"rim":1.2}); pp.call("body",{"s":0.8,"con":0.7,"trans":0.4,"rim":1.2})
	pt("cry",MO.acc,"#"+Color(MO.acc).darkened(0.45).to_html(false),{"trans":1.5,"rim":1.6,"grade":0.0,"con":0.8,"s":0.5})
	if ngt: bio(); pt("dbell","#7ab8f0","#2a4a9c",{"trans":1.0,"rim":1.6}); pt("dcore","#a8f4ff","#a8f4ff",{"glow":0.7,"grade":0.0}); pt("darm","#58a8f0","#24408c",{"trans":1.0,"rim":1.2}); pt("nring","#58e8ff","#58e8ff",{"glow":0.5,"grade":0.0})
	var h:=func(x,z): return Kit.nz(x,0,z,0.05)*0.9*smoothstep(5,14,absf(x)+absf(z-1))+2.6*smoothstep(13,34,absf(x-1.0)+Kit.nz(x,5,z,0.08)*5)*smoothstep(2,-16,z)+6.0*smoothstep(-42,-86,z)*(0.35+0.9*absf(Kit.nz(x,3,z,0.022)))
	gnd(340,240,h,Vector2(0,-90))
	var G:=[[-0.6,-1.6,4.3,1.25],[5.6,-13.0,3.6,1.7],[-6.5,-21.0,4.2,1.7],[7.0,-33.0,5.5,2.0]]
	for q in G: glade(h,Vector2(q[0],q[1]),q[2],q[3])
	stone_arch(v3(16,-2,-128),19,49,6.4)
	bluff(v3(-62,-3,-150),30,46); bluff(v3(-108,-3,-150),34,66); bluff(v3(84,-3,-165),34,38); bluff(v3(122,-3,-160),30,58)
	weeper(v3(-8.6,h.call(-8.6,-7.5),-7.5),9.0,0.62,{"lean":0.08,"n":74}); weeper(v3(-14.8,h.call(-14.8,-14),-14.0),11.0,0.75,{"k":"ribB","lean":-0.06,"n":74}); weeper(v3(-9.5,h.call(-9.5,-34),-34.0),9.5,0.65,{"lean":0.05}); weeper(v3(20.5,h.call(20.5,-27),-27.0),11.5,0.8,{"k":"ribB","lean":-0.1}); weeper(v3(-24,h.call(-24,-40),-40.0),12.0,0.8,{"k":"rib"}); weeper(v3(30,h.call(30,-50),-50.0),12.0,0.8)
	anemone(v3(11.6,h.call(11.6,-10),-10.0),6.4,0.75); anemone(v3(15.8,h.call(15.8,-17),-17.0),7.6,0.9); anemone(v3(-2.6,h.call(-2.6,-42),-42.0),7.0,0.9); anemone(v3(-17,h.call(-17,-52),-52.0),8.0,1.0)
	parasol(v3(8.8,h.call(8.8,-25),-25.0),8.6,4.0); parasol(v3(-15.5,h.call(-15.5,-28),-28.0),12.0,5.4); parasol(v3(38,h.call(38,-66),-66.0),12.0,6.0)
	pillar(v3(-2.6,h.call(-2.6,-25)-0.6,-25.0),9.5,1.3)
	add(Kit.blob([["e",V,v3(1.5,1.05,1.2),0,0,0],["e",v3(1.1,-0.2,0.6),v3(1.0,0.8,0.9),0,0,0.4]],0.1,0.14,1.2),"rock",v3(5.9,h.call(5.9,2.4)+0.3,2.4),0.4); crystals(v3(4.55,h.call(4.55,3.1),3.1),1.15,6); crystals(v3(-11.2,h.call(-11.2,-3.0),-3.0),1.5,6); crystals(v3(-4.4,h.call(-4.4,-15.5),-15.5),1.5,5)
	curl(v3(-6.2,h.call(-6.2,3.4)-0.1,3.4),3.7,0.32,0.25,"curl"); curl(v3(-5.0,h.call(-5.0,4.6)-0.1,4.6),2.0,0.18,-0.3,"curl"); curl(v3(7.6,h.call(7.6,-3.6)-0.1,-3.6),2.6,0.22,2.6,"curl"); curl(v3(2.8,h.call(2.8,-19)-0.1,-19.0),3.2,0.26,0.2,"curl")
	hoop(v3(1.5,h.call(1.5,-3.4),-3.4),0.62,0.35,0.16,0.3); hoop(v3(3.4,h.call(3.4,-6.0),-6.0),0.6,0.6,-0.2,1.0); hoop(v3(0.6,h.call(0.6,-8.0),-8.0),0.58,0.1,0.12,1.7)
	sack(v3(5.0,h.call(5.0,-5.0)+2.7,-5.0),0.95,-0.4)
	var skip:=func(x,z): return in_glade(G,x,z) or Vector2(x+1.5,z-2.8).length()<0.8
	var pat:=func(x,z): return Kit.nz(x,60,z,0.09)
	tgrass(h,52000,Rect2(-19,-26,40,31),0.44,func(x,z): return skip.call(x,z) or absf(pat.call(x,z)+0.02)>0.17,-1.0); tgrass(h,52000,Rect2(-19,-26,40,31),0.46,func(x,z): return skip.call(x,z) or pat.call(x,z)<0.12,-1.0,"grass2"); tgrass(h,52000,Rect2(-19,-26,40,31),0.42,func(x,z): return skip.call(x,z) or pat.call(x,z)>-0.16,-1.0,"grass3")
	spots(h,"fl1",150,Rect2(-13,-16,27,21),0.7,skip); spots(h,"fl2",120,Rect2(-13,-16,27,21),0.62,skip)
	tgrass(h,5200,Rect2(-8,4.4,15,3.0),0.62,func(x,z): return absf(x+0.9)<1.9 and z<7.0,-1.0,"grassd")
	man(v3(-1.5,h.call(-1.5,2.8),2.8),-0.12,ngt)
	if ngt:
		var fy:float=h.call(-1.5,2.8); lamp(v3(-0.9,fy+1.0,2.3),Color("#ffdc98"),1.7,5.5,false); halo(v3(-1.02,fy+0.85,2.25),1.8,"#ffe6b0",0.5); lamp(v3(8.8,h.call(8.8,-25)+5.0,-24.0),Color("#7a8cff"),2.4,11.0,false); lamp(v3(4.7,h.call(4.7,3.1)+0.9,3.6),Color("#7a8cff"),1.6,4.0,false)
	if ngt:
		drifter(v3(3.4,h.call(3.4,-15)+7.6,-15.0),1.25,0.3); drifter(v3(-3.4,h.call(-3.4,-26)+11.5,-26.0),1.5,1.0); drifter(v3(13.5,h.call(13.5,-30)+14.0,-30.0),1.7,2.0)
		for i in 7:
			var fz:=3.5+i*0.62; var fx:=-1.5+(0.17 if i%2==0 else -0.17)+i*0.05; quad(v3(fx,h.call(fx,fz)+0.07,fz),Vector2(0.36,0.6),"#6cf4ff",0.95-i*0.1,0,false,v3(-PI/2,0,0)); quad(v3(fx,h.call(fx,fz)+0.1,fz),Vector2(1.0,1.2),"#30b8e0",0.3,0,false,v3(-PI/2,0,0))
		motes(150,AABB(v3(-11,0.3,-20),v3(22,7,25)),0.05,0.17,"#ffd070"); motes(110,AABB(v3(-11,0.2,-20),v3(22,3,25)),0.04,0.13,"#60f0f0")
	Kit.rng.seed=77; var pe:=[]
	for i in 46: pe.append(Transform3D(Basis(v3(R(-1,1),R(-1,1),R(-1,1)).normalized(),R(0,6)).scaled(Vector3.ONE*R(0.1,0.2)),v3(R(-8,8),R(0.6,6.0),R(-12,5))))
	scatter(flat_leaf(),"rib2",pe,0.2,false)
	motes(90,AABB(v3(-10,0.2,-16),v3(20,6,21)),0.03,0.09,MO.fly); mist(9,Rect2(-26,-58,56,40),1.0,17,0.34); shafts(v3(7,9,-24),4,3.0,24,0.15,0.28); look(v3(-0.7,2.55,9.5),v3(0.8,3.75,-9),55); lite(); post("tale.gdshader",{"amt":0.42 if ngt else 0.14,"soft":0.16 if ngt else 0.12,"vig":0.42 if ngt else 0.36,"sat":1.1,"con":1.12,"grain":0.0})
