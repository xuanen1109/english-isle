// ---- small 3D props for the page headers: open book, notebook + pencil, speech bubbles, trophy ----
uniform float uProp;   // 0 book, 1 notebook, 2 chat, 3 trophy
uniform vec3 uCam;
uniform vec3 uTgt;
uniform float uFov;
const vec3 LDIR=normalize(vec3(0.55,0.78,0.42));
const float P_PAGE=1.,P_COVER=2.,P_RIBBON=3.,P_NB=4.,P_LABEL=5.,P_RING=6.,P_PENCIL=7.,P_LEAD=8.,P_ERASER=9.,P_WOOD=10.,
            P_BUB1=11.,P_BUB2=12.,P_DOT=13.,P_GOLD=14.,P_BASE=15.,P_PLATE=16.;
vec2 opU(vec2 a,vec2 b){return a.x<b.x?a:b;}
float extrude(float d2,float y,float h){vec2 w=vec2(d2,abs(y)-h);return min(max(w.x,w.y),0.0)+length(max(w,0.0));}
float sdRoundRect(vec2 p,vec2 b,float r){vec2 q=abs(p)-b+r;return length(max(q,0.0))+min(max(q.x,q.y),0.0)-r;}

vec2 mapBook(vec3 p){
  p-=vec3(0.0,0.50,0.0);p.yz=rot(0.62)*p.yz;p.xy=rot(0.10)*p.xy;   // floating, tilted toward the viewer
  p.xz=rot(0.10)*p.xz;
  vec3 q=p;float sx=sign(q.x);q.x=abs(q.x);
  // each page block bends up from the spine
  float a=0.32;vec3 r=q-vec3(0.0,0.10,0.0);r.xy=rot(-a)*r.xy;
  r.y-=0.05*sin(clamp(r.x/0.78,0.0,1.0)*PI);              // soft page curl
  float pg=sdRoundBox(r-vec3(0.40,0.0,0.0),vec3(0.40,0.055,0.52),0.03);
  vec2 res=vec2(pg,P_PAGE);
  vec3 c=q-vec3(0.0,0.045,0.0);c.xy=rot(-a)*c.xy;
  float cv=sdRoundBox(c-vec3(0.43,-0.02,0.0),vec3(0.45,0.018,0.56),0.015);
  res=opU(res,vec2(cv,P_COVER));
  float sp=sdCappedCylinder((p-vec3(0.0,0.03,0.0)).xzy,0.56,0.05);
  res=opU(res,vec2(sp,P_COVER));
  // ribbon bookmark hanging over the front edge
  float rb=sdRoundBox(p-vec3(0.06,0.10,0.56),vec3(0.035,0.005,0.08),0.004);
  rb=min(rb,sdRoundBox(p-vec3(0.06,0.02,0.64),vec3(0.035,0.08,0.005),0.004));
  res=opU(res,vec2(rb,P_RIBBON));
  return res;}

vec2 mapNotebook(vec3 p){
  vec3 q=p-vec3(-0.08,0.0,-0.05);q.xz=rot(0.22)*q.xz;
  vec3 b=q-vec3(0.0,0.47,0.0);b.yz=rot(0.30)*b.yz;           // leaning back
  vec2 res=vec2(sdRoundBox(b,vec3(0.40,0.52,0.06),0.05),P_NB);
  // label on the cover
  res=opU(res,vec2(sdRoundBox(b-vec3(0.05,0.18,0.062),vec3(0.24,0.11,0.006),0.03),P_LABEL));
  // spiral rings along the left edge
  vec3 rr=b-vec3(-0.40,0.0,0.0);
  float ry=clamp(floor(rr.y/0.12+0.5),-3.0,3.0);rr.y-=ry*0.12;
  res=opU(res,vec2(sdTorus(rr,vec2(0.075,0.016)),P_RING));
  // pencil leaning on the notebook
  vec3 a=vec3(0.50,0.03,0.34),e=vec3(0.04,0.95,0.20);
  vec3 dir=normalize(e-a);float L=length(e-a);
  vec3 o=p-a;float t=dot(o,dir);vec3 rad=o-dir*t;
  vec3 up=normalize(cross(dir,vec3(0.0,0.0,1.0)));vec3 sd=cross(dir,up);
  vec2 cs=vec2(dot(rad,up),dot(rad,sd));
  vec2 hx=abs(cs);float hex=max(hx.x*0.866+hx.y*0.5,hx.y)-0.05;
  float body=max(hex,max(0.12-t,t-(L-0.05)));
  vec2 pr=vec2(body,P_PENCIL);
  float cone=max((length(cs)-0.052*t/0.12)*0.92,max(-t,t-0.12));
  pr=opU(pr,vec2(cone,t<0.04?P_LEAD:P_WOOD));
  float fe=max(length(cs)-0.054,abs(t-(L-0.025))-0.025);
  pr=opU(pr,vec2(fe,P_RING));
  float er=max(length(cs)-0.046,abs(t-(L+0.025))-0.025)-0.006;
  pr=opU(pr,vec2(er,P_ERASER));
  res=opU(res,pr);
  return res;}

float sdTri2Tail(vec2 p){
  // little tail at the lower left of a bubble
  vec2 a=vec2(-0.30,-0.18),b=vec2(-0.10,-0.22),c=vec2(-0.40,-0.44);
  vec2 e0=b-a,e1=c-b,e2=a-c;vec2 v0=p-a,v1=p-b,v2=p-c;
  vec2 pq0=v0-e0*sat(dot(v0,e0)/dot(e0,e0));vec2 pq1=v1-e1*sat(dot(v1,e1)/dot(e1,e1));vec2 pq2=v2-e2*sat(dot(v2,e2)/dot(e2,e2));
  float s=sign(e0.x*e2.y-e0.y*e2.x);
  vec2 d=min(min(vec2(dot(pq0,pq0),s*(v0.x*e0.y-v0.y*e0.x)),vec2(dot(pq1,pq1),s*(v1.x*e1.y-v1.y*e1.x))),vec2(dot(pq2,pq2),s*(v2.x*e2.y-v2.y*e2.x)));
  return -sqrt(d.x)*sign(d.y)-0.02;}

vec2 mapChat(vec3 p){
  // back bubble (teal), upper left
  vec3 b1=p-vec3(-0.20,0.66,-0.22);b1.xy=rot(0.06)*b1.xy;
  float d1=sdRoundRect(b1.xy,vec2(0.50,0.29),0.24);
  float t1=sdTri2Tail(b1.xy);
  d1=smin(d1,t1,0.04);
  vec2 res=vec2(extrude(d1,b1.z,0.09)-0.05,P_BUB1);
  // front bubble (cream), lower right
  vec3 b2=p-vec3(0.22,0.36,0.16);b2.xy=rot(-0.05)*b2.xy;
  float d2=sdRoundRect(b2.xy,vec2(0.46,0.25),0.22);
  d2=smin(d2,sdTri2Tail(vec2(-b2.x,b2.y)),0.04);
  res=opU(res,vec2(extrude(d2,b2.z,0.09)-0.05,P_BUB2));
  // three dots on the front bubble
  vec3 dq=b2-vec3(0.0,0.0,0.15);dq.x=abs(dq.x+0.0);
  float dd=min(length(dq-vec3(0.0,0.0,0.0))-0.058,length(dq-vec3(0.19,0.0,0.0))-0.058);
  res=opU(res,vec2(dd,P_DOT));
  return res;}

vec2 mapTrophy(vec3 p){
  // base
  vec2 res=vec2(sdRoundBox(p-vec3(0.0,0.09,0.0),vec3(0.34,0.09,0.26),0.035),P_BASE);
  res=opU(res,vec2(sdRoundBox(p-vec3(0.0,0.10,0.265),vec3(0.20,0.045,0.008),0.01),P_PLATE));
  // stem and knob
  float st=sdCappedCylinder(p-vec3(0.0,0.30,0.0),0.11,0.055);
  st=smin(st,sdCappedCylinder(p-vec3(0.0,0.19,0.0),0.02,0.16),0.05);
  st=smin(st,length(p-vec3(0.0,0.42,0.0))-0.085,0.05);
  // cup: a bowl, hollowed
  vec3 c=p-vec3(0.0,0.74,0.0);
  float cup=sdEllipsoid(c-vec3(0.0,0.02,0.0),vec3(0.36,0.36,0.36));
  cup=smax(cup,c.y-0.22,0.02);                       // flat rim
  float inner=sdEllipsoid(c-vec3(0.0,0.06,0.0),vec3(0.31,0.32,0.31));
  cup=smax(cup,-inner,0.015);
  cup=smin(cup,st,0.08);
  // handles
  vec3 hq=c;hq.x=abs(hq.x);hq-=vec3(0.36,0.02,0.0);
  float hd=sdTorus(hq.xzy,vec2(0.12,0.028));
  hd=max(hd,-(hq.x+0.02));
  cup=min(cup,hd);
  res=opU(res,vec2(cup,P_GOLD));
  return res;}

vec2 mapP(vec3 p){
  if(uProp<0.5)return mapBook(p);
  if(uProp<1.5)return mapNotebook(p);
  if(uProp<2.5)return mapChat(p);
  return mapTrophy(p);}

vec3 calcN(vec3 p){const vec2 e=vec2(0.0008,-0.0008);
  return normalize(e.xyy*mapP(p+e.xyy).x+e.yyx*mapP(p+e.yyx).x+e.yxy*mapP(p+e.yxy).x+e.xxx*mapP(p+e.xxx).x);}
float shadowP(vec3 ro,vec3 rd){float res=1.0,t=0.03;
  for(int i=0;i<64;i++){float h=mapP(ro+rd*t).x;res=min(res,7.0*h/t);t+=clamp(h,0.01,0.15);if(res<0.002||t>3.0)break;}
  res=sat(res);return res*res*(3.0-2.0*res);}
float aoP(vec3 p,vec3 n){float occ=0.0,sca=1.0;
  for(int i=0;i<5;i++){float h=0.01+0.12*float(i)/4.0;float d=min(mapP(p+h*n).x,p.y);occ+=(h-d)*sca;sca*=0.9;}
  return sat(1.0-2.2*occ);}

vec3 shadeP(vec3 pos,vec3 n,vec3 rd,float m){
  vec3 alb=vec3(0.8);float ks=0.06,sp=24.0;bool metal=false;
  if(m==P_PAGE){
    alb=hexc(0xfbf4e6);
    vec3 q=pos-vec3(0.0,0.50,0.0);q.yz=rot(0.62)*q.yz;q.xy=rot(0.10)*q.xy;q.xz=rot(0.10)*q.xz;
    float side=sign(q.x);q.x=abs(q.x);q.xy=rot(-0.32)*q.xy;
    float ln=step(0.55,fract(q.z*9.0+0.5))*step(0.12,q.x)*step(q.x,0.70)*step(abs(q.z),0.40)*step(0.13,q.y);
    alb=mix(alb,hexc(0xc9b8a0),ln*0.6);}
  else if(m==P_COVER){alb=hexc(0x0f8f99);}
  else if(m==P_RIBBON){alb=hexc(0xe0442a);}
  else if(m==P_NB){alb=hexc(0xf0684a);}
  else if(m==P_LABEL){alb=hexc(0xfbefd6);}
  else if(m==P_RING){alb=hexc(0xc9d2d6);ks=0.6;sp=60.0;metal=true;}
  else if(m==P_PENCIL){alb=hexc(0xffc83d);ks=0.2;sp=40.0;}
  else if(m==P_WOOD){alb=hexc(0xf0c890);}
  else if(m==P_LEAD){alb=hexc(0x3a3a40);}
  else if(m==P_ERASER){alb=hexc(0xff8fa3);}
  else if(m==P_BUB1){alb=hexc(0x3cc2cb);ks=0.12;sp=40.0;}
  else if(m==P_BUB2){alb=hexc(0xfffaf0);ks=0.12;sp=40.0;}
  else if(m==P_DOT){alb=hexc(0x0b6f7a);}
  else if(m==P_GOLD){alb=hexc(0xf5b93a);ks=1.0;sp=50.0;metal=true;}
  else if(m==P_BASE){alb=hexc(0x0f8f99);ks=0.15;sp=30.0;}
  else if(m==P_PLATE){alb=hexc(0xf7d36a);ks=0.8;sp=60.0;metal=true;}
  float sh=shadowP(pos+n*0.004,LDIR);
  float ao=aoP(pos,n);
  float ndl=dot(n,LDIR);
  float dif=sat(ndl)*sh;
  vec3 hh=normalize(LDIR-rd);
  float spe=pow(sat(dot(n,hh)),sp)*ks*sat(ndl)*sh*(sp+8.0)/30.0;
  vec3 keyC=vec3(2.55,2.32,2.02);
  vec3 amb=mix(vec3(0.60,0.50,0.40),vec3(0.55,0.70,0.90),0.5+0.5*n.y);
  vec3 col;
  if(metal){
    vec3 r=reflect(rd,n);
    vec3 env=mix(vec3(0.35,0.30,0.25),vec3(1.4,1.35,1.25),smoothstep(-0.3,0.6,r.y));
    col=alb*(env*0.75*ao+keyC*dif*0.35)+keyC*spe*alb*1.2;
  }else{
    col=alb*(keyC*dif+amb*0.85*ao)+keyC*spe;
  }
  col+=alb*vec3(0.55,0.70,1.0)*pow(1.0-sat(dot(n,-rd)),3.0)*0.5*ao;
  return col;}

void main(){
  vec4 acc=vec4(0.0);
  mat3 ca=camMat(uCam,uTgt);
  float fl=1.0/tan(uFov*0.5*PI/180.0);
  for(int j=0;j<uAA;j++)for(int i=0;i<uAA;i++){
    vec2 o=(vec2(float(i),float(j))+0.5)/float(uAA)-0.5;
    vec2 uv=(2.0*(gl_FragCoord.xy+o)-uRes)/uRes.y;
    vec3 ro=uCam,rd=ca*normalize(vec3(uv,fl));
    float t=0.0;vec2 h=vec2(1.0,0.0);bool hit=false;
    for(int k=0;k<200;k++){h=mapP(ro+rd*t);if(h.x<0.0004*t){hit=true;break;}t+=h.x*0.8;if(t>30.0)break;}
    vec4 c=vec4(0.0);
    if(hit){vec3 pos=ro+rd*t;c=vec4(shadeP(pos,calcN(pos),rd,h.y),1.0);}
    else if(rd.y<0.0){
      vec3 gp=ro+rd*(-ro.y/rd.y);
      float sh=shadowP(gp+vec3(0.0,0.002,0.0),LDIR);
      float ao=aoP(gp,vec3(0.0,1.0,0.0));
      float a=sat((1.0-sh)*0.22+(1.0-ao)*0.6);
      a*=1.0-smoothstep(0.5,1.2,length(gp.xz));
      c=vec4(vec3(0.02,0.05,0.06),a);
    }
    acc+=vec4(c.rgb*c.a,c.a);
  }
  acc/=float(uAA*uAA);
  vec3 col=acc.a>0.0?acc.rgb/acc.a:vec3(0.0);
  col=pow(aces(col*0.80),vec3(1.0/2.2));
  fragColor=vec4(col,acc.a);
}
