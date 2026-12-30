# Paints the skins of the gothic wings (owner-only outfit set; scripts/sara/tall/thorn_wings.gd has the same numbers as GEO:
# change both). R the veins, G their soft glow, B the lace along the rim, A the outline as a distance (0.5 = the edge).
#   python tools/paint_wing_skin.py main|low       -> assets/textures/wing_thorn.png, wing_thorn_low.png   (needs numpy, scipy, Pillow)
import sys,math,os,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
GEO={
 "main": {"S":[0,0,0],"E":[0.375,0.262,-0.095],"W":[0.72,0.62,-0.085],
  "F":[[[0.29,0.25,0.0],[0.585,0.43,-0.04]],[[0.385,0.025,-0.01],[0.79,-0.075,-0.06]],[[0.3,-0.28,-0.01],[0.605,-0.6,-0.06]],[[0.105,-0.48,-0.01],[0.165,-1.0,-0.05]]],
  "sag":[0.24,0.22,0.24,-0.12],"dom":[-0.1,-0.62,1.8],"scale":0.98,
  "hearts":[[0,0.5,0.5,0.052],[0,0.84,0.52,0.036],[1,0.46,0.45,0.05],[1,0.8,0.42,0.056],[2,0.47,0.52,0.056],[2,0.8,0.5,0.046],[3,0.4,0.36,0.046],[3,0.66,0.6,0.052]]},
 "low": {"S":[0,0,0],"E":[0.21,0.03,-0.03],"W":[0.35,0.23,-0.02],
  "F":[[[0.36,-0.13,0.0],[0.56,-0.66,-0.03]],[[0.22,-0.25,-0.005],[0.33,-0.68,-0.03]],[[0.08,-0.29,-0.005],[0.1,-0.64,-0.03]],[[-0.05,-0.25,-0.005],[-0.11,-0.49,-0.02]]],
  "sag":[0.2,0.18,0.17,-0.02],"dom":[-0.12,-0.62,1.12],"scale":0.98,
  "hearts":[]}
}
which=sys.argv[1]; geo=GEO[which]; low=which=='low'
rng=np.random.default_rng(37 if low else 11)
V=lambda p:np.array(p,float)
S,E,W=V(geo['S']),V(geo['E']),V(geo['W'])
def spline(P,n):
    P=[V(p) for p in P]; o=[]
    for s in range(n+1):
        f=s/n*(len(P)-1); i=min(int(f),len(P)-2); t=f-i
        a,b,c,d=P[max(i-1,0)],P[i],P[i+1],P[min(i+2,len(P)-1)]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o)
ribs=[spline([W,W+V(f[0]),W+V(f[1])],14) for f in geo['F']]+[spline([W,E,S],14)]
def along(r,u):
    f=np.clip(u,0,1)*14; i=np.minimum(f.astype(int),13); k=(f-i)[...,None]; return r[i]*(1-k)+r[i+1]*k
def mem(pi,u,v):
    u=np.asarray(u,float); v=np.asarray(v,float)
    a,b=along(ribs[pi],u),along(ribs[pi+1],u); p=a*(1-v[...,None])+b*v[...,None]
    bow=np.sin(np.pi*v); k=(geo['sag'][pi]*bow*np.clip(u,0,1)**3)[...,None]
    return (p*(1-k)+ribs[pi][0]*k)[...,:2]
LEN=[float(np.linalg.norm(mem(pi,.98,.5)-mem(pi,0.,.5))) for pi in range(4)]
# --- where the skin ends: pi, v -> u
tears=[sorted([(rng.uniform(.08,.92),rng.uniform(.05,.16 if low else .1),rng.uniform(.012,.03)) for _ in range(5 if low else 3)]) for _ in range(4)]
def edge(pi,v):
    v=np.asarray(v,float); w=np.interp(v,np.linspace(0,1,40),rng_w[pi])
    n=3 if not low else 4
    e=.985-.06*np.sqrt(np.abs(np.sin(np.pi*(v*n+.12*np.sin(v*9+pi)))))-.014*np.abs(np.sin(np.pi*v*n*4.3+pi))**.6-.02*w
    for c,d,s in tears[pi]: e=e-d*np.clip(1-np.abs(v-c-.03*(1-np.clip(1-np.abs(v-c)/s,0,1)))/s,0,1)**1.4
    return e
rng_w=rng.random((4,40))
N=2048; x0,y0,D=geo['dom']
px=lambda p:np.stack([(p[...,0]-x0)/D*N,(1-(p[...,1]-y0)/D)*N],-1)
U=np.full((N,N),np.nan,np.float32); VV=U.copy(); PI=np.full((N,N),-1,np.int8)
for pi in range(4):
    M=1500; u,v=np.meshgrid(np.linspace(0,1.0,M),np.linspace(0,1,M),indexing='ij'); q=px(mem(pi,u,v)).astype(int)
    q=np.clip(q,0,N-1); U[q[...,1],q[...,0]]=u; VV[q[...,1],q[...,0]]=v; PI[q[...,1],q[...,0]]=pi
bad=PI<0; ds,ix=nd.distance_transform_edt(bad,return_indices=True)
near=ds<5; U=np.where(near,U[tuple(ix)],1.2); VV=np.where(near,VV[tuple(ix)],.5); PI=np.where(near,PI[tuple(ix)],0)
sd=np.zeros((N,N),np.float32); L=np.zeros((N,N),np.float32)
for pi in range(4):
    m=PI==pi; sd[m]=((edge(pi,VV[m])-U[m])*LEN[pi]); L[m]=LEN[pi]
# holes near the edge: drops, long the way the skin runs
holes=[]
for pi in range(4):
    for _ in range(9 if low else 4):
        v=rng.uniform(.12,.88); e=float(edge(pi,np.array([v]))[0]); u=e-rng.uniform(.05,.2 if low else .13); ln=rng.uniform(.014,.034)*(1 if low else .8)
        c=mem(pi,np.array([u]),np.array([v]))[0]; t=mem(pi,np.array([u+.02]),np.array([v]))[0]-c; t/=np.linalg.norm(t); holes.append((c,t,ln,ln*rng.uniform(.28,.42)))
yy,xx=np.mgrid[0:N,0:N]; X=xx/N*D+x0; Y=(1-yy/N)*D+y0
for c,t,a,b in holes:
    s=np.s_[max(int((1-(c[1]+.06-y0)/D)*N),0):int((1-(c[1]-.06-y0)/D)*N),max(int((c[0]-.06-x0)/D*N),0):int((c[0]+.06-x0)/D*N)]
    dx=X[s]-c[0]; dy=Y[s]-c[1]; al=dx*t[0]+dy*t[1]; ac=-dx*t[1]+dy*t[0]; w=b*np.clip(1.05-.75*(1-(al/a+1)/2),.1,1)
    d=(np.sqrt((al/a)**2+(ac/w)**2)-1)*b; sd[s]=np.minimum(sd[s],d)
# --- drawing, twice as fine
K=2; Q=N*K; imV=Image.new('L',(Q,Q),0); imB=Image.new('L',(Q,Q),0); dV=ImageDraw.Draw(imV); dB=ImageDraw.Draw(imB)
def P(p): q=px(np.asarray(p,float))*K; return q
mm=Q/D   # pixels a unit
def stroke(d,pts,w0,w1,v0=255,v1=255):
    q=P(pts); n=len(q)
    for i in range(n-1):
        t=i/max(n-1,1); w=max((w0+(w1-w0)*t)*mm,1.2); v=int(v0+(v1-v0)*t)
        d.line([tuple(q[i]),tuple(q[i+1])],fill=v,width=int(round(w)))
        if w>2.5: r=w/2; d.ellipse([q[i+1][0]-r,q[i+1][1]-r,q[i+1][0]+r,q[i+1][1]+r],fill=v)
def at(p):
    q=px(np.asarray(p,float)); i,j=int(q[1]),int(q[0])
    if not(0<=i<N and 0<=j<N): return -1,2,.5,-1
    return PI[i,j],U[i,j],VV[i,j],sd[i,j]
def field(p,pi,u,v):
    a=mem(pi,np.array([max(u-.02,0)]),np.array([v]))[0]; b=mem(pi,np.array([u+.02]),np.array([v]))[0]; d=b-a; return math.atan2(d[1],d[0])
DEC=.9915
def grow(p,ang,w,pi,depth,life,bend=0.):
    pts=[p]; vals=[]; step=.005 if low else .006; n=0; since=0
    while w>.00085 and n<life:
        pid,u,v,s=at(p)
        m_=.05 if u>.3 else .0
        if s<.022 or (pid!=pi and u>.12) or (pid==pi and not(m_<=v<=1-m_)): break
        f=field(p,pi,u,v); da=(f-ang+math.pi)%(2*math.pi)-math.pi
        ang+=da*(.05 if u>.3 else .16)+rng.normal(0,.17 if u>.25 else .09)+bend; bend*=.93
        p=p+step*np.array([math.cos(ang),math.sin(ang)]); pts.append(p); n+=1; since+=1
        w*=DEC-.003*depth
        if depth<4 and since>rng.integers(5,16) and rng.random()<.42:
            sgn=rng.choice([-1,1]); grow(p,ang+sgn*rng.uniform(.45,.95),w*rng.uniform(.5,.75),pi,depth+1,int(life*.6),-sgn*.05); ang-=sgn*.16; since=0
    if len(pts)>2:
        u=at(pts[0])[1]; b=int(255*(1 if depth==0 else .92-.13*depth)); stroke(dV,np.array(pts),wmax(w,pts,depth),w,b,int(b*.62))
def wmax(w,pts,depth): return w/((DEC-.003*depth)**(len(pts)-1))
for pi in range(4):
    vs=([.16,.36,.55,.74,.9] if pi<3 else [.08,.24,.4,.56,.72,.88]) if not low else [.25,.5,.75]
    for v in vs:
        v+=rng.normal(0,.02); u=.09; p=mem(pi,np.array([u]),np.array([v]))[0]; grow(p,field(p,pi,u,v),(.0072 if not low else .0055)*rng.uniform(.75,1.1),pi,0,240)
# ornament: a heart of two scrolls under a pointed arch, by the wrist
def spiral(c,r,a0,turns,hand,n=40,grow_=.12):
    t=np.linspace(0,1,n); a=a0+hand*turns*2*np.pi*t; rr=r*(1-t*(1-grow_)); return np.stack([c[0]+rr*np.cos(a),c[1]+rr*np.sin(a)],-1)
def frame(pi,u,v):
    c=mem(pi,np.array([u]),np.array([v]))[0]; f=mem(pi,np.array([u+.02]),np.array([v]))[0]-c; f/=np.linalg.norm(f); return c,f,np.array([-f[1],f[0]])
def motif(d,pi,u,v,s,val,w):
    c,f,g=frame(pi,u,v); T=lambda a:c+np.outer(a[:,0]*s,g)+np.outer(a[:,1]*s,f)
    t=np.linspace(0,1,40)
    for h in (-1,1):
        # the heart's half: from its point (far end) round the lobe and into a curl
        c1=np.array([[0,1.05],[h*.55,.45],[h*.75,-.05],[h*.45,-.42],[h*.1,-.2],[h*.22,.05],[h*.36,-.05]]); stroke(d,T(spline(np.c_[c1,np.zeros(7)],44)[:,:2]),w*1.2,w*.5,val,val)
        c2=np.array([[0,-1.5],[h*.5,-.95],[h*1.0,-.3],[h*1.05,.45],[h*.72,1.0],[h*.86,1.3],[h*1.08,1.12]]); stroke(d,T(spline(np.c_[c2,np.zeros(7)],44)[:,:2]),w,w*.45,int(val*.85),int(val*.7))
        c3=np.array([[0,1.05],[h*.2,1.5],[h*.52,1.62],[h*.5,1.36]]); stroke(d,T(spline(np.c_[c3,np.zeros(4)],24)[:,:2]),w*.8,w*.4,val,int(val*.7))
if not low:
    motif(dV,3,.3,.42,.062,250,.0052); motif(dV,2,.36,.52,.044,230,.004); motif(dV,1,.36,.5,.042,230,.004); motif(dV,0,.36,.5,.04,225,.004)
else:
    for pi in range(3): motif(dV,pi,.52,.5,.04 if pi<2 else .034,235,.0036); motif(dB,pi,.3,.5,.026,170,.0026)
# lace along the edge: a thorny vine with curls, frost reaching in from it
def edge_pt(pi,v,inset): return mem(pi,edge(pi,np.array([v]))-inset/LEN[pi],np.array([v]))[0]
for pi in range(4):
    M=260; v=np.linspace(.03,.97,M); sm=nd.gaussian_filter1d(edge(pi,v),7)
    for ins,w,val in ((.011,.0019,205),(.019,.0011,150)):
        stroke(dB,mem(pi,edge(pi,v)-ins/LEN[pi],v),w,w,val,val)
    base=mem(pi,sm-(.05+.011*np.sin(v*np.pi*(9 if not low else 6)+pi))/LEN[pi],v); stroke(dB,base,.0036,.0036,235,235)
    seg=np.r_[0,np.cumsum(np.linalg.norm(np.diff(base,axis=0),axis=1))]; tot=seg[-1]; s=.02; h=1
    while s<tot-.02:
        i=int(np.searchsorted(seg,s)); i=min(max(i,2),M-3); p=base[i]; t=base[i+2]-base[i-2]; t/=np.linalg.norm(t); n=np.array([-t[1],t[0]])
        inw=mem(pi,np.array([.3]),np.array([v[i]]))[0]-p; n=n if n@inw>0 else -n
        kind=rng.random()
        if kind<.5:      # a curl
            r=rng.uniform(.011,.02)*(1 if h>0 else .72); sd_=n*h; c=p+sd_*r; a0=math.atan2(-sd_[1],-sd_[0]); hand=1 if (t[0]*sd_[1]-t[1]*sd_[0])>0 else -1
            stroke(dB,spiral(c,r,a0,1.35,hand),.0028,.0012,235,185)
        elif kind<.78:   # thorns, a leaf
            for k in (-1,1):
                tip=p+n*k*rng.uniform(.009,.016)+t*.007; q=P(np.array([p-t*.003,p+t*.003,tip])); dB.polygon([tuple(z) for z in q],fill=230)
        if h>0 and rng.random()<.75:   # frost, reaching in
            a=math.atan2(n[1],n[0])+rng.normal(0,.4); L0=rng.uniform(.05,.13)*(1 if not low else .7); q=[p]; z=p
            for k in range(int(L0/.006)):
                a+=rng.normal(0,.2); z=z+.006*np.array([math.cos(a),math.sin(a)]); q.append(z)
                if k%4==2:
                    b=a+rng.choice([-1,1])*rng.uniform(.6,1.1); stroke(dB,np.array([z,z+.012*np.array([math.cos(b),math.sin(b)]),z+.02*np.array([math.cos(b+.3),math.sin(b+.3)])]),.0013,.0007,150,60)
            stroke(dB,np.array(q),.0021,.0008,200,60)
        s+=rng.uniform(.011,.021); h=-h
    if low:   # pointed arches from finger to finger
        for uu,val in ((.26,120),(.4,150),(.62,170)):
            for off in (0,.03):
                t=np.linspace(0,1,40); hv=np.where(t<.5,2*t,2-2*t); stroke(dB,mem(pi,uu+off+.0*t+.13*(1-np.sqrt(np.clip(1-(1-hv)**2,0,1)))-.06,.03+.94*t),.0022,.0022,val,val)
V_=np.asarray(imV.resize((N,N),Image.LANCZOS),np.float32)/255; B_=np.asarray(imB.resize((N,N),Image.LANCZOS),np.float32)/255
s1=.006/D*N; g=.55*nd.gaussian_filter(V_,s1)*2.0+.6*nd.gaussian_filter(V_,s1*3)*2.6+.35*nd.gaussian_filter(V_,s1*8)*3.; g=np.clip(g,0,1)
A=np.clip(.5+sd/.04,0,1)
im=np.stack([np.clip(V_,0,1),g,np.clip(B_,0,1),A],-1)
if low: im=im.reshape(N//2,2,N//2,2,4).mean((1,3))      # (half as fine: it is small, and behind)
out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','textures','wing_thorn'+('_low' if low else '')+'.png')
Image.fromarray((im*255+.5).astype(np.uint8),'RGBA').save(out,optimize=True)
print(which,'ok',round(float(A.mean()),3))
