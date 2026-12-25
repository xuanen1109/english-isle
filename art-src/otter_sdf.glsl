// ---- the otter: signed distance field, materials and painted details ----
// Units: the otter stands on y=0 and is about 1.7 tall. +z faces the viewer.
uniform float uMood; // 0 happy, 1 joy (closed eyes, open smile), 2 sad
const float M_FUR=1.0, M_EYE=3.0, M_NOSE=4.0, M_COVER=5.0, M_PAGES=6.0, M_LINE=7.0, M_WHISK=8.0;
const vec3 HC=vec3(0.0,1.30,0.03); // head centre
const float HS=1.08;               // head scale
float gDark; // 0..1 blend toward the darker fur (paws, feet, tail), set by mapOtter

vec2 opU(vec2 a,vec2 b){return a.x<b.x?a:b;}
vec3 bookLocal(vec3 p){vec3 q=p-vec3(0.0,0.60,0.445);q.xy=rot(-0.09)*q.xy;q.yz=rot(0.10)*q.yz;return q;}

vec2 mapOtter(vec3 p){
  float bnd=length(p-vec3(0.25,0.8,0.05))-1.45;
  if(bnd>0.25)return vec2(bnd,0.0);
  vec3 q=vec3(abs(p.x),p.yz);
  vec3 h=(p-HC)/HS; vec3 hq=vec3(abs(h.x),h.yz);   // head-local
  // body
  float d=sdEllipsoid(p-vec3(0.0,0.44,0.0),vec3(0.50,0.44,0.42));
  d=smin(d,sdEllipsoid(p-vec3(0.0,0.84,0.0),vec3(0.37,0.38,0.33)),0.22);
  // head, cheeks, muzzle, chin, ears (head-local, scaled back)
  float hd=sdEllipsoid(h,vec3(0.50,0.385,0.41));
  hd=smin(hd,sdEllipsoid(hq-vec3(0.25,-0.13,0.17),vec3(0.22,0.17,0.20)),0.08);
  hd=smin(hd,length(hq-vec3(0.095,-0.150,0.375))-0.112,0.04);
  hd=smin(hd,sdEllipsoid(h-vec3(0.0,-0.245,0.30),vec3(0.11,0.06,0.08)),0.05);
  vec3 eq=hq-vec3(0.44,0.16,-0.06);eq.xy=rot(-0.5)*eq.xy;
  hd=smin(hd,sdEllipsoid(eq,vec3(0.10,0.085,0.06)),0.035);
  d=smin(d,hd*HS,0.15);
  // arms
  d=smin(d,sdRoundCone(q,vec3(0.33,0.93,0.05),vec3(0.28,0.68,0.44),0.125,0.092),0.07);
  // darker parts: paws, feet, tail
  float dk=sdEllipsoid(q-vec3(0.27,0.665,0.50),vec3(0.092,0.088,0.08));
  dk=min(dk,sdEllipsoid(q-vec3(0.22,0.075,0.27),vec3(0.155,0.077,0.185)));
  vec2 bz=sdBezier(p,vec3(0.30,0.16,-0.22),vec3(0.98,0.02,-0.28),vec3(1.0,0.11,0.30));
  dk=min(dk,bz.x-mix(0.15,0.062,bz.y));
  gDark=smoothstep(0.025,-0.025,dk-d);
  vec2 res=vec2(smin(d,dk,0.06),M_FUR);
  // eyes
  if(uMood<0.5||uMood>1.5){
    float e=(length(hq-vec3(0.185,0.022,0.318))-(uMood>1.5?0.080:0.086))*HS;
    res=opU(res,vec2(e,M_EYE));
  }
  // nose
  vec3 np=h-vec3(0.0,-0.060,0.438);
  res=opU(res,vec2(sdEllipsoid(np,vec3(0.088+0.018*sat((np.y+0.02)/0.06),0.059,0.05))*HS,M_NOSE));
  // whiskers
  float wk=sdCapsule(hq,vec3(0.17,-0.128,0.40),vec3(0.42,-0.085,0.37),0.0048);
  wk=min(wk,sdCapsule(hq,vec3(0.175,-0.162,0.402),vec3(0.44,-0.170,0.37),0.0048));
  wk=min(wk,sdCapsule(hq,vec3(0.17,-0.196,0.39),vec3(0.41,-0.255,0.35),0.0048));
  res=opU(res,vec2(wk*HS,M_WHISK));
  // book
  vec3 b=bookLocal(p);
  float pages=sdRoundBox(b-vec3(0.012,0.0,0.0),vec3(0.285,0.195,0.034),0.01);
  float cover=sdRoundBox(b-vec3(0.0,0.0,0.040),vec3(0.30,0.21,0.009),0.008);
  cover=min(cover,sdRoundBox(b-vec3(0.0,0.0,-0.040),vec3(0.30,0.21,0.009),0.008));
  cover=min(cover,sdRoundBox(b-vec3(-0.29,0.0,0.0),vec3(0.018,0.21,0.048),0.016));
  res=opU(res,vec2(pages,M_PAGES));
  res=opU(res,vec2(cover,M_COVER));
  return res;
}

float ellMask(vec2 p,vec2 c,vec2 r,float soft){return 1.0-smoothstep(-soft,soft,length((p-c)/r)-1.0);}

// albedo (linear) and material response: x=shininess, y=specular amount, z=fur wrap
vec3 otterAlbedo(vec3 p,vec3 n,float m,out vec3 resp){
  vec3 h=(p-HC)/HS; vec3 hq=vec3(abs(h.x),h.yz); vec3 q=vec3(abs(p.x),p.yz);
  resp=vec3(24.0,0.10,1.0);
  if(m==M_EYE){resp=vec3(140.0,1.0,0.0);return hexc(0x1b120d);}
  if(m==M_NOSE){resp=vec3(60.0,0.7,0.0);return hexc(0x2a1a12);}
  if(m==M_LINE){resp=vec3(20.0,0.15,0.0);return hexc(0x3a2418);}
  if(m==M_WHISK){resp=vec3(20.0,0.10,0.0);return hexc(0x5e4636);}
  if(m==M_PAGES){resp=vec3(16.0,0.08,0.2);vec3 b=bookLocal(p);
    return hexc(0xfbf4e6)*(0.93+0.07*sin(b.z*520.0));}
  if(m==M_COVER){resp=vec3(50.0,0.35,0.0);vec3 b=bookLocal(p);
    vec3 c=hexc(0xd64a2f);
    if(b.x<-0.265)c=hexc(0xa9341f);
    if(b.z>0.045){
      vec2 u=b.xy-vec2(0.02,0.045);
      float lab=1.0-smoothstep(-0.004,0.004,sdRoundBox(vec3(u,0.0),vec3(0.165,0.072,1.0),0.03));
      c=mix(c,hexc(0xfbefd6),lab);
      float ln=min(sdSeg2(u,vec2(-0.11,0.022),vec2(0.12,0.022)),sdSeg2(u,vec2(-0.11,-0.016),vec2(0.06,-0.016)));
      c=mix(c,hexc(0xd64a2f),lab*(1.0-smoothstep(0.006,0.010,ln)));
      float st=length(b.xy-vec2(0.17,-0.125))-0.026;
      c=mix(c,hexc(0xf5c84c),1.0-smoothstep(-0.003,0.003,st));
    }
    return c;}
  // fur
  vec3 body=hexc(0x7a4a2f);
  vec3 head=hexc(0x9e7049);
  vec3 cream=hexc(0xf3e2c9);
  vec3 dark=hexc(0x593721);
  vec3 c=mix(body,head,smoothstep(1.02,1.12,p.y));
  float face=ellMask(h.xy,vec2(0.0,-0.172),vec2(0.31,0.135),0.035)*smoothstep(0.10,0.26,h.z);
  c=mix(c,cream,face);
  float brow=ellMask(hq.xy,vec2(0.185,0.03),vec2(0.12,0.11),0.25)*smoothstep(0.15,0.3,h.z);
  c=mix(c,hexc(0xbf9670),brow*0.5);                       // lighter fur around the eyes
  float chest=ellMask(p.xy,vec2(0.0,0.70),vec2(0.26,0.30),0.05)*smoothstep(0.10,0.30,p.z);
  c=mix(c,hexc(0xe2c9a6),chest*0.85);
  float ie=ellMask(hq.xy,vec2(0.447,0.167),vec2(0.052,0.042),0.015)*smoothstep(-0.02,0.05,h.z);
  c=mix(c,hexc(0x4f2716),ie*0.85);
  c=mix(c,dark,gDark);
  // painted face details (front facing only)
  float fr=smoothstep(0.25,0.5,n.z);
  float blush=ellMask(hq.xy,vec2(0.272,-0.095),vec2(0.072,0.042),0.35);
  c=mix(c,hexc(0xff8f86),blush*0.42*fr);
  float dots=min(min(length(hq.xy-vec2(0.128,-0.128)),length(hq.xy-vec2(0.152,-0.162))),length(hq.xy-vec2(0.126,-0.170)))-0.0085;
  vec2 f=h.xy;
  float lineD=sdSeg2(f,vec2(0.0,-0.117),vec2(0.0,-0.158));
  vec3 ink=hexc(0x3a2418);
  if(uMood<0.5){
    lineD=min(lineD,sdArc2(f,vec2(-0.040,-0.158),0.040,-PI,0.0));
    lineD=min(lineD,sdArc2(f,vec2(0.040,-0.158),0.040,-PI,0.0));
  }else if(uMood>1.5){
    lineD=min(lineD,sdArc2(f,vec2(0.0,-0.242),0.052,0.45,PI-0.45));
  }else{
    float mouth=max(length((f-vec2(0.0,-0.158))/vec2(0.072,0.066))-1.0,f.y+0.158);
    float tongue=length((f-vec2(0.0,-0.202))/vec2(0.046,0.03))-1.0;
    float mm=(1.0-smoothstep(-0.02,0.02,mouth))*fr;
    c=mix(c,hexc(0x6b1f1a),mm);
    c=mix(c,hexc(0xff7c75),mm*(1.0-smoothstep(-0.05,0.05,tongue)));
  }
  c=mix(c,ink,(1.0-smoothstep(0.0065,0.0105,lineD))*fr);
  float fe=smoothstep(0.05,0.3,n.z);
  if(uMood>0.5&&uMood<1.5){                                   // closed, smiling eyes
    float ce=sdArc2(hq.xy,vec2(0.185,-0.030),0.064,0.32,PI-0.32);
    c=mix(c,ink,(1.0-smoothstep(0.0125,0.0175,ce))*fe);
  }
  if(uMood>1.5){                                              // worried brows
    float bw=sdSeg2(hq.xy,vec2(0.098,0.176),vec2(0.250,0.128));
    c=mix(c,ink,(1.0-smoothstep(0.0115,0.0165,bw))*fe);
  }
  c=mix(c,ink,(1.0-smoothstep(-0.002,0.002,dots))*fr*0.85);
  c*=0.93+0.14*fbm(p*30.0);
  return c;
}
