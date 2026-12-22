extends "res://main3.gd"
# The same four places, the same camera, drawn twice: RM = chunky painted platformer, not RM = storybook film.
var RM:=false
func _init(): frames=["FA_R","FA_S","MA_R","MA_S","FO_R","FO_S","PE_R","PE_S"]
var MX:=false
var VIV:=1.0   # how much of the saturated platformer colour this place gets
func FA_M(): RM=false; MX=true; VIV=1.0; FA()
func MA_M(): RM=false; MX=true; VIV=0.45; MA()
func FO_M(): RM=false; MX=true; VIV=1.0; FO()
func PE_M(): RM=false; MX=true; VIV=0.6; PE()
func FA_R(): RM=true; FA()
func FA_S(): RM=false; FA()
func MA_R(): RM=true; MA()
func MA_S(): RM=false; MA()
func FO_R(): RM=true; FO()
func FO_S(): RM=false; FO()
func PE_R(): RM=true; PE()
func PE_S(): RM=false; PE()
const M4:={
"FA":{"top":"#4a86dc","mid":"#a9c4f4","gl":"#ffe2c0","haze":"#bcd4ea","disc":"#fffaf0","cl":"#e8e4f8","up":"#9cc0dc","dn":"#4a5078","sun":"#fff0cc","tint":"#a8e8d8","acc":"#ff6aa8","scum":"#8ad0c0","deep":"#2a7a98","fly":"#fff6c0"},
"FO":{"top":"#140c30","mid":"#3c2470","gl":"#9a7ae8","haze":"#4c3486","disc":"#c8b0ff","cl":"#2a1a58","up":"#5a4a98","dn":"#120a26","sun":"#b8a0ff","tint":"#8a70d8","acc":"#ff5ab8","scum":"#3a2a78","deep":"#120a30","fly":"#a8fff0"},
"PE":{"top":"#2f62b4","mid":"#8fb8e4","gl":"#ffd8b0","haze":"#a8c4e4","disc":"#fff8e8","cl":"#f0f4fc","up":"#90b4e0","dn":"#3a4a78","sun":"#ffe6c4","tint":"#b0ccf0","acc":"#ff8a3a","scum":"#eef6ff","deep":"#1c5aa0","fly":"#ffffff"}}
func mood4(k:String,sd:Vector3,r:float,g:={},sk:={},se:=1.2):
	if RM: g=g.duplicate(); g["f0"]=g.get("f0",10.0)*1.7; g["f1"]=g.get("f1",90.0)*1.5; g["fm"]=0.82; g["hf"]=0.0; g["grade"]=g.get("grade",0.3)*0.35; g["rim"]=0.15; se*=1.0; sk=sk.duplicate(); sk["puffy"]=1.0
	if MX: g=g.duplicate(); g["f0"]=g.get("f0",10.0)*lerpf(1.1,1.35,VIV); g["f1"]=g.get("f1",90.0)*lerpf(1.05,1.25,VIV); g["fm"]=g.get("fm",0.95)*lerpf(1.0,0.93,VIV); g["grade"]=g.get("grade",0.3)*lerpf(0.85,0.3,VIV); g["rim"]=g.get("rim",0.8)*0.75
	mood(k,sd,r,g,sk,se)
func pick_mood(k:String)->Dictionary: return M4[k] if M4.has(k) else MOOD[k]
func pt(k:String,a:String,b:String,o:={}):
	if RM:
		o=o.duplicate(); o["con"]=o.get("con",1.0)*1.5; o["trans"]=o.get("trans",0.0)*0.35
		if o.has("rim"): o["rim"]=o["rim"]*0.25
		if o.has("base"): o["base"]=o["base"]*1.4
	if MX:
		o=o.duplicate(); o["con"]=o.get("con",1.0)*1.3
		if k!="hullw" and k!="spot":
			var ca:=Color(a); var cb:=Color(b); ca.s=minf(ca.s*(1.0+0.22*VIV),1.0); cb.s=minf(cb.s*(1.0+0.16*VIV),1.0); a="#"+ca.to_html(false); b="#"+cb.to_html(false)
	super.pt(k,a,b,o)
func gtree(p:Vector3,h:float,r:float,o:={}):
	o=o.duplicate()
	if RM: o["seg"]=7; o["n"]=int(o.get("n",90)*0.34); o["ls"]=o.get("ls",0.075)*1.9; o["vines"]=mini(o.get("vines",2),1); o["roots"]=4; r*=1.15
	elif MX: o["seg"]=10; o["n"]=int(o.get("n",90)*0.62); o["ls"]=o.get("ls",0.075)*1.5; o["vines"]=mini(o.get("vines",2),2); o["roots"]=5; r*=1.25
	else: o["n"]=int(o.get("n",90)*1.3)
	super.gtree(p,h,r,o)
func tgrass(h:Callable,n:int,area:Rect2,hh:float,skip:=Callable(),dens:=-0.3,k:="grass"):
	if RM: grass(h,k,int(n*0.075),area,hh*1.25,hh*0.42,dens,skip,4)
	elif MX: grass(h,k,int(n*0.5),area,hh*1.12,hh*0.26,dens,skip,6)
	else: grass(h,k,n,area,hh,hh*0.16,dens,skip,6)
func mist(n:int,area:Rect2,y:float,w:float,al:=0.35,col:=""):
	if not RM: super.mist(int(n*0.7) if MX else n,area,y,w,al*(0.8 if MX else 1.0),col)
func shafts(c:Vector3,n:int,w:float,l:float,al:float,ang:float):
	if not RM: super.shafts(c,n,w,l,al,ang)
func motes(n:int,box:AABB,s0:float,s1:float,col:String,al:=1.0): super.motes(n/8 if RM else n,box,s0,s1,col,al)
func sg(n:int)->int: return maxi(int(n*0.3),7) if RM else (maxi(int(n*0.6),9) if MX else n)
func cel(c:float)->float: return c*1.7 if RM else c
func halo(p:Vector3,s:float,col:String,al:float): quad(p,Vector2(s,s)*(0.7 if RM else 1.0),col,al*(0.8 if RM else 1.0),0)
func man(p:Vector3,yaw:float,lampy:=false):
	farmer(p,yaw,1.05,({"legs":0.62,"bulk":1.24,"head":0.265,"hat":0.6,"cell":0.026} if MX else {"legs":0.56,"bulk":1.36,"head":0.29,"hat":0.62,"cell":0.034} if RM else {"legs":0.7,"bulk":1.12,"head":0.24,"hat":0.56}).merged({"walk":not lampy,"lamp":lampy}))
func gnd(sz:float,res:int,h:Callable,c:Vector2,k:="ground",p:=V): add(Kit.ground(sz,int(res*0.34) if RM else res,h,c),k,p)
func end4(s:={}):
	if RM: post("tale.gdshader",{"amt":0.12,"soft":0.0,"vig":0.18,"sat":1.18,"grain":0.0,"con":1.12})
	elif MX: lite(); post("tale.gdshader",{"amt":0.32,"soft":0.12,"vig":0.36,"sat":1.05+0.13*VIV,"con":1.1,"grain":0.0})
	else: lite(); post("tale.gdshader",{"amt":0.42,"soft":0.2,"vig":0.45}.merged(s,true))
	if RM: lite()
func pl(k:String,c1:String,c2:String,o:={}): pt(k,c1,c2,o)
# coiled fossil shell on the horizon
func shell(p:Vector3,r:float,yaw:float,k:="shell",rot:=0.0):
	var pts:=[]; var T:=3.1
	for i in 73:
		var t:float=0.06+0.94*i/72.0; var a:float=t*T*TAU+rot; pts.append(v3(cos(a)*r*t*t,sin(a)*r*t*t,0))
	add(Kit.tube(pts,r*0.02,r/T*0.98,sg(20),1 if RM else 2),k,p,yaw)
	for i in 34:
		var t:float=0.4+0.6*i/33.0; var a:float=t*T*TAU+rot; var d:=v3(cos(a),sin(a),0); var rr:float=r*t/T; add(Kit.lathe([Vector2(rr*0.98,-rr*0.09),Vector2(rr*1.07,0),Vector2(rr*0.98,rr*0.09)],sg(20)),k,p+(d*r*t*t).rotated(Vector3.UP,yaw)).transform.basis=Basis(Vector3.UP,yaw)*Basis(v3(0,0,1),a)
func ring(p:Vector3,r:float,yaw:float):
	var g:=grp(p,yaw); var pr:=[]
	for i in 9: pr.append(Vector2(r+cos(TAU*i/8.0+0.39)*r*0.16,sin(TAU*i/8.0+0.39)*r*0.15))
	add(Kit.lathe(pr,sg(56)+4),"stone",V,0,Vector3.ONE,g,PI/2)
	sm("port","portal.gdshader",{"a":"#5af0e8","b":"#1a9ac8","r":r,"hard":1.0 if RM else 0.0}); add(Kit.lathe([Vector2(0.01,0),Vector2(r*0.92,0)],sg(48)+4),"port",V,0,Vector3.ONE,g,PI/2).cast_shadow=0
	for i in 12:
		var a:=TAU*i/12.0; add(Kit.blob([["b",V,v3(r*0.07,r*0.05,r*0.19),r*0.02,0,0]],r*0.035),"metal",v3(cos(a)*r,sin(a)*r,0),0,Vector3.ONE,g,0,a+PI/2)
	for i in 3: add(Kit.lathe([Vector2(0.01,0.3),Vector2(r*(1.0+i*0.24),0.3),Vector2(r*(1.05+i*0.24),0)],sg(30)),"stone",v3(0,-r*0.9-i*0.28,0),0,v3(1,1,0.6),g)
	halo(p+v3(0,0,0.5),r*4.0,"#70f0f0",0.35)
func rocket(p:Vector3,s:float):
	var g:=grp(p,0.5,s); var n:=sg(48)
	add(Kit.lathe([Vector2(0.001,0.3),Vector2(4.0,0.3),Vector2(4.2,0.12),Vector2(4.2,-0.3)],10),"stone",V,0,Vector3.ONE,g); add(Kit.lathe([Vector2(3.5,0.33),Vector2(3.8,0.33)],10),"gold",V,0,Vector3.ONE,g)
	add(Kit.lathe(sm2([Vector2(1.5,1.5),Vector2(2.2,1.9),Vector2(2.5,3.0),Vector2(2.35,4.6),Vector2(1.75,5.9),Vector2(0.95,6.6)]),n),"hullw",V,0,Vector3.ONE,g); add(Kit.lathe(sm2([Vector2(0.98,6.5),Vector2(1.0,7.1),Vector2(0.7,7.5),Vector2(0.001,7.6)]),n),"gold",V,0,Vector3.ONE,g)
	for y in [2.2,4.9]: add(Kit.lathe([Vector2(2.2 if y>3 else 2.32,y-0.14),Vector2(2.38 if y>3 else 2.46,y),Vector2(2.2 if y>3 else 2.4,y+0.14)],n),"gold",V,0,Vector3.ONE,g)
	add(Kit.lathe([Vector2(0.9,1.6),Vector2(1.3,0.8),Vector2(1.2,0.75)],n),"boot",V,0,Vector3.ONE,g); add(Kit.tube([v3(0,7.5,0),v3(0,8.8,0)],0.05,0.03,6),"metal",V,0,Vector3.ONE,g)
	for i in 4:
		var a:=TAU*i/4.0+0.5; var d:=v3(cos(a),0,sin(a)); add(Kit.tube([d*1.9+v3(0,2.0,0),d*2.9+v3(0,1.4,0),d*3.1+v3(0,0.35,0)],0.17,0.13,sg(12)),"metal",V,0,Vector3.ONE,g); add(Kit.lathe([Vector2(0.001,0.2),Vector2(0.45,0.14),Vector2(0.5,0)],sg(18)),"metal",d*3.1+v3(0,0.3,0),0,Vector3.ONE,g)
	var w:=grp(v3(0,3.9,0),0.35,1.0,g)
	add(Kit.lathe([Vector2(0.001,0.1),Vector2(0.55,0.08)],sg(28)),"win",v3(0,0,2.42),0,Vector3.ONE,w,PI/2); add(Kit.lathe([Vector2(0.52,0),Vector2(0.55,0.2),Vector2(0.75,0.2),Vector2(0.78,0)],sg(28)),"gold",v3(0,0,2.32),0,Vector3.ONE,w,PI/2)
func hut(p:Vector3,yaw:float,s:float):
	var g:=grp(p,yaw,s); var O:=Vector3.ONE; var pr:=[Vector2(0.001,0),Vector2(1.6,0.05),Vector2(1.7,0.3)]
	for i in 9: pr.append(Vector2(1.7,0.3+i*0.5)); pr.append(Vector2(1.82,0.45+i*0.5)); pr.append(Vector2(1.7,0.6+i*0.5))
	pr.append_array([Vector2(1.6,4.9),Vector2(0.9,5.25),Vector2(0.001,5.35)]); add(Kit.lathe(pr,sg(40)),"hullw",v3(0.8,1.0,-0.4),0,O,g,0,-PI/2)
	add(Kit.blob([["b",v3(-0.7,1.25,0),v3(1.5,1.35,1.35),0.12,0,0]],cel(0.09)),"wood",V,0,O,g)
	var rf:=Kit.lathe(sm2([Vector2(1.9,2.3),Vector2(2.35,2.15),Vector2(2.4,2.3),Vector2(1.55,3.1),Vector2(0.8,4.1),Vector2(0.3,5.0),Vector2(0.02,5.5)]),sg(30),0.05,1.0); add(bend(rf,func(q): return q+v3(-maxf(q.y-3.0,0)*maxf(q.y-3.0,0)*0.16,-maxf(q.y-4.4,0)*0.3,0)),"roof",v3(-0.7,0,0),0,O,g)
	add(Kit.blob([["c",v3(-1.2,0.5,1.32),v3(-1.2,1.15,1.32),0.5,0.5,0]],cel(0.07)),"door",V,0,O,g)
	add(Kit.lathe([Vector2(0.001,0.08),Vector2(0.36,0.06)],sg(20)),"win",v3(0.15,1.45,1.38),0,O,g,PI/2); add(Kit.lathe([Vector2(0.34,0),Vector2(0.36,0.14),Vector2(0.5,0.14),Vector2(0.52,0)],sg(20)),"bark",v3(0.15,1.45,1.32),0,O,g,PI/2)
	add(Kit.tube([v3(2.2,2.4,-0.4),v3(2.2,3.6,-0.4),v3(2.5,4.1,-0.4)],0.24,0.2,sg(12)),"metal",V,0,O,g)
	for x in [-2.0,-0.4]: add(Kit.tube([v3(x,0,2.3),v3(x*1.02,1.9,2.2)],0.09,0.08,sg(9)),"bark",V,0,O,g)
	add(Kit.blob([["b",v3(-1.2,1.98,1.85),v3(1.05,0.06,0.65),0.04,0,0]],cel(0.07)),"roof",V,0,O,g,0.12); add(Kit.blob([["b",v3(-1.2,0.1,1.95),v3(1.0,0.1,0.65),0.04,0,0]],cel(0.07)),"wood",V,0,O,g)
func ribbon(h:Callable,pts:Array,w:float,k:="path"):
	var q:=Kit.smooth(pts,14); var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var n:=q.size()
	for i in n:
		var t:Vector3=(q[mini(i+1,n-1)]-q[maxi(i-1,0)]).normalized(); var s:=v3(t.z,0,-t.x)
		for j in 5:
			var e:float=(j-2)/2.0; var ww:=w*(1.0+0.28*Kit.nz(q[i].x,j*9.0,q[i].z,0.5)*absf(e)*2.0); var a:Vector3=q[i]+s*e*ww*0.5; a.y=h.call(a.x,a.z)+0.05*(1.0-absf(e))-0.02*absf(e)+0.02; v.append(a)
	for i in n-1:
		for j in 4: var a:=i*5+j; ix.append_array([a,a+1,a+5,a+1,a+6,a+5])
	add(Kit.fin(v,ix),k).cast_shadow=0
func fence(h:Callable,a:Vector3,b:Vector3,n:int):
	var up:=[[],[]]
	for i in n+1:
		var q:=a.lerp(b,float(i)/n); q.y=h.call(q.x,q.z); add(Kit.tube([q+v3(0,-0.3,0),q+v3(R(-0.06,0.06),1.05,R(-0.06,0.06))],0.1,0.075,sg(9)),"bark"); add(Kit.lathe([Vector2(0.12,0),Vector2(0.09,0.2),Vector2(0.001,0.34)],sg(9)),"cap",q+v3(0,1.02,0))
		for j in 2: up[j].append(q+v3(0,0.45+j*0.38,0))
		if i<n:
			for j in 2: up[j].append(a.lerp(b,(i+0.5)/n)+v3(0,h.call(q.x,q.z)+0.38+j*0.38,0))
	for j in 2: add(Kit.tube(up[j],0.035,0.035,5,4),"rope")
func jelly(p:Vector3,h:float,r:float):
	var g:=grp(p); add(Kit.tube([V,v3(0.3,h*0.4,0),v3(-0.1,h*0.8,0)],r*0.16,r*0.09,sg(14)),"stemv",V,0,Vector3.ONE,g)
	add(Kit.lathe(sm2([Vector2(r*0.7,h*0.72),Vector2(r*1.02,h*0.7),Vector2(r*0.98,h*0.8),Vector2(r*0.7,h*0.98),Vector2(r*0.3,h*1.08),Vector2(0.001,h*1.1)]),sg(40),0.03,1.0),"jell",V,0,Vector3.ONE,g)
	for i in (8 if RM else 16):
		var a:=TAU*i/(8.0 if RM else 16.0); var d:=v3(cos(a),0,sin(a))*r*0.85; add(Kit.tube([d+v3(0,h*0.72,0),d*1.05+v3(0,h*0.5,0),d*0.9+v3(sin(a*3)*0.3,h*R(0.22,0.36),0)],r*0.05,r*0.015,sg(8),5),"jell2",V,0,Vector3.ONE,g)
func egg(p:Vector3,r:float,k1:String,k2:String):
	var pr:=[]; var n:=6
	for i in n+1:
		var t:=float(i)/n; var y:=t*r*2.4; var q:=r*sin(PI*(0.12+0.86*t))*(1.1-0.35*t); pr.append(Vector2(q*0.86,y)); pr.append(Vector2(q*1.06,y+r*0.14)); pr.append(Vector2(q*0.92,y+r*0.3))
	pr.append(Vector2(0.001,r*2.75)); var m:=Kit.lathe(pr,sg(26)); add(m,k1,p); add(Kit.lathe([Vector2(r*0.4,r*2.2),Vector2(r*0.3,r*2.55),Vector2(0.001,r*3.2)],sg(16)),k2,p)
func pillar(p:Vector3,h:float,r:float):
	var g:=grp(p,R(0,6))
	for i in 6: add(Kit.blob([["b",V,v3(r*R(0.7,1.0),h/12.0*1.25,r*R(0.7,1.0)),r*0.2,0,0]],cel(r*0.14),0.12,1.5),"rock",v3(R(-0.1,0.1)*r,h*(i+0.5)/6.0,R(-0.1,0.1)*r),R(0,3),Vector3.ONE*(1.0 if i<5 else 1.45),g)
func bluff(p:Vector3,r:float,h:float,k:="far"):
	var pr:=[]; var y:=0.0; var q:=r
	for i in 7: pr.append(Vector2(q,y)); y+=h/7.0*0.75; pr.append(Vector2(q*0.95,y)); y+=h/7.0*0.25; q*=R(0.72,0.9); pr.append(Vector2(q*1.05,y))
	pr.append(Vector2(0.001,y+h*0.05)); add(Kit.lathe(pr,sg(40)+3,0.18,0.03),k,p,R(0,6))

func FA():
	mood4("FA",v3(-0.62,0.5,-0.72),0.07,{"grade":0.16,"f0":18.0,"f1":210.0,"rim":0.8,"fm":0.74},{"cloud":1.0,"puffy":0.85},1.3)
	pt("ground","#4ecaa8","#1f8a86",{"s":0.09,"con":1.3}); pt("path","#d8b8cc","#9a7a9c",{"s":0.25}); pt("grass","#5ce0b8","#1c8c88",{"trans":0.6,"base":0.3}); pt("grass2","#b48af0","#5a48b0",{"trans":0.6,"base":0.3}); pt("grass3","#ff9a80","#b05070",{"trans":0.6,"base":0.3}); pt("hullw","#fffaf0","#dcd4e0",{"s":0.35,"con":0.5,"grade":0.0}); pt("gold","#f4b84a","#b07030",{"s":0.6}); pt("stone","#6a6f9c","#383a66",{"s":0.3}); pt("shell","#f0c8e8","#8a6cc0",{"s":0.05,"fm":0.6}); pt("far","#b094d8","#6458a8",{"s":0.03,"con":1.3,"fm":0.68}); pt("wood","#d89a5a","#8a5238",{"s":0.6,"sq":Vector2(0.3,1.0),"con":1.3}); pt("roof","#e8705a","#94384e",{"s":0.6,"con":1.4}); pt("door","#3a9ab0","#1f5a78",{"s":0.7}); pt("rope","#ffe08a","#c8a050"); pt("jell","#ff9a5a","#e05a60",{"trans":1.0,"s":0.3}); pt("jell2","#a86ae0","#5a3aa0"); pt("stemv","#8a5ac8","#4a3088"); pt("dome","#a070e0","#5a3aa8",{"s":0.08}); pt("leafp","#ffa0b8","#d85a90",{"trans":1.0,"con":0.7}); pt("leafy","#fff0b0","#e8b060",{"trans":1.0,"con":0.7}); pt("leafc","#7ae0e0","#3a90c0",{"trans":1.0,"con":0.7}); pt("rock","#6a5a94","#35305e",{"s":0.3,"con":1.4,"mossy":0.6,"moss":"#4ecaa8"}); pt("e1","#ff7a5a","#c03a60",{"s":0.8}); pt("e2","#4a8af0","#2a48b0",{"s":0.8}); pt("bark","#7a5a70","#3c2c4c",{"s":0.35,"sq":Vector2(1.6,0.28),"base":1.0}); pt("soil","#7a4a48","#43283a",{"s":0.4,"con":1.3})
	var h:=func(x,z): return Kit.nz(x,0,z,0.05)*0.9*smoothstep(4,14,absf(x)+absf(z+4))+7.0*smoothstep(-34,-95,z)*(0.6+Kit.nz(x,3,z,0.03))
	gnd(320,230,h,Vector2(0,-90))
	ribbon(h,[v3(-2.6,0,12),v3(-1.8,0,5),v3(-0.4,0,-1),v3(1.0,0,-7),v3(4.4,0,-15.0)],2.7); ribbon(h,[v3(-1.0,0,1.0),v3(-3.2,0,-3.4),v3(-4.6,0,-7.6)],1.7)
	rocket(v3(-9.2,0.05,-2.6),0.92); hut(v3(-5.2,0,-11.5),0.3,1.2); ring(v3(4.9,3.4,-18.0),3.1,-0.2); smoke(v3(-1.9,5.4,-12.6),0.4)
	field(h,4.0,9.6,-8.4,1.0,1.4); crops(h,0,4.0,5.4,-8.2,0.8,1.4,1.15,1.25); crops(h,1,6.75,6.9,-8.2,0.8,1.4,1.05,1.55); crops(h,2,8.1,9.6,-8.2,0.8,1.4,0.85,1.2)
	fence(h,v3(3.1,0,1.7),v3(3.1,0,-9.2),4); fence(h,v3(3.1,0,1.7),v3(11.5,0,1.7),3)
	shell(v3(20,24,-150),40,-0.2); bluff(v3(-48,-3,-130),26,64); bluff(v3(-84,-3,-150),30,48); bluff(v3(86,-3,-150),34,54); shell(v3(-22,9,-170),24,0.4,"shell",1.0)
	add(Kit.lathe(sm2([Vector2(9.6,-1),Vector2(10,2),Vector2(8.8,6),Vector2(5.4,9.4),Vector2(0.001,10.6)]),sg(44)),"dome",v3(25,2,-52))
	for i in 14:
		var a:=i*2.4; var q:=2.0+i*0.5; add(Kit.blob([["e",V,v3(0.7,0.25,0.7),0,0,0]],0.2),"spot",v3(25+cos(a)*q,2+10.3-q*q*0.09,-52+sin(a)*q))
	jelly(v3(-11.5,0,-21),8.5,3.4); pillar(v3(12.0,0,-20),7.0,1.1)
	gtree(v3(13.5,-0.1,-13),8.5,0.6,{"lk":"leafp","n":80,"vines":1}); gtree(v3(-16.5,-0.1,-14),9.0,0.65,{"lk":"leafc","n":80,"vines":1}); gtree(v3(18,-0.1,-26),10,0.7,{"lk":"leafy","n":70,"vines":0}); gtree(v3(-22,0,-32),11,0.8,{"lk":"leafp","n":70,"vines":0}); gtree(v3(-7,0,-36),9,0.7,{"lk":"leafy","n":60,"vines":0}); gtree(v3(10.5,0,-38),10,0.7,{"lk":"leafp","n":60,"vines":0})
	curl(v3(1.6,0,-11.5),3.0,0.2,2.7,"stemv"); curl(v3(12.4,0,-3.0),3.4,0.22,0.3,"stemv"); curl(v3(-4.8,0,-2.6),1.7,0.12,0.4,"jell2"); shroom(v3(-6.2,0,2.2),1.1,0.75); shroom(v3(-5.3,0,3.0),0.7,0.5)
	egg(v3(1.4,0,1.6),0.42,"e1","leafy"); egg(v3(2.1,0,2.8),0.32,"e2","cap"); egg(v3(-4.2,0,-0.4),0.36,"e2","leafp"); egg(v3(5.2,0,3.1),0.4,"e1","cap")
	var nop:=func(x,z): var pc:float=lerpf(-2.0,3.6,clampf((6.0-z)/20.5,0,1))-0.9*sin(clampf((6.0-z)/20.5,0,1)*PI); return absf(x-pc)<1.55 or (x>3.4 and x<10.4 and z>-9.4 and z<1.4) or Vector2(x+9.2,z+2.6).length()<4.2 or Vector2(x+4.4,z+11.5).length()<3.6 or (absf(x+3.4-0.35*(z+3.5))<0.9 and z<0.5 and z>-8)
	var GN:=60000
	var patch:=func(x,z): return Kit.nz(x,60,z,0.16)
	tgrass(h,GN,Rect2(-17,-24,36,33),0.42,func(x,z): return nop.call(x,z) or absf(patch.call(x,z))>0.2,-1.0)
	tgrass(h,GN,Rect2(-17,-24,36,33),0.46,func(x,z): return nop.call(x,z) or patch.call(x,z)<0.16,-1.0,"grass2"); tgrass(h,GN,Rect2(-17,-24,36,33),0.44,func(x,z): return nop.call(x,z) or patch.call(x,z)>-0.16,-1.0,"grass3")
	spots(h,"accs",170,Rect2(-14,-16,28,24),0.6,nop); spots(h,"gold",150,Rect2(-14,-16,28,24),0.55,nop)
	man(v3(-1.5,h.call(-1.5,2.8),2.8),-0.12)
	motes(110,AABB(v3(-10,0.2,-14),v3(20,5,20)),0.03,0.09,"#fff6c0"); mist(5,Rect2(-24,-60,48,26),2.0,18,0.35); shafts(v3(-9,9,-10),4,3.0,22,0.14,-0.5); look(v3(-0.7,2.75,9.4),v3(0.5,2.75,-7),54); end4({"amt":0.3,"soft":0.16,"vig":0.36})

func MA():
	mood4("A",v3(-0.2,0.27,-1),0.15,{"grade":0.36,"f0":9.0,"f1":95.0,"rim":0.8,"hf":1.6},{"cloud":0.8},1.5)
	pt("limb","#2c4a40","#0c1c20",{"s":0.16,"con":1.5,"rim":0.9,"mossy":0.5,"moss":"#4a7a30"}); pt("bone","#e8e8c0","#90a078",{"s":0.4,"rim":1.0,"fm":0.66}); pt("shell","#3f8a80","#0f3f48",{"s":0.06,"fm":0.55,"rim":0.4}); pt("ground","#5c8a3c","#22402c",{"s":0.12,"con":1.4})
	waterp(0.0,Vector2(0,-40),260,0.35,0.6); var h:=func(x,z): return -0.9+1.9*smoothstep(-2.6,4.2,z+Kit.nz(x,0,z,0.1)*3.0-x*0.18-2.4)+1.6*smoothstep(15,27,absf(x)+Kit.nz(x,5,z,0.1)*5)+Kit.nz(x,2,z,0.3)*0.12+7.6*exp(-(pow((x+7)/13.0,2)+pow((z+44)/8.0,2)))+1.2*smoothstep(-34,-60,z)
	gnd(260,250,h,Vector2(0,-60))
	for i in 9:
		var x:=-13.0+i*1.75; var hh:=7.6-absf(i-3.4)*0.95; var y:float=h.call(x,-43); add(Kit.tube([v3(x,y-0.8,-42),v3(x-0.8,y+hh*0.55,-41.2),v3(x+0.2,y+hh,-43.4),v3(x+1.2,y+hh*0.94,-45.2)],0.42,0.14,sg(10),6),"bone")
	shell(v3(25,9.5,-84),13,-0.25,"shell",0.6)
	# titan limb reaching across the right side
	add(Kit.tube([v3(17,2.0,3.0),v3(13.4,9.4,-3.0),v3(8.6,10.2,-9.0),v3(5.2,6.6,-13.0),v3(3.6,1.4,-15.0),v3(3.0,-1.0,-15.6)],2.3,1.0,sg(26),12),"limb"); add(Kit.tube([v3(12.8,9.0,-4.5),v3(12.4,5.2,-7.5),v3(12.8,1.0,-8.6),v3(13.0,-1.2,-8.8)],1.2,0.6,sg(20),10),"limb")
	for i in 4: add(Kit.tube([v3(3.8,1.6,-14.8),v3(3.0-i*0.9,1.0,-13.6+i*0.5),v3(2.0-i*1.1,-0.5,-12.6+i*0.6)],0.42,0.12,sg(10),6),"limb")
	for q in [[v3(10.8,9.6,-4.2),v3(9.0,9.9,-6.6),v3(7.6,8.4,-8.6),v3(6.6,8.0,-9.8)],[v3(5.0,5.4,-11.6),v3(4.5,4.0,-12.9),v3(4.6,3.0,-13.4)]]:
		add(Kit.tube(q,0.09,0.05,sg(8),6),"acc").cast_shadow=0; halo((q[1]+q[2])*0.5+v3(0,0,0.4),3.4,MO.acc,0.4)
	for q in [[-9.6,1.6,13,1.0],[-13.5,-13,15,1.1],[24,-26,17,1.3],[-23,-30,18,1.4],[27,-46,20,1.5],[-34,-58,22,1.6]]: gtree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],{"n":85,"vines":4,"beads":true,"ls":0.075,"wob":1.6})
	for q in [[-4.6,-9,6.5],[-1.6,-24,8],[14,-31,7]]: gtree(v3(q[0],-0.6,q[1]),q[2],0.26,{"leaves":false,"vines":1,"wob":1.6,"roots":3})
	man(v3(-1.5,h.call(-1.5,3.0),3.0),-0.14,true); var fy:float=h.call(-1.5,3.0); lamp(v3(-0.9,fy+1.0,2.5),Color("#fff0a0"),2.4,6.0,false); halo(v3(-1.02,fy+0.85,2.45),1.7,"#fff0b0",0.5)
	tgrass(h,9000,Rect2(-13,-3,26,13),0.5,func(x,z): return h.call(x,z)<0.06); ferns(h,14 if RM else 30,Rect2(-12,0,24,8),0.9,func(x,z): return h.call(x,z)<0.2 or absf(x+1.4)<2.0); spots(h,"accs",150,Rect2(-11,-1,22,9),0.8,func(x,z): return h.call(x,z)<0.1)
	Kit.rng.seed=21; var rd:=[]
	for i in (90 if RM else 260):
		var x:=R(-14,14); var z:=R(-8,4)
		if h.call(x,z)>-0.08 or h.call(x,z)<-0.7: continue
		rd.append(Transform3D(Basis(Vector3.UP,R(0,6)).scaled(Vector3.ONE*R(0.7,1.3)*(1.25 if RM else 1.0)),v3(x,-0.3,z)))
	scatter(Kit.tube([V,v3(0.02,1.0,0),v3(0.1,1.9,0)],0.03 if RM else 0.022,0.014,5,2),"stem",rd,0.1,false); scatter(Kit.blob([["c",v3(0.09,1.7,0),v3(0.11,2.1,0),0.075,0.06,0]],0.05),"bark",rd,0.1,false)
	Kit.rng.seed=5
	for i in 24: add(Kit.lathe([Vector2(0.001,0.03),Vector2(R(0.4,0.9),0.0)],sg(20),0.1),"leaf",v3(R(-8,9),0.03,R(-15,-1.5)))
	shroom(v3(4.6,h.call(4.6,3.6),3.6),1.5,0.85); shroom(v3(5.6,h.call(5.6,3.0),3.0),0.9,0.55); curl(v3(-6.4,h.call(-6.4,3.4),3.4),2.6,0.17,0.4,"stem")
	mist(14,Rect2(-20,-44,40,38),0.7,14,0.38); shafts(v3(-3,7,-14),4,2.2,18,0.2,-0.3); motes(220,AABB(v3(-10,0.1,-18),v3(20,6,22)),0.03,0.12,MO.fly); look(v3(-0.7,2.35,9.6),v3(0.4,3.6,-9),54); end4()

func bigcap(p:Vector3,h:float,r:float,capk:String,gk:Array,o:={}):
	var g:=grp(p,p.x); var ln:float=o.get("lean",0.06)*signf(p.x+0.01); var top:=v3(h*ln,h,0); var O:=Vector3.ONE; var sr:float=r*o.get("st",0.17)
	add(Kit.tube([v3(0,-1,0),v3(-h*ln*0.5,h*0.45,0),top],sr*1.25,sr*0.8,sg(30),8),"trunk",V,0,O,g); add(Kit.lathe([Vector2(sr*2.3,-0.6),Vector2(sr*1.6,sr*0.5),Vector2(sr*1.2,sr*1.6)],sg(30),0.12,0.4),"trunk",V,0,O,g)
	var c:=grp(top,0,1,g); c.rotation.z=-ln*1.3
	add(Kit.lathe(sm2([Vector2(sr*0.8,-r*0.3),Vector2(sr*1.9,-r*0.27),Vector2(sr*2.0,-r*0.23),Vector2(sr*0.9,-r*0.2)]),sg(30),0.05),"trunk",V,0,O,c)
	add(Kit.lathe(sm2([Vector2(r*1.0,-r*0.1),Vector2(r*1.05,-r*0.03),Vector2(r*0.88,r*0.17),Vector2(r*0.5,r*0.34),Vector2(0.001,r*0.4)] if not o.get("bell",false) else [Vector2(r*1.0,-r*0.3),Vector2(r*1.03,-r*0.2),Vector2(r*0.92,r*0.25),Vector2(r*0.55,r*0.62),Vector2(0.001,r*0.78)]),(16 if RM else (44 if MX else 110)),0.03),capk,V,0,O,c)
	var k:="gill%d"%c.get_instance_id(); sm(k,"gill.gdshader",{"a":gk[0],"b":gk[1],"haze":MO.haze,"n":26.0 if RM else (44.0 if MX else 80.0),"r":r,"hard":1.0 if RM else (0.45 if MX else 0.0),"e":o.get("e",1.15),"f0":PG.get("f0",10.0),"f1":PG.get("f1",90.0)})
	var y0:float=-r*0.3 if o.get("bell",false) else -r*0.1
	add(Kit.lathe(sm2([Vector2(r*1.0,y0),Vector2(r*0.6,y0+r*0.05),Vector2(sr*0.7,y0+r*0.0)]),sg(48)),k,V,0,O,c).cast_shadow=0
	for i in 11:
		var a:=i*2.4; var q:=0.2+0.07*i; var sz:=r*R(0.05,0.09); add(Kit.lathe([Vector2(sz,-sz*0.3),Vector2(sz*0.9,sz*0.2),Vector2(0.001,sz*0.4)],sg(16)),"spot",v3(cos(a)*q*r,(0.4-0.5*q*q)*r if not o.get("bell",false) else (0.78-0.95*q*q)*r,sin(a)*q*r),0,O,c,sin(a)*q*0.9,-cos(a)*q*0.9)
	return p+top
func FO():
	mood4("FO",v3(0.12,0.62,-1),0.0,{"grade":0.34,"f0":10.0,"f1":78.0,"rim":0.9,"fm":0.97},{"cloud":0.5},1.35)
	pt("trunk","#8a78b8","#3a2c66",{"s":0.12,"sq":Vector2(1.6,0.25),"con":1.3,"base":3.0,"rim":0.8}); pt("capt","#7a4ab0","#38206c",{"s":0.12,"rim":0.9}); pt("capm","#2a6a80","#143a54",{"s":0.4,"rim":0.9}); pt("ground","#4a3a7a","#1a1238",{"s":0.14,"con":1.5,"mossy":0.5,"moss":"#2f6a70"}); pt("rock","#5a4a80","#241a44",{"s":0.09,"con":1.5,"mossy":0.8,"moss":"#3a7a78"}); pt("shelf","#c8742e","#6a3424",{"s":0.5}); pt("shg","#ffb84a","#ffb84a",{"glow":0.35,"grade":0.0}); pt("gc","#9affd0","#9affd0",{"glow":0.45,"grade":0.0}); pt("myc","#8af0ea","#8af0ea",{"glow":0.1,"grade":0.0}); pt("grass","#6a5ac0","#2a2060",{"trans":0.6,"base":0.4}); pt("leaf","#4a8a90","#1c3a58",{"trans":0.6}); pt("spot","#d8c8ff","#a890e0")
	var cx:=func(x,z): return Kit.nz(x,0,z,0.05)*1.3*smoothstep(3,10,absf(x)+absf(z-2))
	var h:=func(x,z): return cx.call(x,z)+17.0*smoothstep(-37.0+4.0*sin(x*0.16),-41.0+4.0*sin(x*0.16)+Kit.nz(x,2,z,0.2)*2.0,z)
	gnd(170,260,h,Vector2(0,-36))
	for q in [[-6.6,-11,14.5,8.0],[9.2,-13.5,13.0,7.2],[-17.5,-21,19,10.5],[19.5,-24,20,10.5],[2.2,-29,17,7.6],[-9.5,-33,13,6.5],[31,-38,25,12],[-33,-36,24,12]]: bigcap(v3(q[0],h.call(q[0],q[1])-0.3,q[1]),q[2],q[3],"capt",["#2cc4cc","#0a3052"],{"e":0.95})
	for q in [[-6.6,-3.4,3.8,1.5],[5.9,-4.6,4.6,1.8],[-9.6,-7.5,5.0,1.8],[3.4,-16,5.0,1.9],[11.2,-7.4,3.4,1.3]]:
		var tp:Vector3=bigcap(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[3],"capm",["#ff6ac8","#6a1a68"],{"bell":true,"st":0.13,"lean":0.12,"e":1.3}); halo(tp+v3(0,-0.5,0.6),q[3]*3.2,"#ff6ac0",0.3); lamp(tp+v3(0,-1.0,0),Color("#ff7ad0"),1.6,q[2]*1.1,false)
	Kit.rng.seed=33
	for i in 17:
		var x:=-13.0+i*1.75+R(-0.6,0.6); var y:=3.0+fposmod(i*4.7,12.0); var z:=-36.8+4.0*sin(x*0.16); var r:=R(1.2,2.1); add(Kit.lathe(sm2([Vector2(r,-0.05),Vector2(r*1.05,0.1),Vector2(r*0.6,0.4),Vector2(0.001,0.5)]),sg(28),0.06),"shelf",v3(x,y,z)); add(Kit.lathe([Vector2(r*0.98,-0.06),Vector2(0.001,-0.16)],sg(28),0.06),"shg",v3(x,y,z)).cast_shadow=0; halo(v3(x,y-0.4,z+1.6),r*3.0,"#ffa040",0.28)
		for j in 3: add(Kit.tube([v3(x+(j-1)*r*0.5,y,z+0.8),v3(x+(j-1)*r*0.5,y-R(0.8,2.2),z+0.8)],0.05,0.02,5,1),"shg").cast_shadow=0
	# thin living threads from one heart
	var hc:=v3(1.7,0,-2.4); add(Kit.blob([["e",V,v3(0.9,0.35,0.8),0,0,0]],cel(0.1),0.05,2.0),"trunk",v3(hc.x,h.call(hc.x,hc.z)+0.1,hc.z)); halo(v3(hc.x,h.call(hc.x,hc.z)+0.4,hc.z),3.0,"#70f0e8",0.3)
	Kit.rng.seed=12
	for i in (16 if RM else 52):
		var a:float=TAU*i/(16.0 if RM else 52.0)+R(-0.1,0.1); var q:=hc; var pp:=[]; var st:=R(0.7,1.1)
		for j in int(R(7,13)):
			pp.append(v3(q.x,h.call(q.x,q.z)+0.045,q.z)); a+=R(-0.45,0.45); q+=v3(cos(a),0,sin(a))*st
		var w:=0.04 if RM else (0.02 if MX else 0.011); add(Kit.tube(pp,w,w*0.3,4,4),"myc").cast_shadow=0
	Kit.rng.seed=44; var ga:=[]; var gs:=[]
	for i in (26 if RM else 46):
		var x:=R(-10,10); var z:=R(-16,6)
		if Vector2(x+1.4,z-3).length()<1.3: continue
		for j in int(R(3,7)):
			var xx:=x+R(-0.4,0.4); var zz:=z+R(-0.4,0.4); ga.append(Transform3D(Basis().scaled(Vector3.ONE*R(0.5,1.1)*(1.3 if RM else 1.0)),v3(xx,h.call(xx,zz),zz)))
		if i%2==0: halo(v3(x,h.call(x,z)+0.35,z),1.9,"#90ffd0",0.28)
	scatter(Kit.tube([V,v3(0.02,0.3,0)],0.03,0.025,5,1),"spot",ga,0.1,false); scatter(Kit.lathe([Vector2(0.03,0.26),Vector2(0.17,0.27),Vector2(0.14,0.38),Vector2(0.001,0.44)],sg(14)),"gc",ga,0.1,false)
	man(v3(-1.5,h.call(-1.5,3.0),3.0),-0.14,true); var fy:float=h.call(-1.5,3.0); lamp(v3(-0.9,fy+1.0,2.5),Color("#ffe0a0"),3.0,7.0,false); halo(v3(-1.02,fy+0.85,2.45),1.8,"#ffe9b0",0.55)
	tgrass(h,6000,Rect2(-13,-18,26,26),0.4,func(x,z): return Kit.nz(x,9,z,0.14)<0.02 or Vector2(x-1.7,z+2.4).length()<2.5); ferns(h,12 if RM else 26,Rect2(-12,-12,24,18),0.9,func(x,z): return absf(x+1)<2.6)
	for q in [[-4.2,3.6],[4.4,2.4],[5.2,1.8]]: shroom(v3(q[0],h.call(q[0],q[1]),q[1]),1.0,0.6,"cap")
	curl(v3(-5.6,h.call(-5.6,1.4),1.4),2.4,0.15,0.4)
	mist(14,Rect2(-20,-34,40,32),0.8,13,0.42); shafts(v3(2.5,10,-15),5,1.6,24,0.26,-0.14); motes(420,AABB(v3(-12,0.4,-24),v3(24,12,26)),0.02,0.08,"#8af4ee"); look(v3(-0.7,2.2,9.6),v3(0.5,5.0,-9),60); end4({"amt":0.6,"soft":0.24,"vig":0.5})

func mount(p:Vector3,r:float,hh:float,sd:float):
	var f:=func(x,z):
		var q:=Vector2(x,z).length()/r; var a:=atan2(z,x); var rd:=absf(Kit.nz(x,sd,z,2.2/r))*1.5+absf(Kit.nz(x,sd+9,z,5.5/r))*0.55; return hh*maxf(pow(maxf(1.0-q,0.0),1.25)*(1.15-rd*0.55)+0.05*sin(a*7+sd)*q*(1.0-q),-0.05)-2.0
	add(Kit.ground(r*2.1,28 if RM else 120,f,Vector2.ZERO),"mount",p)
func PE():
	mood4("PE",v3(0.72,0.42,-0.62),0.07,{"grade":0.2,"f0":26.0,"f1":330.0,"rim":0.9,"fm":0.85},{"cloud":0.7,"puffy":0.4},1.12)
	pt("mount","#8a8cb0","#3e4472",{"s":0.035,"con":1.5,"mossy":1.35,"moss":"#f4f8ff"}); pt("ground","#f6faff","#b4cdf0",{"s":0.1,"con":0.8}); pt("rock","#7c7898","#3a3c62",{"s":0.2,"con":1.4,"mossy":1.5,"moss":"#f4f8ff"}); pt("needle","#3a8088","#1c4058",{"s":0.6,"mossy":0.9,"moss":"#eef6ff","trans":0.5}); pt("bark","#7a6070","#3a2c44",{"s":0.4}); pt("ice","#a8ecff","#4a9ee0",{"s":0.12,"grade":0.0,"con":1.2,"trans":1.2,"rim":1.6}); pt("glassy","#c8f4ff","#6ab0e8",{"s":0.5,"trans":1.4,"rim":1.8}); pt("bell","#ffc85a","#ffc85a",{"glow":0.25,"grade":0.0}); pt("heat","#ff8a3a","#ff8a3a",{"glow":0.4,"grade":0.0}); pt("robot","#8fa8a8","#46606c",{"s":0.12,"con":1.4,"mossy":0.75,"moss":"#f4f8ff"}); pt("robot2","#b8643c","#5e3436",{"s":0.2,"con":1.4,"mossy":0.6,"moss":"#f4f8ff"}); pt("eye","#8affff","#8affff",{"glow":0.7,"grade":0.0}); pt("grass","#e8d8a0","#a08a78",{"base":0.3}); pt("lichen","#f0803a","#b84a34",{"s":0.6})
	var riv:=func(x,z): return absf(z+3.0+x*0.22+sin(x*0.35)*1.0)
	var h:=func(x,z): return Kit.nz(x,0,z,0.07)*1.1*smoothstep(3,9,absf(x)+absf(z-3))-1.1*smoothstep(2.6,1.2,riv.call(x,z))+4.2*smoothstep(-9,-30,z)+0.25*Kit.nz(x,4,z,0.35)*smoothstep(2.0,4.0,riv.call(x,z))
	gnd(260,260,h,Vector2(0,-70)); waterp(-0.45,Vector2(0,-4),60,0.5,0.66); mats["water"].set_shader_parameter("mid",Color("#6ab8f0"))
	mount(v3(38,0,-128),58,78,1.0); mount(v3(-60,0,-140),52,58,7.0); mount(v3(104,0,-170),62,72,13.0); mount(v3(-14,0,-200),56,66,19.0); mount(v3(-118,0,-190),66,70,25.0)
	var rp:=v3(-7.0,h.call(-7.0,-29.0)+3.6,-29.0); robot(rp,PI-0.22,5.0,{"tilt":0.1,"cell":0.05 if RM else 0.03,"bow":0.18,"turn":0.12,"rough":0.004})
	add(Kit.tube([rp+v3(-9.0,-0.4,0.5),rp+v3(-12.0,3.6,1.6),rp+v3(-10.6,8.6,2.2)],1.7,1.25,sg(24),10),"robot"); add(Kit.lathe([Vector2(1.3,-0.3),Vector2(1.7,-0.2),Vector2(1.7,0.4),Vector2(1.3,0.5)],sg(28)),"robot2",rp+v3(-10.7,8.3,2.2)); hand(rp+v3(-10.6,9.6,2.2),PI+0.1,2.5)
	halo(rp+v3(1.0,7.6,4.5),5.0,"#90ffff",0.35)
	Kit.rng.seed=8; var pr:=[]
	for i in 13: pr.append(["b",v3(-11.0+i*1.9,R(-0.4,0.9),R(-1.5,2.6)),v3(R(1.3,2.3),R(1.8,4.0),R(1.2,2.0)),0.12,0,0.05])
	add(Kit.blob(pr,cel(0.28),0.1,0.5),"ice",rp+v3(0,-4.0,3.2)); 
	for i in 9: add(Kit.lathe([Vector2(R(0.35,0.7),0),Vector2(R(0.3,0.5),R(1.2,2.4)),Vector2(0.01,R(4.0,7.2))],6),"ice",rp+v3(-11.0+i*2.7,-4.6,5.0+R(-0.6,1.0)),R(0,3),Vector3.ONE,null,R(-0.25,0.25),R(-0.35,0.35))
	var nd:=[]
	for q in [[-15.5,-16,9],[-11.8,-19.5,7],[-1.6,-20,7.6],[1.9,-22,9.4],[7.5,-14.5,8.4],[10.5,-18,11],[14.8,-13,9.6],[-20,-24,11],[18,-24,12],[-9.4,-8.6,6.2],[24,-32,12],[-27,-34,13]]:
		var b:=v3(q[0],h.call(q[0],q[1])-0.2,q[1]); var H:float=q[2]; add(Kit.tube([b,b+v3(0.12,H*0.5,0),b+v3(0,H,0)],H*0.035,0.02,sg(9),4),"bark"); var wn:=10 if RM else (14 if MX else 20); var ln:=8 if RM else (10 if MX else 14)
		for i in wn:
			var t:=float(i)/wn; var y:=H*(0.12+0.84*t); var l:=H*0.34*(1.0-t*0.86)
			for j in ln: nd.append(Transform3D((Basis(Vector3.UP,TAU*j/ln+i*0.7+R(-0.1,0.1))).scaled(v3(l*(1.9 if RM else (1.35 if MX else 1.0)),l*0.55,l*1.15)),b+v3(0,y,0)))
		add(Kit.lathe([Vector2(0.11,-0.2),Vector2(0.14,0.1),Vector2(0.001,0.9)],6),"glassy",b+v3(0,H,0))
	scatter(Kit.leaf(1.0,0.42 if RM else (0.36 if MX else 0.26),0.85,0.25),"needle",nd,0.2)
	for q in [[-8.2,-2.2,5.0],[-10.6,-4.4,6.4],[9.6,-5.6,5.4]]:
		var b:=v3(q[0],h.call(q[0],q[1])-0.2,q[1]); var H:float=q[2]; add(Kit.tube([b,b+v3(0.15,H*0.5,0),b+v3(0.05,H,0)],0.24,0.06,5,3),"glassy")
		for i in 9:
			var a:=i*2.4; var y:=H*(0.35+0.06*i); var d:=v3(cos(a),0,sin(a)); var l:=H*(0.36-0.022*i); var tip:=b+v3(0,y,0)+d*l+v3(0,l*0.8,0); add(Kit.tube([b+v3(0,y,0),b+v3(0,y,0)+d*l*0.6+v3(0,l*0.25,0),tip],0.1,0.03,5,3),"glassy")
			var e:=b.lerp(tip,1.0)*1.0; e=b+v3(0,y,0)+d*l*0.7+v3(0,l*0.05,0); add(Kit.blob([["e",V,v3(0.11,0.16,0.11),0,0,0]],0.05),"bell",e).cast_shadow=0
			if i%3==0: halo(e,1.0,"#ffd070",0.4)
	for q in [[-4.3,0.9],[3.6,1.4],[5.0,-0.2],[-6.0,-6.5],[2.6,-7.5]]:
		var b:=v3(q[0],h.call(q[0],q[1]),q[1])
		for j in 3: add(Kit.blob([["e",v3(0,0.28,0),v3(0.24,0.32,0.24),0,0,0]],cel(0.05)),"heat",b+v3(cos(j*2.1)*0.34,0,sin(j*2.1)*0.34),0,Vector3.ONE*(1.0-j*0.18)).cast_shadow=0
		for j in 7: add(Kit.leaf(0.8,0.24,0.5),"lichen",b,j*0.9)
		halo(b+v3(0,0.4,0.2),2.6,"#ff9a50",0.5); lamp(b+v3(0,0.8,0.3),Color("#ff9a50"),1.8,3.4,false)
	Kit.rng.seed=9; rocks(h,22,Rect2(-14,-16,28,20),0.25,1.1); pillar(v3(12.5,h.call(12.5,-1.5)-0.5,-1.5),3.6,1.0)
	tgrass(h,500,Rect2(-11,-12,22,20),0.42,func(x,z): return riv.call(x,z)<2.4)
	man(v3(-1.5,h.call(-1.5,3.2),3.2),-0.14)
	if not RM:
		for i in 9: quad(v3(38+i*5.0,72-i*0.8+R(-2,2),-124),Vector2(26+i*3,9),"#f4f8ff",0.42-i*0.03,1)
	mist(7,Rect2(-24,-60,60,36),4.0,20,0.4); motes(460,AABB(v3(-9,0,-14),v3(18,9,22)),0.018,0.05,"#ffffff"); look(v3(-0.7,2.5,9.8),v3(0.6,4.7,-9),56); end4({"amt":0.3,"soft":0.14,"vig":0.35})
