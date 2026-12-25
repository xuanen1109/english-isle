// ---- sprite renderer: the otter alone, transparent background, soft ground shadow ----
uniform vec3 uCam;
uniform vec3 uTgt;
uniform float uFov;
const vec3 LDIR=normalize(vec3(0.55,0.78,0.42));

vec2 mapS(vec3 p){return mapOtter(p);}
float mapG(vec3 p){return min(mapOtter(p).x,p.y);}

vec3 calcNormal(vec3 p){const vec2 e=vec2(0.0007,-0.0007);
  return normalize(e.xyy*mapS(p+e.xyy).x+e.yyx*mapS(p+e.yyx).x+e.yxy*mapS(p+e.yxy).x+e.xxx*mapS(p+e.xxx).x);}
float softShadow(vec3 ro,vec3 rd,float tmin,float tmax,float k){
  float res=1.0,t=max(tmin,0.03);
  for(int i=0;i<64;i++){vec2 hm=mapS(ro+rd*t);float h=hm.x;if(hm.y>0.5)res=min(res,k*0.8*h/t);t+=clamp(h,0.01,0.18);if(res<0.002||t>tmax)break;}
  res=sat(res);return res*res*(3.0-2.0*res);}
float calcAO(vec3 p,vec3 n){float occ=0.0,sca=1.0;
  for(int i=0;i<5;i++){float h=0.012+0.12*float(i)/4.0;float d=mapG(p+h*n);occ+=(h-d)*sca;sca*=0.88;}
  return sat(1.0-2.4*occ);}

vec3 shade(vec3 pos,vec3 n,vec3 rd,float m){
  vec3 resp;vec3 alb=otterAlbedo(pos,n,m,resp);
  float sh=softShadow(pos+n*0.003,LDIR,0.01,3.0,9.0);
  float ao=calcAO(pos,n);
  float ndl=dot(n,LDIR);
  float dif=mix(sat(ndl),sat((ndl+0.38)/1.38),resp.z)*sh;
  vec3 h=normalize(LDIR-rd);
  float spe=pow(sat(dot(n,h)),resp.x)*resp.y*sat(ndl)*sh*(resp.x+8.0)/40.0;
  float fre=pow(1.0-sat(dot(n,-rd)),3.0);
  vec3 skyC=vec3(0.50,0.64,0.86),grdC=vec3(0.46,0.36,0.27);
  vec3 amb=mix(grdC,skyC,0.5+0.5*n.y);
  vec3 col=alb*(vec3(2.55,2.32,2.02)*dif+amb*0.78*ao);
  col+=alb*vec3(0.55,0.70,1.0)*fre*0.75*ao*sat(0.6-n.y*0.3+0.4); // cool rim
  col+=vec3(2.4,2.3,2.1)*spe;
  if(m==M_EYE){vec3 r=reflect(rd,n);
    col+=vec3(7.0)*smoothstep(0.985,0.993,dot(r,normalize(vec3(0.42,0.62,0.66))));
    col+=vec3(2.6)*smoothstep(0.990,0.996,dot(r,normalize(vec3(-0.40,-0.30,0.86))));}
  if(m==M_NOSE){vec3 r=reflect(rd,n);col+=vec3(1.6)*smoothstep(0.96,0.985,dot(r,normalize(vec3(0.3,0.7,0.65))));}
  return col;}

void main(){
  otterPose();
  vec4 acc=vec4(0.0);
  mat3 ca=camMat(uCam,uTgt);
  float fl=1.0/tan(uFov*0.5*PI/180.0);
  for(int j=0;j<uAA;j++)for(int i=0;i<uAA;i++){
    vec2 o=(vec2(float(i),float(j))+0.5)/float(uAA)-0.5;
    vec2 uv=(2.0*(gl_FragCoord.xy+o)-uRes)/uRes.y;
    vec3 ro=uCam,rd=ca*normalize(vec3(uv,fl));
    float t=0.0;vec2 hh=vec2(1.0,0.0);bool hit=false;
    for(int k=0;k<200;k++){hh=mapS(ro+rd*t);if(hh.x<0.0004*t){hit=true;break;}t+=hh.x*0.85;if(t>30.0)break;}
    vec4 c=vec4(0.0);
    if(hit){vec3 pos=ro+rd*t;vec3 n=calcNormal(pos);mapOtter(pos);c=vec4(shade(pos,n,rd,hh.y),1.0);}
    else if(rd.y<0.0){
      vec3 gp=ro+rd*(-ro.y/rd.y);
      float sh=softShadow(gp+vec3(0.0,0.002,0.0),LDIR,0.01,3.0,7.0);
      float ao=calcAO(gp,vec3(0.0,1.0,0.0));
      float a=sat((1.0-sh)*0.17+(1.0-ao)*0.65);
      a*=1.0-smoothstep(0.7,1.45,length(gp.xz-vec2(0.30,0.05)));
      c=vec4(vec3(0.035,0.022,0.014),a);
    }
    acc+=vec4(c.rgb*c.a,c.a);
  }
  acc/=float(uAA*uAA);
  vec3 col=acc.a>0.0?acc.rgb/acc.a:vec3(0.0);
  col=pow(aces(col*0.80),vec3(1.0/2.2));
  fragColor=vec4(col,acc.a);
}
