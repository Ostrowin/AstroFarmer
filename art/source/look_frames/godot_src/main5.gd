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
const NIGHT:={"top":"#020410","mid":"#061026","gl":"#1c4258","haze":"#091628","disc":"#d9cfae","cl":"#0a1830","up":"#121a38","dn":"#04040e","sun":"#4c68a4","tint":"#90a8d8","acc":"#6f86ff","scum":"#f2b640","deep":"#0a0a20","fly":"#ffdc8a"}
# key: [mode, colour, strength, b0, b1]; only tips, undersides and ripples glow, the masses stay dark
const BIO:={"grass":[1,"#38e6e0",1.3,0.24,0.5],"grass2":[1,"#5aa0ff",1.2,0.24,0.5],"grass3":[1,"#46ffd0",1.35,0.24,0.5],"grassd":[1,"#38e6e0",0.9,0.34,0.7],"ground":[2,"#1fb8c8",0.4,0,1],"glade":[2,"#6cecff",0.38,0,1],"rib":[7,"#ffae3c",1.05,-0.66,-1.0],"rib2":[7,"#ffd06a",1.0,-0.66,-1.0],"ribB":[7,"#3ce8d8",1.05,-0.68,-1.0],"ribB2":[7,"#8affea",1.0,-0.68,-1.0],"tip":[9,"#ffc45a",0.7,0,1],"par":[5,"#7a6cff",1.05,1.6,4.0],"curl":[8,"#40f0e0",0.95,1,1],"arch":[6,"#58d8ff",1.1,0,1],"fl1":[4,"#ff5a9a",0.5,0,1],"fl2":[4,"#7a8cff",0.6,0,1]}
var curls:=[]
# at night only the end of each spiral glows, so every curl needs its own height
func curl(p:Vector3,h:float,r:float,yaw:float,k:="curl"):
	if ngt and k=="curl":
		var kk:="curl_%d"%curls.size(); mats[kk]=mats["curl"].duplicate(); mats[kk].set_shader_parameter("b0",h); curls.append(kk); k=kk
	super.curl(p,h,r,yaw,k)
func halo(p:Vector3,s:float,col:String,al:float): super.halo(p,s*(0.8 if ngt else 1.0),col,al*(0.65 if ngt else 1.0))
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
		drift=[]; curls=[]; _setup(); call(f)
		for i in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		cv.get_texture().get_image().save_png(out_dir+"%s.png"%f); print(f," gpu %.1f"%RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		if f=="ME_N" and "loop" in OS.get_cmdline_user_args():
			for i in 60:
				var t:=i/60.0
				for k in BIO: mats[k].set_shader_parameter("tm",t)
				for k in curls: mats[k].set_shader_parameter("tm",t)
				for q in drift: q[0].position=q[1]+v3(0,sin(t*TAU+q[1].x)*0.25,0)
				for w in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im:=cv.get_texture().get_image(); im.resize(1280,720,Image.INTERPOLATE_BILINEAR); im.convert(Image.FORMAT_RGB8); im.save_jpg(out_dir+"loop_%02d.jpg"%i,0.92)
			print("loop done")
		vp.queue_free(); cv.queue_free(); await get_tree().process_frame
	get_tree().quit()
var ngt:=false
var mu:=false
func MU_D(): mu=true; ME("B"); mu=false
func MU_N(): mu=true; ngt=true; ME("B"); ngt=false; mu=false
var fl:=false
func FL_D(): mu=true; fl=true; ME("B"); fl=false; mu=false
func FL_N(): mu=true; fl=true; ngt=true; ME("B"); ngt=false; fl=false; mu=false
func ME_N(): ngt=true; ME("B"); ngt=false
var cr:=0
func CR_D(): cr=1; ME("B"); cr=0
func CR_N(): cr=1; ngt=true; ME("B"); ngt=false; cr=0
func CR_C(): cr=2; ME("B"); cr=0
var awake:=true
func BG_D(): cr=3; awake=true; ME("B"); cr=0
func BG_N(): cr=3; awake=true; ngt=true; ME("B"); ngt=false; cr=0
func BG_S(): cr=3; awake=false; ME("B"); cr=0
func WS_D(): cr=4; awake=true; ME("B"); cr=0
func WS_N(): cr=4; awake=true; ngt=true; ME("B"); ngt=false; cr=0
# flat tapering ribbon along a path
func ribbon_path(pts:Array,w0:float,w1:float,k:String):
	var c:=Kit.smooth(pts,8); var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var n:=c.size()
	for i in n:
		var t:=float(i)/(n-1); var d:Vector3=(c[mini(i+1,n-1)]-c[maxi(i-1,0)]).normalized(); var sd:=d.cross(v3(0.15,0.25,1.0)).normalized().rotated(d,sin(t*4.0)*0.5); var w:=lerpf(w0,w1,t)*(1.0 if t<0.86 else lerpf(1.0,0.06,(t-0.86)/0.14)); var up:=d.cross(sd)*0.07
		v.append(c[i]-sd*w); v.append(c[i]+up); v.append(c[i]+sd*w)
	for i in n-1:
		var a:=i*3; ix.append_array([a,a+3,a+1,a+1,a+3,a+4,a+1,a+4,a+2,a+2,a+4,a+5])
	add(Kit.fin(v,ix),k)
func weep2(p:Vector3):
	var O:=Vector3.ONE; var g:=grp(p); pt("dim","#2c2a60","#0c0a24",{"s":0.3,"rim":0.12,"con":1.1,"grade":0.0}); var pr:=[["e",v3(0,4.1,-0.25),v3(1.85,1.35,1.5),0,0,0]]; add(Kit.blob(pr,0.1),"dim",V,0,O,g)
	for q in [[0.42,3.1],[2.62,2.7],[4.6,2.5]]:
		var a:float=q[0]; var d:=v3(cos(a),0,sin(a)); var f:=d*float(q[1]); add(Kit.tube([v3(0,4.0,-0.2)+d*0.8,d*2.0+v3(0,3.4,0),d*(float(q[1])+0.25)+v3(0,1.6,0),f+v3(0,0.35,0)],0.78,0.55,16,7),"hide",V,0,O,g)
		add(Kit.lathe(sm2([Vector2(1.15,-0.1),Vector2(1.0,0.22),Vector2(0.68,0.62),Vector2(0.52,1.0)]),18,0.14,1.4),"hide",f,a,O,g)
	for q in [[-0.86,0.12,0.36,0.1,0.35],[-0.2,-0.2,0.25,0.075,-0.12],[0.42,0.16,0.42,0.11,-0.3],[1.0,-0.16,0.22,0.07,0.2]]:
		var at:=surf(pr,v3(0,4.05,-0.2),v3(q[0],q[1],1.25)); add(Kit.blob([["e",V,v3(q[2],q[3],0.09),0,0,0]],0.018),"stin",at,atan2(q[0],1.6),O,g,0,q[4]).cast_shadow=0
	pt("cob","#5c74ff","#2c3cd8",{"s":0.8,"rim":0.5,"grade":0.0}); skin2("cob",4,"#4a64ff",0.95 if ngt else 0.4,0,1)
	add(Kit.blob([["e",v3(0,1.25,0),v3(0.6,0.5,0.55),0,0,0],["e",v3(0.05,0.62,0),v3(0.2,0.5,0.2),0,0,0.25]],0.06),"dim",v3(-0.3,1.75,0.25),0,O,g); add(Kit.blob([["e",V,v3(0.4,0.5,0.38),0,0,0],["e",v3(0.05,0.46,0),v3(0.21,0.32,0.21),0,0,0.18]],0.045),"cob",v3(-0.3,1.75,0.25),0,O,g).cast_shadow=0; halo(p+v3(-0.3,1.75,1.2),2.4,"#5a74ff",0.4 if ngt else 0.18)
	var top:=p+v3(0,5.9,-0.2); var x1:=[]; var x2:=[]; var h:=7.6
	for i in 96:
		var a:=i*2.39996; var t:=float(i)/96.0; var fr:=absf(angle_difference(a,PI*0.5)); var q:=h*0.26*sqrt(t); var L:=h*lerpf(0.42,0.62,R(0,1))*lerpf(0.4,1.0,smoothstep(0.45,1.35,fr)); (x2 if i%3==0 else x1).append(Transform3D(Basis(Vector3.UP,PI/2-a+R(-0.25,0.25)).scaled(v3(h*0.8,L,h*0.6)),top+v3(cos(a)*q,h*(0.15-0.12*t),sin(a)*q)))
	scatter(rib(),"rib",x1,0.22); scatter(rib(),"rib2",x2,0.2); add(Kit.lathe(sm2([Vector2(h*0.31,-h*0.02),Vector2(h*0.28,h*0.08),Vector2(h*0.17,h*0.16),Vector2(0.001,h*0.2)]),26,0.1,1.0),"rib",top)
	for q in [[-1.0,[v3(-1.6,6.6,0.4),v3(-3.6,7.7,1.0),v3(-5.2,6.7,2.0),v3(-5.1,4.4,3.0),v3(-4.0,2.6,3.6)],0.62,"rib"],[1.0,[v3(1.8,6.5,0.4),v3(3.9,7.2,0.9),v3(5.5,5.6,1.7),v3(5.3,3.2,2.6),v3(6.3,1.6,3.3)],0.62,"rib2"],[1.0,[v3(1.2,6.8,-0.2),v3(3.0,8.6,0.0),v3(4.8,8.8,0.4),v3(6.2,7.9,0.8)],0.46,"rib"],[-1.0,[v3(-1.9,6.2,0.6),v3(-3.2,5.4,1.8),v3(-3.6,3.6,2.6),v3(-2.6,1.7,3.2),v3(-3.0,0.5,3.8)],0.44,"rib2"]]:
		var w:=[]
		for z in q[1]: w.append(p+z)
		ribbon_path(w,q[2],float(q[2])*0.6,q[3])
# --- big meadow predator, three proposals. Asleep each one passes for a piece of the meadow ---
func gaze(par:Node3D,at:Vector3,yaw:float,k:float,sd:float,lid:String):
	var e:=grp(at,yaw,k,par); var O:=Vector3.ONE
	add(Kit.blob([["e",V,v3(0.17,0.15,0.11),0,0,0]],0.018),"eyk",V,0,O,e); add(Kit.blob([["e",V,v3(0.115,0.115,0.05),0,0,0]],0.013),"stin",v3(-sd*0.02,-0.015,0.073),0,O,e); add(Kit.blob([["e",V,v3(0.034,0.085,0.03),0,0,0]],0.009),"eyk",v3(-sd*0.025,-0.015,0.107),0,O,e)
	add(Kit.blob([["e",V,v3(0.26,0.12,0.18),0,0,0]],0.018),lid,v3(0,0.125,0.01),0,O,e,0,sd*0.4); add(Kit.blob([["e",V,v3(0.21,0.07,0.14),0,0,0]],0.018),lid,v3(0,-0.135,0.0),0,O,e,0,sd*0.08)
func big_mats():
	var N:float=1.0 if ngt else 0.0
	pt("cA","#4aaab8","#1c4870",{"s":0.35,"trans":0.5,"rim":0.8,"con":1.0}); pt("cB","#ffd8a0","#c0806c",{"s":0.5,"trans":0.5,"rim":0.7}); pt("cP","#ff8a7c","#a8305c",{"s":0.5,"trans":0.8,"rim":0.8}); pt("hide","#5a5aa8","#1e2050",{"s":0.3,"rim":0.7,"con":1.1}); pt("hill","#7c74a8","#38325c",{"s":0.22,"con":1.4,"mossy":0.75,"moss":PM.B["grass"][0],"rim":0.6})
	pt("stin","#d8ff4c","#a8f020",{"glow":0.2+0.25*N,"grade":0.0}); pt("eyk","#241848","#120a28",{"rim":0.4,"con":0.3})
	pt("hot","#ffe08a","#ff9a4c",{"s":0.8,"rim":0.4}); pt("hot2","#7a8cff","#3a48d8",{"s":0.8,"rim":0.4})
	for k in ["hot","hot2"]: skin2(k,4,"#ffb040" if k=="hot" else "#6078ff",0.35+0.75*N,0,1)
# 1 Curlmaw: a frond as tall as a tree that bends down and opens
func curlmaw(p:Vector3,yaw:float):
	if not awake: curl(p-v3(0,0.2,0),6.6,0.72,0.35,"curl"); return
	var g:=grp(p,yaw); var O:=Vector3.ONE; var b:=[v3(0,-0.5,0),v3(-1.0,1.7,-0.2),v3(-1.3,3.7,-0.3),v3(-0.4,5.6,-0.2),v3(1.1,6.2,0.0),v3(2.3,5.5,0.1),v3(2.6,4.3,0.2)]
	add(Kit.tube(b,1.05,0.66,22,7),"cA",V,0,O,g); add(Kit.lathe(sm2([Vector2(2.5,-0.5),Vector2(1.7,0.25),Vector2(1.15,1.0),Vector2(0.9,1.7)]),24,0.16,0.7),"cA",v3(-0.15,0,0),0,O,g)
	for q in [[-1.75,2.3,1.75],[-2.2,3.7,1.55],[-1.7,5.2,1.0],[-0.4,6.6,0.35],[1.3,7.1,-0.2]]: add(Kit.blob([["e",V,v3(0.72,0.36,0.3),0,0,0],["e",v3(0.35,0.0,0),v3(0.4,0.42,0.34),0,0,0.2]],0.08),"cP",v3(q[0],q[1],-0.15),0,O,g,0,PI+q[2]-PI*0.5)
	var hd:=grp(v3(2.75,3.7,0.25),-yaw,1.0,g); add(Kit.blob([["e",V,v3(1.15,0.95,1.05),0,0,0],["e",v3(0,0.55,-0.2),v3(0.8,0.7,0.8),0,0,0.3]],0.075),"cA",V,0,O,hd)
	for sd in [-1.0,1.0]: gaze(hd,v3(sd*0.52,0.22,0.86),sd*0.42,2.0,sd,"cA")
	for q in [[0.0,0.95],[2.15,0.75],[-2.15,0.75]]:
		var a:float=q[0]; var j:=grp(v3(sin(a)*0.55,-0.55,cos(a)*0.5),a,1.0,hd); add(Kit.blob([["e",v3(0,-0.25,0.15),v3(0.62,0.5,0.24),0,0,0],["e",v3(0,-0.85,0.5),v3(0.5,0.5,0.2),0,0,0.2],["e",v3(0,-1.25,0.95),v3(0.24,0.3,0.16),0,0,0.2]],0.06),"cP",V,0,O,j)
	add(Kit.blob([["e",V,v3(0.42,0.5,0.42),0,0,0],["e",v3(0.05,-0.4,0.05),v3(0.24,0.32,0.24),0,0,0.15]],0.05),"hot",v3(0,-0.95,0.05),0,O,hd).cast_shadow=0; halo(g.transform*(hd.transform*v3(0,-1.1,0.9)),2.4,"#ffc060",0.3 if ngt else 0.1)
# 2 Weepstalker: wears the ribbon crown, walks on three trunks, looks out of the dark
func weepstalker(p:Vector3):
	if not awake: weeper(p,7.6,0.75,{"lean":0.05,"n":76}); return
	var O:=Vector3.ONE; var g:=grp(p); add(Kit.blob([["e",v3(0,4.3,0),v3(1.75,1.5,1.7),0,0,0],["e",v3(0,3.6,0.7),v3(1.25,1.0,1.0),0,0,0.4]],0.11),"hide",V,0,O,g)
	for q in [[0.35,3.0,0.4],[2.55,2.7,-0.2],[4.6,2.5,0.1]]:
		var a:float=q[0]; var d:=v3(cos(a),0,sin(a)); var f:=d*float(q[1]); add(Kit.tube([v3(0,4.0,0)+d*0.8,d*2.1+v3(0,3.5,0),d*(float(q[1])+0.25)+v3(0,1.6,0),f+v3(0,0.35,0)],0.78,0.52,16,7),"hide",V,0,O,g); add(Kit.blob([["e",V,v3(0.85,0.42,0.85),0,0,0],["e",d*0.75+v3(d.z,0,-d.x)*0.45,v3(0.42,0.3,0.42),0,0,0.2],["e",d*0.75-v3(d.z,0,-d.x)*0.45,v3(0.42,0.3,0.42),0,0,0.2]],0.08),"hide",f+v3(0,0.22,0),0,O,g)
	for sd in [-1.0,1.0]: gaze(g,v3(sd*0.62,4.05,1.62),sd*0.3,2.5,sd,"hide")
	add(Kit.blob([["e",v3(0,1.0,0),v3(0.55,0.5,0.5),0,0,0],["e",v3(0.06,0.45,0),v3(0.2,0.5,0.2),0,0,0.25]],0.06),"hide",v3(-0.35,2.1,0.35),0,O,g); add(Kit.blob([["e",V,v3(0.36,0.46,0.34),0,0,0],["e",v3(0.05,0.42,0),v3(0.2,0.3,0.2),0,0,0.18]],0.045),"hot",v3(-0.35,1.85,0.35),0,O,g).cast_shadow=0; halo(p+v3(-0.35,1.85,1.3),2.2,"#ffc060",0.32 if ngt else 0.1)
	var top:=p+v3(0,6.0,-0.1); var x1:=[]; var x2:=[]; var h:=7.6
	for i in 84:
		var a:=i*2.39996; var t:=float(i)/84.0; var fr:=absf(angle_difference(a,PI*0.5)); if t>0.35 and fr<0.62: continue
		var q:=h*0.26*sqrt(t); var L:=h*lerpf(0.42,0.62,R(0,1))*(0.42 if fr<1.0 else 1.0); (x2 if i%3==0 else x1).append(Transform3D(Basis(Vector3.UP,PI/2-a+R(-0.25,0.25)).scaled(v3(h*0.8,L,h*0.62)),top+v3(cos(a)*q,h*(0.15-0.12*t),sin(a)*q)))
	scatter(rib(),"rib",x1,0.22); scatter(rib(),"rib2",x2,0.2); add(Kit.lathe(sm2([Vector2(h*0.31,-h*0.02),Vector2(h*0.28,h*0.08),Vector2(h*0.17,h*0.16),Vector2(0.001,h*0.2)]),26,0.1,1.0),"rib",top)
	for sd in [-1.0,1.0]:
		var ps:=[p+v3(sd*1.5,5.9,0.2),p+v3(sd*2.7,5.0,1.6),p+v3(sd*3.3,3.2,2.7),p+v3(sd*2.6,1.7+0.5*sd,3.5)]; add(Kit.tube(ps,0.36,0.2,12,6),"rib")
		for k in 3: add(Kit.blob([["e",v3(0,-0.4,0),v3(0.14,0.5,0.1),0,0,0]],0.04),"rib2",ps[3]+v3((k-1)*0.24,-0.1,0),0,O,null,-0.4,(k-1)*0.45-sd*0.5)
# 3 Hillback: the lair itself. A hill with crystals that gets up on two huge hands
func hillback(p:Vector3):
	var O:=Vector3.ONE; var up:=0.0 if awake else -2.3; var g:=grp(p+v3(0,up,0),-0.12); var pr:=[["e",v3(0,2.6,-0.6),v3(3.9,2.7,3.2),0,0,0],["e",v3(-1.5,3.5,-0.9),v3(2.0,2.1,2.0),0,0,0.8]]
	if awake: pr.append_array([["e",v3(0.35,2.5,2.0),v3(2.1,1.35,1.25),0,0,0.5],["e",v3(0.35,1.35,1.9),v3(1.9,0.75,1.1),0,0,0.25],["E",v3(0.35,1.75,3.3),v3(1.55,0.3,0.9),0,0,0.12]])
	add(Kit.blob(pr,0.16,0.09,0.7),"hill",V,0,O,g)
	for q in [[-1.7,5.3,-0.6,1.9,-0.25],[-0.7,5.0,-1.2,1.4,0.35],[-2.7,4.7,-0.3,1.3,-0.6],[1.7,4.7,-0.9,1.2,0.4]]: add(Kit.lathe([Vector2(q[3]*0.17,-0.6),Vector2(q[3]*0.26,q[3]*0.6),Vector2(0.001,q[3])],6),"cry",v3(q[0],q[1],q[2]),q[0],O,g,0.1,-q[4])
	halo(p+v3(-1.8,6.0+up,0.3),3.2,MO.acc,0.35 if ngt else 0.14)
	if not awake: return
	add(Kit.blob([["e",V,v3(1.5,0.4,0.6),0,0,0]],0.07),"eyk",v3(0.35,1.72,2.15),0,O,g)
	for i in 5: add(Kit.blob([["e",V,v3(0.2,0.3,0.18),0,0,0]],0.045),"cB",v3(-0.6+0.48*i,1.46+0.05*sin(i*2.1),2.72+0.1*sin(i*1.6)),0,O,g)
	for sd in [-1.0,1.0]:
		gaze(g,v3(0.35+sd*0.85,2.75,2.92),sd*0.34,2.5,sd,"hill")
		var a:=[v3(sd*2.9,2.9,0.6),v3(sd*4.2,3.1,1.5),v3(sd*4.5,1.7,2.6),v3(sd*3.9,0.75,3.3)]; add(Kit.tube(a,1.0,0.85,18,7),"hill",V,0,O,g)
		var hp:=[["e",V,v3(1.15,0.62,0.95),0,0,0]]
		for k in 3: hp.append(["e",v3((k-1)*0.72,-0.12,0.85-0.12*absf(k-1)),v3(0.38,0.36,0.62),0,0,0.2])
		add(Kit.blob(hp,0.09),"hill",v3(sd*3.8,0.55,3.5),0,O,g)
	add(Kit.blob([["e",V,v3(0.3,0.42,0.26),0,0,0],["e",v3(0.1,-0.25,0),v3(0.36,0.24,0.26),0,0,0.12]],0.045),"hot2",v3(0.35,3.45,2.78),0,O,g).cast_shadow=0; halo(p+v3(0.3,3.5,3.6),1.8,"#7a8cff",0.35 if ngt else 0.12)
func bigs(h:Callable):
	big_mats()
	if cr==4: weep2(v3(1.2,h.call(1.2,-5),-5.0)); return
	curlmaw(v3(-11.4,h.call(-11.4,-5.5),-5.5),-0.42); weepstalker(v3(0.4,h.call(0.4,-6),-6.0)); hillback(v3(11.2,h.call(11.2,-7),-7.0))# --- Starfall crater: black glass bowl inside a raised broken rim, first robot piece in the middle ---
const CC:=Vector2(1.5,-19.0)
func cr_edge(a:float)->float: return 1.0+0.13*sin(a*3.0+0.8)+0.08*sin(a*7.0+2.0)
func cr_open(a:float)->float: return exp(-pow(angle_difference(a,PI*0.5+0.16)/0.36,2.0))
func cr_d(x:float,z:float)->float:
	var q:=Vector2(x,z)-CC; return q.length()/cr_edge(q.angle())
func cr_h(x:float,z:float)->float:
	var q:=Vector2(x,z)-CC; var d:=cr_d(x,z); var a:=q.angle()
	return (2.5+0.6*sin(a*5.0+1.0)+2.0*pow(maxf(-sin(a+0.25),0.0),1.5))*exp(-pow((d-12.5)/(2.1 if d<12.5 else 3.6),2.0))*(1.0-0.96*cr_open(a))
func skin2(k:String,bm:int,col:String,ba:float,b0:float,b1:float):
	var m:ShaderMaterial=mats[k]; m.shader=load("paint_bio.gdshader"); m.set_shader_parameter("bm",bm); m.set_shader_parameter("bio",Color(col)); m.set_shader_parameter("ba",ba); m.set_shader_parameter("b0",b0); m.set_shader_parameter("b1",b1)
func crater(h:Callable):
	var O:=Vector3.ONE; var N:float=1.0 if ngt else 0.0
	pt("glass","#3c2c68","#0c0620",{"s":0.12,"con":1.6,"rim":0.16,"grade":0.0,"f0":45.0}); pt("slab","#54408c","#160c34",{"s":0.25,"con":1.4,"rim":0.45,"grade":0.0,"f0":45.0}); pt("vein","#ff8ae8","#ff8ae8",{"glow":0.35+0.35*N,"grade":0.0}); pt("vgrass","#b464ff","#4a1c90",{"trans":0.9,"base":0.0,"rim":0.3,"grade":0.0}); pt("vgrass2","#e070f0","#6a2098",{"trans":0.9,"base":0.0,"rim":0.3,"grade":0.0})
	pt("rob","#a8cbb8","#3c5f6c",{"s":0.35,"con":1.1,"rim":0.9,"grade":0.0}); pt("rob2","#4a4468","#1c1838",{"s":0.5,"rim":0.8,"grade":0.0}); pt("burn","#5c4c60","#241a38",{"s":0.4,"con":1.3,"grade":0.0}); pt("lens","#a8fff0","#a8fff0",{"glow":0.3+0.4*N,"grade":0.0}); pt("rust","#f08a4c","#a04438",{"s":0.6,"grade":0.0})
	for k in ["vgrass","vgrass2"]: skin2(k,12,"#d060ff" if k=="vgrass" else "#ff70e0",0.35+0.75*N,0.02,0.42)
	# glass floor with a thrown, star-like edge
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var A:=320; var M:=40
	for j in M+1:
		for i in A:
			var a:=TAU*i/A; var spike:=pow(absf(sin(a*5.5+0.6)),5.0)*3.4+pow(absf(sin(a*8.0+2.1)),7.0)*2.0
			for w in [[0.42,9.0,0.10],[0.78,6.0,0.07],[2.42,10.0,0.11],[2.05,5.0,0.06],[3.05,8.0,0.09],[-0.15,8.0,0.08]]: spike+=float(w[1])*exp(-pow(angle_difference(a,w[0])/float(w[2]),2.0))
			var q:float=(14.0+spike)*cr_edge(a)*j/M; var x:=CC.x+cos(a)*q; var z:=CC.y+sin(a)*q; v.append(v3(x,h.call(x,z)+0.26-0.24*pow(float(j)/M,8.0),z))
	for j in M:
		for i in A: var i2:=(i+1)%A; ix.append_array([j*A+i,j*A+i2,(j+1)*A+i,j*A+i2,(j+1)*A+i2,(j+1)*A+i])
	add(Kit.fin(v,ix),"glass").cast_shadow=0
	# few thick slabs pushed up and outward
	for q in [[3.55,12.6,6.8,1.75],[3.86,13.6,4.2,1.25],[3.3,13.4,3.0,1.0],[5.45,12.7,4.8,1.45],[5.72,13.6,3.0,1.0],[2.62,12.4,2.6,0.95],[2.4,13.2,1.7,0.75],[0.62,12.2,2.0,0.8]]:
		var a:float=q[0]; var d:=v3(cos(a),0,sin(a)); var p:=v3(CC.x,0,CC.y)+d*float(q[1])*cr_edge(a); p.y=h.call(p.x,p.z)-0.5; var l:float=q[2]; var w:float=q[3]
		var me:=Kit.blob([["b",v3(0,l*0.36,0),v3(w,l*0.5,w*0.5),0.22,0,0],["b",v3(w*0.55,l*0.2,0.1),v3(w*0.6,l*0.3,w*0.45),0.2,0,0.12],["B",v3(-w*0.9,l*0.95,0),v3(w*0.7,l*0.32,w),0.1,0,0.15]],0.13,0.07,0.8)
		add(me,"slab",p,-a+PI*0.5,O,null,0.72+0.14*sin(a*9.0),0.2*sin(a*13.0))
	# glowing cracks: thick at the middle, dying before the rim
	pt("vein1","#ffa0ee","#ffa0ee",{"glow":0.3+0.25*N,"grade":0.0}); pt("vein2","#c45cd8","#c45cd8",{"glow":0.12+0.1*N,"grade":0.0}); pt("vein3","#5c2c90","#5c2c90",{"glow":0.02,"grade":0.0})
	for q in [[0.35,8.5,0.0],[1.35,9.0,0.0],[2.5,8.0,0.0],[3.5,9.0,0.0],[4.5,7.5,0.0],[5.4,8.5,0.0],[0.62,8.0,0.42],[1.02,8.5,0.5],[2.85,8.5,0.45],[3.15,9.5,0.55],[5.02,8.5,0.5],[5.8,9.0,0.6]]:
		var ps:=[]
		for i in 13:
			var t:=lerpf(float(q[2]),1.0,i/12.0); var e:float=lerpf(1.6,q[1],t); var base:float=q[0]; var near0:=base
			if float(q[2])>0.0: near0=[0.35,1.35,2.5,3.5,4.5,5.4].reduce(func(m,c): return c if absf(angle_difference(base,c))<absf(angle_difference(base,m)) else m)
			var b:=lerp_angle(near0,base,(t-float(q[2]))/(1.0-float(q[2])))+0.13*sin(t*9.0+base*4.0)*t; var x:=CC.x+cos(b)*e; var z:=CC.y+sin(b)*e; ps.append(v3(x,h.call(x,z)+0.21,z))
		var r0:float=0.17 if float(q[2])==0.0 else 0.09
		for k in 3: var part:=ps.slice(k*4,k*4+5); add(Kit.tube(part,r0*[1.0,0.66,0.36][k],r0*[0.66,0.36,0.05][k],8,4),"vein%d"%((k+1) if float(q[2])==0.0 else mini(k+2,3))).cast_shadow=0
	halo(v3(CC.x-1.0,1.0,CC.y+2.5),5.0,"#e070ff",0.2+0.16*N)
	# mutated grass in big clumps, some seeds jumped over the rim
	var pat:=func(x,z): return Kit.nz(x,33,z,0.16)
	for k in 2: tgrass(h,60000,Rect2(CC.x-21,CC.y-21,42,42),0.85-0.15*k,func(x,z): var d:=cr_d(x,z); var e:float=pat.call(x,z)*(1.0 if k==0 else -1.0); return d<3.6 or d>18.5 or (d<10.8 and e<0.1) or (d>=10.8 and d<14.5) or (d>=14.5 and (e<0.1 or cr_open((Vector2(x,z)-CC).angle())<0.55 or d>16.8)),-1.0,["vgrass","vgrass2"][k])
	# robot hand: fell from the sky, still has one light
	var g:=grp(v3(CC.x-3.6,h.call(CC.x,CC.y)+0.75,CC.y+0.3),0.32,1.38); g.rotation=v3(-0.3,0.25,-0.88)
	add(Kit.blob([["b",v3(0,1.05,0),v3(0.82,1.2,0.72),0.32,0,0],["B",v3(-0.75,-0.25,0.2),v3(0.4,0.55,0.9),0.08,0,0.1],["B",v3(0.5,-0.2,-0.3),v3(0.35,0.35,0.9),0.08,0,0.1]],0.08),"rob",V,0,O,g); add(Kit.blob([["b",v3(0,0.35,0),v3(0.66,0.35,0.56),0.2,0,0]],0.07),"burn",V,0,O,g); add(Kit.lathe([Vector2(0.98,1.95),Vector2(1.08,2.05),Vector2(1.08,2.35),Vector2(0.98,2.45)],20),"rob2",V,0,O,g)
	for q in [[-0.35,0.25,-0.5,"rust"],[0.1,-0.25,-0.1,"rob2"],[0.38,0.2,0.45,"rust"]]: var c0:=v3(q[0],0.4,q[1]); add(Kit.tube([c0,c0+v3(-0.1,-0.75,0.1),c0+v3(-0.55+float(q[2])*0.4,-1.25,0.35),c0+v3(-0.95,-1.15+float(q[2])*0.5,0.7)],0.17,0.12,10,5),q[3],V,0,O,g)
	add(Kit.blob([["b",v3(0,3.6,0),v3(1.42,1.25,0.62),0.4,0,0],["e",v3(0,3.55,0.75),v3(0.95,0.85,0.45),0,0,0.15],["E",v3(0,3.6,1.25),v3(0.62,0.62,0.4),0,0,0.08]],0.09),"rob",V,0,O,g)
	add(Kit.blob([["e",V,v3(0.55,0.55,0.2),0,0,0]],0.05),"lens",v3(0,3.6,0.93),0,O,g).cast_shadow=0
	for q in [[-1.06,0.95,0.14,0.55],[-0.36,1.12,0.04,0.42],[0.36,1.1,-0.04,0.6],[1.06,0.95,-0.12,0.35]]:
		var f:=grp(v3(q[0],4.85,0),0,1.0,g); f.rotation=v3(q[3],0,q[2]); var l:float=q[1]; add(Kit.blob([["e",V,v3(0.31,0.28,0.38),0,0,0]],0.06),"rob2",V,0,O,f)
		if q[0]>1.0:
			add(Kit.blob([["b",v3(0,0.4,0),v3(0.33,0.38,0.38),0.16,0,0],["B",v3(0.2,0.85,0.1),v3(0.25,0.3,0.5),0.05,0,0.08]],0.06),"burn",V,0,O,f); add(Kit.tube([v3(0,0.5,0),v3(-0.05,0.95,0.1),v3(0.2,1.25,0.3)],0.1,0.07,8,5),"rust",V,0,O,f); continue
		add(Kit.blob([["b",v3(0,0.62*l,0),v3(0.33,0.52*l,0.38),0.18,0,0]],0.07),"rob",V,0,O,f)
		var f2:=grp(v3(0,1.25*l,0),0,1.0,f); f2.rotation.x=0.95; add(Kit.blob([["e",V,v3(0.29,0.26,0.35),0,0,0]],0.06),"rob2",V,0,O,f2); add(Kit.blob([["b",v3(0,0.6*l,0),v3(0.3,0.5*l,0.35),0.17,0,0]],0.07),"rob",V,0,O,f2)
	var th:=grp(v3(1.45,3.0,0.15),0,1.0,g); th.rotation=v3(0.5,0,-0.6); add(Kit.blob([["e",V,v3(0.42,0.36,0.42),0,0,0]],0.07),"rob2",V,0,O,th); add(Kit.blob([["b",v3(0,0.8,0),v3(0.4,0.65,0.4),0.2,0,0]],0.07),"rob",V,0,O,th)
	add(Kit.blob([["e",v3(0,-0.1,0),v3(3.4,1.35,2.3),0,0,0],["e",v3(2.3,0.1,-0.3),v3(2.1,1.7,1.7),0,0,0.6],["e",v3(-1.9,-0.2,0.6),v3(1.6,0.8,1.3),0,0,0.5]],0.16,0.1,0.8),"glass",v3(CC.x+1.4,h.call(CC.x,CC.y)-0.1,CC.y-0.6),0.2)
	var lp:Vector3=g.transform*v3(0,3.6,1.5); halo(lp,2.6,"#90fff0",0.25+0.3*N); if ngt: lamp(lp,Color("#80f0e0"),0.8,7.0,false); lamp(v3(CC.x,1.6,CC.y+3.5),Color("#c060ff"),1.3,12.0,false)
	# glassy rubble and slow smoke
	for q in [[-4.4,-14.0,0.8],[6.2,-13.4,0.6],[4.6,-24.5,1.0],[-3.6,-23.6,0.7]]: add(Kit.blob([["b",V,v3(1,0.7,0.8)*float(q[2]),0.2*float(q[2]),0,0],["B",v3(0.8,0.6,0)*float(q[2]),V+O*0.55*float(q[2]),0.05,0,0.1]],0.09),"slab",v3(q[0],h.call(q[0],q[1])+0.3,q[1]),q[0],O,null,0.3,0.2)
	for i in 9: quad(v3(CC.x+R(-7,7),R(1.5,7.0),CC.y+R(-5,6)),Vector2(5,5)*R(0.7,1.3),"#b48ad8" if not ngt else "#5a3a9c",0.16,0)
	motes(70,AABB(v3(CC.x-10,0.3,CC.y-9),v3(20,8,20)),0.05,0.14,"#ff9cf0")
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
		var eg:=[]
		for i in 7: eg.append(Vector2(r*1.13+cos(TAU*i/6.0)*r*0.035,r*0.17+sin(TAU*i/6.0)*r*0.035))
		add(Kit.lathe(eg,36),"nring",V,0,Vector3.ONE,g,PI/2).cast_shadow=0; quad(p+v3(0,r*1.15,0.3),Vector2(r*1.9,r*1.9),"#8aa4ff",0.6,0)
	for i in 9:
		var a:=TAU*i/9.0+rot; add(Kit.blob([["e",V,v3(0.17,0.11,0.25)*r,0,0,0]],r*0.06),"rib2",v3(cos(a)*r*1.13,sin(a)*r*1.13,0),0,Vector3.ONE,g,0,a+PI/2)
	for i in 3:
		var a:=TAU*i/3.0+rot; add(Kit.tube([V,v3(cos(a+0.3)*r*0.5,sin(a+0.3)*r*0.5,0),v3(cos(a)*r*0.92,sin(a)*r*0.92,0)],r*0.13,r*0.08,9,5),"body",V,0,Vector3.ONE,g)
	add(Kit.blob([["e",V,v3(0.42,0.4,0.36)*r,0,0,0]],r*0.07),"body",V,0,Vector3.ONE,g); add(Kit.blob([["e",V,v3(0.17,0.17,0.12)*r,0,0,0]],r*0.04),"acc",v3(0.05*r,0.05*r,r*0.33),0,Vector3.ONE,g).cast_shadow=0
# --- three soft Munchers, no wheels. Each has one small bright organ as its soft spot.
# 1 the pouch: a squat sack on three stubby legs, it lowers its open top over a bush
func munch1(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE
	add(Kit.blob([["e",v3(0,0.46,0),v3(0.44,0.34,0.42),0,0,0],["c",v3(0.26,0.32,0.18),v3(0.36,0.08,0.26),0.15,0.13,0.16],["c",v3(-0.26,0.32,0.18),v3(-0.36,0.08,0.26),0.15,0.13,0.16],["c",v3(0,0.32,-0.28),v3(0,0.08,-0.4),0.15,0.13,0.16],["e",v3(0,0.78,0),v3(0.3,0.16,0.3),0,0,0.2]],0.05,0.02,3.0),"mA",V,0,O,g)
	for i in 5:
		var a:=TAU*i/5.0+0.35; var d:=v3(cos(a),0,sin(a)); add(Kit.tube([d*0.2+v3(0,0.8,0),d*0.34+v3(0,0.98,0),d*0.52+v3(0,1.06,0),d*0.64+v3(0,0.98,0)],0.13,0.06,12,5),"mB",V,0,O,g)
	add(Kit.blob([["e",V,v3(0.2,0.11,0.2),0,0,0]],0.035),"acc",v3(0,0.93,0),0,O,g).cast_shadow=0; halo(p+v3(0,0.98*s,0.15),1.1*s,MO.acc,0.5)
# 2 the mop: a mound of fat hanging strands gliding on its fringe, one lamp-eye on a stalk
func munch2(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; add(Kit.lathe(sm2([Vector2(0.36,0.06),Vector2(0.4,0.3),Vector2(0.3,0.62),Vector2(0.001,0.76)]),22,0.05),"mC",V,0,O,g)
	for i in 44:
		var a:=i*2.39996; var t:=float(i)/44.0; var q:=0.05+0.3*sqrt(t); var d:=v3(cos(a),0,sin(a)); var y:=0.8-0.42*t*t; var e:=0.5+0.1*sin(i*1.7); add(Kit.tube([d*q*0.6+v3(0,y,0),d*(q+0.12)+v3(0,y-0.06,0),d*(e-0.04)+v3(0,y*0.45,0),d*e+v3(0,0.03+0.05*(i%3),0)],0.075,0.035,8,4),"mC" if i%3 else "mD",V,0,O,g)
	add(Kit.tube([v3(0,0.72,0),v3(0.05,0.95,0.04),v3(0.0,1.14,0.16)],0.1,0.075,12,5),"mD",V,0,O,g); add(Kit.blob([["e",V,v3(0.17,0.15,0.17),0,0,0]],0.035),"mD",v3(0,1.2,0.2),0,O,g); add(Kit.blob([["e",V,v3(0.1,0.1,0.07),0,0,0]],0.025),"acc",v3(0,1.18,0.34),0,O,g).cast_shadow=0; halo(p+v3(0,1.18,0.34).rotated(Vector3.UP,yaw)*s,0.9*s,MO.acc,0.5)
# 3 the bridge: a soft arch with a mouth-foot at each end, it tumbles end over end
func munch3(p:Vector3,s:float,yaw:float,lift:=0.0):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; g.rotation.z=lift; var pp:=[v3(-0.5,0.1,0),v3(-0.47,0.42,0.02),v3(-0.27,0.74,0.0),v3(0.02,0.86,-0.02),v3(0.3,0.72,0.0),v3(0.47,0.4,0.02),v3(0.5,0.1,0)]
	add(Kit.tube(pp,0.17,0.17,22,7,0.35),"mE",V,0,O,g)
	for sd in [-0.5,0.5]:
		add(Kit.lathe(sm2([Vector2(0.001,0.02),Vector2(0.22,0.03),Vector2(0.27,0.1),Vector2(0.2,0.24),Vector2(0.15,0.34)]),24,0.06),"mE",v3(sd,0,0),0,O,g)
		for i in 7:
			var a:=TAU*i/7.0; var d:=v3(cos(a),0,sin(a)); add(Kit.tube([v3(sd,0.13,0)+d*0.2,v3(sd,0.11,0)+d*0.31,v3(sd,0.03,0)+d*0.37],0.065,0.04,9,4),"mF",V,0,O,g)
	var q:=Kit.smooth(pp,4)
	for i in range(4,q.size()-4,2):
		var t:=float(i)/(q.size()-1); var n:=v3(q[i].x,(q[i].y-0.3)*1.1,0).normalized(); var k:=0.05+0.055*sin(t*PI); add(Kit.blob([["e",V,v3(k,k*1.3,k),0,0,0]],0.028),"mF",q[i]+n*(0.19+0.05*sin(t*PI)),0,O,g,0,-atan2(n.x,n.y))
	add(Kit.tube([v3(0,0.72,0),v3(0.02,0.56,0.03),v3(0,0.48,0.04)],0.07,0.05,10,4),"mE",V,0,O,g); add(Kit.blob([["e",V,v3(0.12,0.14,0.12),0,0,0]],0.03),"acc",v3(0,0.42,0.05),0,O,g).cast_shadow=0; halo(p+v3(0,0.42,0.1)*s,1.0*s,MO.acc,0.55)
# Plump sleepy burrower: fat body, stubby fins, screw tail, closed eyes, one bright organ on the brow.
# b: spine [pos, radius] from head to tail root; td: tail direction; o: body/belly/trim materials and extras
func burrower(p:Vector3,s:float,yaw:float,b:Array,td:Vector3,o:={}):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; var kb:String=o.get("body","mE"); var kl:String=o.get("belly","mA"); var kt:String=o.get("trim","mB")
	var pr:=[]; var be:=[]
	for i in b.size():
		var c:Vector3=b[i][0]; var q:float=b[i][1]; pr.append(["e",c,v3(q*1.04,q*0.94,q*1.04),0,0,0.14])
		if i<b.size()-1: var c2:Vector3=b[i+1][0]; var q2:float=b[i+1][1]; pr.append(["c",c,c2,q*0.93,q2*0.93,0.1])
	var st:int=o.get("st",-1)
	if st>=0:
		var h0:Vector3=b[0][0]; var r0:float=b[0][1]; pr.append(["e",h0+v3(0,-0.2,0.55)*r0,v3(0.64,0.5,0.62)*r0,0,0,0.1])
		if st==1:
			pr.append(["e",h0+v3(-0.6,-0.3,0.66)*r0,Vector3.ONE*r0*0.45,0,0,0.06]); pr.append(["e",h0+v3(0.62,-0.3,0.62)*r0,Vector3.ONE*r0*0.33,0,0,0.07])
		if st==0:
			for sd in [-1.0,1.0]: pr.append(["e",h0+eye_n(sd)*r0*0.86,Vector3.ONE*0.076,0,0,0.05])
	add(Kit.blob(pr,0.026 if st>=0 else 0.032,0.0 if st>=0 else 0.012,3.0),kb,V,0,O,g)
	# soft belly rolls showing under the flanks
	for i in range(1,b.size()*2-2):
		var j:=i/2; var c:Vector3=b[j][0]; var q:float=b[j][1]
		if i%2==1: c=c.lerp(b[j+1][0],0.5); q=lerpf(q,b[j+1][1],0.5)
		be.append(["e",c+v3(0,-q*0.42,0),v3(q*1.0,q*0.5,0.115),0,0,0.015])
	add(Kit.blob(be,0.03),kl,V,0,O,g)
	# screw tail
	var e:Vector3=b[-1][0]; var er:float=b[-1][1]; var d:=td.normalized(); var L:float=o.get("tail",0.5); var ax:=d.cross(Vector3.RIGHT).normalized(); var ay:=d.cross(ax); var hx:=[]
	if st>=0: coil(g,e,er,st,kt)
	else: add(Kit.tube([e-d*0.05,e+d*L*0.5,e+d*L],er*0.92,0.02,18,6),kt,V,0,O,g)
	for i in (0 if st>=0 else 34):
		var t:=i/33.0; var a:=t*TAU*3.4; var rr:=lerpf(er*0.98,0.02,t); hx.append(e+d*L*t*0.96+(ax*cos(a)+ay*sin(a))*rr)
	if st<0: add(Kit.tube(hx,0.05,0.016,9,2),kl,V,0,O,g)
	# face: broad munching muzzle, sleepy lids
	var H:Vector3=b[0][0]; var R0:float=b[0][1]; 
	if st>=0: soft_face(g,H,R0,st,kb,kl,pr)
	else: face(g,H,R0,int(o.get("face",0)),kb,kl,kt)
	if st>=0: knob(g,H,R0,pr)
	else: add(Kit.blob([["e",V,v3(0.07,0.07,0.07) if st>=0 else v3(0.085,0.075,0.06),0,0,0]],0.02),"acc",H+v3(0,R0*0.72,R0*0.6),0,O,g).cast_shadow=0; halo(p+(H+v3(0,R0*0.72,R0*0.85)).rotated(Vector3.UP,yaw)*s,0.75*s,MO.acc,0.5 if st<0 or ngt else 0.25)
	# tiny fins, far too small to fly
	var fi:int=o.get("fin_at",1); var fc:Vector3=b[fi][0]; var fr:float=b[fi][1]; var fs:float=o.get("fin",1.0)
	for sd in [-1.0,1.0]:
		for i in 3: var f0:=fc+v3(sd*fr*0.62,fr*0.66,0.02); add(Kit.tube([f0,f0+v3(sd*0.12,0.1+0.05*i,-0.03-0.07*i)*fs,f0+v3(sd*0.24,0.13+0.1*i,-0.08-0.12*i)*fs],0.055*fs,0.04*fs,9,5),kt,V,0,O,g)
	# painted bands: raised soft pads along the back
	for i in range(1,b.size()):
		if o.get("pads",true): var c:Vector3=b[i][0]; var q:float=b[i][1]; add(Kit.blob([["e",V,v3(q*0.42,0.035,0.1),0,0,0]],0.022),kl,c+v3(0,q*0.93,0),0,O,g)
func skin(k:String,col:String,ba:float,b0:float,b1:float):
	var m:ShaderMaterial=mats[k]; m.shader=load("paint_bio.gdshader"); m.set_shader_parameter("bm",11); m.set_shader_parameter("bio",Color(col)); m.set_shader_parameter("ba",ba); m.set_shader_parameter("b0",b0); m.set_shader_parameter("b1",b1)
func fball(g:Node3D,c:Vector3,q:Vector3,k:String,cell:=0.018): add(Kit.blob([["e",V,q,0,0,0]],cell),k,c,0,Vector3.ONE,g)
# faces built from volumes, no drawn lines. 0 drowsy: heavy lids; 1 asleep and chewing; 2 three small eyes and a lobed mouth
func face(g:Node3D,H:Vector3,R0:float,f:int,kb:String,kl:String,kt:String):
	var O:=Vector3.ONE
	if f==2:
		for q in [[-0.56,0.30,0.80,0.062],[0.0,0.42,0.93,0.07],[0.56,0.30,0.80,0.062]]:
			var c:=H+v3(q[0],q[1],q[2])*R0; var e:float=q[3]; var n:=v3(q[0],q[1],q[2]).normalized(); fball(g,c,Vector3.ONE*e*1.35,kl); fball(g,c+n*e*0.62,Vector3.ONE*e,"eyk",0.014); fball(g,c+n*e*1.45+v3(-0.018,0.024,0.0),Vector3.ONE*0.015,"glint",0.007); add(Kit.blob([["e",V,v3(e*1.5,e*0.7,e*1.35),0,0,0]],0.018),kb,c+n*e*0.35+v3(0,e*0.95,0),0,O,g)
		fball(g,H+v3(0,-0.3,0.95)*R0,Vector3.ONE*R0*0.27,"dk")
		for q in [[-0.29,-0.13,0.93,0.33,0.27],[0.29,-0.13,0.93,0.33,0.27],[0.0,-0.55,0.86,0.36,0.22]]: fball(g,H+v3(q[0],q[1],q[2])*R0,v3(q[3],q[4],0.34)*R0,kl,0.022)
		for sd in [-1.0,1.0]: var bb:=H+v3(sd*0.62,-0.42,0.74)*R0; add(Kit.tube([bb,bb+v3(sd*0.09,-0.05,0.03),bb+v3(sd*0.15,-0.04,0.06)],0.045,0.034,10,5),kt,V,0,O,g)
		return
	for sd in [-1.0,1.0]:
		var ec:=H+v3(sd*0.55,0.27,0.80)*R0
		if f==0:
			var n:=v3(sd*0.42,0.05,0.9).normalized(); fball(g,ec,Vector3.ONE*0.092,"eyk"); fball(g,ec+n*0.034,Vector3.ONE*0.068,"iris",0.014); fball(g,ec+n*0.068,Vector3.ONE*0.042,"eyk",0.011); fball(g,ec+n*0.098+v3(-0.02,-0.004,0),Vector3.ONE*0.013,"glint",0.006)
			fball(g,ec+v3(0,0.058,0.004),v3(0.118,0.078,0.112),kb); fball(g,ec+v3(0,-0.088,-0.012),v3(0.1,0.03,0.095),kl)
		else:
			fball(g,ec,v3(0.108,0.092,0.098),kb); var ea:=[]
			for i in 9: var u:=i/4.0-1.0; ea.append(ec+v3(u*0.096,-0.012-0.036*(1.0-u*u),0.096*sqrt(1.0-u*u*0.72)))
			add(Kit.tube(ea,0.011,0.011,7,2),"dk",V,0,O,g); fball(g,ec+v3(0,-0.082,0.012),v3(0.09,0.028,0.088),kl)
	add(Kit.blob([["e",v3(0,-0.16,0.78)*R0,v3(0.70,0.34,0.42)*R0,0,0,0]],0.025),kl,H,0,O,g)
	if f==0:
		var mo:=[]
		for i in 9: var u:=i/4.0-1.0; mo.append(H+v3(u*0.5,-0.47+0.13*u*u,1.10-0.2*u*u)*R0)
		add(Kit.tube(mo,0.026,0.026,9,2,0.25),"dk",V,0,O,g); fball(g,H+v3(0,-0.61,0.80)*R0,v3(0.50,0.17,0.33)*R0,kl,0.022)
	else:
		var ri:=[]
		for i in 17: var a:=TAU*i/16.0; ri.append(H+v3(cos(a)*0.24,-0.42+sin(a)*0.19,1.06+sin(a)*0.07)*R0)
		add(Kit.tube(ri,0.036,0.036,10,2),kl,V,0,O,g); fball(g,H+v3(0,-0.42,1.0)*R0,v3(0.25,0.2,0.12)*R0,"dk",0.014); fball(g,H+v3(0,-0.62,0.72)*R0,v3(0.5,0.22,0.32)*R0,kl,0.022)
func eye_n(sd:float)->Vector3: return v3(sd*0.52,0.2,0.83).normalized()
# one sculpted head, three moods. 0 asleep, 1 eating with heavy lids, 2 startled
func surf(pr:Array,o:Vector3,d:Vector3)->Vector3:
	var u:=d.normalized(); var t:=0.0
	for i in 200:
		var q:=Kit.sdf(pr,o+u*t)
		if q>=-0.0004: break
		t+=maxf(-q*0.8,0.0012)
	return o+u*t
func soft_face(g:Node3D,H:Vector3,R0:float,st:int,kb:String,kl:String,pr:Array):
	var O:=Vector3.ONE
	for sd in [-1.0,1.0]:
		var n:=eye_n(sd); var ya:=atan2(n.x,n.z); var tx:=v3(cos(ya),0,-sin(ya))
		if st==0:
			var ar:=[]
			for i in 11: var u:=i/5.0-1.0; var d:=(n+tx*u*0.27+v3(0,-0.02-0.13*(1.0-u*u),0)).normalized(); ar.append(surf(pr,H,d)+d*0.004)
			add(Kit.tube(ar,0.006,0.006,8,3,1.6),"dk",V,0,O,g)
		else:
			var q:=v3(0.078,0.1,0.054) if st==1 else v3(0.084,0.108,0.056); var sp:=surf(pr,H,n); var c:=sp-n*0.016
			add(Kit.blob([["e",V,q,0,0,0]],0.014),"eyk",c,ya,O,g)
			if st==1: add(Kit.blob([["e",V,q*1.07,0,0,0],["e",v3(0,0.004,-0.028),v3(q.x*1.28,q.y*1.22,q.z*0.95),0,0,0.03],["B",v3(0,-0.5+q.y*0.46,0),Vector3.ONE*0.5,0.0,0,0.012]],0.009),kb,c,ya,O,g)
			fball(g,c+n*q.z*0.93-tx*0.02+v3(0,0.016 if st==1 else 0.038,0),Vector3.ONE*(0.014 if st==1 else 0.019),"glint",0.006); fball(g,c+n*q.z*0.95+tx*0.02+v3(0,-0.036,0),Vector3.ONE*0.008,"glint",0.004)
			print("eye st%d out %.3f"%[st,Kit.sdf(pr,c+n*q.z)])
	var md:=func(x:float,y:float)->Vector3: return v3(x,y,1.0).normalized()
	if st==0:
		var mo:=[]
		for i in 11: var u:=i/5.0-1.0; var d:Vector3=md.call(u*0.26,-0.36+0.08*u*u); mo.append(surf(pr,H,d)+d*0.003)
		add(Kit.tube(mo,0.005,0.005,8,3,1.6),"dk",V,0,O,g)
	elif st==1:
		var mo:=[]
		for i in 11: var u:=i/5.0-1.0; var d:Vector3=md.call(u*0.24,-0.4+0.1*u*u); mo.append(surf(pr,H,d)+d*0.004)
		add(Kit.tube(mo,0.007,0.007,8,3,1.6),"dk",V,0,O,g)
		var lf:Vector3=md.call(0.17,-0.35)
		for i in 2: add(Kit.leaf(0.3-0.07*i,0.1,0.6),"grass3",surf(pr,H,lf)-lf*0.015,0.75-0.55*i,O,g)
	else:
		var d:Vector3=md.call(0.0,-0.36); fball(g,surf(pr,H,d),v3(0.032,0.04,0.02),"dk",0.009)
# thick tail rolled up over the back like the meadow fronds; springs loose when startled
func coil(g:Node3D,e:Vector3,er:float,st:int,k:String):
	var x:=v3(0.9,0,0.43).normalized(); var R1:=0.25; var tn:=1.3 if st<2 else 0.85; var up:=0.76 if st<2 else 0.98
	var c:=e+x*0.2+v3(0,up,0.06); var ts:=[e+v3(0,-0.02,0.08),e+v3(0,0.14,-0.1)-x*0.06,(e+c-x*R1)*0.5+v3(0,0.06,-0.05)-x*0.03]
	for i in 19:
		var t:=i/18.0; var a:=PI-t*TAU*tn; var q:=lerpf(R1,0.07 if st<2 else 0.14,t); ts.append(c+x*cos(a)*q+v3(0,sin(a)*q,0))
	add(Kit.tube(ts,er*0.66,0.034,18,4),k,V,0,Vector3.ONE,g); add(Kit.blob([["e",V,Vector3.ONE*0.055,0,0,0]],0.013),"mR",ts[-1],0,Vector3.ONE,g)
# weak spot: raised bead in a pale collar
func knob(g:Node3D,H:Vector3,R0:float,pr:Array):
	var n:=v3(0,0.74,0.67).normalized(); var c:=surf(pr,H,n); var u:=n.cross(Vector3.RIGHT).normalized(); var w:=[]
	for i in 25: var a:=TAU*i/24.0; w.append(c+(Vector3.RIGHT*cos(a)+u*sin(a))*0.088+n*0.004)
	add(Kit.tube(w,0.03,0.03,12,2),"mR",V,0,Vector3.ONE,g)
	fball(g,c+n*0.03,Vector3.ONE*0.078,"acc",0.014)
func mood_bur(p:Vector3,s:float,yaw:float,st:int):
	var low:=[[v3(0,0.36,0.5),0.31],[v3(0.07,0.33,0.06),0.34],[v3(-0.05,0.28,-0.36),0.28],[v3(0.08,0.2,-0.68),0.19]]; var up:=[[v3(0.0,0.7,0.34),0.29],[v3(0.0,0.42,0.14),0.31],[v3(0.08,0.29,-0.2),0.31],[v3(-0.06,0.25,-0.56),0.25],[v3(-0.02,0.19,-0.84),0.17]]
	burrower(p,s,yaw,low if st<2 else up,v3(0.25,0.75,-0.6) if st<2 else v3(-0.3,0.9,-0.4),{"tail":0.52,"st":st,"fin":1.0 if st<2 else 1.3})
func sleeper(p:Vector3,s:float,yaw:float,f:int): burrower(p,s,yaw,[[v3(0,0.36,0.5),0.31],[v3(0.07,0.33,0.06),0.34],[v3(-0.05,0.28,-0.36),0.28],[v3(0.08,0.2,-0.68),0.19]],v3(0.25,0.75,-0.6),{"tail":0.52,"face":f})
func bur1(p:Vector3,s:float,yaw:float): burrower(p,s,yaw,[[v3(0,0.36,0.5),0.31],[v3(0.07,0.33,0.06),0.34],[v3(-0.05,0.28,-0.36),0.28],[v3(0.08,0.2,-0.68),0.19]],v3(0.25,0.75,-0.6),{"tail":0.52})
func bur2(p:Vector3,s:float,yaw:float): burrower(p,s,yaw,[[v3(0.0,0.72,0.3),0.27],[v3(0.0,0.4,0.12),0.29],[v3(0.16,0.27,-0.2),0.28],[v3(-0.04,0.24,-0.52),0.24],[v3(-0.32,0.19,-0.62),0.18]],v3(-0.7,0.6,0.15),{"body":"mC","belly":"mD","tail":0.46,"fin":1.25})
func bur3(p:Vector3,s:float,yaw:float): burrower(p,s,yaw,[[v3(0,0.42,0.26),0.4],[v3(0,0.36,-0.14),0.36],[v3(0,0.3,-0.45),0.22]],v3(0,0.8,-0.5),{"body":"mA","belly":"mD","trim":"mF","tail":0.52,"fin":0.85})
# Pollenbug: a glowing sack under two thick fins
func sack(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); add(Kit.lathe(sm2([Vector2(0.001,-0.62),Vector2(0.3,-0.52),Vector2(0.46,-0.2),Vector2(0.34,0.14),Vector2(0.16,0.3),Vector2(0.001,0.34)]),24,0.05),"body",V,0,Vector3.ONE,g); add(Kit.blob([["e",V,v3(0.2,0.2,0.12),0,0,0]],0.05),"acc",v3(0,-0.24,0.38),0,Vector3.ONE,g).cast_shadow=0
	for q in [-1.0,1.0]: add(Kit.blob([["e",v3(q*0.5,0.5,0),v3(0.55,0.1,0.26),0,0,0]],0.06),"par",V,0,Vector3.ONE,g,0,q*0.32)
	halo(p+v3(0,-0.2*s,0.3),s*1.9,MO.acc,0.28)
# --- three flyers ---
func feye(g:Node3D,pr:Array,o:Vector3,n:Vector3,q:Vector3):
	n=n.normalized(); var c:=surf(pr,o,n)-n*q.z*0.3; var ya:=atan2(n.x,n.z); var tx:=v3(cos(ya),0,-sin(ya)); add(Kit.blob([["e",V,q,0,0,0]],q.x*0.17),"eyk",c,ya,Vector3.ONE,g)
	fball(g,c+n*q.z*0.93-tx*q.x*0.25+v3(0,q.y*0.35,0),Vector3.ONE*q.x*0.23,"glint",q.x*0.08); fball(g,c+n*q.z*0.95+tx*q.x*0.25-v3(0,q.y*0.33,0),Vector3.ONE*q.x*0.1,"glint",q.x*0.045)
func fsmile(g:Node3D,pr:Array,o:Vector3,w:float,y:float,r:float):
	var mo:=[]
	for i in 11: var u:=i/5.0-1.0; var d:=v3(u*w,y+0.09*u*u,1.0).normalized(); mo.append(surf(pr,o,d)+d*r*0.6)
	add(Kit.tube(mo,r,r,8,3,1.6),"dk",V,0,Vector3.ONE,g)
func collar(g:Node3D,c:Vector3,q:float,r:float):
	var w:=[]
	for i in 25: var a:=TAU*i/24.0; w.append(c+v3(cos(a)*q,0,sin(a)*q))
	add(Kit.tube(w,r,r,12,2),"mR",V,0,Vector3.ONE,g)
func feeler(g:Node3D,a:Vector3,sd:float,h:float,q:float,r:float,k:String):
	var c:=a+v3(sd*(q+0.02),h,0.02); var ts:=[a-v3(0,0.04,0),a+v3(0,h*0.5,0)]
	for i in 13: var t:=i/12.0; var b:=PI-t*TAU*1.15; var e:=lerpf(q,q*0.3,t); ts.append(c+v3(sd*cos(b)*e,sin(b)*e,0))
	add(Kit.tube(ts,r,r*0.5,10,4),k,V,0,Vector3.ONE,g)
# Pollenbug (day): plump glider, pollen sack in a pale collar
func pollen(p:Vector3,s:float,yaw:float,lift:=0.0):
	var g:=grp(p,yaw,s); var pr:=[["e",V,v3(0.28,0.25,0.29),0,0,0],["e",v3(0,-0.07,0.2),v3(0.16,0.12,0.13),0,0,0.1],["e",v3(0,0.03,-0.3),v3(0.1,0.09,0.12),0,0,0.12]]; var hd:=pr.duplicate()
	for sd in [-1.0,1.0]: pr.append_array([["e",v3(sd*0.32,0.08+lift*0.2,-0.03),v3(0.17,0.11,0.16),0,0,0.12],["e",v3(sd*0.52,0.13+lift*0.6,-0.05),v3(0.18,0.115,0.21),0,0,0.12],["e",v3(sd*0.7,0.12+lift*1.1,-0.09),v3(0.14,0.1,0.19),0,0,0.1]])
	pr.append_array([["e",v3(0,-0.24,-0.02),v3(0.13,0.13,0.13),0,0,0.14],["e",v3(0.015,-0.43,-0.02),v3(0.175,0.17,0.17),0,0,0.12]]); add(Kit.blob(pr,0.02),"sacP",V,0,Vector3.ONE,g)
	for sd in [-1.0,1.0]: feye(g,hd,V,v3(sd*0.52,0.16,0.84),v3(0.062,0.08,0.045))
	feeler(g,v3(-0.03,0.22,-0.04),1.0,0.17,0.1,0.055,"mB"); fsmile(g,hd,V,0.2,-0.3,0.006)
	for i in 9:
		var t:=(i+0.8)/9.6; var a:=i*2.4+0.5; var y:=0.55-1.45*t; var w:=sqrt(1.0-y*y); fball(g,v3(0.015,-0.43,-0.02)+v3(cos(a)*w*0.165,y*0.16,sin(a)*w*0.16),Vector3.ONE*(0.022+0.01*(i%3)),"gran",0.009)
	halo(p+v3(0,-0.43*s,0.25),0.9*s,MO.acc,0.16)
# Lumimoth (night): living lantern, three thick petals fold over the light
func lumi(p:Vector3,s:float,yaw:float,fold:float):
	var g:=grp(p,yaw,s); var pr:=[["e",v3(0,0.17,0),v3(0.21,0.2,0.2),0,0,0],["e",v3(0,0.37,-0.05),v3(0.09,0.1,0.09),0,0,0.12]]
	var bd:=pr+[["e",v3(0,-0.04,0),v3(0.115,0.12,0.115),0,0,0.1],["e",v3(0,-0.17,0),v3(0.125,0.15,0.125),0,0,0.08]]; add(Kit.blob(bd,0.016),"sacL",V,0,Vector3.ONE,g); var o:=v3(0,0.165,0.01)
	for sd in [-1.0,1.0]: feye(g,pr,o,v3(sd*0.5,0.05,0.86),v3(0.055,0.072,0.04))
	feeler(g,v3(-0.02,0.42,-0.05),1.0,0.15,0.085,0.045,"petal"); fsmile(g,pr,o,0.15,-0.33,0.005)
	for i in 3:
		var a:=PI/3.0+TAU*i/3.0; var d:=v3(sin(a),0,cos(a))
		add(Kit.blob([["e",v3(0,0,0.06),v3(0.08,0.05,0.12),0,0,0],["e",v3(0,0.035,0.26),v3(0.21,0.07,0.2),0,0,0.08],["e",v3(0,0.0,0.43),v3(0.17,0.06,0.15),0,0,0.08]],0.018),"petal",d*0.13+v3(0,0.03,0),a,Vector3.ONE,g,lerpf(-0.12,1.28,fold))
	halo(p+v3(0,-0.15*s,0.2),lerpf(1.1,0.7,fold)*s,"#ffc860",0.3 if ngt else 0.14)
	if ngt: lamp(p+v3(0,-0.32*s,0.12*s),Color("#ffc060"),0.35 if fold<0.5 else 0.18,1.15*s,false)
# Drifter (night): hunched body under four thick overlapping hood lobes, three arms with one big rolled sting each
func lobe(g:Node3D,yaw:float,L:float,w:float,rx:float,rz:float,y:float):
	var pr:=[["e",v3(0,0,0.05),v3(0.32,0.13,0.28),0,0,0],["e",v3(0,-0.09,0.36),v3(0.45*w,0.16,0.27),0,0,0.14]]
	if L>0.0: pr.append_array([["e",v3(0,-0.36,0.52),v3(0.47*w,0.3,0.17),0,0,0.14],["e",v3(0,-0.42-L*0.5,0.6),v3(0.37*w,0.2+L*0.3,0.13),0,0,0.14],["e",v3(0,-0.44-L,0.7),v3(0.17*w,0.2,0.11),0,0,0.14]])
	else: pr.append(["e",v3(0,-0.2,0.5),v3(0.5*w,0.12,0.18),0,0,0.12])
	add(Kit.blob(pr,0.03),"dbell",v3(0,y,0),yaw,Vector3.ONE,g,rx,rz)
func arm(g:Node3D,pts:Array,sd:float,up:float,q:float):
	var ts:=pts.duplicate(); var e0:Vector3=pts[-1]; var c:=e0+v3(sd*q,0,0)
	for j in range(1,18): var t:=j/17.0; var b:=t*TAU*1.2; var e:=lerpf(q,q*0.4,t); ts.append(c+v3(-sd*cos(b)*e,up*sin(b)*e,0.03*t))
	add(Kit.tube(ts,0.2,0.065,18,5),"darm",V,0,Vector3.ONE,g); fball(g,ts[-1]+v3(0,0,0.03),v3(0.115,0.115,0.105),"stin",0.018); halo(g.transform*(ts[-1]+v3(0,0,0.2)),0.62*g.scale.x,"#c8ff3c",0.3 if ngt else 0.1)
# narrowed eye: dark ball, bright slit iris, heavy lid falling toward the middle
func glare(g:Node3D,pr:Array,o:Vector3,n:Vector3,sd:float):
	n=n.normalized(); var e:=grp(surf(pr,o,n)-n*0.05,atan2(n.x,n.z),1.0,g); var O:=Vector3.ONE
	add(Kit.blob([["e",V,v3(0.17,0.15,0.11),0,0,0]],0.018),"eyk",V,0,O,e); add(Kit.blob([["e",V,v3(0.1,0.1,0.05),0,0,0]],0.013),"stin",v3(-sd*0.025,-0.015,0.073),0,O,e); add(Kit.blob([["e",V,v3(0.032,0.075,0.03),0,0,0]],0.009),"eyk",v3(-sd*0.03,-0.015,0.107),0,O,e)
	add(Kit.blob([["e",V,v3(0.24,0.115,0.17),0,0,0]],0.018),"darm",v3(0,0.115,0.01),0,O,e,0,sd*0.42); add(Kit.blob([["e",V,v3(0.2,0.07,0.14),0,0,0]],0.018),"darm",v3(0,-0.13,0.0),0,O,e,0,sd*0.08)
func floater(p:Vector3,s:float,yaw:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; var pr:=[["e",v3(0,0.08,0),v3(0.56,0.52,0.52),0,0,0],["e",v3(0,-0.45,0.0),v3(0.47,0.42,0.42),0,0,0.2]]; add(Kit.blob(pr,0.032),"darm",V,0,O,g)
	for sd in [-1.0,1.0]: glare(g,pr,v3(0,0.05,0),v3(sd*0.42,0.05,0.9),sd)
	lobe(g,-2.45,0.65,1.15,0.0,0.1,0.52); lobe(g,2.45,0.45,1.15,0.0,-0.1,0.55); lobe(g,-1.32,0.6,1.05,0.0,0.1,0.57); lobe(g,1.32,0.28,1.05,0.0,-0.12,0.61); lobe(g,0.08,0.0,1.08,0.05,0.08,0.65)
	var ts:=[v3(0,0.5,0.1),v3(-0.06,0.78,-0.02),v3(-0.02,1.02,-0.08)]; var c:=v3(0.32,1.06,-0.08)
	for k in range(1,18): var t:=k/17.0; var b:=t*TAU*1.15; var e:=lerpf(0.34,0.15,t); ts.append(c+v3(-cos(b)*e,sin(b)*e,0.02*t))
	add(Kit.tube(ts,0.24,0.05,18,5),"dbell",V,0,O,g)
	var cc:=surf(pr,v3(0,-0.45,0),v3(0,-0.12,1)); add(Kit.blob([["e",v3(0,0.03,0),v3(0.2,0.08,0.2),0,0,0],["e",v3(0.05,0.03,0.17),v3(0.1,0.06,0.15),0,0,0.12],["e",v3(-0.01,-0.05,-0.03),v3(0.13,0.12,0.15),0,0,0.07],["e",v3(0.03,-0.02,0.12),v3(0.06,0.07,0.09),0,0,0.08]],0.013),"sacD",cc,0,O,g,-PI*0.5)
	halo(p+(cc+v3(0,0,0.3))*s,0.9*s,"#5ad8ff",0.32 if ngt else 0.12)
	arm(g,[v3(-0.26,-0.6,0.0),v3(-0.42,-1.0,0.08),v3(-0.24,-1.4,0.1),v3(-0.34,-1.8,0.12)],-1.0,-1.0,0.33)
	arm(g,[v3(0.28,-0.55,0.05),v3(0.55,-0.88,0.2),v3(0.86,-0.92,0.3),v3(0.92,-0.62,0.36)],1.0,1.0,0.31)
	arm(g,[v3(0.05,-0.6,-0.22),v3(0.14,-0.95,-0.2),v3(0.04,-1.25,-0.15),v3(0.12,-1.5,-0.1)],1.0,-1.0,0.29)
func stone_arch(p:Vector3,w:float,h:float,r:float):
	var me:=Kit.tube([v3(-w*1.12,-8,0),v3(-w*0.98,h*0.4,0),v3(-w*0.62,h*0.86,0),v3(w*0.1,h*1.0,0),v3(w*0.74,h*0.8,0),v3(w*1.02,h*0.36,0),v3(w*1.22,-8,0)],r,r*1.15,30,14)
	var c:=v3(0,h*0.45,0); add(bend(me,func(q):
		var foot:=1.0+0.75*pow(clampf(1.0-q.y/(h*0.55),0,1),2.0); var k:float=1.0+0.22*Kit.nz(q.x,q.y,q.z,0.06)+0.035*sin(q.y*0.9+Kit.nz(q.x,0,q.z,0.05)*5.0)
		var side:=signf(q.x)*w*1.05; return v3(side+(q.x-side)*foot*k,q.y,q.z*foot*k) if q.y<h*0.55 else v3(c.x+(q.x-c.x)*(1.0+(k-1.0)*0.5),c.y+(q.y-c.y)*(1.0+(k-1.0)*0.5),q.z*k)),"arch",p)
func ME(k:String):
	RM=false; MX=true; VIV=0.9
	mood4(k,v3(0.125,0.185,-1),0.05 if ngt else 0.085,{"grade":0.05,"f0":20.0,"f1":200.0,"rim":0.95,"fm":0.8},{"cloud":0.45 if ngt else 0.75,"puffy":0.7,"stars":1.0 if ngt else 0.0},0.36 if ngt else 1.35)
	var c:Dictionary=PM[k]; var pp:=func(n:String,o:={}): pt(n,c[n][0],c[n][1],o)
	pp.call("ground",{"s":0.07,"con":1.2,"rim":0.12,"f0":26.0}); pp.call("glade",{"s":0.16,"con":0.7,"grade":0.05,"rim":0.2}); pp.call("grass",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("grass2",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("grassd",{"trans":0.5,"base":0.4,"rim":0.12}); pp.call("bark",{"s":0.3,"sq":Vector2(1.6,0.28),"con":1.3,"base":1.0}); pp.call("rib",{"trans":1.3,"s":0.3,"con":0.8}); pp.call("rib2",{"trans":1.3,"s":0.3,"con":0.8}); for q in ["ribB","ribB2"]: pp.call(q,{"trans":1.3,"s":0.3,"con":0.8})
	pp.call("grass3",{"trans":0.8,"base":0.3,"rim":0.12,"f0":26.0}); pp.call("tip",{"trans":0.9,"s":0.6}); pp.call("fl1",{"trans":1.0,"s":1.4,"con":0.7}); pp.call("fl2",{"trans":1.0,"s":1.4,"con":0.7}); pp.call("ane",{"trans":0.9,"s":0.4}); pp.call("par",{"trans":0.6,"s":0.25,"con":1.2}); pp.call("curl",{"s":0.5}); pp.call("rock",{"s":0.22,"con":1.4,"mossy":0.55,"moss":c["grass"][0]}); pp.call("arch",{"s":0.03,"con":1.5,"fm":0.5,"rim":0.7}); pp.call("far",{"s":0.03,"con":1.2,"fm":0.76}); pp.call("hoop",{"s":0.8,"rim":1.2}); pp.call("body",{"s":0.8,"con":0.7,"trans":0.4,"rim":1.2})
	pt("cry",MO.acc,"#"+Color(MO.acc).darkened(0.45).to_html(false),{"trans":1.5,"rim":1.6,"grade":0.0,"con":0.8,"s":0.5})
	if ngt:
		for w in root.find_children("*","WorldEnvironment",true,false): w.environment.sky.sky_material.shader=load("sky_night.gdshader")
	pt("mR","#fff8e6","#f0d8b4",{"s":0.9,"trans":0.4,"rim":0.6,"con":0.4}); pt("dk","#2c1c44","#1a1030",{"rim":0.1}); pt("eyk","#241848","#120a28",{"rim":0.9,"con":0.3}); pt("iris","#ffc64a","#d8842c",{"con":0.6,"grade":0.0}); pt("glint","#ffffff","#ffffff",{"glow":0.3,"grade":0.0}); pt("mA","#ffe4d4","#c07a98",{"s":0.9,"trans":0.4,"rim":1.0,"con":0.8}); pt("mB","#ff8a94","#b03a6c",{"s":0.9,"trans":0.5,"rim":1.0}); pt("mC","#a27ae8","#4a2e96",{"s":0.9,"trans":0.5,"rim":1.0}); pt("mD","#d8a8ff","#7448b8",{"s":0.9,"trans":0.5,"rim":1.0}); pt("mE","#8cc8f4","#5a80c8",{"s":0.6,"trans":0.4,"rim":0.8,"con":0.7}); pt("mF","#ff9ab0","#b8487c",{"s":0.9,"trans":0.5,"rim":1.0})
	if ngt: bio(); pt("dbell","#7ab8f0","#2a4a9c",{"trans":1.0,"rim":1.6}); pt("dcore","#a8f4ff","#a8f4ff",{"glow":0.7,"grade":0.0}); pt("darm","#58a8f0","#24408c",{"trans":1.0,"rim":1.2}); pt("nring","#58e8ff","#58e8ff",{"glow":0.9,"grade":0.0}); mats["hoop"].set_shader_parameter("rim",3.0); mats["hoop"].set_shader_parameter("gl",Color("#7cc4e0"))
	var h:=func(x,z): return Kit.nz(x,0,z,0.05)*0.9*smoothstep(5,14,absf(x)+absf(z-1))+2.6*smoothstep(13,34,absf(x-1.0)+Kit.nz(x,5,z,0.08)*5)*smoothstep(2,-16,z)+6.0*smoothstep(-42,-86,z)*(0.35+0.9*absf(Kit.nz(x,3,z,0.022)))
	if cr in [1,2]:
		var h0:=h; h=func(x,z): return h0.call(x,z)*smoothstep(15.0,24.0,cr_d(x,z))+cr_h(x,z)
		add(Kit.ground(52,170,h,CC),"ground"); 
	gnd(340,240,h if not cr in [1,2] else func(x,z): return h.call(x,z)-(0.5 if cr_d(x,z)<21.0 else 0.0),Vector2(0,-90))
	var G:=[[0.5,-4.5,7.2,2.2]] if cr in [3,4] else [[-0.6,0.6,3.2,1.25]] if cr>0 else [[-0.6,-1.6,4.3,1.25],[5.6,-13.0,3.6,1.7],[-6.5,-21.0,4.2,1.7],[7.0,-33.0,5.5,2.0]]
	for q in G: glade(h,Vector2(q[0],q[1]),q[2],q[3])
	stone_arch(v3(16,-2,-128),19,49,6.4)
	bluff(v3(-62,-3,-150),30,46); bluff(v3(-108,-3,-150),34,66); bluff(v3(84,-3,-165),34,38); bluff(v3(122,-3,-160),30,58)
	if cr in [3,4]:
		bigs(h); weeper(v3(-24,h.call(-24,-30),-30.0),10.0,0.7,{"k":"ribB","n":74}); weeper(v3(27,h.call(27,-34),-34.0),11.0,0.8,{"k":"ribB","n":74}); parasol(v3(-9,h.call(-9,-38),-38.0),9.0,4.2)
	elif cr>0:
		crater(h); weeper(v3(-20,h.call(-20,-10),-10.0),10.0,0.7,{"lean":0.06,"n":74}); weeper(v3(25,h.call(25,-22),-22.0),11.0,0.8,{"k":"ribB","lean":-0.08}); weeper(v3(-27,h.call(-27,-38),-38.0),12.0,0.8,{"k":"ribB"}); anemone(v3(18.5,h.call(18.5,-3.5),-3.5),5.6,0.7); parasol(v3(-14,h.call(-14,-45),-45.0),11.0,5.0)
	else:
		weeper(v3(-8.6,h.call(-8.6,-7.5),-7.5),9.0,0.62,{"lean":0.08,"n":74}); weeper(v3(-14.8,h.call(-14.8,-14),-14.0),11.0,0.75,{"k":"ribB","lean":-0.06,"n":74}); weeper(v3(-9.5,h.call(-9.5,-34),-34.0),9.5,0.65,{"lean":0.05}); weeper(v3(20.5,h.call(20.5,-27),-27.0),11.5,0.8,{"k":"ribB","lean":-0.1}); weeper(v3(-24,h.call(-24,-40),-40.0),12.0,0.8,{"k":"rib"}); weeper(v3(30,h.call(30,-50),-50.0),12.0,0.8)
		anemone(v3(11.6,h.call(11.6,-10),-10.0),6.4,0.75); anemone(v3(15.8,h.call(15.8,-17),-17.0),7.6,0.9); anemone(v3(-2.6,h.call(-2.6,-42),-42.0),7.0,0.9); anemone(v3(-17,h.call(-17,-52),-52.0),8.0,1.0)
		if not fl: parasol(v3(8.8,h.call(8.8,-25),-25.0),8.6,4.0)
		parasol(v3(-15.5,h.call(-15.5,-28),-28.0),12.0,5.4); parasol(v3(38,h.call(38,-66),-66.0),12.0,6.0)
		pillar(v3(-2.6,h.call(-2.6,-25)-0.6,-25.0),9.5,1.3)
	if not cr in [3,4]: add(Kit.blob([["e",V,v3(1.5,1.05,1.2),0,0,0],["e",v3(1.1,-0.2,0.6),v3(1.0,0.8,0.9),0,0,0.4]],0.1,0.14,1.2),"rock",v3(5.9,h.call(5.9,2.4)+0.3,2.4),0.4); crystals(v3(4.55,h.call(4.55,3.1),3.1),1.15,6); crystals(v3(-11.2,h.call(-11.2,-3.0),-3.0),1.5,6); (crystals(v3(-4.4,h.call(-4.4,-15.5),-15.5),1.5,5) if cr==0 else null)
	if not cr in [3,4]: curl(v3(-6.2,h.call(-6.2,3.4)-0.1,3.4),3.7,0.32,0.25,"curl"); curl(v3(-5.0,h.call(-5.0,4.6)-0.1,4.6),2.0,0.18,-0.3,"curl"); curl(v3(7.6,h.call(7.6,-3.6)-0.1,-3.6),2.6,0.22,2.6,"curl"); (curl(v3(2.8,h.call(2.8,-19)-0.1,-19.0),3.2,0.26,0.2,"curl") if cr==0 else null)
	pt("gran","#ffd860","#ffb030",{"glow":0.1,"grade":0.0}); pt("petal","#ffb48c","#d8566c",{"s":0.8,"trans":0.9,"rim":0.9,"con":0.7}); pt("lcore","#ffd870","#ffd870",{"glow":0.5,"grade":0.0}); pt("stin","#ff6a9c","#ff6a9c",{"glow":0.25,"grade":0.0})
	if fl:
		pt("sacP","#d8a8ff","#7448b8",{"s":0.9,"trans":0.5,"rim":1.0}); pt("sacL","#ffe4d4","#c07a98",{"s":0.9,"trans":0.4,"rim":0.8,"con":0.8}); pt("sacD","#a4ecd8","#4aa8b8",{"s":0.9,"trans":0.4,"rim":0.5,"con":0.6})
		skin("sacP",MO.acc,0.12,0.26,0.36); skin("sacL","#ffc030",1.15 if ngt else 0.2,0.05,0.14); skin("sacD","#58e4ff",1.0 if ngt else 0.2,0.03,0.08)
		pt("stin","#c8ff3c","#a0f020",{"glow":0.45 if ngt else 0.2,"grade":0.0})
		pt("dbell","#5cc8c8","#2c6aa0",{"s":0.4,"trans":0.6,"rim":1.2,"con":0.7}); pt("dcore","#a8f4ff","#a8f4ff",{"glow":0.4,"grade":0.0}); pt("darm","#4aa0c8","#2c4c94",{"s":0.5,"trans":0.6,"rim":1.0})
		if not ngt: pollen(v3(-1.3,2.45,-1.2),0.85,0.3,0.14); pollen(v3(-0.75,1.2,-1.4),0.85,-0.25,-0.16)
		lumi(v3(0.45,2.3,-1.2),0.95,0.15,0.0); lumi(v3(0.75,1.1,-1.2),0.95,-0.1,1.0); floater(v3(2.5,2.2,-1.4),0.72,-0.18)
	elif mu: mood_bur(v3(-0.45,h.call(-0.45,-1.2)+0.03,-1.2),1.0,0.62,0); mood_bur(v3(1.0,h.call(1.0,-1.2)+0.03,-1.2),1.0,0.45,1); mood_bur(v3(2.4,h.call(2.4,-1.3)+0.03,-1.3),1.0,0.2,2)
	elif cr==0: mood_bur(v3(1.5,h.call(1.5,-3.4)+0.03,-3.4),1.1,-0.7,1); mood_bur(v3(3.5,h.call(3.5,-6.0)+0.05,-6.0),1.05,0.9,2); mood_bur(v3(0.2,h.call(0.2,-7.4)+0.03,-7.4),1.0,0.4,0)
	if not fl and cr==0: sack(v3(5.0,h.call(5.0,-5.0)+2.7,-5.0),0.95,-0.4)
	var skip:=func(x,z): return (cr in [1,2] and cr_d(x,z)<15.5) or in_glade(G,x,z) or Vector2(x+1.5,z-2.8).length()<0.8
	var pat:=func(x,z): return Kit.nz(x,60,z,0.09)
	tgrass(h,52000,Rect2(-19,-26,40,31),0.44,func(x,z): return skip.call(x,z) or absf(pat.call(x,z)+0.02)>0.17,-1.0); tgrass(h,52000,Rect2(-19,-26,40,31),0.46,func(x,z): return skip.call(x,z) or pat.call(x,z)<0.12,-1.0,"grass2"); tgrass(h,52000,Rect2(-19,-26,40,31),0.42,func(x,z): return skip.call(x,z) or pat.call(x,z)>-0.16,-1.0,"grass3")
	spots(h,"fl1",150,Rect2(-13,-16,27,21),0.7,skip); spots(h,"fl2",120,Rect2(-13,-16,27,21),0.62,skip)
	if not cr in [3,4]: tgrass(h,5200,Rect2(-8,4.4,15,3.0),0.62,func(x,z): return absf(x+0.9)<1.9 and z<7.0,-1.0,"grassd")
	if fl: man(v3(-3.0,h.call(-3.0,-2.6)+0.03,-2.6),-0.5)
	elif mu: man(v3(-3.6,h.call(-3.6,-3.5)+0.03,-3.5),-0.5)
	elif cr==1: man(v3(-1.0,h.call(-1.0,0.6)+0.05,0.6),-0.15)
	elif cr in [3,4]: man(v3(-4.9,h.call(-4.9,-2.2)+0.06,-2.2) if cr==3 else v3(-3.4,h.call(-3.4,1.6)+0.06,1.6),-0.5)
	elif cr==2: man(v3(-1.9,h.call(-1.9,-14.2)+0.1,-14.2),-0.75)
	else: man(v3(-1.5,h.call(-1.5,2.8),2.8),-0.12)
	if ngt:
		# no lantern: the farmer reads by a cool edge and lighter shade colours only
		for q in [["hat",0.55],["shirt",0.35],["pack",0.2],["glove",0.2]]:
			var fm:ShaderMaterial=mats[q[0]]; fm.shader=load("paint_bio.gdshader"); fm.set_shader_parameter("bm",10); fm.set_shader_parameter("bio",Color("#8ac4e8")); fm.set_shader_parameter("ba",q[1])
		for q in ["hat","shirt","pack","glove","pants","boot","metal","helmet","band"]: mats[q].set_shader_parameter("rim",0.0)
		for q in ["grass","grass2","grass3","grassd"]: mats[q].set_shader_parameter("sune",0.17)
		for q in ["mA","mB","mC","mD","mE","mF","petal"]+(["dbell","darm"] if fl else [])+(["cA","cB","cP","hide","hill"] if cr in [3,4] else []):
			var cm:ShaderMaterial=mats[q]; cm.shader=load("paint_bio.gdshader"); cm.set_shader_parameter("bm",10); cm.set_shader_parameter("bio",Color("#86b8ff")); cm.set_shader_parameter("ba",1.7 if q=="dbell" else 1.1); cm.set_shader_parameter("rim",0.2)

		lamp(v3(8.8,h.call(8.8,-25)+5.0,-24.0),Color("#7a8cff"),1.1,9.0,false); lamp(v3(4.7,h.call(4.7,3.1)+0.9,3.6),Color("#7a8cff"),0.7,3.2,false)
	if ngt:
		if cr==0: drifter(v3(17.0,h.call(17.0,-18)+12.5,-18.0),1.3,0.3); drifter(v3(-3.4,h.call(-3.4,-26)+11.5,-26.0),1.5,1.0); drifter(v3(13.5,h.call(13.5,-30)+14.0,-30.0),1.7,2.0)
		var fp:=Kit.smooth([v3(-1.75,0,2.7),v3(-2.7,0,1.9),v3(-3.6,0,0.6),v3(-4.4,0,-1.2),v3(-4.4,0,-3.4)],3)
		for i in fp.size():
			if mu or cr>0: break
			var fd:Vector3=(fp[mini(i+1,fp.size()-1)]-fp[maxi(i-1,0)]).normalized(); var fq:Vector3=fp[i]+v3(fd.z,0,-fd.x)*(0.16 if i%2==0 else -0.16); var fk:="pr%d"%i; var fc:="#"+Color("#0c3a4c").lerp(Color("#7cf6ff"),pow(1.0-float(i)/fp.size(),1.3)).to_html(false)
			pt(fk,fc,fc,{"glow":0.35,"grade":0.0}); add(Kit.lathe([Vector2(1.0,0.0),Vector2(0.001,0.02)],18),fk,v3(fq.x,h.call(fq.x,fq.z)+0.12,fq.z),atan2(fd.x,fd.z),v3(0.13,1,0.24)).cast_shadow=0
		motes(150,AABB(v3(-11,0.3,-20),v3(22,7,25)),0.05,0.17,"#ffd070"); motes(110,AABB(v3(-11,0.2,-20),v3(22,3,25)),0.04,0.13,"#60f0f0")
	Kit.rng.seed=77; var pe:=[]
	for i in 46: pe.append(Transform3D(Basis(v3(R(-1,1),R(-1,1),R(-1,1)).normalized(),R(0,6)).scaled(Vector3.ONE*R(0.1,0.2)),v3(R(-8,8),R(0.6,6.0),R(-12,5))))
	scatter(flat_leaf(),"rib2",pe,0.2,false)
	motes(90,AABB(v3(-10,0.2,-16),v3(20,6,21)),0.03,0.09,MO.fly); mist(9,Rect2(-26,-58,56,40),1.0,17,0.34); shafts(v3(7,9,-24),4,3.0,24,0.15,0.28); look(v3(0.75,1.7,5.2),v3(0.55,1.72,-1.2),33) if fl else look(v3(1.05,1.15,3.7),v3(1.0,0.55,-1.2),32) if mu else look(v3(-0.4,4.0,9.2),v3(1.3,3.0,-14),55) if cr==1 else look(v3(-0.4,2.7,12.5),v3(0.6,4.0,-5),50) if cr==4 else look(v3(0.6,3.0,16.5),v3(0.6,3.7,-5),50) if cr in [3,4] else look(v3(-6.5,2.6,-8.2),v3(1.2,3.1,-19),58) if cr==2 else look(v3(-0.7,2.55,9.5),v3(0.8,3.75,-9),55); lite(); post("tale.gdshader",{"amt":0.42 if ngt else 0.14,"soft":0.16 if ngt else 0.12,"vig":0.5 if ngt else 0.36,"sat":1.1,"con":1.12,"grain":0.0})
