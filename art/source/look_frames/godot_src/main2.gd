extends "res://main.gd"
func _init(): frames=["F1","F2","G1","G2","H1","H2","I1","I2","J1","J2","K1","K2"]
func sm(k:String,sh:String,pr:Dictionary):
	var m:=ShaderMaterial.new(); m.shader=load(sh)
	for q in pr: m.set_shader_parameter(q,Color(pr[q]) if pr[q] is String else pr[q])
	mats[k]=m
func sm2(a:Array)->Array: return Kit.smooth(a.map(func(q): return v3(q.x,q.y,0)),6).map(func(q): return Vector2(maxf(q.x,0.001),q.y))

# ================= F: FOLK PAPER CUT-OUT =================
func cut(p:PackedVector2Array,z:float,k:String,o:=Vector2.ZERO,rot:=0.0,s:=1.0,mir:=false):
	var t:=Geometry2D.triangulate_polygon(p)
	if t.is_empty(): return
	var v:=PackedVector3Array(); var n:=PackedVector3Array()
	for q in p:
		var w:=(q*s).rotated(rot)+o
		if mir: w.x=-w.x
		v.append(v3(w.x,w.y,0)); n.append(v3(0,0,1))
	if mir: t.reverse()
	var ar:=0.0
	for i in range(0,3): ar+=v[t[i]].x*v[t[(i+1)%3]].y-v[t[(i+1)%3]].x*v[t[i]].y
	if ar>0.0: t.reverse()
	var a:=[]; a.resize(Mesh.ARRAY_MAX); a[0]=v; a[1]=n; a[Mesh.ARRAY_INDEX]=t
	var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	add(m,k,v3(0,0,z)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
func both(p,z,k,o:=Vector2.ZERO,rot:=0.0,s:=1.0):
	cut(p,z,k,o,rot,s); cut(p,z,k,o,rot,s,true)
func scal(r:float,n:int,d:float,pw:=1.0)->PackedVector2Array:
	var p:=PackedVector2Array(); var m:=maxi(n*12,40)
	for i in m:
		var a:=TAU*i/m; p.append(Vector2.from_angle(a)*(r+d*pow(absf(sin(a*n/2.0)),pw)))
	return p
func star(r0:float,r1:float,n:int)->PackedVector2Array:
	var p:=PackedVector2Array()
	for i in n*2: p.append(Vector2.from_angle(PI*i/n+PI/2)*(r1 if i%2==0 else r0))
	return p
func leafp(l:float,w:float,teeth:=0,bend:=0.0)->PackedVector2Array:
	var a:=[]; var b:=[]; var n:=36
	for i in n+1:
		var t:=float(i)/n; var ww:=w*0.5*pow(maxf(sin(PI*pow(t,0.75)),0.0),0.9)
		if teeth>0 and t<0.95: ww*=1.0-0.42*fposmod(t*teeth,1.0)
		var c:=Vector2(bend*t*t*l,t*l); a.append(c+Vector2(ww,0)); b.push_front(c-Vector2(ww,0))
	var p:=PackedVector2Array()
	for q in a: p.append(q)
	for q in b.slice(1,b.size()-1): p.append(q)
	return p
func strip(pts:Array,w0:float,w1:float)->PackedVector2Array:
	var q:=Kit.smooth(pts.map(func(e): return v3(e.x,e.y,0)),8); var a:=PackedVector2Array(); var b:=[]
	for i in q.size():
		var t:Vector3=(q[min(i+1,q.size()-1)]-q[max(i-1,0)]).normalized(); var w:=lerpf(w0,w1,float(i)/(q.size()-1))*0.5
		a.append(Vector2(q[i].x-t.y*w,q[i].y+t.x*w)); b.push_front(Vector2(q[i].x+t.y*w,q[i].y-t.x*w))
	for e in b: a.append(e)
	return a
func poly(a:Array)->PackedVector2Array: return PackedVector2Array(a)
func rose(o:Vector2,r:float,z:float,cols:Array,n:=12,two:=false):
	var rr:=r
	for i in cols.size():
		var p:=scal(rr*0.84,n,rr*0.16,0.8) if i%2==0 else star(rr*0.72,rr,n)
		if two: both(p,z+i*0.05,cols[i],o)
		else: cut(p,z+i*0.05,cols[i],o)
		rr*=0.76
func band(y:float,h:float,z:float,k:String,n:=26,d:=0.35,w:=19.0,arch:=0.0):
	var p:=poly([Vector2(-w,-h+y),Vector2(w,-h+y)])
	for i in n*8+1:
		var x:=w-2*w*i/(n*8.0); p.append(Vector2(x,y+d*absf(sin(PI*i/8.0))+arch*cos(x/w*PI/2)))
	cut(p,z,k)
func sprig(o:Vector2,ang:float,l:float,n:int,z:float,k:String,ls:float):
	both(strip([o,o+Vector2(0,l*0.5).rotated(ang),o+Vector2(0,l).rotated(ang)],0.13,0.06),z,k)
	for i in n:
		var t:=(i+1.0)/(n+0.5); var c:=o+Vector2(0,t*l).rotated(ang); var s:=ls*(1.15-0.6*t)
		for sd in [-1,1]: both(leafp(s,s*0.36,5),z+0.02,k,c,ang-sd*1.0)
func paper(cols:Dictionary,back:String):
	mode="pbr"; var pa:={"bump":0.35,"bf":0.05,"bs":4.0,"us":0.35,"world":true}
	for k in cols: P[k]=[cols[k],0.95,pa]
	P["back"]=[back,0.95,pa]
	var e:=sky({"top":"#ffffff","mid":"#ffffff","bot":"#ffffff"},0.5); e.ssao_enabled=true; e.ssao_radius=0.7; e.ssao_intensity=2.2
	var q:=QuadMesh.new(); q.size=Vector2(80,50); add(q,"back",v3(0,8,-0.6)); sun(v3(-0.42,0.6,0.75),0.72,Color("#fff8ec"),1.6,60)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=17.0; cam.position=v3(0,7.6,30); cam.current=true; post("film.gdshader",{"vig":0.18,"grain":0.015})
const FC:={"k":"#17151c","r":"#d3202f","y":"#f6b912","g":"#1f8f4b","m":"#d9418c","b":"#2467b3","o":"#ee6c1f","w":"#fbf5e6","t":"#3fb0a6"}
func pm(p:PackedVector2Array,z:float,k:String,o:Vector2,s:float,x:float,y:float,r:=0.0,two:=true):
	var c:=o+Vector2(x,y)*s; cut(p,z,k,c,r,s)
	if two: cut(p,z,k,Vector2(-o.x,o.y)+Vector2(x,y)*s,r,s,true)
func paperman(o:Vector2,z:float,s:float):
	pm(leafp(1.25,0.62),z,"k",o,s,0.3,1.35,PI); pm(leafp(0.5,0.3),z+0.03,"r",o,s,0.3,0.22,-PI/2-0.1); pm(leafp(1.35,0.42),z+0.02,"w",o,s,0.42,2.25,-PI+0.75)
	pm(poly([Vector2(-0.75,0.95),Vector2(0.75,0.95),Vector2(0.48,2.4),Vector2(-0.48,2.4)]),z+0.06,"b",o,s,0,0,0,false)
	for i in 5: pm(scal(0.1,5,0.05),z+0.1,"y",o,s,-0.5+i*0.25,1.1,0,false)
	pm(star(0.1,0.24,8),z+0.1,"w",o,s,0,1.75,0,false); pm(scal(0.46,1,0.0),z+0.09,"w",o,s,0,2.78,0,false); pm(scal(0.33,1,0.0),z+0.12,"k",o,s,0,2.74,0,false)
	pm(leafp(2.1,0.42),z+0.15,"y",o,s,-1.05,3.08,-PI/2,false); pm(poly([Vector2(-0.46,3.08),Vector2(0.46,3.08),Vector2(0.34,3.66),Vector2(0,3.8),Vector2(-0.34,3.66)]),z+0.18,"y",o,s,0,0,0,false)
	pm(poly([Vector2(-0.46,3.1),Vector2(0.46,3.1),Vector2(0.43,3.26),Vector2(-0.43,3.26)]),z+0.21,"r",o,s,0,0,0,false); pm(scal(0.12,6,0.06),z+0.24,"m",o,s,0.3,3.24,0,false)
func F1():
	paper(FC,"#f7efdc")
	rose(Vector2(0,11.2),4.7,-0.4,["o","y","r","w","m","k","y"],24)
	band(4.4,14,-0.2,"t",22,0.4,19,1.9); band(4.0,14,-0.12,"k",22,0.35,19,1.7); band(3.6,14,-0.04,"g",22,0.4,19,1.5)
	var hut:=poly([Vector2(-2.3,2.6),Vector2(2.3,2.6),Vector2(2.7,4.6),Vector2(2.35,6.6),Vector2(1.5,8.3),Vector2(0.45,9.9),Vector2(0,11.4),Vector2(-0.45,9.9),Vector2(-1.5,8.3),Vector2(-2.35,6.6),Vector2(-2.7,4.6)])
	cut(hut,0.1,"k"); var h2:=PackedVector2Array()
	for q in hut: h2.append(Vector2(q.x*0.86,(q.y-5)*0.88+5))
	cut(h2,0.16,"w")
	for i in 3:
		var y:=7.0+i*0.95; var n:=5-i
		for j in n:
			cut(scal(0.36,1,0.0),0.2,["r","o","m"][i],Vector2((j-(n-1)/2.0)*0.74,y-0.05)); cut(scal(0.17,6,0.06),0.24,"y",Vector2((j-(n-1)/2.0)*0.74,y-0.05))
	rose(Vector2(0,5.5),1.15,0.22,["b","y","k","w"],10); both(star(0.2,0.5,8),0.22,"g",Vector2(1.65,5.6)); both(star(0.2,0.42,8),0.22,"m",Vector2(1.55,4.35))
	cut(poly([Vector2(-0.7,2.6),Vector2(0.7,2.6),Vector2(0.7,3.7),Vector2(0.35,4.15),Vector2(-0.35,4.15),Vector2(-0.7,3.7)]),0.22,"r")
	both(leafp(2.2,1.1,4),0.06,"r",Vector2(2.1,3.4),-2.3); both(leafp(1.6,0.8,4),0.09,"y",Vector2(2.2,3.4),-2.3)
	for d in [[5.6,3.0,7.4,-0.06],[10.6,2.4,8.6,-0.02]]:
		sprig(Vector2(d[0],d[1]),d[3],d[2],6,0.12,"k",1.7); rose(Vector2(d[0]+0.4,d[1]+d[2]+0.4),1.35,0.3,["m","y","r","w"] if d[0]<8 else ["b","t","y","r"],12,true)
		for i in 4: both(scal(0.2,6,0.08),0.32,["r","y","o","m"][i],Vector2(d[0]+(1.15 if i%2==0 else -1.05),d[1]+1.6+i*1.35))
	band(2.5,14,0.35,"y",30,0.25); band(2.1,14,0.42,"k",30,0.25)
	for i in 7:
		var x:=2.6+i*1.85; sprig(Vector2(x,1.5),0,1.9,3,0.5,"g",0.75); rose(Vector2(x,3.55),0.62,0.56,[["r","y","k"],["m","w","r"],["o","y","r"]][i%3],9,true)
	band(1.0,14,0.62,"r",36,0.22); band(0.62,14,0.68,"w",36,0.2); band(0.25,14,0.74,"b",36,0.2)
	for i in 10: both(star(0.12,0.27,8),0.8,"y",Vector2(0.9+i*1.7,-0.25))
	paperman(Vector2(0,0.45),0.9,1.0)
func F2():
	paper(FC.merged({"k":"#0f1022","n":"#27306b","w":"#fff6e2"},true),"#171a42")
	rose(Vector2(0,8.6),7.4,-0.5,["n","k"],32); rose(Vector2(0,8.6),5.6,-0.35,["b","n"],28)
	for i in 40: both(star(0.05,R(0.13,0.3),6),-0.45,"y",Vector2(R(7.4,15),R(5,16)))
	for i in 9:
		var a:=-1.5+i*0.375; var c:=Vector2(0,7.2); var dz:=0.015*(4-absi(i-4)); cut(leafp(6.6,1.7,7),dz,["r","o","m","t","y","t","m","o","r"][i],c,-a); cut(leafp(5.2,0.95,6),0.1+dz,"k",c,-a)
		rose(c+Vector2(0,5.4).rotated(-a),0.72,0.2,[["y","r","w"],["w","b","y"]][i%2],9)
	var half:=Kit.smooth([v3(0,4.0,0),v3(1.7,5.0,0),v3(1.9,7.0,0),v3(0.8,8.6,0),v3(0.65,10.2,0),v3(0.0,11.1,0)],8); var bb:=PackedVector2Array()
	for q in half: bb.append(Vector2(q.x,q.y))
	for i in range(half.size()-2,0,-1): bb.append(Vector2(-half[i].x,half[i].y))
	cut(bb,0.42,"k"); var b2:=PackedVector2Array()
	for q in bb: b2.append(Vector2(q.x*0.8,(q.y-6.8)*0.86+6.8))
	cut(b2,0.48,"r")
	for i in 5:
		var n:int=[3,4,3,2,1][i]
		for j in n: cut(leafp(0.85,0.55),0.54+0.03*(5-i),["y","o","w","m","y"][i],Vector2((j-(n-1)/2.0)*0.62,5.3+i*0.72),PI)
	rose(Vector2(0,9.9),0.52,0.72,["w","t","k"],10)
	for i in 5: cut(leafp(1.5,0.4),0.4,"y",Vector2(0,10.7),(i-2)*0.42)
	for x in [0.9,2.0]: both(strip([Vector2(x*0.6,4.9),Vector2(x*1.7,3.7),Vector2(x*1.55,2.2),Vector2(x*2.0,0.8)],0.34,0.2),0.38,"y")
	for d in [[7.6,1.0,5.4],[11.2,0.8,7.6],[14.6,0.8,6.0]]:
		sprig(Vector2(d[0],d[1]),0.0,d[2],5,0.12,"t" if d[0]!=11.2 else "g",1.5); rose(Vector2(d[0],d[1]+d[2]+0.3),1.1,0.25,["m","y","r","w"] if d[0]!=11.2 else ["o","y","r","k"],11,true)
	band(1.2,14,0.55,"g",30,0.28); band(0.75,14,0.62,"k",30,0.25); band(0.35,14,0.68,"m",34,0.2); band(-0.05,14,0.74,"y",34,0.18)
	for i in 7: rose(Vector2(2.2+i*2.0,1.35),0.5,0.8,["w","r","y"],8,true)
	paperman(Vector2(0,0.0),0.95,0.82)

# ================= G: WOOL =================
func kn(k:String,a:String,b:="",c:="",pat:=0,s:=9.0,fz:=0.5): sm(k,"knit.gdshader",{"c1":a,"c2":b if b else a,"c3":c if c else a,"pat":pat,"s":s,"fuzz":fz})
func wool(back:String,e_sun:float,amb:float,col:="#ffeeda"):
	mode="pbr"; var e:=sky({"top":back,"mid":back,"bot":back},amb); e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; e.ssao_enabled=true; e.ssao_radius=0.8; e.ssao_intensity=3.0; e.glow_enabled=true; e.glow_intensity=0.2
	sun(v3(-0.5,0.7,0.65),e_sun,Color(col),2.5,70)
	P["felt"]=[back,1.0,{"bump":1.6,"bf":0.12,"bs":16.0,"us":0.5,"world":true}]; var q:=QuadMesh.new(); q.size=Vector2(160,90); add(q,"felt",v3(0,10,-26))
func ball(p:Vector3,r:float,k:String): add(Kit.lathe(range(41).map(func(i): return Vector2(maxf(sin(PI*i/40.0)*r,0.001),-cos(PI*i/40.0)*r)),72),k,p)
func doll(p:Vector3,yaw:float,s:float):
	var g:=grp(p,yaw,s); var c:=0.035
	kn("dp","#2f5f8f","#e8e0cc","",3,16); kn("ds","#f0e4cc","#c8463a","",1,16); kn("dh","#e7ae78","","",0,17); kn("dy","#e9b23c","","",0,15); kn("db","#6a4028","","",0,15); kn("dr","#c8463a","","",0,15)
	for x in [-1,1]:
		add(Kit.blob([["c",v3(0.2*x,0.75,0),v3(0.24*x,0.2,0),0.19,0.17,0]],c),"dp",V,0,Vector3.ONE,g); add(Kit.blob([["c",v3(0.24*x,0.12,0),v3(0.27*x,0.1,0.2),0.17,0.17,0]],c),"db",V,0,Vector3.ONE,g)
		add(Kit.blob([["c",v3(0.34*x,1.35,0),v3(0.72*x,0.95 if x<0 else 1.65,0.12),0.14,0.12,0]],c),"ds",V,0,Vector3.ONE,g); add(Kit.blob([["e",v3(0.78*x,0.88 if x<0 else 1.75,0.14),v3(0.14,0.14,0.14),0,0,0]],c),"dh",V,0,Vector3.ONE,g)
		add(Kit.lathe([Vector2(0.001,0.03),Vector2(0.07,0.05),Vector2(0.09,0.03),Vector2(0.09,0)],20),"button",v3(0.15*x,1.22,0.37),0,Vector3.ONE,g,PI/2)
		add(Kit.blob([["e",v3(0.17*x,2.06,0.47),v3(0.055,0.07,0.04),0,0,0]],0.02),"bead",V,0,Vector3.ONE,g)
	add(Kit.blob([["c",v3(0,0.8,0),v3(0,1.3,0),0.4,0.34,0]],c),"dp",V,0,Vector3.ONE,g); add(Kit.blob([["c",v3(0,1.4,0),v3(0,1.5,0),0.35,0.32,0]],c),"ds",V,0,Vector3.ONE,g)
	add(Kit.blob([["e",v3(0,2.02,0),v3(0.5,0.48,0.48),0,0,0]],c),"dh",V,0,Vector3.ONE,g); add(Kit.tube([v3(-0.12,1.88,0.47),v3(0,1.84,0.49),v3(0.12,1.88,0.47)],0.018,0.018,6),"bead",V,0,Vector3.ONE,g)
	add(Kit.lathe(sm2([Vector2(0.001,2.95),Vector2(0.3,2.9),Vector2(0.45,2.6),Vector2(0.52,2.3),Vector2(0.98,2.2),Vector2(1.0,2.12),Vector2(0.5,2.18)]),48),"dy",V,0,Vector3.ONE,g,-0.12); add(Kit.lathe([Vector2(0.56,2.3),Vector2(0.55,2.44)],48),"dr",V,0,Vector3.ONE,g,-0.12)
func pom(p:Vector3,r:float,k:String):
	var xf:=[]
	for i in 420:
		var d:=v3(R(-1,1),R(-1,1),R(-1,1)).normalized(); xf.append(Transform3D(Basis(Quaternion(Vector3.UP,d)).scaled(Vector3.ONE*r*R(0.85,1.05)),p))
	scatter(Kit.tube([V,v3(0.0,0.6,0),v3(0.08,1,0.04)],0.075,0.05,4,2),k,xf,0.25)
func cloudw(p:Vector3,s:float):
	var pr:=[]
	for i in 6: pr.append(["e",v3((i-2.5)*0.8,R(-0.1,0.45)*(1.0-absf(i-2.5)*0.25),R(-0.2,0.2)),Vector3.ONE*R(0.6,0.95),0,0,0.25])
	add(Kit.blob(pr,0.1,0.12,3.5),"cotton",p,0,Vector3.ONE*s); add(Kit.tube([p,p+v3(0,20,0)],0.02,0.02,4),"thread")
func bigbutton(p:Vector3,k:String,s:float):
	add(Kit.lathe([Vector2(0.001,0.15),Vector2(2.0,0.15),Vector2(2.15,0.4),Vector2(2.6,0.45),Vector2(2.75,0.2),Vector2(2.7,0)],64),k,p,0,Vector3.ONE*s,null,PI/2)
	for a in 4: add(Kit.lathe([Vector2(0.001,0),Vector2(0.3,0)],20),"bead",p+v3(cos(a*PI/2+0.78)*0.72*s,sin(a*PI/2+0.78)*0.72*s,0.2*s),0,Vector3.ONE*s,null,PI/2)
	for d in [-1,1]: add(Kit.tube([p+v3(-0.51*d,-0.51,0.24)*s,p+v3(0,0,0.4)*s,p+v3(0.51*d,0.51,0.24)*s],0.12*s,0.12*s,8),"thread")
func hy(x:float,z:float)->float: return -23+sqrt(529-x*x-(z+2)*(z+2))
func G1():
	P={"cotton":["#fffaf0",1.0,{"bump":2.0,"bf":0.1,"bs":20.0,"us":1.0}],"thread":["#fff3dc",0.9],"button":["#c8463a",0.3],"bead":["#1b1416",0.1],"yellow":["#ecb53a",1.0],"pk":["#e0607e",1.0],"or":["#e8743a",1.0],"gr":["#4f8f58",1.0],"but2":["#f0c040",0.3],"needle":["#d9dee0",0.25,{"metal":0.9}]}
	wool("#79b8c4",1.25,0.55); kn("hill","#7fae4e","#5c8f45","",3,3.4,0.6); kn("hill2","#e4c066","#c98a3f","",1,2.6); kn("hill3","#d98a9c","#f3dcc8","#a84a68",2,2.2); kn("soil","#7d4b34","#5f3626","",1,4.5); kn("house","#f4ead6","#c8463a","#2f6f7c",2,6.0); kn("roof","#2f6f7c","#e9b23c","",1,6.0); kn("door","#c8463a","","",0,9.0); kn("stem","#4f8f58","","",0,14)
	ball(v3(-11,-7.5,-13),11,"hill3"); ball(v3(12,-8.5,-15),12.5,"hill2"); ball(v3(0,-23,-2),23,"hill"); bigbutton(v3(8.6,11.0,-20),"but2",1.0)
	cloudw(v3(-8.5,10.4,-12),1.5); cloudw(v3(1.5,11.0,-16),1.1); cloudw(v3(13.5,8.0,-12),0.9)
	var g:=grp(v3(-5.2,-0.9,-3.4),0.25,1.0); add(Kit.blob([["c",v3(0,1.4,0),v3(0,2.6,0),2.0,1.8,0]],0.12),"house",V,0,Vector3.ONE,g); add(Kit.lathe(sm2([Vector2(2.25,3.1),Vector2(2.35,3.3),Vector2(1.6,4.3),Vector2(0.7,5.4),Vector2(0.25,6.2),Vector2(0.001,6.3)]),56),"roof",V,0,Vector3.ONE,g); pom(v3(-5.2,5.6,-3.4),0.65,"pk")
	add(Kit.blob([["c",v3(0,0.6,1.85),v3(0,1.4,1.85),0.62,0.62,0]],0.07),"door",V,0,Vector3.ONE,g); add(Kit.blob([["e",v3(0.35,1.0,2.5),v3(0.1,0.1,0.1),0,0,0]],0.03),"but2",V,0,Vector3.ONE,g)
	for x in [-1.15,1.15]: add(Kit.lathe([Vector2(0.001,0.05),Vector2(0.32,0.05),Vector2(0.42,0.12),Vector2(0.5,0.0)],32),"but2",v3(x,2.4,1.62),0,Vector3.ONE,g,PI/2,-x*0.4)
	for r in 4:
		var z:=-3.6+r*1.45; var f:=[]
		for i in 7: f.append(v3(1.6+i*1.35,hy(1.6+i*1.35,z)+0.05,z))
		add(Kit.tube(f,0.42,0.42,14),"soil")
		for i in 6:
			var x:=1.9+i*1.35; var y:=hy(x,z)+0.35; var hh:float=[1.15,0.7,1.35,0.55][r]
			add(Kit.tube([v3(x,y,z),v3(x+0.05,y+hh,z)],0.05,0.05,6),"stem"); pom(v3(x+0.05,y+hh+0.25,z),[0.42,0.36,0.4,0.36][r],["pk","or","yellow","pk"][r])
			for sd in [-1,1]: add(Kit.leaf(0.55,0.24,0.4),"gr",v3(x,y+0.05,z),sd*1.3)
	doll(v3(-0.9,hy(-0.9,1.6),1.6),0.25,1.15)
	for q in [[-10.5,-5,3.4],[-8.6,-0.5,1.6]]:
		add(Kit.tube([v3(q[0],-4,q[1]),v3(q[0],q[2],q[1])],0.1,0.08,8),"needle"); pom(v3(q[0],q[2]+0.8,q[1]),1.05,"gr")
	look(v3(0.3,3.6,14.5),v3(0.0,3.3,-2),42); dof(15.0,4.0,5.0,0.1); post("film.gdshader",{"vig":0.35,"grain":0.02})
func G2():
	P={"cotton":["#aab4e0",1.0,{"bump":2.0,"bf":0.1,"bs":20.0,"us":1.0}],"thread":["#d8d4f0",0.9],"button":["#e9b23c",0.3],"bead":["#120e18",0.05],"yellow":["#ffcf70",0.8,{"emit":1.2}],"needle":["#cfd4e8",0.25,{"metal":0.9}],"gr":["#3f7f88",1.0],"pk":["#c0508c",1.0],"moon":["#f4ecd4",0.5]}
	wool("#2b3268",0.6,0.45,"#b8c4ff"); kn("hill","#39508c","#2b3f78","",3,3.4,0.6); kn("hill2","#5a4a94","#7a62b0","",1,2.4); kn("hill3","#284a78","#3f7f98","#7a62b0",2,2.2); kn("beast","#e08a4a","#f3dcc8","#b8406c",2,5.0,0.8); kn("bl","#b8406c","#f3dcc8","",1,8.0,0.7)
	ball(v3(-13,-8,-14),12,"hill3"); ball(v3(13,-9,-16),13,"hill2"); ball(v3(0,-23,-2),23,"hill"); bigbutton(v3(-9.6,11.0,-20),"moon",0.85)
	for i in 16:
		var q:=v3(R(-17,17),R(7,14),R(-22,-18)); add(star3(0.32),"yellow",q); add(Kit.tube([q,q+v3(0,20,0)],0.015,0.015,4),"thread")
	cloudw(v3(9.5,11.2,-14),1.4); cloudw(v3(-3.5,12.0,-17),1.1)
	var path:=[v3(12.5,-4,-7),v3(10.5,2.2,-6.4),v3(7.6,5.4,-5.4),v3(5.0,3.0,-4.6),v3(3.6,0.9,-3.6),v3(1.6,1.0,-2.7),v3(0.6,3.8,-2.3),v3(0.4,6.4,-1.9),v3(-0.8,7.6,-1.0),v3(-2.2,7.0,-0.2)]
	add(Kit.tube(path,1.35,0.95,40,14),"beast"); add(Kit.blob([["e",v3(-2.6,6.7,0.1),v3(1.35,1.05,1.15),0,0,0]],0.1),"bl"); pom(v3(-3.8,6.3,0.5),0.42,"pk")
	var fine:=Kit.smooth(path,10)
	for i in 14: pom(fine[i*5+14]+v3(0,1.25-i*0.02,0.0),0.38,"pk" if i%2==0 else "yellow")
	for i in 6: add(Kit.tube([fine[i*4+34]+v3(0,-0.7,0.8),fine[i*4+34]+v3(R(-0.3,0.3),-1.6,1.3)],0.24,0.2,12),"bl")
	doll(v3(-4.6,hy(-4.6,2.0),2.0),0.7,1.1); var l:=v3(-3.75,hy(-4.6,2.0)+2.15,1.65); lamp(l+v3(0,0,0.5),Color("#ffb860"),3.2,8.0); pom(l,0.26,"yellow")
	for q in [[-9.5,-5,2.8],[-7.6,-2.5,1.2],[6.2,1.6,1.3],[8.6,0.6,2.4]]:
		add(Kit.tube([v3(q[0],-3,q[1]),v3(q[0],q[2],q[1])],0.09,0.07,8),"needle"); pom(v3(q[0],q[2]+0.6,q[1]),0.85,"gr")
	look(v3(-0.4,3.6,15.0),v3(0.2,4.2,-2),44); dof(15.5,4.5,6.0,0.1); post("film.gdshader",{"vig":0.45,"grain":0.02})
func star3(r:float)->ArrayMesh:
	var pr:=[]
	for i in 5:
		var a:=TAU*i/5+PI/2; pr.append(["c",V,v3(cos(a),sin(a),0)*r,r*0.42,r*0.12,r*0.15])
	return Kit.blob(pr,r*0.12)

# ================= H: VOXELS =================
var vx:={}
func vs(x:int,y:int,z:int,c:Color): vx[Vector3i(x,y,z)]=c
func vbox(a:Vector3i,b:Vector3i,c:Color,j:=0.05):
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			for z in range(a.z,b.z+1): vs(x,y,z,c if c.a>1.5 else c.darkened(R(0,j)))
func vball(o:Vector3,r:Vector3,c:Color,j:=0.06,cut_y:=-9999.0):
	for x in range(int(o.x-r.x),int(o.x+r.x)+1):
		for y in range(int(o.y-r.y),int(o.y+r.y)+1):
			for z in range(int(o.z-r.z),int(o.z+r.z)+1):
				var q:=(v3(x,y,z)-o)/r
				if q.length()<=1.0 and y>=cut_y: vs(x,y,z,c if c.a>1.5 else c.darkened(R(0,j)))
func vflush(cell:float):
	var A:=[]; var gl_:=[]; var D:=[Vector3i.UP,Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
	for k in vx:
		var hid:=true
		for d in D:
			if not vx.has(k+d): hid=false; break
		if hid: continue
		if vx[k].a>1.5: gl_.append(k)
		else: A.append(k)
	for ps in 2:
		var L:Array=A if ps==0 else gl_
		if L.is_empty(): continue
		var b:=BoxMesh.new(); b.size=Vector3.ONE*cell; var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=b; mm.instance_count=L.size()
		for i in L.size():
			mm.set_instance_transform(i,Transform3D(Basis(),Vector3(L[i])*cell)); var c:Color=vx[L[i]]; c.a=1.0; mm.set_instance_color(i,c)
		var m:=StandardMaterial3D.new(); m.vertex_color_use_as_albedo=true; m.vertex_color_is_srgb=true; m.roughness=0.85
		if ps==1: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color=Color(2.2,2.2,2.2)
		var n:=MultiMeshInstance3D.new(); n.multimesh=mm; n.material_override=m; root.add_child(n)
	print("voxels ",A.size()+gl_.size()); vx.clear()
func GG(c:String)->Color:
	var q:=Color(c); q.a=2.0; return q
func vman(o:Vector3i,lampy:=false,back:=false):
	for q in [[-2,0,-1,-1,1,1,"#5a3420"],[1,0,-1,2,1,1,"#5a3420"],[-2,2,-1,-1,5,0,"#2d63b8"],[1,2,-1,2,5,0,"#2d63b8"],[-2,6,-1,2,8,1,"#2d63b8"],[-2,9,-1,2,11,1,"#f5f0e0"],[-4,7,-1,-3,11,0,"#f5f0e0"],[3,7,-1,4,11,0,"#f5f0e0"],[-2,7,-3,2,11,-2,"#e08a2c"],[-2,12,-2,2,16,2,"#f7f7fa"],[-1,13,3,1,15,3,"#1c3a5c"],[-1,13,-3,1,15,-3,"#f7f7fa"],[-5,17,-5,5,17,5,"#f4cd4e"],[-2,18,-2,2,18,2,"#d23a3a"],[-2,19,-2,2,20,2,"#f4cd4e"]]:
		if back: vbox(o+Vector3i(q[0],q[1],-q[5]),o+Vector3i(q[3],q[4],-q[2]),Color(q[6]),0.05)
		else: vbox(o+Vector3i(q[0],q[1],q[2]),o+Vector3i(q[3],q[4],q[5]),Color(q[6]),0.05)
	if lampy: vbox(o+Vector3i(5,6,1),o+Vector3i(7,8,3),GG("#ffc04a"))
func vtree(o:Vector3i,h:int,r:int,cs:Array):
	vbox(o,o+Vector3i(1,h,1),Color("#8a5a3c"))
	for i in 3:
		var y:=int(h-i*r*0.9); var rr:=r*(0.6+i*0.22); var c:=Color(cs[i%cs.size()])
		for x in range(-int(rr),int(rr)+1):
			for z in range(-int(rr),int(rr)+1):
				var d:=x*x+z*z
				if d>rr*rr: continue
				vs(o.x+x,o.y+y,o.z+z,c.darkened(R(0,0.1)))
				if d<=rr*rr*0.5: vs(o.x+x,o.y+y+1,o.z+z,c.lightened(R(0,0.12)))
				if d>rr*rr*0.8 and R(0,1)<0.35:
					for k in int(R(1,4)): vs(o.x+x,o.y+y-1-k,o.z+z,c.darkened(0.15))
func H1():
	mode="pbr"; var e:=sky({"top":"#3f9fd0","mid":"#6cc0dc","bot":"#58b4d6"},0.6); e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; e.ssao_enabled=true; e.ssao_radius=0.6; e.ssao_intensity=2.5; e.ssil_enabled=true
	sun(v3(-0.6,0.8,0.45),1.3,Color("#fff0d4"),1.0,140)
	var ter:=[[46,0,"#6fbf4a"],[33,9,"#8ccf50"],[21,18,"#b6da58"],[11,28,"#6fbf4a"]]
	for x in range(-50,51):
		for z in range(-50,51):
			var n:=Kit.nz(x,0,z,0.05)*7.0; var d:=Vector2(x,z).length()+n; var top:=-99; var col:="#ffffff"
			for t in ter:
				if d<t[0]: top=t[1]; col=t[2]
			if top==-99: continue
			var bot:=-int(clampf((46-d)*0.9+Kit.nz(x,5,z,0.1)*14.0,2,34))
			for y in range(bot,top+1):
				var c:=Color(col) if y==top else (Color("#9a6a42") if y>top-3 else (Color("#c9a27a") if posmod(y+int(n),7)<2 else Color("#a57a5c")))
				vs(x,y,z,c.darkened(R(0,0.08)))
	for x in range(-44,45):
		for z in range(-44,45):
			var rr:=Vector2(x,z).length(); var d:=rr+Kit.nz(x,0,z,0.05)*7.0; var a:=atan2(z,x); var lv:=-1
			if d<44 and d>35: lv=0
			elif d<31 and d>23: lv=9
			elif d<19 and d>13: lv=18
			if lv<0 or a<-0.15: continue
			if int(rr)%4<2: vs(x,lv,z,Color("#6e4430").darkened(R(0,0.1)))
			if int(rr)%4==0 and int(a*rr)%3==0:
				var hh:=int(R(3,6))
				for k in hh: vs(x,lv+1+k,z,Color("#4a9a3c"))
				var fc:=Color("#ff5a3c" if lv==0 else ("#ffc83a" if lv==9 else "#e65fb0"))
				for q in [Vector3i.ZERO,Vector3i.UP,Vector3i.RIGHT,Vector3i.BACK]: vs(x+q.x,lv+1+hh+q.y,z+q.z,fc.darkened(R(0,0.1)))
	vball(v3(0,29,-1),v3(9,11,9),Color("#f4f0e6"),0.03,29); vball(v3(0,39,-1),v3(12,6,12),Color("#e8504a"),0.05,38)
	for i in 7:
		var a:=i*0.9; vball(v3(cos(a)*7,42.5,-1+sin(a)*7),v3(2,1.6,2),Color("#fff6e8"),0.02)
	vbox(Vector3i(-2,29,7),Vector3i(2,35,9),Color("#7a4a30")); vbox(Vector3i(5,32,5),Vector3i(7,34,7),GG("#ffe08a")); vbox(Vector3i(-7,32,5),Vector3i(-5,34,7),GG("#ffe08a")); vbox(Vector3i(3,45,-1),Vector3i(4,52,0),Color("#8a8f98")); vbox(Vector3i(2,53,-2),Vector3i(5,54,1),Color("#5a6068"))
	for y in range(-40,19):
		var z:=13 if y>9 else (23 if y>0 else 35)
		for x in range(-26,-21): vs(x,y,z,Color("#7fdcf0").lightened(R(0,0.5)))
	for z in range(6,36):
		var y:=18 if z<13 else (9 if z<23 else 0)
		for x in range(-26,-21): vs(x,y,z,Color("#5cc8e8").lightened(R(0,0.3)))
	vtree(Vector3i(30,1,-14),20,7,["#ff9a5c","#ffb86a"]); vtree(Vector3i(-34,1,-6),24,8,["#ff7f8a","#ffa3a0"]); vtree(Vector3i(24,10,-4),14,5,["#ff9a5c"]); vtree(Vector3i(-15,19,-8),14,5,["#ff7f8a","#ffb0a8"])
	for i in 9:
		vbox(Vector3i(-1,10+i,29-i),Vector3i(4,10+i,32-i),Color("#d8c8b0")); vbox(Vector3i(-1,1+i,42-i),Vector3i(4,1+i,46-i),Color("#d8c8b0"))
	vman(Vector3i(9,19,14))
	for q in [v3(-66,12,-20),v3(64,26,-30),v3(56,-14,10)]:
		var r:=R(6,10); vball(q,v3(r,r*0.8,r),Color("#a57a5c"),0.1); vball(q+v3(0,r*0.3,0),v3(r,r*0.55,r),Color("#8ccf50"),0.08); vtree(Vector3i(q)+Vector3i(0,int(r*0.8),0),10,4,["#ff9a5c","#ff7f8a"])
	vflush(0.2)
	look(v3(9,16.5,29),v3(0,2.9,0),30); dof(36.0,9,9,0.04); post("film.gdshader",{"vig":0.2,"grain":0.0})
func dune(x:float,z:float)->int: return int(Kit.nz(x,0,z,0.018)*16.0+3.0*sin(x*0.09+z*0.05))
func H2():
	mode="pbr"; var e:=sky({"top":"#1c1440","mid":"#5a2a68","bot":"#ff7a5a","disc_dir":v3(0.3,0.16,-1),"disc_r":0.17,"disc_col":"#ffe0a0","disc_sh":"#ffe0a0","phase":0.0,"halo":0.4},0.5); e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; e.ssao_enabled=true; e.ssao_radius=0.6; e.ssao_intensity=2.0; e.glow_enabled=true; e.glow_intensity=0.6; e.glow_hdr_threshold=1.1
	e.fog_enabled=true; e.fog_light_color=Color("#c0506a"); e.fog_density=0.006; e.fog_sky_affect=0.0
	sun(v3(0.5,0.36,-0.7),1.9,Color("#ffb070"),1.0,160); sun(v3(-0.4,0.8,0.6),0.3,Color("#8a90ff"),1.0,10).shadow_enabled=false
	for x in range(-110,111):
		for z in range(-150,46):
			var y:=dune(x,z); var c:=Color("#d8784a") if posmod(y,3)!=0 else Color("#c4643f")
			vs(x,y,z,c.darkened(R(0,0.08))); vs(x,y-1,z,c); vs(x,y-2,z,c)
	for arc in [[v3(-34,-16,-52),v3(-10,58,-46),v3(34,24,-26),15.0,true],[v3(-86,-14,-104),v3(-74,28,-84),v3(-50,-16,-64),13.0,false]]:
		var pts:=Kit.smooth([arc[0],arc[1],arc[2]],62); var n:=pts.size()
		for i in n:
			var r:float=arc[3]*(1.0-0.15*float(i)/n)
			if i%9>6: r*=0.88
			var q:Vector3=pts[i]; var t:Vector3=(pts[mini(i+1,n-1)]-pts[maxi(i-1,0)]).normalized()
			for x in range(int(q.x-r),int(q.x+r)+1):
				for y in range(int(q.y-r),int(q.y+r)+1):
					for z in range(int(q.z-r),int(q.z+r)+1):
						var w:=v3(x,y,z)-q; var l:=w.length()
						if l>r or l<r-2.5 or absf(w.dot(t))>1.3: continue
						var c:=Color("#3f8f9a") if w.y/l>-0.2 else Color("#f0c890")
						if i%9>6: c=c.darkened(0.35)
						vs(x,y,z,c.darkened(R(0,0.1)))
			if arc[4] and i%9==3:
				var sdv:=t.cross(v3(0,1,0)).normalized()*r; vball(q+sdv,v3(2,2,2),GG("#ffd060")); vball(q-sdv,v3(2,2,2),GG("#ffd060"))
		if arc[4]:
			var q:Vector3=pts[-1]; var t:Vector3=(pts[-1]-pts[-3]).normalized(); var X:=t.cross(v3(0,1,0)).normalized(); var Y:=X.cross(t)
			vball(q-t*3,v3(11,11,11),Color("#7a1f3a"),0.2)
			for k in 22:
				var a:=TAU*k/22
				for d in 11:
					var pp:=q+(X*cos(a)+Y*sin(a))*(13.0-d*0.75)+t*d
					for o in ([V,X,Y] if d<6 else [V]): vs(int(pp.x+o.x),int(pp.y+o.y),int(pp.z+o.z),Color("#fff0d8"))
	for i in 50:
		var x:=int(R(-60,60)); var z:=int(R(-60,30))
		if x<4 and z>-6: continue
		vbox(Vector3i(x,dune(x,z),z),Vector3i(x+int(R(0,3)),dune(x,z)+int(R(1,5)),z+int(R(0,3))),Color("#8a3f52"),0.15)
	for i in 900:
		var a:=R(0,TAU); var r:=R(12,30); vs(int(-32+cos(a)*r),int(R(0,1)*R(0,1)*24),int(-50+sin(a)*r*0.7),Color("#e8956a").lightened(R(0,0.2)))
	var yy:=dune(-32,2)+1; vman(Vector3i(-32,yy,2),true,true); lamp(v3(-26,yy+7,5)*0.2,Color("#ffb850"),3.0,5.0)
	vflush(0.2); look(v3(-3.0,3.4,14.0),v3(-0.4,5.4,-9),50); post("film.gdshader",{"vig":0.35,"grain":0.0})

# ================= I: STAINED GLASS =================
func gl(k:String,a:String,b:String,c:String,s:float,l:=0.05,e:=1.0,st:=Vector3.ONE): sm(k,"glass.gdshader",{"c1":a,"c2":b,"c3":c,"s":s,"lead":l,"e":e,"st":st})
func gsky(sd:Vector3,a:String,b:String,c:String,d:String,s:String,R0:=0.16,n:=22.0):
	var e:=Environment.new(); e.background_mode=Environment.BG_SKY; var k:=Sky.new(); var m:=ShaderMaterial.new(); m.shader=load("gsky.gdshader")
	m.set_shader_parameter("sd",sd); m.set_shader_parameter("R",R0); m.set_shader_parameter("n",n); var q:={"a":a,"b":b,"c":c,"d":d,"sun":s}
	for i in q: m.set_shader_parameter(i,Color(q[i]))
	k.sky_material=m; e.sky=k; var w:=WorldEnvironment.new(); w.environment=e; root.add_child(w)
func gman(p:Vector3,yaw:float,s:=1.0):
	gl("pants","#1c4fb8","#2a6fe0","#123a8c",7.0,0.07); gl("shirt","#f6ecd0","#e8d8a8","#ffffff",7.0,0.07); gl("boot","#7a2f18","#a04424","#5a2010",7.0); gl("glove","#c86a30","#e08a40","#a04424",9.0); gl("pack","#e07a18","#ffa030","#b84c10",6.0,0.07); gl("helmet","#c8f0f4","#ffffff","#90d8e8",7.0); gl("visor","#1c4fb8","#1c4fb8","#1c4fb8",7.0); gl("hat","#ffcc20","#ffe060","#ff9c10",5.0,0.06); gl("band","#d81c30","#d81c30","#a01020",5.0); gl("metal","#80a0b0","#a0c0d0","#607888",6.0); gl("glow","#fff0a0","#fff0a0","#ffe060",9.0,0.03,1.5)
	farmer(p,yaw,s,{"legs":0.9,"bulk":1.05,"head":0.24,"hat":0.6,"walk":false,"lamp":true})
func peak(q:Array): add(Kit.lathe([Vector2(q[2],-6),Vector2(q[2]*0.62,q[3]*0.35),Vector2(q[2]*0.3,q[3]*0.72),Vector2(0.01,q[3])],9,0.2,0.03),q[4],v3(q[0],-4,q[1]),R(0,3))
func I1():
	gsky(v3(0,0.36,-1),"#ffd84a","#ff8a2a","#d42a5a","#4a1c8c","#fff2b0",0.2,20.0)
	gl("ground","#1f9a4a","#4fc04a","#0f6a58",0.55,0.05,0.95,v3(1,1,0.45)); gl("m1","#7a2aa8","#a83ac0","#4a1c8c",0.075,0.045); gl("m2","#2a58c8","#3a90e0","#7a2aa8",0.05,0.045); gl("soil","#8a2a1c","#b8441c","#5a1a1c",1.3,0.06); gl("stem","#0f8a4a","#2ab85a","#0f6a4a",4.0); gl("leaf","#2ab85a","#8ae04a","#0f8a4a",4.0,0.07); gl("fruit","#ff3a28","#ff7a28","#e01c50",5.0,0.07,1.25); gl("tow","#e8f0ff","#a8d0f8","#ffe8b0",0.9); gl("dome","#18a8b0","#40d8d0","#1c78b8",1.0,0.055); gl("win","#ffe060","#ffb030","#fff4b0",1.8,0.06,1.4); gl("bark","#a83a2a","#d8602a","#6a1c34",1.4,0.06); gl("crown","#ff5a8a","#ff9a5a","#d81c6a",0.8,0.06)
	var h:=func(x,z): return Kit.nz(x,0,z,0.03)*2.5*smoothstep(9,36,absf(x)+absf(z+6))+3.0*smoothstep(-30,-70,z)
	add(Kit.ground(400,160,h,Vector2(0,-60)),"ground")
	for q in [[-70,-150,44,70,"m1"],[62,-150,40,82,"m1"],[-18,-240,60,60,"m2"],[120,-230,60,96,"m2"],[-140,-230,60,104,"m2"],[34,-230,40,46,"m2"]]: peak(q)
	for d in [[0,-17,3.2,6.0],[-5.2,-15.5,1.9,3.8],[5.2,-15.5,1.9,3.8]]:
		var r:float=d[2]; var t:float=d[3]; add(Kit.lathe([Vector2(r,-1),Vector2(r*0.96,t)],12),"tow",v3(d[0],0,d[1]),0.26); add(Kit.lathe(sm2([Vector2(r*1.06,t),Vector2(r*1.4,t+r*0.7),Vector2(r*1.05,t+r*1.5),Vector2(r*0.32,t+r*2.2),Vector2(0.03,t+r*3.2)]),24),"dome",v3(d[0],0,d[1]))
		add(Kit.blob([["c",v3(0,t*0.3,0),v3(0,t*0.66,0),r*0.34,r*0.34,0]],0.12),"win",v3(d[0],0,d[1]+r*0.86))
	for sd in [-1,1]:
		var x0:=2.4 if sd>0 else -9.0; var x1:=9.0 if sd>0 else -2.4
		field(h,x0,x1,-12,3.2,1.6); crops(h,0,x0,x1,-12,3,1.6,1.25,1.45)
		for q in [[13,-16,10],[19,-28,15],[25,-20,12]]: tree(v3(q[0]*sd,-0.3,q[1]),q[2],q[2]*0.34,3)
	gman(v3(0,h.call(0,1.4),1.4),PI,1.25)
	look(v3(0,2.9,9.6),v3(0,4.7,-8),50); edges({"ink":Color("#020206"),"width":2.6,"wobble":0.6,"far":420.0,"ncut":0.6}); post("bloom.gdshader",{"amt":0.55,"rad":30.0,"vig":0.45,"grain":0.02})
func I2():
	gsky(v3(0,0.42,-1),"#e8f8ff","#58b8f0","#2440b8","#140a4c","#ffffff",0.17,18.0)
	gl("ground","#14506a","#1c7a8a","#201c68",0.6,0.05,0.9,v3(1,1,0.45)); gl("m1","#2a1c78","#3a2aa0","#14506a",0.075,0.045); gl("wing","#ff9a28","#ff5a3a","#ffd850",0.62,0.05,1.1); gl("wing2","#d81c6a","#ff4a8a","#7a1ca0",0.7,0.05,1.1); gl("eyew","#40e0d8","#a8fff0","#1c78d8",1.4,0.07,1.3); gl("body","#f0e0ff","#c0a0f0","#fff0c0",1.5,0.06,1.1); gl("stem","#0f8a7a","#2ab8a0","#0f4a6a",4.0); gl("leaf","#1ca08a","#40d8b0","#14607a",4.0,0.07); gl("fruit","#ffe080","#fff4c0","#ffb040",5.0,0.06,1.5); gl("bark","#3a1c6a","#5a2a90","#201048",1.4,0.06); gl("crown","#1c78d8","#40b8e8","#3a2aa0",0.8,0.06)
	var h:=func(x,z): return Kit.nz(x,0,z,0.03)*2.5*smoothstep(9,36,absf(x)+absf(z+6))
	add(Kit.ground(400,160,h,Vector2(0,-60)),"ground")
	for q in [[-70,-150,44,56,"m1"],[70,-150,44,56,"m1"],[-20,-220,50,34,"m1"],[24,-220,50,34,"m1"]]: peak(q)
	var c:=v3(0,8.4,-15)
	for sd in [-1,1]:
		for w in [[0.55,10.5,4.6,"wing",0.0],[1.25,9.6,4.4,"wing2",-0.4],[2.2,8.4,3.6,"wing",-0.8]]:
			var p:=leafp(w[1],w[2]*1.25,0,0.12); var t:=Geometry2D.triangulate_polygon(p); var v:=PackedVector3Array()
			for q in p: v.append(v3(q.x,q.y,0.05*q.y))
			add(Kit.fin(v,t),w[3],c+v3(0.4*sd,0,w[4]),0,v3(sd,1,1),null,0,-w[0]*sd)
			for u in [[0.62,1.25],[0.36,0.7]]: add(Kit.lathe([Vector2(0.001,0),Vector2(u[1],0)],28),"eyew",c+v3(0.4*sd,0,w[4]+0.75)+v3(sin(w[0])*sd,cos(w[0]),0)*w[1]*u[0],0,Vector3.ONE,null,PI/2)
		add(Kit.tube([v3(0.3*sd,3.2,0),v3(1.3*sd,5.0,0),v3(2.6*sd,5.4,0)],0.12,0.05,8),"body",c+v3(0,0,0.8))
		for q in [[11,-10,9],[16,-20,13],[23,-26,16]]: tree(v3(q[0]*sd,-0.3,q[1]),q[2],q[2]*0.33,3)
		crops(h,0,2.6 if sd>0 else -9.0,9.0 if sd>0 else -2.6,-9,2.6,1.7,1.5,1.35)
	add(Kit.blob([["c",v3(0,1.5,0),v3(0,-3.8,0),0.85,0.3,0],["e",v3(0,2.6,0),v3(0.8,0.85,0.8),0,0,0.2]],0.12),"body",c+v3(0,0,0.8))
	gman(v3(0,h.call(0,1.4),1.4),0.0,1.2); look(v3(0,2.6,9.8),v3(0,5.5,-8),54); edges({"ink":Color("#020206"),"width":2.6,"wobble":0.6,"far":420.0,"ncut":0.6}); post("bloom.gdshader",{"amt":0.6,"rad":32.0,"vig":0.5,"grain":0.02})

# ================= J: SCANNER POINT CLOUD =================
var PV:=PackedVector3Array(); var PC:=PackedColorArray()
func dot_(p:Vector3,c:Color): PV.append(p); PC.append(c)
func sample(me:Mesh,xf:Transform3D,n:int,ramp:Callable,occ:=true):
	var a:=me.surface_get_arrays(0); var v:PackedVector3Array=a[0]; var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]; var cum:=PackedFloat32Array(); var s:=0.0
	for i in range(0,ix.size(),3):
		s+=(v[ix[i+1]]-v[ix[i]]).cross(v[ix[i+2]]-v[ix[i]]).length(); cum.append(s)
	for k in n:
		var i:=mini(cum.bsearch(R(0,s)),cum.size()-1)*3; var u:=R(0,1); var w:=R(0,1)
		if u+w>1: u=1-u; w=1-w
		var p:=xf*(v[ix[i]]+(v[ix[i+1]]-v[ix[i]])*u+(v[ix[i+2]]-v[ix[i]])*w); dot_(p,ramp.call(p))
	if occ: add(me,"void").transform=xf.translated(v3(0,-0.05,0))
func harvest(n0:Node3D,per:float,ramp:Callable):
	for c in n0.find_children("*","MeshInstance3D",true,false):
		var a:AABB=c.mesh.get_aabb(); var sc:float=c.global_transform.basis.get_scale().x; var ar:=(a.size.x*a.size.y+a.size.y*a.size.z+a.size.x*a.size.z)*sc*sc*2.0
		sample(c.mesh,c.global_transform,int(clampf(ar*per,40,60000)),ramp,false); c.material_override=M("void"); c.scale*=0.985
func grad(t:float,c:Array)->Color:
	t=clampf(t,0,0.9999)*(c.size()-1); return Color(c[int(t)]).lerp(Color(c[int(t)+1]),fposmod(t,1.0))
func jflush(sz:float):
	var a:=[]; a.resize(Mesh.ARRAY_MAX); a[0]=PV; a[Mesh.ARRAY_COLOR]=PC; var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,a)
	sm("pts","pts.gdshader",{"size":sz}); add(m,"pts").cast_shadow=0; print("points ",PV.size()); PV=PackedVector3Array(); PC=PackedColorArray()
func jsky():
	var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color("#04050b"); var w:=WorldEnvironment.new(); w.environment=e; root.add_child(w); P["def"]=["#04050b","#04050b",{"glow":0.001}]; F={"fog_max":0.0}
const RA:=["#fff1c9","#ffb648","#ff4f5e","#b02fd0","#3a4bff","#1fb8e8","#0c5a78"]
func white(_p)->Color: return Color("#fff6de").darkened(R(0,0.45))
func J1():
	jsky(); var cp:=v3(-1.0,3.0,11.0); var h:=func(x,z): return Kit.nz(x,0,z,0.03)*3.0*smoothstep(8,36,absf(x)+absf(z+6))+9.0*smoothstep(-34,-90,z)*(0.6+Kit.nz(x,3,z,0.03))
	var rp:=func(p): return grad(pow(p.distance_to(cp)/95.0,0.72),RA).darkened(R(0,0.5))
	sample(Kit.ground(230,170,h,Vector2(0,-60)),Transform3D.IDENTITY,520000,rp); sample(Kit.ground(56,70,h,Vector2(0,-14)),Transform3D.IDENTITY,420000,rp,false)
	harvest(house(v3(6.8,0,-8),PI+0.4,1.15,{"legs":1.8}),260.0,rp)
	for q in [[-12,-18,11],[-20,-30,15],[16,-26,14],[27,-34,17],[-4,-44,16],[-34,-40,18]]:
		var n:=root.get_child_count(); tree(v3(q[0],h.call(q[0],q[1])-0.2,q[1]),q[2],q[2]*0.33,3); harvest(root.get_child(n),90.0,rp)
	harvest(farmer(v3(0.6,0,3.2),0.25,1.0,{"legs":0.9,"bulk":1.0,"head":0.22,"hat":0.5}),2600.0,white)
	for r in 5:
		var x:=-8.0+r*1.5; var z:=-20.0
		while z<4.0:
			var y:float=h.call(x,z); var hh:=R(0.8,1.3)
			for k in 60: dot_(v3(x+R(-0.03,0.03),y+R(0,hh),z+R(-0.03,0.03)),Color("#38ffb0").darkened(R(0,0.6)))
			for k in 220: dot_(v3(x,y+hh+0.15,z)+v3(R(-1,1),R(-1,1),R(-1,1)).normalized()*0.25,Color("#38ffb0").lightened(R(0,0.5)))
			for k in 110:
				var a:=R(0,TAU); var rr:=R(0,0.45); dot_(v3(x+cos(a)*rr,y+0.05+rr*0.5,z+sin(a)*rr),Color("#14a878").darkened(R(0,0.5)))
			z+=1.1
	for q in [9.0,18.0,33.0,54.0]:
		for k in int(q*260):
			var a:=R(0,TAU); var x:float=0.6+cos(a)*q; var z:float=3.2+sin(a)*q; dot_(v3(x,h.call(x,z)+0.03,z),Color("#ffffff").darkened(R(0,0.5)))
	jflush(2.6); look(cp,v3(0.4,2.7,-10),50); post("bloom.gdshader",{"amt":0.9,"rad":18.0,"vig":0.4,"grain":0.0})
func J2():
	jsky(); var cp:=v3(-1.5,2.2,12.0); var h:=func(x,z): return Kit.nz(x,0,z,0.05)*2.0+0.012*x*x
	var rp:=func(p): return grad(pow(p.distance_to(cp)/62.0,0.8),RA).darkened(R(0,0.5))
	sample(Kit.ground(130,150,h,Vector2(0,-40)),Transform3D.IDENTITY,420000,rp); sample(Kit.ground(50,70,h,Vector2(0,-10)),Transform3D.IDENTITY,380000,rp,false)
	sample(Kit.ground(130,150,func(x,z): return 17.0-0.02*x*x+Kit.nz(x,40,z,0.06)*9.0-6.0*maxf(Kit.nz(x,80,z,0.22),0),Vector2(0,-40)),Transform3D.IDENTITY,520000,rp)
	for i in 22:
		var x:=R(-30,30); var z:=R(-60,-12)
		if absf(x)<9: continue
		sample(Kit.lathe([Vector2(2.2,-1),Vector2(0.9,4),Vector2(0.7,9),Vector2(1.0,13),Vector2(2.6,18)],16,0.2,0.2),Transform3D(Basis(),v3(x,h.call(x,z),z)),26000,rp)
	var hot:=func(p): return grad(clampf(p.y/13.0,0,1),["#ff2f4e","#ff7a3c","#ffd9a0","#ffffff"]).darkened(R(0,0.45))
	var n:=root.get_child_count(); strider(v3(4.5,0,-13),1.0,1.15,{"h":9.5}); harvest(root.get_child(n),330.0,hot)
	for k in 9000:
		var a:=R(0,TAU); var r:=2.2+pow(R(0,1),2)*3.0; var x:=4.5+cos(a)*r; var z:=-13+sin(a)*r; dot_(v3(x,h.call(x,z)+0.05,z),Color("#ff2f4e").darkened(R(0,0.6)))
	harvest(farmer(v3(-3.4,h.call(-3.4,3.4),3.4),-0.6,1.0,{"legs":0.9,"bulk":1.0,"head":0.22,"hat":0.5,"lamp":true,"walk":false}),2600.0,white)
	jflush(2.6); look(cp,v3(0.8,5.0,-12),52); post("bloom.gdshader",{"amt":1.0,"rad":18.0,"vig":0.45,"grain":0.0})

# ================= K: FILM =================
func film(fogc:String,d:float,amb:float,skyp:Dictionary,df:=0.004):
	mode="pbr"; var e:=sky(skyp,amb); e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.tonemap_exposure=1.15; e.volumetric_fog_enabled=true; e.volumetric_fog_density=d; e.volumetric_fog_albedo=Color(fogc); e.volumetric_fog_length=120; e.volumetric_fog_anisotropy=0.75; e.volumetric_fog_sky_affect=0.15; e.volumetric_fog_ambient_inject=0.3; e.fog_enabled=true; e.fog_light_color=Color(fogc); e.fog_density=df; e.fog_sky_affect=0.1; e.ssao_enabled=true; e.ssao_intensity=2.5; e.ssil_enabled=true; e.glow_enabled=true; e.glow_intensity=0.55; e.glow_bloom=0.04; e.glow_hdr_threshold=1.1
	var g:={"bump":1.2,"bf":0.02,"bs":10.0,"us":0.6}
	P={"def":["#8a8a86",0.7],"ground":["#8a6a4a",1.0,{"bump":1.5,"bf":0.03,"bs":18.0,"us":0.25,"world":true}],"dry":["#b8955a",0.9],"dry2":["#8f8a48",0.9],"ear":["#d8a848",0.8],"suit":["#d9d4c8",0.8,g],"suit2":["#b0562a",0.8,g],"dark":["#26241f",0.6],"visor":["#1a1410",0.08,{"metal":0.8}],"hull":["#c9c4b8",0.55,{"bump":0.5,"bf":0.01,"bs":8.0,"us":0.4}],"steel":["#6a6862",0.45,{"metal":0.7,"bump":0.6,"bf":0.03,"us":1.0}],"rust":["#7a4a30",0.8,{"metal":0.3,"bump":1.2,"bf":0.02,"us":0.6}],"lit":["#ffd9a0",0.5,{"emit":6.0}],"red":["#ff3a20",0.5,{"emit":8.0}],"rock":["#6a5444",0.95,{"bump":1.6,"bf":0.01,"bs":20.0,"us":0.12,"world":true}],"hatf":["#a08050",0.95,{"bump":1.5,"bf":0.1,"us":3.0}]}
func astronaut(p:Vector3,yaw:float):
	var g:=grp(p,yaw); var c:=0.018; var st:=0.2; var O:=Vector3.ONE
	add(Kit.blob([["c",v3(-0.1,0.92,0),v3(-0.12,0.5,-st*0.6),0.125,0.095,0.02],["c",v3(-0.12,0.5,-st*0.6),v3(-0.13,0.14,-st*0.7),0.095,0.09,0.02],["c",v3(0.1,0.92,0),v3(0.12,0.5,0.03),0.125,0.095,0.02],["c",v3(0.12,0.5,0.03),v3(0.13,0.16,st*1.3),0.095,0.09,0.02],["c",v3(0,0.95,0),v3(0,1.38,0),0.18,0.19,0.05],["c",v3(-0.2,1.38,0),v3(-0.29,1.1,0.04),0.095,0.08,0.05],["c",v3(-0.29,1.1,0.04),v3(-0.3,0.86,-0.08),0.08,0.07,0.02],["c",v3(0.2,1.38,0),v3(0.31,1.12,0.02),0.095,0.08,0.05],["c",v3(0.31,1.12,0.02),v3(0.33,0.92,-0.16),0.08,0.07,0.02]],c,0.012,14.0),"suit",V,0,O,g)
	for x in [-1,1]:
		var fz:float=(-st*0.7 if x<0 else st*1.35); add(Kit.blob([["c",v3(0.125*x,0.07,fz+0.04),v3(0.125*x,0.05,fz-0.15),0.085,0.07,0],["e",v3(0.31*x,0.8 if x<0 else 0.86,-0.1 if x<0 else -0.2),v3(0.065,0.085,0.07),0,0,0]],c),"dark",V,0,O,g)
	add(Kit.lathe([Vector2(0.2,0.98),Vector2(0.205,1.03)],24),"suit2",V,0,O,g)
	add(Kit.blob([["b",v3(0,1.25,0.25),v3(0.19,0.27,0.1),0.05,0,0],["c",v3(-0.09,1.0,0.36),v3(-0.09,1.42,0.36),0.055,0.055,0.01],["c",v3(0.09,1.0,0.36),v3(0.09,1.42,0.36),0.055,0.055,0.01]],c),"steel",V,0,O,g); add(Kit.blob([["b",v3(0,1.47,0.27),v3(0.1,0.03,0.05),0.02,0,0]],0.015),"suit2",V,0,O,g); add(Kit.blob([["e",v3(0.14,1.53,0.3),v3(0.018,0.018,0.018),0,0,0]],0.008),"red",V,0,O,g)
	add(Kit.blob([["e",v3(0,1.7,0),v3(0.175,0.185,0.18),0,0,0],["c",v3(0,1.52,0),v3(0,1.55,0),0.15,0.15,0.02]],0.02),"suit",V,0,O,g); add(Kit.blob([["e",v3(0,1.7,-0.05),v3(0.145,0.14,0.155),0,0,0]],0.02),"visor",V,0,O,g)
	add(Kit.lathe([Vector2(0.001,1.99),Vector2(0.09,1.98),Vector2(0.16,1.93),Vector2(0.195,1.81),Vector2(0.3,1.785),Vector2(0.41,1.8),Vector2(0.41,1.788),Vector2(0.3,1.77),Vector2(0.19,1.785)],40,0.05,3.0),"hatf",V,0,O,g,-0.07)
func corn(h:Callable,area:Rect2,dx:float,dz:float,skip:Callable):
	var a:=[]; var b:=[]; var c:=[]; var x:=area.position.x
	while x<area.end.x:
		var z:=area.position.y
		while z<area.end.y:
			var q:=Vector2(x+R(-0.08,0.08),z+R(-0.1,0.1)); z+=dz
			if skip.call(q.x,q.y): continue
			var t:=Transform3D((Basis(Vector3.UP,R(0,TAU))*Basis(Vector3.RIGHT,R(-0.08,0.08))).scaled(Vector3.ONE*R(0.8,1.15)),v3(q.x,h.call(q.x,q.y),q.y)); a.append(t)
			for i in 6: b.append(t*Transform3D((Basis(Vector3.UP,i*2.6+R(-0.3,0.3))).scaled(Vector3.ONE*(1.1-i*0.1)),v3(0,0.3+i*0.26,0)))
			c.append(t*Transform3D(Basis(),v3(0.05,1.95,0)))
		x+=dx
	scatter(Kit.tube([V,v3(0.02,1.0,0),v3(0.05,2.0,0)],0.022,0.012,5,2),"dry2",a,0.2); scatter(Kit.leaf(0.85,0.085,0.75,0.3),"dry",b,0.35); scatter(Kit.blob([["c",V,v3(0.03,0.36,0.02),0.05,0.02,0]],0.03),"ear",c,0.2)
func K1():
	film("#c9986a",0.0035,0.4,{"top":"#6a7078","mid":"#c89a74","bot":"#f2c890","disc_dir":v3(-0.3,0.16,-1),"disc_r":0.035,"disc_col":"#fff4d8","disc_sh":"#fff4d8","phase":0.0,"halo":0.3},0.0025)
	sun(v3(-0.42,0.2,-1),3.2,Color("#ffc890"),0.6,130); var O:=Vector3.ONE
	var h:=func(x,z): return Kit.nz(x,0,z,0.02)*1.6*smoothstep(10,50,absf(x)+absf(z))
	add(Kit.ground(700,220,h,Vector2(0,-100)),"ground")
	corn(h,Rect2(-15,-46,40,49),0.72,0.42,func(x,z): return (absf(x+0.2+z*0.04)<0.95) or Vector2(x-7.0,z+20).length()<8.0 or (x>1.0 and x<9 and z>-16 and z<-4))
	astronaut(v3(-0.15,0,0.6),0.12)
	var g:=grp(v3(7.6,0.6,-20),PI-0.4,1.25); add(Kit.blob([["c",v3(-4,1.9,0),v3(4,1.9,0),2.0,2.0,0],["b",v3(0,1.4,-2.2),v3(1.1,1.4,1.0),0.15,0,0]],0.13),"hull",V,0,O,g)
	for i in 9: add(Kit.lathe([Vector2(2.0,-0.05),Vector2(2.07,-0.05),Vector2(2.07,0.05),Vector2(2.0,0.05)],48),"steel",v3(-4+i,1.9,0),0,O,g,0,PI/2)
	for x in [-2.6,2.2,3.4]: add(Kit.blob([["b",v3(x,2.3,-1.93),v3(0.34,0.24,0.06),0.05,0,0]],0.04),"lit",V,0,O,g)
	add(Kit.tube([v3(3,3.7,0),v3(3,10.5,0)],0.09,0.05,8),"steel",V,0,O,g); add(Kit.blob([["e",v3(3,10.6,0),v3(0.11,0.11,0.11),0,0,0]],0.04),"red",V,0,O,g); add(Kit.lathe([Vector2(0.001,0.2),Vector2(0.7,0.3),Vector2(1.3,0.75),Vector2(1.32,0.75),Vector2(0.7,0.25),Vector2(0.001,0.1)],36),"hull",v3(-2.2,4.3,0),0,O,g,-0.7)
	for z in [-14,-30,-46,-62]:
		var x:float=-7.0+z*0.12; add(Kit.tube([v3(x,0,z),v3(x+0.1,7,z)],0.09,0.07,7),"rust"); add(Kit.tube([v3(x-1,6.6,z),v3(x+1.1,6.6,z)],0.05,0.05,6),"rust")
		for sd in [-0.9,1.0]:
			if z>-60: add(Kit.tube([v3(x+sd,6.6,z),v3(x-0.96+sd,5.7,z-8),v3(x-1.92+sd,6.6,z-16)],0.014,0.014,4),"dark")
	var w:=grp(v3(58,-9,-165),0.5,1.0); w.rotation.z=0.24; add(Kit.lathe([Vector2(0.01,-70),Vector2(9,-62),Vector2(15,-40),Vector2(17,0),Vector2(16,34),Vector2(20,38),Vector2(20,52),Vector2(12,54)],40,0.02,0.1),"rock",V,0,O,w,0,PI/2-0.1)
	for i in 6: add(Kit.lathe([Vector2(17,-0.8),Vector2(18.2,-0.8),Vector2(18.2,0.8),Vector2(17,0.8)],40),"rock",v3(-30+i*13,0,0),0,O,w,0,PI/2)
	look(v3(0.1,2.0,6.4),v3(1.6,2.7,-12),40); dof(5.0,1.4,4.0,0.06); cam.attributes.dof_blur_far_transition=60; post("bloom.gdshader",{"amt":0.18,"rad":40.0,"vig":0.5,"bars":0.103,"grain":0.05})
func K2():
	film("#8a93a0",0.016,0.12,{"top":"#07090d","mid":"#121820","bot":"#28323c","stars":0.5},0.006)
	sun(v3(0.6,0.5,-0.6),0.35,Color("#9ab4d8"),0.6,160)
	var h:=func(x,z): return Kit.nz(x,0,z,0.03)*2.2+Kit.nz(x,9,z,0.2)*0.25
	P.ground=["#6a625a",1.0,P.ground[2]]; add(Kit.ground(400,260,h,Vector2(0,-60)),"ground"); rocks(h,60,Rect2(-26,-46,60,46),0.15,1.8,"rock")
	P.robot=["#5c5a55",0.6,{"metal":0.45,"bump":0.35,"bf":0.06,"bs":10.0,"us":0.7}]; P.robot2=["#5a3a28",0.75,{"metal":0.35,"bump":0.5,"bf":0.06,"us":0.8}]; P.eye=["#0a0a0a",0.1]
	robot(v3(9,-1.5,-25),PI-0.35,8.6,{"tilt":0.3,"cell":0.04,"bow":0.34,"rough":0.004}); hand(v3(-9.5,-1.4,-13),PI+0.7,4.2)
	var gy:float=h.call(-2.2,0.6); astronaut(v3(-2.2,gy,0.6),-0.35)
	var s:=SpotLight3D.new(); root.add_child(s); s.look_at_from_position(v3(-2.0,gy+1.95,0.1),v3(7.4,11.0,-20)); s.light_energy=60.0; s.light_color=Color("#fff0d8"); s.spot_range=60; s.spot_angle=19; s.spot_attenuation=0.7; s.shadow_enabled=true; s.light_volumetric_fog_energy=2.2
	for q in [v3(14,0,-14),v3(-14,0,-22)]:
		add(Kit.tube([v3(q.x,h.call(q.x,q.z),q.z),v3(q.x,3.2,q.z)],0.05,0.05,6),"steel"); add(Kit.blob([["b",v3(q.x,3.3,q.z),v3(0.35,0.2,0.1),0.05,0,0]],0.05),"lit"); lamp(v3(q.x,3.2,q.z-0.6),Color("#ffa050"),9.0,20.0)
	lamp(v3(-4.2,gy+2.6,-1.0),Color("#ffa860"),2.2,6.0,false); look(v3(-1.4,1.9,6.4),v3(1.6,5.6,-14),46); post("bloom.gdshader",{"amt":0.25,"rad":40.0,"vig":0.55,"bars":0.103,"grain":0.06})
