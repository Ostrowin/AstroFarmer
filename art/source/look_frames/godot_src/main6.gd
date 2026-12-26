extends "res://main4.gd"
# Marsh sketches for docs/Bagno_nowy_styl_plan.md (step 1-3): plant shapes, landing pad, full trial frame.
# res://old/*.res = today's meshes exported from the game (DetailGen), res://old/*.glb = copies of game models. Not game code.
func _init(): frames=["SM","TR","SD","PAD0","PAD1","PAD2","PADN","PADME","PADFO","PADPE","MAR","SZ","TR2","NEW","TL","TL0","TLA","TLB"]
func pick_mood(k:String)->Dictionary:
	if k=="N": return NI
	if k=="ME": return MEP
	return M4[k] if M4.has(k) else MOOD[k]
var O1:=Vector3.ONE
var FLAT:=false
func pt(k:String,a:String,b:String,o:={}):
	super.pt(k,a,b,o)
func kk(k:String)->String: return "ink" if FLAT else k
func ad(me:Mesh,k:String,p:=V,yaw:=0.0,s:=Vector3.ONE,par:Node3D=null,rx:=0.0,rz:=0.0)->MeshInstance3D: return add(me,kk(k),p,yaw,s,par,rx,rz)
func inkm(): 
	var m:=StandardMaterial3D.new(); m.shading_mode=0; m.albedo_color=Color("#12201c"); m.cull_mode=2; mats["ink"]=m
func hal(p:Vector3,s:float,al:float,c:=""):
	if not FLAT: halo(p,s,c if c else MO.acc,al)
func base(k:String,sd:Vector3,r:float,g:={},sk:={},se:=1.4):
	RM=false; MX=true; mood4(k,sd,r,g,sk,se); inkm(); marsh_mats()
func marsh_mats():
	pt("bk","#4c5c44","#1c2a2a",{"s":0.22,"sq":Vector2(1.2,0.35),"con":1.4,"rim":0.9,"mossy":0.45,"moss":"#5a8a34"}); pt("dead","#6a6450","#2c2c30",{"s":0.25,"sq":Vector2(1.2,0.35),"con":1.3,"rim":0.9}); pt("moss1","#7cb04a","#2f6a3c",{"trans":0.9,"s":0.5}); pt("big","#7cc048","#256a40",{"s":0.35,"trans":1.1,"con":0.8}); pt("tail","#8a5a30","#3c2420",{"s":0.8,"rim":0.9}); pt("gr1","#a6dc58","#3a8a3c",{"s":0.12,"trans":0.8,"base":0.4}); pt("lil","#62b048","#1f6a48",{"s":0.6,"trans":0.4}); pt("cu","#3f9a68","#1a4a48",{"s":0.4,"rim":0.9}); pt("petal",MO.acc,"#a81460",{"grade":0.0,"trans":1.0,"rim":1.0,"con":0.7,"s":1.3})
	pt("cream","#fff0d4","#dcb890",{"s":0.3,"con":0.35,"grade":0.0,"rim":0.4,"tint":"#fff0d0","up":"#ecd8b4","dn":"#a87858","mossy":0.0}); pt("creamd","#f0d8ae","#b48a62",{"s":0.35,"con":0.4,"grade":0.0,"rim":0.5,"up":"#dcc49c","dn":"#7a5a48","tint":"#fff0d0"}); pt("yel","#ffb02c","#e08a24",{"s":0.4,"con":0.3,"grade":0.0,"up":"#ffb840","dn":"#a85c20"}); pt("gold","#ffc648","#c4782a",{"s":0.4,"con":0.4,"grade":0.0,"rim":1.1,"up":"#ffc850","dn":"#8a4c1c","tint":"#ffe090"}); pt("home","#4af0e0","#4af0e0",{"glow":0.35,"grade":0.0}); pt("homec","#d8fffa","#d8fffa",{"glow":0.6,"grade":0.0}); pt("vc","#ffffff","#d8d8d8",{"s":0.6,"con":0.5,"grade":0.1,"rim":1.0})
# ---------- new shapes
func foot(g:Node3D,k:String,pts:Array,pr:Array):
	var f:=Kit.smooth(pts,10); var at:=func(y:float)->Vector3:
		for i in f.size()-1:
			if f[i+1].y>=y: return f[i].lerp(f[i+1],clampf(inverse_lerp(f[i].y,f[i+1].y,y),0,1))
		return f[-1]
	ad(bend(Kit.lathe(sm2(pr),18,0.16,0.5),func(q): var c:Vector3=at.call(maxf(q.y,0.0)); return q+v3(c.x,0,c.z)),k,V,0,O1,g)
func ragged(l:float,w:float)->ArrayMesh:   # wide torn strip hanging down
	var v:=PackedVector3Array(); var ix:=PackedInt32Array()
	for i in 7:
		var t:=i/6.0; var ww:=w*0.5*(1.0-0.55*t)*(1.0 if i%2==0 else 0.7); v.append_array([v3(-ww,-l*t,0.1*sin(t*3)),v3(0,-l*t-(l*0.05 if i==6 else 0.0),0.1*sin(t*3)+0.06),v3(ww,-l*t,0.1*sin(t*3))])
	for i in 6:
		var a:=i*3; ix.append_array([a,a+3,a+1,a+1,a+3,a+4,a+1,a+4,a+2,a+2,a+4,a+5])
	return Kit.fin(v,ix)
func bl(l:float,w:float,b:float)->ArrayMesh: return Kit.blade(l,w,b)
func ntuft(p:Vector3,s:float,n:=8,par:Node3D=null):
	var g:=grp(p,R(0,6),s,par)
	for i in n:
		var a:=TAU*i/n+R(-0.3,0.3); var q:=R(0.7,1.15); ad(bl(0.75*q,0.13,0.42*q),"gr1",v3(sin(a),0,cos(a))*0.08,a,O1,g,R(0.0,0.25))
func ntail(p:Vector3,s:float):
	var g:=grp(p,R(0,6),s)
	for i in 4:
		var a:=TAU*i/4.0+R(-0.4,0.4); var h:=R(1.5,2.3); var d:=v3(sin(a),0,cos(a)); var t:Vector3=d*(0.16+h*0.09)+v3(0,h,0)
		ad(Kit.tube([d*0.17+v3(0,-0.4,0),d*0.19+v3(0,h*0.5,0),t],0.045,0.03,7),"stem",V,0,O1,g); ad(Kit.blob([["c",t-v3(0,0.12,0),t+v3(0,0.3,0)+d*0.03,0.1,0.085,0]],0.045),"tail",V,0,O1,g)
	for i in 2: ad(bl(1.1,0.13,0.5),"gr1",V,R(0,6),O1,g)
func nflower(p:Vector3,s:float,n:=2):   # arching stalk, nodding bell, fat drop
	var g:=grp(p,R(-0.7,0.7),s)
	for i in n:
		var a:=PI*i+R(-0.3,0.3); var h:float=[1.0,0.72,0.55][i]; var d:=v3(cos(a),0,sin(a)*0.5); var e:Vector3=d*0.42*h+v3(0,h*0.86,0)
		ad(Kit.tube([d*0.04+v3(0,-0.1,0),d*0.02+v3(0,h*0.6,0),d*0.2*h+v3(0,h*1.04,0),e],0.05,0.032,8),"stem",V,0,O1,g)
		var c:=grp(e,0,h,g); c.rotation.z=-d.x*0.22
		ad(Kit.lathe(sm2([Vector2(0.001,0.05),Vector2(0.12,0.02),Vector2(0.2,-0.12),Vector2(0.24,-0.28),Vector2(0.38,-0.4),Vector2(0.4,-0.36)]),24,0.08,1.0),"petal",V,0,O1,c)
		ad(Kit.blob([["e",v3(0,-0.42,0),v3(0.075,0.11,0.075),0,0,0]],0.035),"acc",V,0,O1,c)
		hal(p+(e*s).rotated(Vector3.UP,g.rotation.y)-v3(0,0.4*h*s,0),0.8*s*h,0.3)
	for i in 2: ad(Kit.leaf(0.5,0.22,0.5),"lil",V,i*3.0+1.0,O1,g)
func lilypad(r:float)->ArrayMesh:
	var v:=PackedVector3Array([v3(0,0.0,0)]); var ix:=PackedInt32Array(); var N:=28
	for j in 3:
		for i in N+1: var a:=0.22+(TAU-0.44)*i/N; var q:float=r*[0.6,0.95,1.0][j]*(1.0+0.05*sin(a*3)); v.append(v3(cos(a)*q,[0.01,0.02,0.13][j]*r,sin(a)*q))
	for i in N: ix.append_array([0,1+i,2+i])
	for j in 2:
		for i in N: var a:=1+j*(N+1)+i; ix.append_array([a,a+N+1,a+1,a+1,a+N+1,a+N+2])
	return Kit.fin(v,ix)
func nroot(p:Vector3,h:float,sd:int):   # Blackroot: thick S trunk, fat foot, hooked top
	var g:=grp(p,sd*1.3); var r:=h*0.055; var s:=1.0 if sd%2==0 else -1.0
	var pts:=[v3(0,-0.6,0),v3(-s*h*0.07,h*0.25,0),v3(s*h*0.05,h*0.55,h*0.03),v3(-s*h*0.02,h*0.8,0),v3(s*h*0.08,h*0.98,0),v3(s*h*0.2,h*0.94,0),v3(s*h*0.22,h*0.85,0)]
	ad(Kit.tube(pts,r*1.35,r*0.14,14,7),"bk",V,0,O1,g); foot(g,"bk",pts,[Vector2(r*3.3,-0.6),Vector2(r*2.5,r*0.5),Vector2(r*1.8,r*1.8),Vector2(r*1.4,r*3.6),Vector2(r*1.12,r*6.0)])
	for i in 5:
		var a:=TAU*i/5.0+sd; var d:=v3(cos(a),0,sin(a)); ad(Kit.tube([d*r*0.8+v3(0,r*2.2,0),d*r*2.4+v3(0,r*0.9,0),d*r*4.6+v3(0,-0.6,0)],r*0.6,r*0.2,8,5),"bk",V,0,O1,g)
	var fine:=Kit.smooth(pts,7)
	for i in 3:
		var b:Vector3=fine[int([0.38,0.52,0.64][i]*(fine.size()-1))]; var a:float=[0.2,3.0,1.2][i]+sd*0.3; var d:=v3(cos(a),0,sin(a)*0.7); var l:float=h*[0.3,0.24,0.18][i]
		var e:Vector3=b+d*l+v3(0,l*0.35,0); ad(Kit.tube([b,b+d*l*0.45+v3(0,-l*0.05,0),b+d*l*0.95+v3(0,l*0.12,0),e],r*0.72,r*0.12,9,5),"bk",V,0,O1,g)
		for q in 2: ad(ragged(h*R(0.12,0.2),h*0.05),"moss1",b+d*l*(0.5+0.33*q)+v3(0,l*0.0,0),R(-0.5,0.5),O1,g)
func ngnarl(p:Vector3,h:float,sd:int):
	var g:=grp(p,sd*2.1); Kit.rng.seed=40+sd; var ln:=0.2 if sd%2==0 else -0.2; gbr(g,v3(0,-0.5,0),v3(ln,1,0).normalized(),h*0.066,h*0.5,0)
	foot(g,"dead",[v3(0,-0.5,0),v3(ln*h*0.25,h*0.25,0)],[Vector2(h*0.17,-0.5),Vector2(h*0.12,h*0.02),Vector2(h*0.085,h*0.08),Vector2(h*0.06,h*0.2)])
	for i in 4: var a:=TAU*i/4.0+sd; var d:=v3(cos(a),0,sin(a)); ad(Kit.tube([d*0.2+v3(0,h*0.07,0),d*h*0.12+v3(0,h*0.02,0),d*h*0.22+v3(0,-0.4,0)],h*0.028,h*0.01,7,5),"dead",V,0,O1,g)
func gbr(g:Node3D,a:Vector3,d:Vector3,r:float,l:float,dep:int):
	var sd:=d.cross(v3(R(-1,1),R(-0.4,0.4),R(-1,1))).normalized(); var m:=a+d*l*0.5+sd*l*0.13; var e:Vector3=a+d*l+(v3(0,l*0.1,0) if dep<2 else v3(R(-0.2,0.2)*l,-l*0.18,0))
	ad(Kit.tube([a,m,e],r,r*(0.55 if dep<2 else 0.35),10-dep*2,5),"dead",V,0,O1,g)
	if dep>=2: return
	var n:=4 if dep==0 else 2
	for i in n:
		var t:=0.55+0.45*i/(n-1.0); var b:=a.lerp(m,t*2) if t<0.5 else m.lerp(e,t*2-1); var an:=TAU*i/n+R(-0.5,0.5)+dep; var q:=(d*0.55+v3(cos(an),0.25,sin(an))).normalized(); gbr(g,b,q,r*0.62,l*R(0.6,0.8),dep+1)
func nweep(p:Vector3,h:float,sd:int,nl:=120):
	var g:=grp(p,sd*1.7); Kit.rng.seed=70+sd; var s:=1.0 if sd%2==0 else -1.0; var r:=h*0.062
	var pts:=[v3(0,-0.6,0),v3(s*h*0.07,h*0.25,0),v3(-s*h*0.02,h*0.5,0.1),v3(s*h*0.06,h*0.74,0)]
	ad(Kit.tube(pts,r*1.3,r*0.75,16,7),"bk",V,0,O1,g); foot(g,"bk",pts,[Vector2(r*3.0,-0.6),Vector2(r*2.3,r*0.5),Vector2(r*1.7,r*1.7),Vector2(r*1.36,r*3.2),Vector2(r*1.12,r*5.0)])
	for i in 6: var a:=TAU*i/6.0+sd; var d:=v3(cos(a),0,sin(a)); ad(Kit.tube([d*r*0.7+v3(0,r*1.9,0),d*r*2.2+v3(0,r*0.8,0),d*r*4.4+v3(0,-0.5,0)],r*0.55,r*0.18,8,5),"bk",V,0,O1,g)
	var top:Vector3=pts[3]; var lv:=[]; var lw:=nl/6
	for i in 6:
		var a:=TAU*i/6.0+0.3+sd; var d:=v3(cos(a),0,sin(a)); var l:=h*R(0.38,0.48)
		var ar:=[top-v3(0,h*0.05,0),top+d*l*0.4+v3(0,h*0.17,0),top+d*l*0.85+v3(0,h*0.13,0),top+d*l*1.05+v3(0,-h*0.05,0)]; ad(Kit.tube(ar,r*0.55,r*0.16,10,6),"bk",V,0,O1,g); var f:=Kit.smooth(ar,8)
		for j in lw:
			var b:Vector3=f[int(lerpf(0.3,1.0,float(j)/lw)*(f.size()-1))]+v3(R(-1,1),R(-0.4,0.9),R(-1,1))*h*0.06; var yw:=a+R(-1.6,1.6)
			lv.append(Transform3D((Basis(Vector3.UP,-yw+PI*0.5)*Basis(Vector3.RIGHT,R(0.3,1.25))).scaled(O1*h*R(0.085,0.13)),b))
		for j in 2:
			var c:Vector3=f[int([0.62,0.97][j]*(f.size()-1))]; var vl:=h*R(0.24,0.42); ad(Kit.tube([c,c+v3(R(-0.3,0.3),-vl*0.5,0),c+v3(R(-0.3,0.3),-vl,0)],h*0.006,h*0.004,6,4),"vine",V,0,O1,g)
			if j==1 or i%2==0: ad(Kit.lathe(sm2([Vector2(0.001,-h*0.03),Vector2(h*0.018,-h*0.014),Vector2(h*0.012,h*0.008),Vector2(0.001,h*0.028)]),14),"acc",c+v3(0,-vl,0),0,O1,g); hal(p+(c-v3(0,vl,0)).rotated(Vector3.UP,g.rotation.y),h*0.12,0.32)
	# crown on top of the arms
	for i in lw*2: var a:=R(0,TAU); var q:=h*0.3*sqrt(R(0,1)); lv.append(Transform3D((Basis(Vector3.UP,-a+PI*0.5)*Basis(Vector3.RIGHT,R(-0.1,0.7))).scaled(O1*h*R(0.09,0.13)),top+v3(cos(a)*q,h*0.17-q*q/h*0.9+h*R(-0.02,0.05),sin(a)*q)))
	# broad pointed leaf, folded along the middle
	var lf:=Kit.fin(PackedVector3Array([v3(0,0,0),v3(-0.3,0.09,0.3),v3(0,0,0.3),v3(0.3,0.09,0.3),v3(-0.34,0.05,0.62),v3(0,-0.04,0.62),v3(0.34,0.05,0.62),v3(0,-0.18,1.1)]),PackedInt32Array([0,1,2,0,2,3,1,4,2,2,4,5,2,5,3,3,5,6,4,7,5,5,7,6]))
	for i in lv.size(): lv[i]=g.transform*lv[i]
	scatter(lf,kk("big"),lv,0.3)
# ---------- sheets
func lab(t:String,p:Vector3,sz:=24,c:=Color("#12201c")):
	var l:=Label.new(); l.text=t; l.add_theme_font_size_override("font_size",sz); l.add_theme_color_override("font_color",c); l.position=cam.unproject_position(p)-Vector2(400,0); l.size=Vector2(800,40); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; cv.add_child(l)
func sheet(H:float,c:Vector3):
	base("A",v3(-0.5,0.8,0.7),0.1,{"f0":900.0,"f1":2000.0,"grade":0.1},{},1.2)
	for n in root.get_children():
		if n is WorldEnvironment: n.environment.background_mode=Environment.BG_COLOR; n.environment.background_color=Color("#c4dcae")
	pt("floor","#a8c890","#9abc84",{"s":0.1,"con":0.3})
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=H; cam.position=c+v3(0,0,200); cam.look_at_from_position(c+v3(0,0,200),c); cam.current=true
func shelf(y:float,w:float,t:float): add(Kit.blob([["b",V,v3(w,t,0.3),t*0.3,0,0]],t*0.7),"floor",v3(0,y-t,12))
func old(k:String,p:Vector3,s:=1.0,yaw:=0.0): ad(load("res://old/%s.res"%k),"ink",p,yaw,O1*s)
func fin_sheet(): post("tale.gdshader",{"amt":0.0,"soft":0.0,"vig":0.0,"sat":1.08,"con":1.05,"grain":0.0})
func SM():
	sheet(10.4,v3(0,4.45,0)); var ys:=[6.4,3.2,0.0]
	for y in ys: shelf(y,9.6,0.21)
	FLAT=true
	old("tussock_a",v3(-6.6,ys[0],0)); old("reeds",v3(-3.1,ys[0],0)); old("honeybell",v3(0.4,ys[0],0)); var ol:=grp(v3(3.8,ys[0]+0.35,0)); ol.rotation.x=0.45; ad(load("res://old/lily_a.res"),"ink",V,0,O1,ol)
	for m in [1,2]:
		FLAT=m==1; var y:float=ys[m]; Kit.rng.seed=5; ntuft(v3(-7.6,y,0),1.0); ntuft(v3(-6.2,y,0),1.55,9); ntuft(v3(-8.5,y,0),0.6,6)
		ntail(v3(-3.6,y,0),1.0); ntail(v3(-2.4,y,0),0.8); nflower(v3(0.0,y,0),1.0,2); nflower(v3(1.3,y,0),0.8,3)
		var g:=grp(v3(3.8,y+0.35,0)); g.rotation.x=0.45; ad(lilypad(0.95),"lil",V,-1.2,O1,g); curl(v3(6.0,y,0),2.3,0.2,0.0,kk("cu")); curl(v3(7.6,y,0.2),1.3,0.12,0.3,kk("cu"))
	FLAT=false; farmer(v3(8.75,ys[1],0),2.6,1.05,{"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.5,"walk":false}); farmer(v3(8.75,ys[2],0),2.6,1.05,{"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.5,"walk":false})
	fin_sheet()
	var nm:=["Trawa","Pałki","Kwiat akcentu","Lilia (z góry)","Zwinięty pęd (nowy)"]; var xs:=[-6.9,-3.0,0.6,3.8,6.6]
	for i in 5: lab(nm[i],v3(xs[i],-0.36,0),24)
	lab("DZIŚ W GRZE (kształt)",v3(-7.6,9.35,0),24); lab("PROPOZYCJA: czarna plama",v3(-7.2,5.72,0),24); lab("PROPOZYCJA: w farbie",v3(-7.4,2.52,0),24)
func TR():
	sheet(54.0,v3(0,23.5,0)); var ys:=[33.5,16.5,0.0]
	for y in ys: shelf(y,49,0.5)
	FLAT=true
	old("blackroot_b",v3(-33,ys[0],0)); old("gnarl",v3(-3,ys[0],0),1.1); old("weeper_a",v3(29,ys[0],0),0.95)
	for m in [1,2]:
		FLAT=m==1; var y:float=ys[m]; nroot(v3(-37,y,0),14,0); nroot(v3(-26,y,0),11.5,5); ngnarl(v3(-8,y,0),11,2); ngnarl(v3(5,y,0),9,3); nweep(v3(21,y,0),12.5,0); nweep(v3(37,y,0),10.5,3)
	FLAT=false
	for y in ys: farmer(v3(-45,y,0),2.8,1.05,{"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.6,"walk":false})
	fin_sheet()
	lab("Blackroot",v3(-31.5,-1.2,0)); lab("Martwe drzewo",v3(-1.5,-1.2,0)); lab("Wierzba",v3(29,-1.2,0)); lab("DZIŚ W GRZE (kształt)",v3(-16,49.3,0)); lab("PROPOZYCJA: czarna plama",v3(-16,31.8,0)); lab("PROPOZYCJA: w farbie",v3(-16,14.8,0))
# real pixel size at 5, 30 and 100 m (1080 lines, 70 deg): today on top, proposal below
func SD():
	sheet(10.8,v3(0,5.4,0)); var top:=root
	for m in 2:
		var y:float=[5.95,0.55][m]; FLAT=true
		for c in 3:
			var k:float=1.543/[1.0,6.0,20.0][c]; Kit.rng.seed=5; root=grp(v3([-8.6,-2.9,5.9][c],y,0),0,k,top)
			if m==0:
				old("tussock_a",v3(0.7,0,0)); old("reeds",v3(2.0,0,0)); old("honeybell",v3(3.0,0,0))
				if c>0: old("blackroot_b",v3(9,0,0)); old("gnarl",v3(18,0,0)); old("weeper_a",v3(30,0,0))
			else:
				ntuft(v3(0.6,0,0),1.2); ntail(v3(1.8,0,0),1.0); nflower(v3(3.0,0,0),1.0)
				if c>0: nroot(v3(9,0,0),14,0); ngnarl(v3(18,0,0),11,2); nweep(v3(30,0,0),12.5,0)
			FLAT=false; farmer(v3(-0.35 if c==0 else -1.2,0,0),2.6,1.05,{"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.5,"walk":false}); FLAT=true
	root=top; FLAT=false; shelf(5.95,10,0.2); shelf(0.55,10,0.35); fin_sheet()
	for c in 3: lab(["z 5 m","z 30 m","z 100 m"][c],v3([-6.9,0.3,6.8][c],0.52,0))
	lab("DZIŚ W GRZE",v3(-8.3,10.6,0)); lab("PROPOZYCJA",v3(-8.3,5.3,0))
# ---------- landing pad: same footprint as the game model, mast at (-2.4, 0, -1.4)
func pad(p:Vector3,yaw:=0.0,evac:=false,trim:="marsh"):
	var g:=grp(p,yaw)
	add(Kit.lathe(sm2([Vector2(2.2,-0.5),Vector2(2.9,-0.35),Vector2(3.15,-0.05),Vector2(3.1,0.18),Vector2(2.9,0.26),Vector2(2.6,0.25)]),64),"creamd",V,0,O1,g); add(Kit.lathe([Vector2(2.62,0.25),Vector2(0.001,0.25)],64),"cream",V,0,O1,g)
	add(Kit.lathe(sm2([Vector2(2.5,0.24),Vector2(2.52,0.31),Vector2(2.74,0.31),Vector2(2.78,0.22)]),64),"gold",V,0,O1,g)
	# landing sign: ring with three fat wedges
	add(Kit.lathe([Vector2(1.3,0.275),Vector2(1.62,0.275)],48),"yel",V,0,O1,g).cast_shadow=0
	for i in 3: var a:=TAU*i/3.0+0.5; add(Kit.blob([["b",V,v3(0.22,0.05,0.34),0.04,0,0]],0.045),"yel",v3(sin(a)*0.72,0.26,cos(a)*0.72),a,O1,g).cast_shadow=0
	for i in 3:
		var a:=TAU*i/3.0+1.55; var d:=v3(cos(a),0,sin(a)); add(Kit.blob([["c",d*2.9+v3(0,0.02,0),d*3.35+v3(0,-0.2,0),0.33,0.5,0]],0.09),"creamd",V,0,O1,g)
	var m:=v3(-2.15,0.2,-1.25); add(Kit.lathe(sm2([Vector2(0.62,0),Vector2(0.55,0.14),Vector2(0.34,0.26),Vector2(0.26,0.5)]),28),"gold",m,0,O1,g)
	add(Kit.tube([m,m+v3(-0.28,1.0,-0.1),m+v3(-0.24,1.9,-0.1),m+v3(0.0,2.55,0)],0.27,0.18,16,8),"cream",V,0,O1,g)
	var c:=m+v3(0.06,3.2,0); add(Kit.lathe(sm2([Vector2(0.17,-0.72),Vector2(0.42,-0.64),Vector2(0.46,-0.52),Vector2(0.3,-0.5)]),24),"gold",c,0,O1,g)
	var bl_:=add(Kit.blob([["e",V,v3(0.6,0.6,0.6),0,0,0]],0.09),"home",c,0,O1,g); bl_.cast_shadow=0; add(Kit.blob([["e",V,v3(0.17,0.13,0.05),0,0,0]],0.03),"homec",c+v3(-0.2,0.26,0.5),0,O1,g).cast_shadow=0
	for i in 3:
		var pr:=[]
		for q in 11: pr.append(Vector2(0.7+cos(TAU*q/10.0)*0.062,sin(TAU*q/10.0)*0.062))
		var o:=add(Kit.lathe(pr,40),"gold",c,0,O1,g); o.basis=Basis(Vector3.UP,PI*i/3.0+0.3)*Basis(Vector3.RIGHT,PI/2)
	add(Kit.lathe([Vector2(0.2,0.66),Vector2(0.17,0.78),Vector2(0.001,0.92)],18),"gold",c,0,O1,g)
	var w:=p+c.rotated(Vector3.UP,yaw); lamp(w+v3(0,0,0.9),Color("#5af0e4"),4.5 if evac else 2.0,11.0 if evac else 7.0,false); halo(w,4.6 if evac else 2.8,"#5af0e4",0.6 if evac else 0.36)
	for i in 4:   # soft light column: nested additive tubes, brightest in the middle
		var bm:=StandardMaterial3D.new(); bm.shading_mode=0; bm.transparency=1; bm.blend_mode=1; bm.cull_mode=2; bm.albedo_color=Color(0.2,0.85,0.8)*(0.2 if evac else 0.07); bm.disable_receive_shadows=true; mats["beam"]=bm
		var q:float=(0.5 if evac else 0.24)*(0.3+0.28*i); add(Kit.lathe([Vector2(q,0.7),Vector2(q*1.5,30)],28),"beam",c,0,O1,g).cast_shadow=0
	if evac:
		for i in 3: add(Kit.lathe([Vector2(1.0+i*0.55,0),Vector2(1.07+i*0.55,0)],40),"home",c+v3(0,1.4+i*1.5,0),0,O1,g).cast_shadow=0
	if trim=="marsh":
		var a:=2.0; ntuft(p+v3(-3.2,0.0,0.9),0.8); nflower(p+v3(-2.9,-0.05,1.6),0.75,2)
func oldpad(p:Vector3,yaw:=0.0):
	var d:=GLTFDocument.new(); var s:=GLTFState.new(); d.append_from_file("res://old/evac.glb",s); var n:=d.generate_scene(s); n.position=p; n.rotation.y=yaw; root.add_child(n)
	for l in [v3(-0.4,0.6,0.7)]: var q:=OmniLight3D.new(); q.position=p+v3(-4,6,6); q.omni_range=20; q.light_energy=3; root.add_child(q)
	quad(p+v3(-2.4,20,-1.4),Vector2(3.4,34),"#5af0e4",0.5,2,false)
func padscene(k:String,g:={},w:=true,o:=false,ev:=false,gm:=[],n:=1.4):
	base(k,v3(0.5,0.27,-1),0.14,{"f0":14.0,"f1":80.0,"hf":1.4}.merged(g,true),{"cloud":0.8},n)
	if gm.size()>0: pt("ground",gm[0],gm[1],{"s":0.08,"con":1.2}); pt("gr1",gm[2],gm[1],{"s":0.12,"trans":0.8,"base":0.4})
	var h:=func(x,z): return 0.35*Kit.nz(x,2,z,0.12)*smoothstep(3.6,8.0,Vector2(x,z).length())+1.6*smoothstep(12,26,absf(x))-(1.6*smoothstep(-7.0,-11.0,z+x*0.12) if w else -1.0*smoothstep(-20,-50,z))
	gnd(200,220,h,Vector2(0,-40)); if w: waterp(-0.35,Vector2(0,-40),220,0.35,0.6)
	if o: oldpad(V)
	else: pad(V,0.0,ev,"marsh" if w else "none")
	man(v3(2.0,0.27 if not o else 0.2,0.2),-0.5); tgrass(h,2600,Rect2(-12,-6,24,12),0.5,func(x,z): return Vector2(x,z).length()<4.0 or (absf(x-0.8)<2.2 and z>0),-0.1,"gr1"); look(v3(2.4,3.7,8.6),v3(-0.4,1.35,-2),50); return h
func mbg(h:Callable):
	nroot(v3(-10,h.call(-10,-6),-6),11,0); nweep(v3(12,h.call(12,-12),-13),11,1); ngnarl(v3(-3,-0.8,-22),9,2); nroot(v3(4,-0.8,-30),13,5); mist(10,Rect2(-18,-40,36,30),0.4,12,0.34); motes(120,AABB(v3(-8,0.2,-12),v3(16,5,16)),0.03,0.1,MO.fly)
func PAD0(): var h:Callable=padscene("A",{},true,true); mbg(h); end4()
func PAD1(): var h:Callable=padscene("A"); mbg(h); end4()
func PAD2(): var h:Callable=padscene("A"); mbg(h); look(v3(1.2,1.0,4.6),v3(-1.5,2.0,-1.2),62); end4()
func PADN():
	var h:Callable=padscene("N",{"f0":12.0,"f1":70.0},true,false,true,[],0.35); mbg(h); end4()
const MEP:={"top":"#3f86d8","mid":"#e8b4b8","gl":"#ffcf94","haze":"#f3a595","disc":"#fffbe8","cl":"#ffd9cc","up":"#d79aa8","dn":"#5a2c58","sun":"#ffe2b8","tint":"#ffb0a0","acc":"#ffd060","scum":"#ff9a80","deep":"#5a2850","fly":"#fff0d0"}
const NI:={"top":"#04141c","mid":"#123a38","gl":"#3a7a50","haze":"#123c3c","disc":"#c8e890","cl":"#0c2a2c","up":"#1c4a48","dn":"#061416","sun":"#8ac8a0","tint":"#4aa080","acc":"#ff3aa8","scum":"#2a6a3a","deep":"#041418","fly":"#eaff80"}
func PADME(): padscene("ME",{"grade":0.12},false,false,false,["#f4836e","#b04a70","#ff8f7a"]); pt("big","#ff9a88","#b84a80",{"s":0.35,"trans":1.0,"con":0.7}); pt("bk","#6a4470","#2e1a40",{"s":0.22,"sq":Vector2(1.2,0.35),"con":1.3}); nweep(v3(-9,0,-9),8,0); nweep(v3(9,0.5,-17),10,1); end4()
func PADFO():
	padscene("FO",{"grade":0.2},false,false,false,["#6a4ab0","#2a1a58","#8a6ad8"]); pt("trunk","#8a78b8","#3a2c66",{"s":0.12,"sq":Vector2(1.6,0.25),"con":1.3,"base":3.0,"rim":0.8}); bigcap(v3(-9,-0.3,-10),9,5,"cap",["#5af0e0","#2a6a98"]); bigcap(v3(10,0.3,-17),13,7,"cap",["#5af0e0","#2a6a98"]); end4()
func PADPE():
	padscene("PE",{"grade":0.14},false,false,false,["#f4faff","#a0b8e0","#d0e4f8"]); pt("mount","#8a8cb0","#3e4472",{"s":0.035,"con":1.5,"mossy":1.35,"moss":"#f4f8ff"}); mount(v3(-22,-3,-55),20,34,2.0); mount(v3(20,-3,-70),24,40,5.0); end4()
# ---------- round 2: big plants (up to 5x the farmer), new tree and bushes
func gflower(p:Vector3,h:float,sd:=0):   # giant lantern flower: one fat bell over the path, two buds
	var g:=grp(p,sd*0.9+0.2); var s:=1.0 if sd%2==0 else -1.0; var r:=h*0.034
	var pts:=[v3(0,-0.4,0),v3(-s*h*0.05,h*0.3,0),v3(s*h*0.01,h*0.68,0),v3(s*h*0.13,h*0.95,0),v3(s*h*0.29,h*0.96,0),v3(s*h*0.35,h*0.84,0)]
	ad(Kit.tube(pts,r*1.5,r*0.6,14,8),"cu",V,0,O1,g)
	for q in [[pts[5],1.0,0.0],[v3(-s*h*0.2,h*0.6,h*0.03),0.42,0.0],[v3(s*h*0.17,h*0.5,h*0.05),0.3,0.0]]:
		var e:Vector3=q[0]; var k:float=h*0.42*q[1]
		if q[1]<1.0: var b:=v3(-s*h*0.035,e.y-h*0.16,0); ad(Kit.tube([b,b.lerp(e,0.6)+v3(0,h*0.05,0),e+v3(0,h*0.025,0),e],r*0.6,r*0.36,9,6),"cu",V,0,O1,g)
		var c:=grp(e,0,k,g); c.rotation.z=s*0.14
		ad(Kit.lathe(sm2([Vector2(0.001,0.05),Vector2(0.12,0.02),Vector2(0.21,-0.12),Vector2(0.26,-0.3),Vector2(0.4,-0.44),Vector2(0.41,-0.4)]),36,0.1,1.0),"petal",V,0,O1,c)
		ad(Kit.blob([["e",v3(0,-0.45,0),v3(0.085,0.13,0.085),0,0,0]],0.025),"acc",V,0,O1,c); hal(p+(e-v3(0,k*0.42,0)).rotated(Vector3.UP,g.rotation.y),k*1.1,0.3)
	for i in 5: var a:=TAU*i/5.0+0.4; ad(paddle(h*0.3,h*0.11,0.5),"lil",v3(sin(a),0,cos(a))*r,a,O1,g)
func paddle(l:float,w:float,droop:float,rise:=0.95)->ArrayMesh:   # broad wavy leaf: grows up and out along +z, folded middle
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var N:=14
	for i in N+1:
		var t:=float(i)/N; var u:=clampf((t-0.24)/0.76,0,1); var ww:=w*(0.09*(1.0-u)+pow(sin(pow(u,0.62)*PI),0.75)*(1.0+0.1*sin(u*22.0)))
		var c:=v3(0,l*(rise*t-droop*t*t),l*(0.22*t+0.62*t*t))
		for x in [-1.0,-0.55,0.0,0.55,1.0]: v.append(c+v3(ww*x,ww*(0.34*absf(x)-0.2*x*x),0))
	for i in N:
		for j in 4: var a:=i*5+j; ix.append_array([a,a+5,a+1,a+1,a+5,a+6])
	return Kit.fin(v,ix)
func nfan(p:Vector3,h:float,sd:=0):   # bush 1: rosette of huge paddle leaves around a pink cone
	var g:=grp(p,sd*1.1); Kit.rng.seed=110+sd
	for i in 10:
		var inn:=i>=7; var a:=TAU*i/(3.0 if inn else 7.0)+R(-0.15,0.15); var l:=h*(R(0.62,0.72) if inn else R(1.05,1.3)); var d:=v3(sin(a),0,cos(a))
		ad(paddle(l,h*(0.13 if inn else R(0.19,0.24)),0.3 if inn else 1.45,1.2 if inn else 2.0),"big",d*h*0.05,a,O1,g)
		if not inn: ad(Kit.tube([d*h*0.03+v3(0,-0.3,0),d*h*0.05+v3(0,l*0.12,0),d*(h*0.05+l*0.07)+v3(0,l*0.37,0),d*(h*0.05+l*0.2)+v3(0,l*0.56,0)],h*0.04,h*0.018,9,4),"cu",V,0,O1,g)
	ad(Kit.lathe(sm2([Vector2(h*0.05,0),Vector2(h*0.075,h*0.4),Vector2(h*0.12,h*0.62),Vector2(h*0.09,h*0.84),Vector2(h*0.001,h*1.05)]),24,0.12,1.5),"petal",V,0,O1,g); hal(p+v3(0,h*0.85,0),h*0.5,0.25)
func cushion(c:Vector3,r:float,fl:float,sd:int,n:=6)->Array:   # one lumpy flat pad of foliage
	var pr:=[["e",c,v3(r*0.72,r*fl,r*0.72),0,0,0]]
	for i in n: var a:=TAU*i/n+sd*0.7; var q:=r*(0.36+0.09*((i*7+sd)%3)); pr.append(["e",c+v3(cos(a)*r*0.6,-r*0.05*((i+sd)%3),sin(a)*r*0.6),v3(q,r*fl*0.8,q),0,0,r*0.09])
	return pr
func nmound(p:Vector3,h:float,sd:=0):   # bush 2: heavy lumpy mound with thick curling shoots
	var g:=grp(p,sd*1.4); Kit.rng.seed=130+sd; var s:=1.0 if sd%2==0 else -1.0; var pr:=[]
	pr.append_array(cushion(v3(-s*h*0.22,h*0.16,0),h*0.62,0.42,sd)); pr.append_array(cushion(v3(s*h*0.3,h*0.3,h*0.05),h*0.46,0.52,sd+1)); pr.append_array(cushion(v3(-s*h*0.12,h*0.5,-h*0.04),h*0.36,0.56,sd+2,5))
	for q in pr: q[5]=h*0.045
	ad(Kit.blob(pr,h*0.034),"big",V,0,O1,g)
	for q in [[-0.5,0.3,0.62,-1.0],[0.42,0.5,0.55,1.0],[-0.1,0.72,0.42,1.0],[0.12,0.3,0.5,1.0]]:
		var b:=v3(s*q[0]*h,q[1]*h,h*0.12); var l:float=h*q[2]; var d:float=s*q[3]
		ad(Kit.tube([b-v3(0,h*0.12,0),b+v3(d*l*0.08,l*0.45,0),b+v3(d*l*0.36,l*0.74,0),b+v3(d*l*0.68,l*0.6,0),b+v3(d*l*0.68,l*0.36,0)],h*0.05,h*0.022,10,6),"cu",V,0,O1,g)
		var e:=b+v3(d*l*0.68,l*0.3,0); ad(Kit.lathe(sm2([Vector2(0.001,-h*0.1),Vector2(h*0.06,-h*0.045),Vector2(h*0.04,h*0.02),Vector2(0.001,h*0.07)]),16),"acc",e,0,O1,g); hal(p+e.rotated(Vector3.UP,g.rotation.y),h*0.34,0.3)
func nstilt(p:Vector3,h:float,sd:=0):   # new tree: walks on arched roots (you pass under it), swollen trunk, flat cloud pads
	var g:=grp(p,sd*0.8); var s:=1.0 if sd%2==0 else -1.0; var r:=h*0.036; var hub:=v3(0,h*0.33,0)
	for i in 6:
		var a:=TAU*i/6.0+0.25+sd; var d:=v3(cos(a),0,sin(a)); var o:=h*(0.25+0.035*((i*5+sd)%3))
		ad(Kit.tube([hub+v3(0,h*0.05,0),hub+d*o*0.38+v3(0,h*0.02,0),d*o*0.86+v3(0,h*0.17,0),d*o+v3(0,h*0.04,0),d*o*1.16+v3(0,-0.8,0)],r*1.0,r*0.42,12,7),"bk",V,0,O1,g)
	var pts:=[hub-v3(0,h*0.07,0),hub+v3(0,h*0.05,0),v3(-s*h*0.035,h*0.48,0),v3(s*h*0.03,h*0.63,0),v3(0,h*0.8,0)]
	ad(bend(Kit.lathe(sm2([Vector2(r*0.3,-h*0.09),Vector2(r*1.5,-h*0.04),Vector2(r*2.1,h*0.04),Vector2(r*1.9,h*0.1),Vector2(r*1.2,h*0.18),Vector2(r*0.95,h*0.3),Vector2(r*0.7,h*0.45),Vector2(r*0.5,h*0.56)]),24,0.1,0.4),func(q): return q+v3(-s*h*0.035*sin(clampf(q.y/(h*0.5),0,1)*TAU),0,0)),"bk",hub,0,O1,g)
	for q in [[0.0,0.0,0.86,0.2],[0.2,0.1,0.72,0.17],[2.9,0.21,0.66,0.18],[1.7,0.19,0.6,0.15],[4.4,0.2,0.75,0.15],[0.35,0.27,0.53,0.12]]:
		var i:=int(q[2]*100); var rad:float=h*q[1]*(1.25 if q[1]>0.15 else 1.0); var c:=v3(cos(q[0])*rad*s,h*q[2],sin(q[0])*rad)
		if q[1]>0.0: var b:=v3(0,h*(q[2]-0.12),0); ad(Kit.tube([b,b.lerp(c,0.5)-v3(0,h*0.015,0),c-v3(0,h*0.005,0)],r*0.75,r*0.42,10,6),"bk",V,0,O1,g)
		ad(Kit.blob(cushion(c+v3(0,h*0.015,0),h*q[3],0.24,i),h*0.0085),"big",V,0,O1,g)
		for j in 2: var w:Vector3=c+v3(cos(i+j*2.6),0,sin(i+j*2.6))*h*q[3]*0.62; var vl:=h*(0.07+0.035*((i+j)%3)); ad(Kit.tube([w,w-v3(0,vl*0.5,0),w-v3(0,vl,0)],h*0.0045,h*0.0035,6,3),"vine",V,0,O1,g); ad(Kit.lathe(sm2([Vector2(0.001,-h*0.022),Vector2(h*0.013,-h*0.01),Vector2(h*0.009,h*0.006),Vector2(0.001,h*0.02)]),14),"acc",w-v3(0,vl,0),0,O1,g); hal(p+(w-v3(0,vl,0)).rotated(Vector3.UP,g.rotation.y),h*0.075,0.3)
func bgrass(p:Vector3,h:float,sd:=0):   # giant grass, twice the farmer
	Kit.rng.seed=150+sd; var g:=grp(p,sd*1.0)
	for i in 9: var a:=TAU*i/9.0+R(-0.25,0.25); var q:=h*R(0.75,1.1); ad(bl(q,h*0.17,q*0.5),"gr1",v3(sin(a),0,cos(a))*h*0.09,a,O1,g,R(0.0,0.2))
func sman(p:Vector3): var f:=FLAT; FLAT=false; farmer(p,2.7,1.05,{"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.5,"walk":false}); FLAT=f
func dash(y:float,x0:float,x1:float,k:="acc"): for i in int((x1-x0)/1.2): add(Kit.blob([["b",V,v3(0.3,0.035,0.03),0.02,0,0]],0.05),k,v3(x0+i*1.2,y,-14))
func SZ():
	sheet(30.6,v3(0,12.2,0)); var ys:=[14.6,0.0]
	for m in 2:
		FLAT=m==0; var y:float=ys[m]; shelf(y,26,0.55); Kit.rng.seed=5
		dash(y+2.0,-24.5,25); dash(y+10.0,-24.5,25)
		sman(v3(-23.6,y,0)); ntuft(v3(-22.2,y,0),0.6); ntuft(v3(-21.0,y,0),1.3); nflower(v3(-19.6,y,0),1.0,2); ntail(v3(-17.9,y,0),1.0); curl(v3(-16.5,y,0),2.3,0.2,0.0,kk("cu"))
		bgrass(v3(-13.5,y,0),4.2); Kit.rng.seed=6; ntail(v3(-9.4,y,0),2.7); nfan(v3(-3.7,y,0),5.2); nmound(v3(5.0,y,0),4.6); curl(v3(12.0,y,0),8.0,0.62,0.0,kk("cu")); gflower(v3(19.4,y,0),10.0)
		sman(v3(8.9,y,3)); sman(v3(16.6,y,3))
	fin_sheet(); var nm:=["Małe rośliny jak dotąd","Wielka trawa","Wielkie pałki","NOWY krzew: Wachlarz","NOWY krzew: Kłąb","Wielki pęd","Kwiat-latarnia"]; var xs:=[-19.8,-13.5,-9.2,-3.7,4.8,12.8,20.2]; var hs:=["0,5–2,3 m","4 m","6 m","5 m","5 m","9 m","10 m"]
	for i in 7: lab(nm[i]+", "+hs[i],v3(xs[i],-1.25 if i%2==0 else -1.95,0),20)
	for y in ys: lab("1× farmer",v3(23.6,y+2.7,0),18); lab("5× farmer",v3(-22.8,y+10.75,0),20)
func TR2():
	sheet(62,v3(0,27.4,0)); var ys:=[30.5,0.0]
	for m in 2:
		FLAT=m==0; var y:float=ys[m]; shelf(y,54,0.6)
		nroot(v3(-47,y,0),7,1); nroot(v3(-39,y,0),13,0); nroot(v3(-26,y,0),21,2); ngnarl(v3(-15,y,0),5,3); ngnarl(v3(-7.5,y,0),12,2); nweep(v3(4,y,0),8,3); nweep(v3(17,y,0),17,0); nstilt(v3(40,y,0),25,0)
		for x in [-51.5,-32.0,10.5,40.0]: sman(v3(x,y,4))
	fin_sheet(); var nm:=["Blackroot: 7, 13 i 21 m","Martwe drzewo: 5 i 12 m","Wierzba: 8 i 17 m","NOWE drzewo na szczudłach: 25 m"]; var xs:=[-36.0,-11.0,12.0,38.0]
	for i in 4: lab(nm[i],v3(xs[i],-1.5,0),22)
func NEW():   # eye-level look at the new tree and bushes
	base("A",v3(-0.45,0.3,-1),0.13,{"grade":0.3,"f0":14.0,"f1":95.0,"rim":0.8,"hf":1.6},{"cloud":0.8},1.6); marsh_floor_mat()
	var h:=func(x,z): return 0.35*Kit.nz(x,2,z,0.12)+1.2*smoothstep(14,30,absf(x))-1.3*smoothstep(-24.0,-30.0,z)
	gnd(220,220,h,Vector2(0,-40)); waterp(-0.4,Vector2(0,-60),220,0.35,0.6)
	nstilt(v3(3,-0.1,-15),24,0); nfan(v3(-7.6,-0.1,-4.5),5.0); nmound(v3(9.8,-0.1,-3.5),4.4,1); gflower(v3(-4.6,-0.1,-12.5),9.5); nroot(v3(-17,0,-22),20,2); nweep(v3(22,0,-28),15,1); ngnarl(v3(-9,-0.7,-32),6,2); bgrass(v3(5.8,-0.1,0.3),3.2,1)
	man(v3(0.6,h.call(0.6,-1.5),-1.5),-0.1,true); lamp(v3(1.2,1.1,-2),Color("#fff0a0"),2.0,5.5,false)
	tgrass(h,3600,Rect2(-14,-12,28,20),0.55,func(x,z): return absf(x-0.6)<2.2,-0.3,"gr1"); mist(10,Rect2(-22,-46,44,34),0.7,14,0.34); motes(140,AABB(v3(-10,0.1,-18),v3(20,7,22)),0.03,0.11,MO.fly); look(v3(1.6,2.6,10.5),v3(0.4,5.2,-9),64); end4()
func marsh_floor_mat(): pt("ground","#6a9a42","#2c5232",{"s":0.09,"con":1.2})
# ---------- full trial frame
func glb(f:String,p:Vector3,yaw:float,s:=1.0):
	var d:=GLTFDocument.new(); var st:=GLTFState.new(); d.append_from_file("res://old/%s.glb"%f,st); var n:Node3D=d.generate_scene(st); n.position=p; n.rotation.y=yaw; n.scale=O1*s; root.add_child(n)
	for m in n.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var q:String=m.mesh.surface_get_material(i).resource_name; m.set_surface_override_material(i,M("spit" if q.contains("Sac") else ("eye" if q.contains("Eye") else "vc")))
func MAR():
	base("A",v3(-0.2,0.27,-1),0.15,{"grade":0.36,"f0":9.0,"f1":95.0,"rim":0.8,"hf":1.6},{"cloud":0.8},1.5)
	pt("limb","#2c4a40","#0c1c20",{"s":0.16,"con":1.5,"rim":0.9,"mossy":0.5,"moss":"#4a7a30"}); pt("bone","#e8e8c0","#90a078",{"s":0.4,"rim":1.0,"fm":0.66}); pt("shell","#3f8a80","#0f3f48",{"s":0.06,"fm":0.55,"rim":0.4}); pt("ground","#6a9a42","#2c5232",{"s":0.09,"con":1.2}); pt("vc","#ffffff","#e8f0d0",{"s":0.8,"con":0.4,"grade":0.1,"rim":1.4}); pt("spit","#d8ff4a","#d8ff4a",{"glow":0.3,"grade":0.0})
	waterp(0.0,Vector2(0,-40),260,0.3,0.58)
	var h:=func(x,z): return -0.9+1.9*smoothstep(-7.0,-1.0,z+Kit.nz(x,0,z,0.1)*3.0-x*0.18-1.0)+1.8*smoothstep(15,27,absf(x)+Kit.nz(x,5,z,0.1)*5)+Kit.nz(x,2,z,0.3)*0.1+7.6*exp(-(pow((x+7)/13.0,2)+pow((z+44)/8.0,2)))+1.2*smoothstep(-34,-60,z)
	gnd(260,250,h,Vector2(0,-60))
	for i in 9:
		var x:=-13.0+i*1.75; var hh:=7.6-absf(i-3.4)*0.95; var y:float=h.call(x,-43); add(Kit.tube([v3(x,y-0.8,-42),v3(x-0.8,y+hh*0.55,-41.2),v3(x+0.2,y+hh,-43.4),v3(x+1.2,y+hh*0.94,-45.2)],0.46,0.16,10,6),"bone")
	shell(v3(25,9.5,-84),13,-0.25,"shell",0.6)
	add(Kit.tube([v3(19,2.0,1.0),v3(15.4,9.4,-5.0),v3(10.6,10.6,-11.0),v3(7.2,6.8,-15.0),v3(5.6,1.4,-17.0),v3(5.0,-1.0,-17.6)],2.3,1.0,18,12),"limb")
	for i in 4: add(Kit.tube([v3(5.8,1.6,-16.8),v3(5.0-i*0.9,1.0,-15.6+i*0.5),v3(4.0-i*1.1,-0.5,-14.6+i*0.6)],0.42,0.12,8,6),"limb")
	add(Kit.tube([v3(12.8,9.9,-6.1),v3(11.0,10.2,-8.5),v3(9.6,9.0,-10.2)],0.13,0.07,8,6),"acc").cast_shadow=0; halo(v3(11,10,-7.6),3.4,MO.acc,0.36)
	nweep(v3(-9.5,h.call(-9.5,-3.0)-0.2,-3.0),12,0,110); nweep(v3(-24,h.call(-24,-28),-28),15,3,90); nstilt(v3(7.5,-0.6,-50),25,0); nweep(v3(27,h.call(27,-34),-34),13,1,90)
	nroot(v3(-15.5,h.call(-15.5,-15),-15),13,0); nroot(v3(15,-0.8,-30),21,5); nroot(v3(-21,-0.3,-44),22,2); ngnarl(v3(-4.4,-0.7,-13.5),7.5,2); ngnarl(v3(1.5,-0.8,-30),5,5)
	gflower(v3(9.4,h.call(9.4,-3.0)-0.1,-3.0),8.2,7); nmound(v3(11.6,h.call(11.6,-8.5)-0.2,-8.5),4.4,1); nfan(v3(-7.6,h.call(-7.6,-0.2)-0.1,-0.2),3.6); nfan(v3(9.0,-0.5,-17.0),5.0,1); curl(v3(-10.5,-0.6,-19),8.5,0.62,0.0,"cu"); gflower(v3(-13.5,-0.5,-25),10.0,0)
	var px:=0.0; man(v3(px,h.call(px,3.4),3.4),-0.1,true); lamp(v3(px+0.6,h.call(px,3.4)+1.0,2.9),Color("#fff0a0"),2.0,5.5,false); halo(v3(px+0.48,h.call(px,3.4)+0.85,2.85),1.5,"#fff0b0",0.45)
	var way:=func(x,z): return h.call(x,z)<0.06 or absf(x-0.2-0.12*(z-3))<2.3 or Vector2(x-1.5,z+0.5).length()<3.6
	Kit.rng.seed=9; tgrass(h,5200,Rect2(-13,-3,26,13),0.6,way,-0.45,"gr1")
	for q in [[-6.6,5.0,1.5],[-5.0,6.2,1.7],[5.6,5.9,1.7],[7.4,3.6,1.5],[-8,2.4,1.4],[4.6,7.0,1.2],[-3.4,7.2,1.3],[-4.3,5.2,1.3],[3.9,5.2,1.2]]: ntuft(v3(q[0],h.call(q[0],q[1])-0.03,q[1]),q[2],9)
	for q in [[-3.9,3.6,1.05],[-5.2,3.3,0.9],[-4.5,1.4,0.9],[5.0,3.6,1.05],[6.3,2.2,0.95],[6.0,4.4,0.8]]: nflower(v3(q[0],h.call(q[0],q[1])-0.03,q[1]),q[2],3 if q[2]<1.0 else 2)
	for q in [[-7.0,-3.6],[-6.0,-4.6],[-7.8,-5.0],[-5.4,-5.8],[-8.8,-6.4],[-6.6,-6.8]]: ntail(v3(q[0],-0.25,q[1]),R(0.9,1.15))   # dense only at the leech bed
	for q in [[2.6,-7.5,0.95],[4.3,-8.6,1.2],[-1.8,-8.2,0.8],[0.6,-10.8,1.1],[7.6,-10,0.9]]: add(lilypad(q[2]),"lil",v3(q[0],0.03,q[1]),R(0,6))
	curl(v3(-7.4,h.call(-7.4,3.4)-0.1,3.4),2.8,0.24,0.2,"cu"); bgrass(v3(8.3,h.call(8.3,2.6)-0.1,2.6),2.6,2)
	glb("puffer_frog",v3(3.3,h.call(3.3,0.9),0.9),-0.5,1.35); glb("puffer_frog",v3(-2.2,h.call(-2.2,-0.9),-0.9),0.5,1.35); glb("shoebill",v3(3.4,-0.0,-12.0),-0.3,1.0)
	mist(12,Rect2(-20,-46,40,34),0.7,14,0.34); shafts(v3(-3,7,-16),4,2.2,18,0.18,-0.3); motes(160,AABB(v3(-10,0.1,-18),v3(20,6,22)),0.03,0.11,MO.fly); look(v3(1.0,2.7,9.8),v3(0.5,2.9,-9),56); end4()
# ---------- cattail heads: 0 = today, 1 = claw pod, 2 = stacked beads (stems, count and places never change)
func thead(g:Node3D,t:Vector3,d:Vector3,u:float,st:int,sd:int):
	var o:=grp(t,sd*1.3,u,g); o.basis=Basis(Quaternion(Vector3.UP,d.normalized()))*o.basis
	if st==0: ad(Kit.lathe(sm2([Vector2(0.03,-0.18),Vector2(0.09,-0.13),Vector2(0.092,0.05),Vector2(0.086,0.2),Vector2(0.055,0.28),Vector2(0.001,0.31)]),16),"tail",V,0,O1,o); return
	if st==1:
		ad(Kit.lathe(sm2([Vector2(0.035,-0.2),Vector2(0.1,-0.1),Vector2(0.115,0.02),Vector2(0.075,0.1),Vector2(0.001,0.12)]),16,0.05,1.0),"tail",V,0,O1,o)
		for i in 3:
			var a:=TAU*i/3.0; var q:=v3(cos(a),0,sin(a)); ad(Kit.tube([q*0.06+v3(0,-0.02,0),q*0.17+v3(0,0.1,0),q*0.19+v3(0,0.27,0),q*0.07+v3(0,0.42,0),q*-0.01+v3(0,0.45,0)],0.058,0.008,9,5),"tail",V,0,O1,o)
		ad(Kit.blob([["e",v3(0,0.2,0),v3(0.065,0.085,0.065),0,0,0]],0.02),"acc",V,0,O1,o)
	if st==2:
		for q in [[-0.12,0.135],[0.05,0.11],[0.19,0.082]]: ad(Kit.lathe(sm2([Vector2(0.03,q[0]-q[1]*0.62),Vector2(q[1],q[0]-q[1]*0.18),Vector2(q[1]*0.92,q[0]+q[1]*0.2),Vector2(0.028,q[0]+q[1]*0.55)]),18),"tail",V,0,O1,o)
		ad(Kit.lathe(sm2([Vector2(0.02,0.24),Vector2(0.05,0.31),Vector2(0.03,0.39),Vector2(0.001,0.44)]),12),"acc",V,0,O1,o)
	hal(g.position+(t).rotated(Vector3.UP,g.rotation.y)+v3(0,0.2*u,0),0.6*u,0.22)
func tcl(p:Vector3,h0:float,n:int,st:int,sd:int):
	Kit.rng.seed=300+sd; var g:=grp(p,sd*1.0); var u:=h0/1.9
	for i in n:
		var a:=TAU*i/n+R(-0.4,0.4); var q:=v3(cos(a),0,sin(a)); var h:=h0*R(0.72,1.12); var t:=q*(0.18*u+h*0.1)+v3(0,h,0); var m:=q*0.18*u+v3(0,h*0.5,0)
		ad(Kit.tube([q*0.14*u+v3(0,-0.4,0),m,t],0.042*u,0.03*u,8),"stem",V,0,O1,g); thead(g,t,(t-m),u,st,i+sd)
	for i in 2: ad(bl(h0*0.62,0.13*u,0.4*h0*0.62),"gr1",V,R(0,6),O1,g)
func TL():
	sheet(20.4,v3(0,7.7,0)); var ys:=[9.3,0.0]
	for m in 2:
		var y:float=ys[m]; shelf(y,16.2,0.45); sman(v3(-15.4,y,0))
		for k in 3: FLAT=m==0; var x:float=-11.6+k*10.4; tcl(v3(x,y,0),1.9,4,k,3); tcl(v3(x+4.2,y,0),5.6,4,k,8)
	FLAT=false; fin_sheet()
	for k in 3: lab(["DZIŚ","A: szpon","B: paciorki"][k],v3(-9.4+k*10.4,-1.1,0),26)
func tlscene(st:int):
	base("A",v3(-0.35,0.27,-1),0.15,{"grade":0.36,"f0":11.0,"f1":110.0,"rim":0.8,"hf":1.6},{"cloud":0.8},1.5); marsh_floor_mat(); Kit.rng.seed=4
	var h:=func(x,z): return -0.55+1.2*smoothstep(1.0,4.5,z+x*0.25+Kit.nz(x,0,z,0.1)*2.0)+1.6*smoothstep(-26,-44,z)+1.4*smoothstep(16,28,absf(x))
	gnd(220,220,h,Vector2(0,-40)); waterp(0.0,Vector2(0,-40),220,0.35,0.6)
	nroot(v3(-15,-0.5,-17),14,0); nroot(v3(13,-0.5,-26),19,3); nweep(v3(24,0,-34),14,1,90)
	for q in [[-4.6,-2.6,0],[3.4,-1.8,1],[-2.2,-6.2,2],[1.6,-7.4,3],[5.6,-6.0,4],[-6.4,-8.0,5],[-0.2,-11.0,6],[4.0,-12.0,7],[-4.2,-13.0,8]]: tcl(v3(q[0],0,q[1]),R(1.7,2.2),4,st,q[2])
	for q in [[-7.4,-5.0,9],[7.6,-9.0,10],[-1.8,-16.5,11]]: tcl(v3(q[0],0,q[1]),5.6,4,st,q[2])
	man(v3(0.3,h.call(0.3,1.6),1.6),-0.1); tgrass(h,1500,Rect2(-9,1,18,6),0.5,func(x,z): return h.call(x,z)<0.1 or absf(x)<2.4,-0.3,"gr1"); mist(8,Rect2(-20,-40,40,28),0.6,13,0.3); look(v3(0.9,2.5,6.6),v3(0.2,2.0,-6),70); end4()
func TL0(): tlscene(0)
func TLA(): tlscene(1)
func TLB(): tlscene(2)
