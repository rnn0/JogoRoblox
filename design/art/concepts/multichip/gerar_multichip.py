import json, math
def q(p0,c,p1,n):
    return [((1-t)**2*p0[0]+2*(1-t)*t*c[0]+t*t*p1[0], (1-t)**2*p0[1]+2*(1-t)*t*c[1]+t*t*p1[1]) for t in [i/n for i in range(n)]]
def shape(top,ctrl_off,tipr):
    # symmetric 4-point curved diamond centered 0, tip radius tipr, control point pulls toward center
    pts=[]
    tips=[(0,-tipr),(tipr,0),(0,tipr),(-tipr,0)]
    for i in range(4):
        a=tips[i]; b=tips[(i+1)%4]
        mid=((a[0]+b[0])/2,(a[1]+b[1])/2)
        c=(mid[0]*ctrl_off, mid[1]*ctrl_off)
        pts+=q(a,c,b,16)
    return pts
# from the SVG: outer tip 92, ctrl at (35,-38)=> mid (46,-46) factor ~0.79; mid tip 70 ctrl (27,-27) of mid(35,-35)=0.77; star tip 44 ctrl (10,-10) of (22,-22)=0.45
layers=[
 ("corpo", shape(0,0.80,92), 0.0, 10.0, (0.05,0.055,0.065), (0.02,0.022,0.028), 0.0),
 ("anel",  shape(0,0.77,70), 10.0, 16.0, (0.133,0.89,0.816), (0.05,0.5,0.46), 0.0),
 ("estrela", shape(0,0.45,46), 16.0, 24.0, (0.35,0.97,0.9), (0.08,0.6,0.55), 0.18),
]
tris=[]  # (p1,p2,p3,normal,color,emit)
def add(a,b,c,col,emit):
    ux,uy,uz=[b[i]-a[i] for i in range(3)]; vx,vy,vz=[c[i]-a[i] for i in range(3)]
    n=(uy*vz-uz*vy, uz*vx-ux*vz, ux*vy-uy*vx); l=math.sqrt(sum(x*x for x in n)) or 1
    tris.append((a,b,c,tuple(x/l for x in n),col,emit))
for name,pts,z0,z1,topc,sidec,emit in layers:
    n=len(pts)
    # y up = z ; shape in x/z plane. use (x, z, y) with height as Y
    for i in range(n):
        p=pts[i]; r=pts[(i+1)%n]
        # top fan (counterclockwise seen from +Y)
        add((0,z1,0),(r[0],z1,r[1]),(p[0],z1,p[1]),topc,emit)
        # side
        add((p[0],z0,p[1]),(p[0],z1,p[1]),(r[0],z1,r[1]),sidec,emit*0.6)
        add((p[0],z0,p[1]),(r[0],z1,r[1]),(r[0],z0,r[1]),sidec,emit*0.6)
        if name=="corpo":
            add((0,z0,0),(p[0],z0,p[1]),(r[0],z0,r[1]),sidec,0)
# fix normal orientation: sides should point outward, tops up, bottom down
fixed=[]
for a,b,c,nrm,col,emit in tris:
    cx=(a[0]+b[0]+c[0])/3; cy=(a[1]+b[1]+c[1])/3; cz=(a[2]+b[2]+c[2])/3
    if abs(nrm[1])>0.9:
        want = 1 if cy>0.01 and not (cy<0.5) else -1
        if cy<0.01: want=-1
        else: want=1
        ok = nrm[1]*want>0
    else:
        ok = nrm[0]*cx+nrm[2]*cz>0
    if not ok:
        b,c=c,b; nrm=tuple(-x for x in nrm)
    fixed.append((a,b,c,nrm,col,emit))
arr=[]
for a,b,c,nrm,col,emit in fixed:
    for v in (a,b,c):
        arr+= [round(v[0]/92,4), round((v[1]-12)/92,4), round(v[2]/92,4), round(nrm[0],3),round(nrm[1],3),round(nrm[2],3), col[0],col[1],col[2], emit]
json.dump(arr,open('mesh.json','w'))
print(len(fixed),"tris")
# OBJ for Roblox: scale to studs: 2 studs wide
with open('MultiChip.obj','w') as f, open('MultiChip.mtl','w') as m:
    m.write("newmtl Corpo\nKd 0.05 0.055 0.065\nKs 0.5 0.5 0.5\nNs 60\n\nnewmtl Anel\nKd 0.133 0.89 0.816\n\nnewmtl Estrela\nKd 0.55 1.0 0.95\nKe 0.13 0.89 0.82\n")
    f.write("# MultiChip - Despertar Multiverso\nmtllib MultiChip.mtl\n")
    vi=1
    mats={"corpo":"Corpo","anel":"Anel","estrela":"Estrela"}
    # regroup by color
    for a,b,c,nrm,col,emit in fixed:
        pass
    groups={}
    for t in fixed:
        key=t[4]
        groups.setdefault(key,[]).append(t)
    names={layers[0][4]:"Corpo",layers[0][5]:"Corpo",layers[1][4]:"Anel",layers[1][5]:"Anel",layers[2][4]:"Estrela",layers[2][5]:"Estrela"}
    for key,ts in groups.items():
        f.write(f"usemtl {names[key]}\n")
        for a,b,c,nrm,col,emit in ts:
            for v in (a,b,c):
                f.write(f"v {v[0]/46:.4f} {v[1]/46:.4f} {v[2]/46:.4f}\n")
            f.write(f"f {vi} {vi+1} {vi+2}\n"); vi+=3
print("obj ok")
