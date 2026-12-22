class_name Kit
static var rng := RandomNumberGenerator.new()
static var fn := FastNoiseLite.new()
static func nz(x:float,y:float,z:float,f:float)->float:
	return fn.get_noise_3d(x*f,y*f,z*f)
static func fin(v:PackedVector3Array, idx:PackedInt32Array)->ArrayMesh:
	var n:=PackedVector3Array(); n.resize(v.size())
	for i in range(0,idx.size(),3):
		var a:=idx[i]; var b:=idx[i+1]; var c:=idx[i+2]
		var k:=(v[c]-v[a]).cross(v[b]-v[a]); n[a]+=k; n[b]+=k; n[c]+=k
	for i in n.size(): n[i]=n[i].normalized()
	var arr:=[]; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v; arr[Mesh.ARRAY_NORMAL]=n; arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); return m
# profile: (radius,height) bottom to top; hard corners are doubled by caller
static func lathe(p:Array, seg:=40, wob:=0.0, wf:=1.0, squash:=1.0)->ArrayMesh:
	var v:=PackedVector3Array(); var ix:=PackedInt32Array()
	for j in p.size():
		for i in seg+1:
			var a:=TAU*(i%seg)/seg; var r:float=p[j].x
			if wob>0.0: r*=1.0+wob*nz(cos(a)*3.0+p[j].y*0.2,p[j].y*wf,sin(a)*3.0,1.0)*2.0
			v.append(Vector3(cos(a)*r,p[j].y,sin(a)*r*squash))
	for j in p.size()-1:
		for i in seg:
			var a:=j*(seg+1)+i; var b:=a+1; var c:=a+seg+1; var d:=c+1
			ix.append_array([a,b,c,b,d,c])
	return fin(v,ix)
static func smooth(pts:Array,n:int)->Array:
	var o:=[]; var m:=pts.size()
	for i in m-1:
		for k in n:
			o.append(pts[i].cubic_interpolate(pts[i+1],pts[max(i-1,0)],pts[min(i+2,m-1)],float(k)/n))
	o.append(pts[m-1]); return o
static func tube(pts:Array, r0:float, r1:float, seg:=10, sub:=6, bulge:=0.0)->ArrayMesh:
	var q:=smooth(pts,sub); var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var n:=q.size()
	var up:=Vector3(0.123,0.2,0.97).normalized()
	for j in n:
		var t:Vector3=(q[min(j+1,n-1)]-q[max(j-1,0)]).normalized()
		var x:=t.cross(up); if x.length()<0.05: x=t.cross(Vector3.UP)
		x=x.normalized(); up=x.cross(t).normalized()
		var u:=float(j)/(n-1); var r:=lerpf(r0,r1,u)*(1.0+bulge*sin(u*PI))
		for i in seg+1:
			var a:=TAU*(i%seg)/seg; v.append(q[j]+(x*cos(a)+up*sin(a))*r)
	for j in n-1:
		for i in seg:
			var a:=j*(seg+1)+i; var b:=a+1; var c:=a+seg+1; var d:=c+1
			ix.append_array([a,b,c,b,d,c])
	var c0:=v.size(); v.append(q[0]); v.append(q[n-1])
	for i in seg:
		ix.append_array([c0,i+1,i]); ix.append_array([c0+1,(n-1)*(seg+1)+i,(n-1)*(seg+1)+i+1])
	return fin(v,ix)
# prims: [type,a,b,ra,rb,k]; c=capsule/cone  e=ellipsoid(center,radii)  b=box(center,half,round)  type upper = subtract
static func sdf(pr:Array,p:Vector3)->float:
	var d:=1e9
	for q in pr:
		var t:String=q[0]; var a:Vector3=q[1]; var b:Vector3=q[2]; var e:float
		match t.to_lower():
			"c":
				var ba:=b-a; var h:=clampf((p-a).dot(ba)/maxf(ba.length_squared(),1e-6),0,1)
				e=(p-a-ba*h).length()-lerpf(q[3],q[4],h)
			"e":
				var k0:=((p-a)/b).length(); var k1:=((p-a)/(b*b)).length(); e=k0*(k0-1.0)/maxf(k1,1e-5)
			_:
				var w:Vector3=(p-a).abs()-b+Vector3.ONE*float(q[3])
				e=w.max(Vector3.ZERO).length()+minf(maxf(w.x,maxf(w.y,w.z)),0.0)-float(q[3])
		var k:float=q[5]
		if t==t.to_upper():
			var hh:=maxf(k-absf(-e-d),0.0)/maxf(k,1e-5); d=maxf(d,-e)+hh*hh*k*0.25
		elif d>1e8: d=e
		else:
			var hh:=maxf(k-absf(e-d),0.0)/maxf(k,1e-5); d=minf(d,e)-hh*hh*k*0.25
	return d
static func blob(pr:Array, cell:float, rough:=0.0, rf:=1.0)->ArrayMesh:
	var lo:=Vector3.ONE*1e9; var hi:=-lo
	for q in pr:
		if q[0]==q[0].to_upper(): continue
		if q[0]=="c":
			var r:=Vector3.ONE*maxf(q[3],q[4]); lo=lo.min(q[1]-r).min(q[2]-r); hi=hi.max(q[1]+r).max(q[2]+r)
		else: lo=lo.min(q[1]-q[2]); hi=hi.max(q[1]+q[2])
	lo-=Vector3.ONE*cell*3.0; hi+=Vector3.ONE*cell*3.0
	var nx:=int((hi.x-lo.x)/cell)+2; var ny:=int((hi.y-lo.y)/cell)+2; var nzz:=int((hi.z-lo.z)/cell)+2
	var g:=PackedFloat32Array(); g.resize(nx*ny*nzz)
	var i:=0
	for z in nzz:
		for y in ny:
			for x in nx:
				var p:=lo+Vector3(x,y,z)*cell; var d:=sdf(pr,p)
				if rough>0.0 and absf(d)<rough*3.0: d+=rough*nz(p.x,p.y,p.z,rf)
				g[i]=d; i+=1
	var v:=PackedVector3Array(); var ix:=PackedInt32Array(); var map:=PackedInt32Array(); map.resize(nx*ny*nzz); map.fill(-1)
	var o:=[0,1,nx,nx+1,nx*ny,nx*ny+1,nx*ny+nx,nx*ny+nx+1]
	var ed:=[[0,1],[2,3],[4,5],[6,7],[0,2],[1,3],[4,6],[5,7],[0,4],[1,5],[2,6],[3,7]]
	for z in nzz-1:
		for y in ny-1:
			for x in nx-1:
				var b:=x+y*nx+z*nx*ny; var m:=0
				for k in 8: if g[b+o[k]]<0.0: m|=1<<k
				if m==0 or m==255: continue
				var s:=Vector3.ZERO; var c:=0
				for e in ed:
					var da:=g[b+o[e[0]]]; var db:=g[b+o[e[1]]]
					if (da<0.0)==(db<0.0): continue
					var t:=da/(da-db)
					var pa:=Vector3(e[0]&1,(e[0]>>1)&1,e[0]>>2); var pb:=Vector3(e[1]&1,(e[1]>>1)&1,e[1]>>2)
					s+=pa.lerp(pb,t); c+=1
				map[b]=v.size(); v.append(lo+(Vector3(x,y,z)+s/c)*cell)
	var X:=1; var Y:=nx; var Z:=nx*ny
	for z in range(1,nzz-1):
		for y in range(1,ny-1):
			for x in range(1,nx-1):
				var b:=x+y*nx+z*nx*ny; var ins:=g[b]<0.0
				for ax in 3:
					var st:int=[X,Y,Z][ax]; if (g[b+st]<0.0)==ins: continue
					var u:int=[Y,Z,X][ax]; var w:int=[Z,X,Y][ax]
					var a0:=map[b]; var a1:=map[b-u]; var a2:=map[b-u-w]; var a3:=map[b-w]
					if a0<0 or a1<0 or a2<0 or a3<0: continue
					if ins: ix.append_array([a0,a2,a1,a0,a3,a2])
					else: ix.append_array([a0,a1,a2,a0,a2,a3])
	return fin(v,ix)
static func ground(size:float,res:int,h:Callable,c:=Vector2.ZERO)->ArrayMesh:
	var v:=PackedVector3Array(); var ix:=PackedInt32Array()
	for j in res+1:
		for i in res+1:
			# denser towards the centre
			var a:=float(i)/res*2-1; var b:=float(j)/res*2-1
			a=a*lerpf(0.25,1.0,a*a); b=b*lerpf(0.25,1.0,b*b)
			var x:=c.x+a*size*0.5; var z:=c.y+b*size*0.5; v.append(Vector3(x,h.call(x,z),z))
	for j in res:
		for i in res:
			var a:=j*(res+1)+i; ix.append_array([a,a+1,a+res+1,a+1,a+res+2,a+res+1])
	return fin(v,ix)
static func blade(h:float,w:float,bend:float)->ArrayMesh:
	var v:=PackedVector3Array(); var n:=PackedVector3Array(); var ix:=PackedInt32Array()
	for i in 5:
		var t:=i/4.0; var ww:=w*(1.0-t*t)*0.5
		v.append(Vector3(-ww,h*t,bend*t*t)); v.append(Vector3(ww,h*t,bend*t*t)); n.append(Vector3.UP); n.append(Vector3.UP)
	for i in 4: ix.append_array([i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2])
	var arr:=[]; arr.resize(Mesh.ARRAY_MAX); arr[0]=v; arr[1]=n; arr[Mesh.ARRAY_INDEX]=ix
	var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); return m
# leaf: broad curved strip
static func leaf(l:float,w:float,droop:float,cup:=0.15)->ArrayMesh:
	var v:=PackedVector3Array(); var ix:=PackedInt32Array()
	for i in 9:
		var t:=i/8.0; var ww:=w*sin(pow(t,0.7)*PI)*0.5+0.01
		var c:=Vector3(0,l*0.75*t-droop*t*t*l,l*t*0.8)
		v.append(c+Vector3(-ww,ww*cup*2,0)); v.append(c); v.append(c+Vector3(ww,ww*cup*2,0))
	for i in 8:
		var a:=i*3; ix.append_array([a,a+3,a+1,a+1,a+3,a+4,a+1,a+4,a+2,a+2,a+4,a+5])
	return fin(v,ix)
