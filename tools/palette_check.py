#!/usr/bin/env python3
"""星系主色 vs 准入/光环语义色的 CIEDE2000 距离检查（与 Core/Design/Palette.swift 同一套色值）。
通过条件：每个星系色与任一语义色 ΔE00 ≥ 15；星系两两 ΔE00 ≥ 10.5。不通过返回 1。"""
import math, itertools, re, os, sys
def srgb2lab(h):
    h=h.lstrip('#'); r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c: c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
    r,g,b=f(r),f(g),f(b)
    X=(0.4124*r+0.3576*g+0.1805*b)/0.95047; Y=0.2126*r+0.7152*g+0.0722*b; Z=(0.0193*r+0.1192*g+0.9505*b)/1.08883
    t=lambda x: x**(1/3) if x>0.008856 else 7.787*x+16/116
    return 116*t(Y)-16, 500*(t(X)-t(Y)), 200*(t(Y)-t(Z))
def de2000(c1,c2):
    L1,a1,b1=srgb2lab(c1); L2,a2,b2=srgb2lab(c2)
    C1=math.hypot(a1,b1); C2=math.hypot(a2,b2); Cb=(C1+C2)/2
    G=0.5*(1-math.sqrt(Cb**7/(Cb**7+25**7)))
    a1p,a2p=(1+G)*a1,(1+G)*a2; C1p,C2p=math.hypot(a1p,b1),math.hypot(a2p,b2)
    h1p=math.degrees(math.atan2(b1,a1p))%360; h2p=math.degrees(math.atan2(b2,a2p))%360
    dLp=L2-L1; dCp=C2p-C1p
    dh=h2p-h1p
    if C1p*C2p==0: dh=0
    elif dh>180: dh-=360
    elif dh<-180: dh+=360
    dHp=2*math.sqrt(C1p*C2p)*math.sin(math.radians(dh/2))
    Lbp=(L1+L2)/2; Cbp=(C1p+C2p)/2
    if C1p*C2p==0: hbp=h1p+h2p
    elif abs(h1p-h2p)<=180: hbp=(h1p+h2p)/2
    elif h1p+h2p<360: hbp=(h1p+h2p+360)/2
    else: hbp=(h1p+h2p-360)/2
    T=1-0.17*math.cos(math.radians(hbp-30))+0.24*math.cos(math.radians(2*hbp))+0.32*math.cos(math.radians(3*hbp+6))-0.2*math.cos(math.radians(4*hbp-63))
    dth=30*math.exp(-((hbp-275)/25)**2); RC=2*math.sqrt(Cbp**7/(Cbp**7+25**7))
    SL=1+0.015*(Lbp-50)**2/math.sqrt(20+(Lbp-50)**2); SC=1+0.045*Cbp; SH=1+0.015*Cbp*T
    RT=-math.sin(math.radians(2*dth))*RC
    return math.sqrt((dLp/SL)**2+(dCp/SC)**2+(dHp/SH)**2+RT*(dCp/SC)*(dHp/SH))
SEM={'t1绿':'#34D399','t2黄绿':'#A3E635','t3黄':'#FACC15','t4橙':'#FB923C','t5红':'#F43F5E','ok':'#34D399','warn':'#FBBF24','bad':'#FB4F6B','unk灰':'#9AA3C7'}
def report(P,label):
    print('==',label)
    worst=[]
    for k,c in P.items():
        d=min((de2000(c,s),n) for n,s in SEM.items())
        print(f'{k:>2} {c}  min ΔE to semantic = {d[0]:5.1f} ({d[1]})')
    pw=min((de2000(P[a],P[b]),a,b) for a,b in itertools.combinations(P,2))
    print('min pairwise ΔE among galaxies', pw)

def palette_from_swift():
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "DataCosmos", "Core", "Design", "Palette.swift")
    s = open(p, encoding="utf-8").read()
    rows = re.findall(r'GalaxyColor\(no: (\d+), hex: RGBHex\(0x([0-9A-Fa-f]{6})\), nameKey: "([^"]+)", v1Hex: RGBHex\(0x([0-9A-Fa-f]{6})\)', s)
    return {int(n): ("#" + h.upper(), name, "#" + v1.upper()) for n, h, name, v1 in rows}

if __name__ == "__main__":
    P = palette_from_swift()
    assert len(P) == 11, P
    ok = True
    print(f"{'#':>2} {'v1':8} {'v2':8} 色名      min ΔE→语义")
    for k in sorted(P):
        hexv, name, v1 = P[k]
        d = min((de2000(hexv, s), n) for n, s in SEM.items())
        d1 = min(de2000(v1, s) for s in SEM.values())
        flag = "" if d[0] >= 15 else "  ✗"
        ok &= d[0] >= 15
        print(f"{k:>2} {v1} {hexv} {name:<6} {d[0]:5.1f}（v1 {d1:4.1f}）最近：{d[1]}{flag}")
    pw = min((de2000(P[a][0], P[b][0]), a, b) for a, b in itertools.combinations(P, 2))
    print(f"星系两两最小 ΔE00 = {pw[0]:.1f}（{pw[1]} vs {pw[2]}）")
    ok &= pw[0] >= 10.5
    print("PASS" if ok else "FAIL")
    sys.exit(0 if ok else 1)
