// ---- the island scene: sea, sand, palms, hut, campfire, boat, lighthouse, starfish, shells, clouds ----
uniform float uN;      // learned words; unlocks the scene items
uniform float uNight;  // 0 day, 1 night
uniform vec3 uCam;     // camera position, looking toward -z
uniform float uV;      // vertical tan span of the frame
uniform float uShift;  // vertical lens shift, in tan units
uniform vec2 uOff;     // window renders: this tile's offset in the full frame (pixels, from the bottom left)
uniform vec2 uFull;    // window renders: the full frame's size; 0 for a normal render

const float M_SAND=10.,M_TRUNK=11.,M_LEAF=12.,M_COCO=13.,M_ROCK=14.,M_WOOD=15.,M_ROOF=16.,M_HULL=17.,M_SAIL=18.,
            M_MAST=19.,M_LH=20.,M_LHRED=21.,M_GLASS=22.,M_STAR=23.,M_SHELL=24.,M_FLAG=25.,M_BUSH=26.,M_LOG=27.,
            M_FLAME=28.,M_STONE=29.,M_CONCH=30.;
const vec3 IC=vec3(0.0,-0.62,0.0);
const vec3 IR=vec3(6.2,1.0,3.3);
const vec2 SHORE=vec2(4.864,2.589);
const float S_OT=1.22;
const vec3 P_BOAT=vec3(3.30,0.0,2.90);
const vec3 P_LH=vec3(-7.1,0.0,-6.2);
const float S_LH=0.80;
float groundY(vec2 xz){return IC.y+IR.y*sqrt(max(0.0,1.0-dot2(xz/IR.xz)));}
vec3 onSand(float x,float z){return vec3(x,groundY(vec2(x,z))-0.012,z);}
vec3 hexs(int h){return vec3((h>>16)&255,(h>>8)&255,h&255)/255.0;}   // display-space colour

// placements, filled in by initScene()
vec3 gOT,gPA1,gPA2,gHUT,gFIRE,gSTAR,gSH1,gSH2,gBU1,gBU2,gBU3;
void initScene(){
  gOT=onSand(0.30,0.75)+vec3(0.0,0.012,0.0);
  gPA1=onSand(-1.60,-0.50);
  gPA2=onSand(2.10,-0.75);
  gHUT=onSand(-3.10,-0.40);
  gFIRE=onSand(-1.35,1.62);
  gSTAR=onSand(1.55,1.78);
  gSH1=onSand(-2.85,1.35);
  gSH2=onSand(2.75,1.30);
  gBU1=onSand(-2.20,0.05);
  gBU2=onSand(2.80,-0.30);
  gBU3=onSand(-4.00,0.25);
}

float sdTri2(vec2 p,vec2 p0,vec2 p1,vec2 p2){
  vec2 e0=p1-p0,e1=p2-p1,e2=p0-p2;vec2 v0=p-p0,v1=p-p1,v2=p-p2;
  vec2 pq0=v0-e0*sat(dot(v0,e0)/dot(e0,e0));vec2 pq1=v1-e1*sat(dot(v1,e1)/dot(e1,e1));vec2 pq2=v2-e2*sat(dot(v2,e2)/dot(e2,e2));
  float s=sign(e0.x*e2.y-e0.y*e2.x);
  vec2 d=min(min(vec2(dot(pq0,pq0),s*(v0.x*e0.y-v0.y*e0.x)),vec2(dot(pq1,pq1),s*(v1.x*e1.y-v1.y*e1.x))),vec2(dot(pq2,pq2),s*(v2.x*e2.y-v2.y*e2.x)));
  return -sqrt(d.x)*sign(d.y);}
float sdStar5(vec2 p,float r,float rf){
  const vec2 k1=vec2(0.809016994375,-0.587785252292);const vec2 k2=vec2(-k1.x,k1.y);
  p.x=abs(p.x);p-=2.0*max(dot(k1,p),0.0)*k1;p-=2.0*max(dot(k2,p),0.0)*k2;p.x=abs(p.x);p.y-=r;
  vec2 ba=rf*vec2(-k1.y,k1.x)-vec2(0,1);float h=clamp(dot(p,ba)/dot(ba,ba),0.0,r);
  return length(p-ba*h)*sign(p.y*ba.x-p.x*ba.y);}
float extrude(float d2,float y,float h){vec2 w=vec2(d2,abs(y)-h);return min(max(w.x,w.y),0.0)+length(max(w,0.0));}

// ---- palm: curved ringed trunk, coconuts, eight drooping feathered fronds ----
vec2 sdPalm(vec3 p,float h,float lean,float seed){
  float fs=h/3.0;
  vec3 C=vec3(lean*0.40*h,h,0.0);
  float bb=length(p-vec3(C.x*0.6,h*0.62,0.0))-(h*0.62+2.1*fs+0.2);
  if(bb>0.3)return vec2(bb,0.0);
  vec2 bz=sdBezier(p,vec3(0.0),vec3(lean*0.16*h,0.55*h,0.0),C);
  float ring=0.5+0.5*sin(bz.y*h*12.0);
  float tr=bz.x-mix(0.185,0.105,bz.y)*(0.85+0.15*fs)*(1.0+0.07*ring);
  tr=smin(tr,sdEllipsoid(p-vec3(0.0,0.02,0.0),vec3(0.30,0.16,0.30)*fs),0.14);   // flared foot
  vec2 res=vec2(tr,M_TRUNK);
  vec3 cc=C+vec3(0.0,-0.15,0.0);
  float cr=0.112*fs;
  float co=min(min(length(p-cc-vec3(0.12,0.0,0.11)*fs)-cr,length(p-cc-vec3(-0.13,-0.02,0.07)*fs)-cr),length(p-cc-vec3(0.02,-0.05,-0.14)*fs)-cr);
  res=opU(res,vec2(co,M_COCO));
  vec3 q=p-C;
  if(length(q)<2.3*fs+0.3){
    float lf=1e9;
    for(int i=0;i<9;i++){
      float fi=float(i);
      float a=fi*0.6981+seed+0.20*sin(fi*3.1+seed);
      vec3 dir=vec3(cos(a),0.0,sin(a));
      float L=(1.72+0.28*sin(fi*2.3+seed*3.0))*fs;
      vec3 P1=dir*L*0.5+vec3(0.0,(0.42+0.14*cos(fi*1.3+seed))*fs,0.0);
      vec3 P2=dir*L+vec3(0.0,(-0.55-0.25*cos(fi*1.7+seed))*fs,0.0);
      vec2 fb=sdBezier(q,vec3(0.0),P1,P2);
      float t=fb.y;
      vec3 sp=(2.0*(1.0-t)*t)*P1+t*t*P2;
      vec3 tg=normalize(2.0*(1.0-t)*P1+2.0*t*(P2-P1));
      vec3 side=normalize(cross(tg,vec3(0.0,1.0,0.0)));
      vec3 nrm=cross(side,tg);
      vec3 o=q-sp;
      float s=dot(o,side),nn=dot(o,nrm),al=dot(o,tg);
      float ext=t>0.995?max(al,0.0):(t<0.005?max(-al,0.0):0.0);
      float w=0.36*fs*pow(sin(PI*clamp(t,0.0,1.0)),0.62);
      // leaflets: diagonal gaps that point toward the tip, kept off the midrib
      float u=(t*L-abs(s)*1.05)/fs*5.0;
      float gp=(abs(fract(u)-0.5)-(0.44-0.26*sat(abs(s)/max(w,1e-3))))*fs/5.0*1.6;
      gp=mix(-1.0,gp,smoothstep(0.03*fs,0.075*fs,abs(s)));
      nn+=abs(s)*1.25;
      float d2=max(abs(s)-w,-gp);
      lf=min(lf,length(vec3(max(d2,0.0),nn,ext))-0.017*fs);
    }
    res=opU(res,vec2(lf*0.62,M_LEAF));
  }
  return res;
}

vec2 sdBush(vec3 p,float r){
  float bb=length(p-vec3(0.0,r*0.4,0.0))-r*1.9;
  if(bb>0.2)return vec2(bb,0.0);
  float d=length(p-vec3(0.0,r*0.50,0.0))-r;
  d=smin(d,length(p-vec3(r*0.80,r*0.30,r*0.15))-r*0.70,r*0.35);
  d=smin(d,length(p-vec3(-r*0.78,r*0.28,r*0.10))-r*0.66,r*0.35);
  d=smin(d,length(p-vec3(r*0.15,r*0.25,r*0.62))-r*0.58,r*0.35);
  d=smin(d,length(p-vec3(-r*0.30,r*0.95,-r*0.10))-r*0.55,r*0.35);
  d+=0.035*r*sin(p.x*38.0/r*0.2)*sin(p.y*41.0/r*0.2)*sin(p.z*37.0/r*0.2);
  return vec2(d*0.9,M_BUSH);}

vec2 sdHut(vec3 p){
  float bb=length(p-vec3(0.0,0.8,0.0))-1.75;
  if(bb>0.3)return vec2(bb,0.0);
  vec2 res=vec2(sdRoundBox(p-vec3(0.0,0.42,0.0),vec3(0.56,0.42,0.46),0.04),M_WOOD);
  float roof=sdCappedCone(p-vec3(0.0,1.12,0.0),0.36,0.98,0.07);
  roof=smin(roof,length(p-vec3(0.0,1.49,0.0))-0.085,0.05);
  res=opU(res,vec2(roof,M_ROOF));
  res=opU(res,vec2(sdRoundBox(p-vec3(0.0,0.03,0.58),vec3(0.20,0.03,0.10),0.025),M_STONE));   // door step
  return res;}

vec2 sdFire(vec3 p){
  float bb=length(p-vec3(0.0,0.25,0.0))-0.75;
  if(bb>0.2)return vec2(bb,0.0);
  float a=atan(p.z,p.x);const float K=6.2831853/8.0;
  float sa=mod(a+K*0.5,K)-K*0.5;float r=length(p.xz);
  vec3 sq=vec3(r*cos(sa)-0.34,p.y-0.035,r*sin(sa));
  vec2 res=vec2(sdEllipsoid(sq,vec3(0.085,0.065,0.08)),M_STONE);    // ring of stones
  float lg=1e9;
  for(int i=0;i<3;i++){
    float fa=float(i)*2.0944+0.4;vec3 dl=vec3(cos(fa),0.0,sin(fa));
    lg=min(lg,sdCapsule(p,-dl*0.25+vec3(0.0,0.05+0.02*float(i),0.0),dl*0.25+vec3(0.0,0.07+0.03*float(i),0.0),0.045));
  }
  res=opU(res,vec2(lg,M_LOG));
  vec3 fp=p-vec3(0.0,0.10,0.0);
  float wob=0.015*sin(fp.y*22.0+fp.x*9.0);
  float fl=sdRoundCone(fp,vec3(wob,0.0,0.0),vec3(wob*0.5,0.40,0.0),0.125,0.012);
  fl=smin(fl,sdRoundCone(fp,vec3(0.085,-0.01,0.03),vec3(0.11,0.23,0.03),0.075,0.008),0.05);
  fl=smin(fl,sdRoundCone(fp,vec3(-0.08,-0.01,-0.02),vec3(-0.10,0.21,-0.02),0.07,0.008),0.05);
  res=opU(res,vec2(fl,M_FLAME));
  return res;}

vec2 sdBoat(vec3 p){
  float bb=length(p-vec3(0.0,0.8,0.0))-1.5;
  if(bb>0.3)return vec2(bb,0.0);
  vec3 h=p-vec3(0.0,0.10,0.0);
  h.x*=1.0+0.28*smoothstep(0.0,0.9,-h.x);           // finer bow toward -x
  float hull=sdEllipsoid(h,vec3(0.95,0.40,0.36));
  hull=smax(hull,h.y-0.13,0.03);
  vec2 res=vec2(hull,M_HULL);
  res=opU(res,vec2(sdCapsule(p,vec3(-0.10,0.18,0.0),vec3(-0.10,1.78,0.0),0.035),M_MAST));
  float sail=extrude(sdTri2(p.xy,vec2(-0.03,0.40),vec2(-0.03,1.70),vec2(0.80,0.44))+0.01,p.z-0.05*sin(clamp((p.x+0.03)/0.83,0.0,1.0)*PI),0.012);
  float jib=extrude(sdTri2(p.xy,vec2(-0.17,0.38),vec2(-0.17,1.52),vec2(-0.76,0.38))+0.01,p.z+0.02,0.012);
  res=opU(res,vec2(min(sail,jib)-0.006,M_SAIL));
  res=opU(res,vec2(sdRoundBox(p-vec3(0.03,1.80,0.0),vec3(0.12,0.06,0.01),0.006),M_FLAG));
  return res;}

vec2 sdLighthouse(vec3 p){
  float bb=length(p-vec3(0.0,1.6,0.0))-2.3;
  if(bb>0.3)return vec2(bb,0.0);
  float rk=sdEllipsoid(p-vec3(0.0,-0.10,0.0),vec3(1.05,0.50,0.85));
  rk=smin(rk,sdEllipsoid(p-vec3(0.62,-0.06,0.38),vec3(0.55,0.34,0.48)),0.15);
  rk=smin(rk,sdEllipsoid(p-vec3(-0.55,-0.08,0.42),vec3(0.42,0.26,0.40)),0.12);
  vec2 res=vec2(rk,M_ROCK);
  res=opU(res,vec2(sdCappedCone(p-vec3(0.0,1.35,0.0),1.10,0.40,0.27),M_LH));
  res=opU(res,vec2(sdCappedCylinder(p-vec3(0.0,2.49,0.0),0.05,0.40)-0.01,M_LHRED));
  res=opU(res,vec2(sdCappedCylinder(p-vec3(0.0,2.71,0.0),0.17,0.20),M_GLASS));
  float cap=sdCappedCone(p-vec3(0.0,3.02,0.0),0.15,0.30,0.03);
  cap=min(cap,length(p-vec3(0.0,3.21,0.0))-0.06);
  return opU(res,vec2(cap,M_LHRED));}

vec2 sdStarfish(vec3 p){
  if(length(p)>0.6)return vec2(length(p)-0.5,0.0);
  vec2 q=rot(0.5)*p.xz;
  float s=sdStar5(q,0.30,0.42);
  return vec2(extrude(s+0.03,p.y-0.03,0.015)-0.03,M_STAR);}
vec2 sdScallop(vec3 p,float a){
  if(length(p)>0.5)return vec2(length(p)-0.4,0.0);
  vec3 q=p;q.xz=rot(a)*q.xz;
  float an=atan(q.x,q.z+0.14);
  float d=sdEllipsoid(q,vec3(0.20,0.10,0.18));
  d-=0.008*smoothstep(0.0,0.06,q.y)*cos(an*18.0);
  d=smax(d,-q.y-0.004,0.02);
  d=min(d,sdRoundBox(q-vec3(0.0,0.02,-0.17),vec3(0.07,0.02,0.03),0.015));
  return vec2(d*0.9,M_SHELL);}
vec2 sdConch(vec3 p,float a){
  if(length(p)>0.5)return vec2(length(p)-0.4,0.0);
  vec3 q=p;q.xz=rot(a)*q.xz;q.xy=rot(1.45)*q.xy;
  float d=sdRoundCone(q,vec3(0.0,-0.10,0.0),vec3(0.0,0.20,0.0),0.10,0.012);
  d-=0.012*sin(q.y*50.0);
  return vec2(d*0.85,M_CONCH);}

vec2 sdRocks(vec3 p){
  float d=sdEllipsoid(p-vec3(-4.05,0.02,1.35),vec3(0.42,0.30,0.36));
  d=smin(d,sdEllipsoid(p-vec3(-3.65,0.0,1.55),vec3(0.26,0.18,0.24)),0.1);
  d=min(d,sdEllipsoid(p-vec3(4.45,0.03,-0.75),vec3(0.36,0.26,0.32)));
  d=smin(d,sdEllipsoid(p-vec3(4.12,0.0,-0.45),vec3(0.22,0.15,0.2)),0.1);
  return vec2(d,M_ROCK);}

vec2 mapScene(vec3 p){
  float isl=sdEllipsoid(p-IC,IR);
  isl-=0.012*sin(p.x*1.4+0.6)*sin(p.z*1.9+0.3);
  vec2 res=vec2(isl,M_SAND);
  res=opU(res,sdRocks(p));
  vec2 o=mapOtter((p-gOT)/S_OT);o.x*=S_OT;
  res=opU(res,o);
  res=opU(res,sdPalm(p-gPA1,3.0,-0.50,0.3));
  res=opU(res,sdBush(p-gBU1,0.30));
  res=opU(res,sdBush(p-gBU2,0.25));
  if(uN>=15.0){
    vec2 st=sdStarfish((p-gSTAR)/1.3);st.x*=1.3;res=opU(res,st);
    vec2 sc=sdScallop((p-gSH1)/1.35,0.6);sc.x*=1.35;res=opU(res,sc);
    vec2 cn=sdConch((p-gSH2)/1.35,-0.5);cn.x*=1.35;res=opU(res,cn);}
  if(uN>=30.0)res=opU(res,sdPalm(p-gPA2,2.7,0.45,1.7));
  if(uN>=60.0){vec3 hp=p-gHUT;hp.xz=rot(-0.35)*hp.xz;res=opU(res,sdHut(hp));res=opU(res,sdBush(p-gBU3,0.27));}
  if(uN>=90.0)res=opU(res,sdFire(p-gFIRE));
  if(uN>=120.0){vec3 bp=p-P_BOAT;bp.xz=rot(0.28)*bp.xz;bp/=0.82;vec2 b=sdBoat(bp);b.x*=0.82;res=opU(res,b);}
  if(uN>=150.0){vec2 l=sdLighthouse((p-P_LH)/S_LH);l.x*=S_LH;res=opU(res,l);}
  return res;
}

// ---- lighting ----
vec3 LDIR(){return normalize(mix(vec3(0.55,0.78,0.42),vec3(0.50,0.62,0.35),uNight));}
vec3 SUNV(){return normalize(vec3(0.40,0.072,-1.0));}

vec3 calcNormalS(vec3 p){const vec2 e=vec2(0.0012,-0.0012);
  return normalize(e.xyy*mapScene(p+e.xyy).x+e.yyx*mapScene(p+e.yyx).x+e.yxy*mapScene(p+e.yxy).x+e.xxx*mapScene(p+e.xxx).x);}
float shadowS(vec3 ro,vec3 rd){
  float res=1.0,t=0.07;
  for(int i=0;i<64;i++){vec2 hm=mapScene(ro+rd*t);float h=hm.x;
    if(hm.y>0.5)res=min(res,8.0*h/t);                 // bounding-volume distances are not near misses
    t+=clamp(h,0.025,0.4);if(res<0.003||t>9.0)break;}
  res=sat(res);return res*res*(3.0-2.0*res);}
float aoS(vec3 p,vec3 n){float occ=0.0,sca=1.0;
  for(int i=0;i<5;i++){float h=0.02+0.22*float(i)/4.0;float d=mapScene(p+h*n).x;occ+=(h-d)*sca;sca*=0.85;}
  return sat(1.0-1.8*occ);}

// display sRGB -> scene radiance, so that the tone mapper gives that colour back
vec3 invTone(vec3 s){
  vec3 y=pow(clamp(s,0.0,0.98),vec3(2.2));
  vec3 a=2.51-2.43*y,b=0.03-0.59*y,c=-0.14*y;
  return (-b+sqrt(b*b-4.0*a*c))/(2.0*a)/0.80;}

vec3 skyCol(vec3 rd){
  vec3 top=uNight>0.5?hexs(0x0a3c44):hexs(0x0b6f7a);
  vec3 hor=uNight>0.5?hexs(0x1d5f74):hexs(0xaee6e0);
  float y=max(rd.y,0.0);
  vec3 c=invTone(mix(hor,top,pow(sat(y/0.19),0.62)));
  vec3 sv=SUNV();float sd=dot(rd,sv);
  if(uNight<0.5){
    c+=hexc(0xfff2b0)*0.55*pow(sat(sd),70.0)+hexc(0xffe9a0)*0.10*pow(sat(sd),12.0);
    float disc=smoothstep(0.99930,0.99945,sd);
    c=mix(c,hexc(0xffd75a)*1.55,disc);
  }else{
    c+=hexc(0xbfd7ff)*0.16*pow(sat(sd),40.0);
    float disc=smoothstep(0.99945,0.99958,sd);
    vec3 mn=hexc(0xf3f0dc)*(0.90+0.10*vnoise(rd*700.0))*1.35;
    c=mix(c,mn,disc);
    vec2 g=rd.xy/max(-rd.z,0.2)*210.0;vec2 id=floor(g);vec2 f=fract(g)-0.5;
    float h=hash21(id);
    vec2 off=vec2(hash21(id+3.1),hash21(id+7.7))-0.5;
    float sz=mix(0.07,0.14,step(0.985,h));
    float st=smoothstep(sz,0.0,length(f-off*0.6))*step(0.94,h)*smoothstep(0.012,0.05,rd.y);
    c+=vec3(0.9,0.95,1.0)*st*(0.6+0.8*hash21(id+1.3))*(1.0-disc);
  }
  float az=atan(rd.x,-rd.z);
  float hill=max(max(0.022*exp(-pow((az+0.62)/0.07,2.0))+0.012*exp(-pow((az+0.52)/0.05,2.0)),0.016*exp(-pow((az-0.78)/0.09,2.0))),
                 0.0085*exp(-pow((az-0.18)/0.05,2.0))+0.005*exp(-pow((az-0.24)/0.03,2.0)));
  hill=max(hill,0.010*exp(-pow((az+1.02)/0.06,2.0)));
  if(rd.y<hill&&rd.y>-0.001)c=mix(c,uNight>0.5?hexc(0x174a58):hexc(0x86c7c3),0.85);
  return c;
}

float cloudD(vec3 p){
  float d=1e9;
  for(int i=0;i<12;i++){
    if(i==7)continue;                      // keep the sun clear
    float fi=float(i);
    vec3 c=vec3(-72.0+fi*13.0+9.0*(hash21(vec2(fi,4.0))-0.5),3.6+4.2*hash21(vec2(fi,2.0)),-46.0-26.0*hash21(vec2(fi,5.0)));
    float s=0.55+0.80*hash21(vec2(fi,9.0));
    vec3 q=(p-c)/s;
    float cd=sdEllipsoid(q,vec3(2.5,0.85,1.4));
    cd=smin(cd,length(q-vec3(-1.25,0.35,0.2))-0.95,0.6);
    cd=smin(cd,length(q-vec3(0.45,0.62,0.1))-1.18,0.6);
    cd=smin(cd,length(q-vec3(1.7,0.18,0.0))-0.8,0.6);
    d=min(d,cd*s);
  }
  return d;}

vec3 shadeObj(vec3 pos,vec3 n,vec3 rd,float m){
  vec3 L=LDIR();
  vec3 resp=vec3(24.0,0.08,0.0);
  vec3 alb;
  vec3 emi=vec3(0.0);
  if(m<9.5){alb=otterAlbedo((pos-gOT)/S_OT,n,m,resp);}
  else if(m==M_SAND){
    float shore=length(pos.xz/SHORE)-1.0;
    alb=mix(hexc(0xeccb90),hexc(0xd5ab6c),smoothstep(-0.10,0.0,shore));
    alb*=0.96+0.05*fbm(pos*3.0);
    resp=vec3(10.0,0.04,0.2);}
  else if(m==M_TRUNK){alb=hexc(0x9c6c3e)*(0.82+0.26*smoothstep(0.3,0.7,fract(pos.y*3.6+0.1*sin(pos.x*7.0))));resp=vec3(12.0,0.05,0.1);}
  else if(m==M_LEAF){alb=mix(hexc(0x2a8a43),hexc(0x6ccb5c),sat(0.5+0.6*n.y))*(0.9+0.15*fbm(pos*6.0))*(1.0-0.18*uNight);resp=vec3(30.0,0.16,0.45);}
  else if(m==M_COCO){alb=hexc(0x6e4a25);resp=vec3(30.0,0.2,0.0);}
  else if(m==M_ROCK){alb=hexc(0x929ca2)*(0.82+0.3*fbm(pos*4.0));resp=vec3(16.0,0.08,0.0);}
  else if(m==M_STONE){alb=hexc(0x9a9890)*(0.85+0.25*fbm(pos*9.0));resp=vec3(16.0,0.08,0.0);}
  else if(m==M_BUSH){
    alb=mix(hexc(0x27803e),hexc(0x4fae4e),sat(0.5+0.6*n.y))*(0.88+0.2*fbm(pos*8.0));
    float fl=step(0.80,vnoise(pos*26.0))*step(0.15,n.y);
    alb=mix(alb,mod(floor(pos.x*26.0+pos.z*17.0),2.0)<1.0?hexc(0xff9ab8):hexc(0xffe07a),fl);
    resp=vec3(20.0,0.08,0.4);}
  else if(m==M_WOOD){
    vec3 hp=pos-gHUT;hp.xz=rot(-0.35)*hp.xz;
    alb=hexc(0xb27a48)*(0.86+0.16*smoothstep(0.35,0.5,abs(fract(hp.x*7.0)-0.5)*2.0));
    if(hp.z>0.40&&abs(hp.x)<0.16&&hp.y<0.62)alb=hexc(0x5a3a22);
    if(hp.z>0.40&&abs(hp.x-0.36)<0.10&&abs(hp.y-0.50)<0.10){alb=hexc(0x2a4048);emi=hexc(0xffc46a)*3.0*uNight;}
    resp=vec3(14.0,0.05,0.0);}
  else if(m==M_ROOF){alb=hexc(0xdcae55)*(0.8+0.25*smoothstep(0.2,0.6,fract(pos.y*9.0)));resp=vec3(10.0,0.04,0.2);}
  else if(m==M_LOG){alb=hexc(0x7a4b2a)*(0.85+0.2*fbm(pos*20.0));resp=vec3(12.0,0.05,0.0);}
  else if(m==M_FLAME){
    float hy=sat((pos.y-gFIRE.y-0.06)/0.48);
    vec3 fc=mix(mix(hexc(0xfff6b0),hexc(0xffb03a),smoothstep(0.05,0.45,hy)),hexc(0xff5a24),smoothstep(0.5,0.95,hy));
    return fc*mix(2.4,3.6,uNight);}
  else if(m==M_HULL){vec3 bp=(pos-P_BOAT)/0.82;alb=bp.y>0.02&&bp.y<0.08?hexc(0xd64a2f):hexc(0xf7f4ee);if(bp.y>0.115)alb=hexc(0xb07a48);resp=vec3(40.0,0.3,0.0);}
  else if(m==M_SAIL){alb=hexc(0xfbf6ec);resp=vec3(12.0,0.05,0.5);}
  else if(m==M_MAST){alb=hexc(0x8a5c36);}
  else if(m==M_FLAG){alb=hexc(0xe0442a);}
  else if(m==M_LH){float b=step(0.5,fract((pos.y/S_LH-0.25)*1.35));alb=b>0.5?hexc(0xe0442a):hexc(0xf8f4ec);resp=vec3(30.0,0.15,0.0);}
  else if(m==M_LHRED){alb=hexc(0xc63a20);resp=vec3(40.0,0.25,0.0);}
  else if(m==M_GLASS){alb=mix(hexc(0x9fd6e0),hexc(0xffe08a),uNight);emi=hexc(0xffd66b)*6.0*uNight;resp=vec3(80.0,0.6,0.0);}
  else if(m==M_STAR){alb=hexc(0xf0844a)*(0.9+0.2*step(0.7,vnoise(pos*60.0)));resp=vec3(20.0,0.1,0.2);}
  else if(m==M_SHELL){alb=mix(hexc(0xf6b7a4),hexc(0xfde3d6),0.5+0.5*cos(atan(pos.x-gSH1.x,pos.z-gSH1.z+0.1)*18.0));resp=vec3(30.0,0.2,0.0);}
  else {vec3 q=pos-gSH2;alb=mix(hexc(0xf3e4c8),hexc(0xd59a68),step(0.6,fract(length(q.xz)*30.0)));resp=vec3(30.0,0.2,0.0);}

  float sh=shadowS(pos+n*0.02,L);
  float ao=aoS(pos,n);
  float ndl=dot(n,L);
  float dif=mix(sat(ndl),sat((ndl+0.38)/1.38),resp.z)*sh;
  vec3 hh=normalize(L-rd);
  float spe=pow(sat(dot(n,hh)),resp.x)*resp.y*sat(ndl)*sh*(resp.x+8.0)/40.0;
  float fre=pow(1.0-sat(dot(n,-rd)),3.0);
  vec3 keyC=mix(vec3(2.55,2.32,2.02),vec3(0.42,0.52,0.78),uNight);
  vec3 skyA=mix(vec3(0.50,0.66,0.86),vec3(0.10,0.17,0.28),uNight);
  vec3 grdA=mix(vec3(0.60,0.50,0.36),vec3(0.08,0.09,0.12),uNight);
  vec3 amb=mix(grdA,skyA,0.5+0.5*n.y);
  vec3 col=alb*(keyC*dif+amb*0.8*ao);
  col+=alb*mix(vec3(0.55,0.70,1.0),vec3(0.2,0.3,0.55),uNight)*fre*0.6*ao;
  col+=keyC*0.9*spe;
  if(m==M_EYE){vec3 r=reflect(rd,n);col+=vec3(5.0)*mix(1.0,0.5,uNight)*smoothstep(0.98,0.99,dot(r,normalize(vec3(0.42,0.62,0.66))));}
  if(uN>=60.0&&uNight>0.5){vec3 wp=gHUT+vec3(0.35,0.5,0.55);float dd=length(pos-wp);col+=alb*hexc(0xffb864)*1.2/(1.0+dd*dd*2.5)*sat(dot(n,normalize(wp-pos))+0.3);}
  if(uN>=90.0){
    vec3 fp=gFIRE+vec3(0.0,0.30,0.0);vec3 l=fp-pos;float d2=dot(l,l);
    col+=alb*hexc(0xff9a48)*mix(0.35,2.4,uNight)/(1.0+d2*1.5)*sat(dot(n,normalize(l))*0.85+0.15);
  }
  return col+emi;
}

vec3 seaCol(vec3 ro,vec3 rd,float t){
  vec3 p=ro+rd*t;
  vec3 L=LDIR();
  vec2 q=p.xz;
  float e=0.02;
  float h0=0.5*sin(q.x*2.1+q.y*0.8)+0.35*sin(q.x*-1.3+q.y*2.7+1.3)+0.25*vnoise(vec3(q*3.5,0.0));
  float hx=0.5*sin((q.x+e)*2.1+q.y*0.8)+0.35*sin((q.x+e)*-1.3+q.y*2.7+1.3)+0.25*vnoise(vec3((q+vec2(e,0))*3.5,0.0));
  float hz=0.5*sin(q.x*2.1+(q.y+e)*0.8)+0.35*sin(q.x*-1.3+(q.y+e)*2.7+1.3)+0.25*vnoise(vec3((q+vec2(0,e))*3.5,0.0));
  float amp=0.035*smoothstep(60.0,4.0,t);
  vec3 n=normalize(vec3(-(hx-h0)/e*amp,1.0,-(hz-h0)/e*amp));
  float shore=length(p.xz/SHORE)-1.0;
  vec3 deep=mix(hexc(0x0a7d89),hexc(0x05333b),uNight);
  vec3 far=mix(hexc(0x3cc2cb),hexc(0x0f6976),uNight);
  vec3 shallow=mix(hexc(0x7fe3d8),hexc(0x1d7f86),uNight);
  vec3 c=mix(deep,far,smoothstep(8.0,40.0,t));
  float sh=1.0-smoothstep(0.0,0.42,shore);
  if(uN>=150.0)sh=max(sh,1.0-smoothstep(0.0,0.9,length((p.xz-P_LH.xz)/vec2(1.0,0.8))-1.0));
  c=mix(c,shallow,sh*0.9);
  float fresnel=0.04+0.96*pow(1.0-sat(dot(n,-rd)),5.0);
  vec3 r=reflect(rd,n);
  c=mix(c,skyCol(r),fresnel*0.65);
  vec3 sv=SUNV();
  float gl=pow(sat(dot(r,sv)),mix(380.0,500.0,uNight));
  c+=mix(hexc(0xfff1c0)*3.0,hexc(0xdfe9ff)*1.6,uNight)*gl;
  c+=mix(0.25,0.06,uNight)*pow(sat(dot(r,L)),120.0);
  float fn=vnoise(vec3(p.xz*4.0,0.0));
  float foam=smoothstep(0.035,0.0,abs(shore-0.035-0.02*fn))+0.5*smoothstep(0.03,0.0,abs(shore-0.12-0.03*fn))*step(0.45,fn);
  c=mix(c,mix(vec3(1.0),vec3(0.55,0.68,0.75),uNight),sat(foam)*0.85);
  if(length(p.xz-vec2(-0.8,-1.5))<9.8){float s=shadowS(p+vec3(0.0,0.02,0.0),L);c*=mix(0.62,1.0,s);}
  return c;
}

float glowAt(vec3 ro,vec3 rd,vec3 lp,float k1,float k2,float a1,float a2){
  vec3 w=lp-ro;float tt=max(dot(w,rd),0.0);float dd=length(w-rd*tt);
  return a1*exp(-dd*k1)+a2*exp(-dd*k2);}

void main(){
  initScene();otterPose();
  vec2 RS=uFull.x>0.5?uFull:uRes,FC=gl_FragCoord.xy+uOff;
  vec4 acc=vec4(0.0);
  for(int j=0;j<uAA;j++)for(int i=0;i<uAA;i++){
    vec2 o=(vec2(float(i),float(j))+0.5)/float(uAA)-0.5;
    vec2 uv=(FC+o-0.5*RS)/RS.y;
    vec3 rd=normalize(vec3(uv.x*uV,uv.y*uV+uShift,-1.0));
    vec3 ro=uCam;
    vec3 col;
    float tSea=rd.y<0.0?-ro.y/rd.y:1e9;
    vec3 bmin=vec3(-8.2,-0.1,-7.0),bmax=vec3(5.4,3.9,4.0);
    vec3 i0=(bmin-ro)/rd,i1=(bmax-ro)/rd;vec3 tn=min(i0,i1),tf=max(i0,i1);
    float tN=max(max(tn.x,tn.y),max(tn.z,0.0)),tF=min(min(tf.x,tf.y),tf.z);
    float t=tN;bool hit=false;vec2 h=vec2(0.0);
    float tmax=min(min(tSea+0.05,60.0),tF);
    if(tN<tF){
      for(int k=0;k<280;k++){
        vec3 p=ro+rd*t;
        h=mapScene(p);
        if(h.x<0.001*t){hit=true;break;}
        t+=h.x*0.8;
        if(t>tmax)break;
      }
    }
    if(hit&&t<tSea+0.02){
      vec3 pos=ro+rd*t;vec3 n=calcNormalS(pos);
      if(h.y<9.5)mapOtter((pos-gOT)/S_OT);
      col=shadeObj(pos,n,rd,h.y);
    }else if(rd.y<0.0){
      col=seaCol(ro,rd,tSea);
    }else{
      col=skyCol(rd);
      float tc=40.0;bool ch=false;
      for(int k=0;k<80;k++){float d=cloudD(ro+rd*tc);if(d<0.02){ch=true;break;}tc+=d;if(tc>110.0)break;}
      if(ch){
        vec3 cp=ro+rd*tc;
        const vec2 ce=vec2(0.05,0.0);
        vec3 cn=normalize(vec3(cloudD(cp+ce.xyy)-cloudD(cp-ce.xyy),cloudD(cp+ce.yxy)-cloudD(cp-ce.yxy),cloudD(cp+ce.yyx)-cloudD(cp-ce.yyx)));
        float dl=sat(dot(cn,normalize(vec3(0.45,0.8,0.4)))*0.6+0.45);
        vec3 cc=uNight>0.5?mix(hexc(0x1c3f52),hexc(0x6a8aa2),dl):mix(hexc(0xa9d3df),vec3(1.0),dl);
        float edge=smoothstep(0.0,0.45,dot(cn,-rd));
        col=mix(col,cc,mix(0.80,1.0,edge));
      }
    }
    if(uNight>0.5){
      if(uN>=150.0)col+=hexc(0xffd27a)*glowAt(ro,rd,P_LH+vec3(0.0,2.71*S_LH,0.0),5.0,1.6,0.55,0.22);
      if(uN>=60.0)col+=hexc(0xffb864)*glowAt(ro,rd,gHUT+vec3(0.30,0.50,0.48),7.0,2.5,0.30,0.05);
      if(uN>=90.0)col+=hexc(0xff9a48)*glowAt(ro,rd,gFIRE+vec3(0.0,0.28,0.0),6.0,1.8,0.45,0.16);
    }else if(uN>=90.0){
      col+=hexc(0xffb050)*glowAt(ro,rd,gFIRE+vec3(0.0,0.26,0.0),9.0,3.0,0.10,0.02);
    }
    acc+=vec4(col,1.0);
  }
  vec3 col=acc.rgb/float(uAA*uAA);
  col=pow(aces(col*0.80),vec3(1.0/2.2));
  float v=FC.y/RS.y;              // the top edge melts into the app's header colour
  col=mix(col,uNight>0.5?hexs(0x0a3c44):hexs(0x0b6f7a),smoothstep(0.90,1.0,v));
  fragColor=vec4(col,1.0);
}
