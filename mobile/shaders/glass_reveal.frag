// MIT: Liquid Glass Logo Reveal (21st.dev), based on zanwei/glass-icon-reveal.
#include <flutter/runtime_effect.glsl>
precision highp float;

out vec4 fragColor;
// Group animated parameters so the Metal runtime effect stays within its buffer limit.
uniform vec4 viewport;
uniform vec4 geometry;
uniform vec4 mark;
uniform vec4 surface;
uniform vec4 surround;
uniform vec4 edgeParams;
uniform vec4 light;
uniform float uFade;
uniform sampler2D uSdf;
#define uCenter viewport.xy
#define uTile viewport.z
#define uPixelRatio viewport.w
#define uPlateScale geometry.x
#define uShapeN geometry.y
#define uOptics geometry.z
#define uPlateAlpha geometry.w
#define uLogoHalf mark.x
#define uBold mark.y
#define uBlur mark.z
#define uFrost mark.w
#define uDome surface.x
#define uDrop surface.y
#define uRim surface.z
#define uHalo surface.w
#define uGhost surround.x
#define uRipR surround.y
#define uRipA surround.z
#define uBare surround.w
#define uReach edgeParams.x
#define uCornerOn edgeParams.y
#define uDissolve edgeParams.z
#define uBevelW edgeParams.w
#define uSweep light.x
#define uLightAng light.y
#define uTime light.z
#define uHole light.w
const float uTexSize = 512.0;
const float uBoxFrac = .75;
const float uCornerN = 5.0;
const vec2 uLogoOff = vec2(0);
const float uPinch = 0.0;
const float uTilt = .15;
const float uCornerPull = 1.4;
const float uStreak = 1.0;
const float uWiden = 1.2;
const float uSlab = .27;
const float uEtaSpread = .06;
const float uFocus = .3;
const float uFocusK = 1.0;
const float uFocusSplit = .0448;
const float uRimLine = .09;
const float uGlow = .0096;
const float uFaceDisp = .0144;
const float uVivid = .85;
const float uDisp = 1.2;
const float uDouble = 1.0;
const float uSpec = 1.0;
const float uIconPlate = 1.0;
const float uLightScene = 0.0;
const float uKeep = 0.0;
const float uSheen = 1.0;
const vec3 uBg = vec3(28,28,30)/255.0;
const vec3 uPlateCol = vec3(18,18,20)/255.0;

vec2 rot(vec2 v, float a){ float c=cos(a), s=sin(a); return vec2(c*v.x-s*v.y, s*v.x+c*v.y); }

// FindEZ liquid: a slow mesh gradient that flows inside the logo.
vec3 liquid(vec2 uv){
  // plain white logo with a soft moving sheen, no colour
  vec2 q = uv*2.0-1.0;
  vec2 hp = vec2(-0.35+0.25*sin(uTime*0.8), 0.45+0.15*cos(uTime*0.6));
  float hl = exp(-dot(q-hp,q-hp)*2.5);
  return mix(vec3(0.90,0.91,0.93), vec3(1.0), 0.35+0.65*hl);
}

float distanceTexel(vec2 index) {
  vec2 uv = (clamp(index, vec2(0.0), vec2(uTexSize - 1.0)) + 0.5) / uTexSize;
  vec2 bytes = texture(uSdf, uv).rg;
  return dot(bytes, vec2(65280.0, 255.0)) / 65535.0 - 0.5;
}
float markDistance(vec2 uv) {
  vec2 pos = uv * uTexSize - 0.5;
  vec2 base = floor(pos), f = fract(pos);
  return mix(mix(distanceTexel(base), distanceTexel(base + vec2(1, 0)), f.x),
             mix(distanceTexel(base + vec2(0, 1)), distanceTexel(base + vec2(1, 1)), f.x), f.y);
}
vec4 logoAt(vec2 q, float blur, float aa){
  float L = uLogoHalf; float k = 0.5*uBoxFrac/L;
  vec2 uv = vec2(0.5+(q.x-uLogoOff.x)*k, 0.5-(q.y-uLogoOff.y)*k);
  float d = markDistance(uv)/k;
  float w = 0.75*aa+blur;
  float a = 1.0-smoothstep(-w, w, d-uBold*L);
  vec2 luv = clamp((uv-0.5)/uBoxFrac+0.5, 0.0, 1.0);
  return vec4(liquid(luv), a);
}
float shape(vec2 p, float scale, float n, out vec2 nOut, out float g, out vec2 dg){
  vec2 pp = p/scale; vec2 a = max(abs(pp), vec2(1e-6));
  g = pow(pow(a.x,n)+pow(a.y,n), 1.0/n);
  dg = sign(pp)*pow(a, vec2(n-1.0))*pow(max(g,1e-6), 1.0-n);
  float dgl = max(length(dg),1e-6); nOut = dg/dgl; return (g-1.0)/dgl*scale;
}
float contourRadius(vec2 p, float scale, float n){
  vec2 a = max(abs(p/scale), vec2(1e-4)); vec2 a1 = pow(a, vec2(n-1.0)); vec2 a2 = pow(a, vec2(n-2.0));
  float k = (n-1.0)*(a2.x*a1.y*a1.y+a2.y*a1.x*a1.x)/pow(max(dot(a1,a1),1e-30),1.5);
  return scale/max(k,1e-3);
}
vec2 refractSample(float x, float bwF, float eta, float R, vec2 dirOut, vec2 p, float dome, float offMul){
  float u = clamp(1.0-x, 0.0, 0.995); float th = asin(u), thr = asin(u/eta);
  float z = uSlab+bwF*sqrt(1.0-u*u); float off = offMul*z*tan(th-thr);
  off = off/(1.0+off/(6.0*R)); return p-(dirOut*off+p*dome)*uOptics;
}
float gauss(float x, float c, float w){ float d=(x-c)/w; return exp(-0.5*d*d); }
float band(float x, float a, float b, float w){ return smoothstep(a-w,a,x)*(1.0-smoothstep(b,b+w,x)); }
float bump(float x, float c, float w){ float d=(x-c)/w; return exp(-0.5*d*d); }
vec3 spectrum(float x){ return vec3(bump(x,0.34,0.2)+0.08*bump(x,0.93,0.05), bump(x,0.58,0.1), bump(x,0.8,0.11)); }
float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233)))*43758.5453); }

void main(){
  float px = 2.0 / (uTile * uPixelRatio);
  vec2 p = (FlutterFragCoord().xy-uCenter)*vec2(2.0,-2.0)/uTile;
  vec4 lg = logoAt(p, uBlur, px);
  vec3 plain = mix(uBg, lg.rgb, lg.a*uBare);
  if (uPlateAlpha <= 0.00001) {
    float alpha = (1.0-lg.a*uHole)*(1.0-uFade);
    fragColor = vec4(plain * alpha, alpha);
    return;
  }
  vec2 nOut, dg; float g;
  float sd = shape(p, uPlateScale, uShapeN, nOut, g, dg);
  float s = -sd; float bw = max(uBevelW,0.004)*uPlateScale; float x = clamp(s/bw,0.0,1.0);
  float R = contourRadius(p, uPlateScale, uShapeN);
  vec2 pq = p*p; float diag = 4.0*pq.x*pq.y/max((pq.x+pq.y)*(pq.x+pq.y),1e-6);
  float tilt = mix(1.0-uTilt, 1.0, smoothstep(-0.02,0.02,p.x*p.y));
  float pinchPart = uPinch*min(g*g,1.0)*diag*diag*tilt;
  float dome = uDome*(1.0-min(g*g,1.0))+pinchPart;
  vec2 dirOut = normalize(mix(nOut, p/max(length(p),1e-4), 0.2));
  float cornerness = max(smoothstep(0.1,0.9,4.0*nOut.x*nOut.x*nOut.y*nOut.y), smoothstep(0.15,0.75,diag));
  float offMul = 1.0+0.4*max(uCornerPull-1.0,0.0)*tilt*cornerness*uCornerOn;
  vec2 focus = sign(p)*(pow(0.5,1.0/uShapeN)-uFocus*0.70710678)*uPlateScale;
  float focusW = tilt*cornerness*uOptics*uCornerOn;
  float bwF = max(uReach,0.004)*(1.0+uWiden*tilt*cornerness*uCornerOn);
  float xf = clamp(s/bwF,0.0,1.0);
  vec2 qc = refractSample(xf, bwF, 1.5, R, dirOut, p, dome, offMul);
  float foot = max(max(length(dFdx(qc)), length(dFdy(qc))), 0.25*px);

  vec3 bg = uBg;
  vec3 lift = mix(uBg+vec3(0.06), mix(uBg,vec3(1.0),0.55), uLightScene);
  if (uGhost > 0.001) {
    vec2 gn, gdg; float gg; float gsd = shape(p, 1.0, uCornerN, gn, gg, gdg);
    bg = mix(bg, lift, uGhost*0.12*(1.0-smoothstep(-0.16,0.14,gsd)));
  }
  float outside = max(sd,0.0);
  if (uRipA > 0.001) {
    float d0 = (uRipR-1.0)*uPlateScale; float rx = (sd-d0)/0.022; float ring = exp(-rx*rx);
    bg += uRipA*ring*(0.04*(0.55+0.45*dot(nOut, normalize(vec2(-0.5,0.8)))))*0.5;
  }
  vec3 haloCol = vec3(0.62,0.69,0.80);
  bg = mix(bg, haloCol, clamp(uHalo*(0.30*exp(-outside/(0.025*uPlateScale))+0.07*exp(-outside/(0.12*uPlateScale))),0.0,1.0)*step(0.0,sd));

  vec3 col = bg;
  float soft = px+uBlur*0.8+0.06*uDissolve*(1.0-uKeep)*uPlateScale;
  if (sd < soft && uPlateAlpha > 0.001) {
    float y1 = 1.0-x; const float K = 2.6;
    float base1 = max(1.0-pow(y1,K),1e-4);
    float db = min(pow(y1,K-1.0)*pow(base1,1.0/K-1.0),25.0);
    float s1 = bw*0.62; float w2 = bw*0.22; float t2 = clamp((s-s1)/w2,-1.0,1.0);
    float dh2 = uDouble*bw*0.16; float dd = dh2*0.5*cos(t2*1.5707963)*1.5707963/w2*step(abs(t2),0.999);
    vec2 gDome = -uDome*2.0*g*dg*step(g,1.0);
    vec2 grad = -(db+dd)*nOut+gDome;
    vec3 back = mix(uBg, uPlateCol, uIconPlate);
    vec3 liftG = back+vec3(0.06);
    float rblur = uBlur+0.05*length(qc-p)+min(uGlow*uOptics*(1.0-xf)*foot/px, 0.04);
    float cornerW = smoothstep(0.1,0.9,4.0*nOut.x*nOut.x*nOut.y*nOut.y);
    float streak = 0.35*uStreak*bw*mix(0.15,1.0,cornerW)*pow(1.0-xf,1.5)*uOptics;
    vec2 tangent = vec2(-nOut.y, nOut.x);
    vec3 acc = vec3(0.0), wsum = vec3(0.0);
    for (int i = 0; i < 16; i++) {
      float lam = (float(i)+0.5)/16.0; float c = uDisp*(1.0-2.0*lam);
      vec2 along = tangent*(streak*2.0*(fract(float(i)*0.618034+0.31)-0.5));
      float cf = uDisp*(1.0-2.0*lam)*(lam>0.5?1.0:0.5);
      vec2 sp = refractSample(xf, bwF, 1.5+uEtaSpread*c, R, dirOut, p+along, dome+pinchPart*0.3*c, offMul);
      vec2 focusL = focus-sign(p)*(0.70710678*uFocusSplit*c*uPlateScale);
      float wFocus = pow(1.0-xf,uFocusK)*smoothstep(0.0, uRimLine*(1.0+0.6*c), xf);
      sp = mix(sp, mix(p+along, focusL, wFocus), focusW);
      float faceOnly = smoothstep(0.7,1.0,xf)*uOptics;
      sp *= 1.0+uFaceDisp*cf*faceOnly;
      vec4 l = logoAt(sp, rblur+0.12*streak+uFaceDisp*0.5*max(c,0.0)*faceOnly, foot);
      vec3 w = spectrum(lam);
      acc += mix(back, l.rgb, l.a)*w; wsum += w;
    }
    vec3 trans = acc/wsum;
    float tl = dot(trans, vec3(0.2126,0.7152,0.0722));
    trans = clamp(tl+(trans-tl)*(1.0+uVivid*uOptics), 0.0, 1.0);
    float hazeLum = dot(trans, vec3(0.2126,0.7152,0.0722));
    trans = mix(trans, liftG, uFrost*0.45*(1.0-smoothstep(0.25,0.75,hazeLum)));
    float glassAmt = pow(1.0-uDissolve,1.5);
    float lit = uSpec*glassAmt;
    vec3 rimCol = vec3(0.80,0.87,0.97);
    vec3 Nl = normalize(vec3(-grad,1.0)); float edge = 1.0-Nl.z;
    vec2 ldir = rot(normalize(vec2(-0.62,0.78)), uLightAng); float side = dot(nOut, ldir);
    float fres = pow(edge,1.5);
    vec3 rim = rimCol*fres*(0.35+0.65*max(side,-side*0.8))*uRim*0.65;
    vec3 Hv = normalize(normalize(vec3(-0.45,0.6,0.66))+vec3(0.0,0.0,1.0));
    float spc = pow(max(dot(Nl,Hv),0.0),140.0)*0.8*smoothstep(0.0,0.25,y1);
    vec3 glass = trans*(1.0-0.25*fres)+(rim+vec3(spc))*lit;
    glass = mix(glass, rimCol, uDrop*0.4*uSpec*(1.0-smoothstep(0.0,0.1*uPlateScale,s)));
    float sweepD = dot(p/uPlateScale, normalize(vec2(0.8,0.6)))-uSweep;
    float sheen = uSheen*glassAmt*exp(-sweepD*sweepD/0.03)*(0.55+0.45*(1.0-x));
    glass = mix(glass, vec3(1.0), sheen*0.22);
    float cov = clamp(0.5-sd/soft, 0.0, 1.0);
    col = mix(bg, glass, cov);
  }
  vec3 outc = mix(plain, col, uPlateAlpha);
  outc += (hash(FlutterFragCoord().xy*uPixelRatio)-0.5)/255.0;
  // the logo becomes a window onto the sign in screen, then the charcoal lets go
  float alpha = (1.0-lg.a*uHole)*(1.0-uFade);
  fragColor = vec4(outc * alpha, alpha);
}
