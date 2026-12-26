// best 2.3
// One old computer in the dark, one lamp walking round it. Really 3D: every pixel is traced, then its own screen wakes up.
PREVIEWS['one-lamp'] = () => {
  const FS = `#version 300 es
precision highp float; out vec4 o; uniform float T,on,amp; uniform vec3 L; uniform float yaw; uniform sampler2D scr;
float bx(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
mat2 R(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
vec3 loc(vec3 p){p.xz=R(yaw)*p.xz;return p;}
float obj(vec3 p){
  vec3 q=p-vec3(0,1.32,0); float k=1.+max(0.,-q.z-.1)*.22; vec3 h=q; h.xy*=k; float body=bx(h,vec3(1.22,1.02,.86),.2)*.8;
  float cut=bx(q-vec3(0,.12,.92),vec3(.98,.74,.2),.16); body=max(body,-cut);
  float tube=length((q-vec3(0,.12,-1.75))*vec3(1.,1.,1.))-2.62; tube=max(tube,bx(q-vec3(0,.12,.7),vec3(.99,.75,.3),.14));
  float d=min(body,tube);
  float vent=abs(mod(q.x*1.,.09)-.045)-.018; if(abs(q.y+.82)<.055&&q.x>-.95&&q.x<-.2) d=max(d,-max(vent,.82-q.z));
  d=min(d,length((q-vec3(.86,-.82,.87))*vec3(1,1,1))-.075);
  d=min(d,bx(p-vec3(0,.2,-.05),vec3(.62,.16,.5),.08)); d=min(d,bx(p-vec3(0,.07,0),vec3(.95,.07,.72),.06));
  return d;}
float map(vec3 p){return min(p.y,obj(loc(p)));}
vec3 nrm(vec3 p){vec2 e=vec2(.0015,0);return normalize(vec3(map(p+e.xyy)-map(p-e.xyy),map(p+e.yxy)-map(p-e.yxy),map(p+e.yyx)-map(p-e.yyx)));}
float march(vec3 a,vec3 d,float m){float t=.01;for(int i=0;i<110;i++){float h=map(a+d*t);if(h<.0008*t+.0004)break;t+=h*.9;if(t>m)break;}return t;}
float shadow(vec3 p,vec3 l,float m){float r=1.,t=.03;for(int i=0;i<40;i++){float h=map(p+l*t);r=min(r,9.*h/t);t+=clamp(h,.03,.4);if(r<.01||t>m)break;}return clamp(r,0.,1.);}
vec3 shade(vec3 p,vec3 rd,out float fl){
  vec3 n=nrm(p),q=loc(p); fl=p.y<.015?1.:0.; vec3 c=vec3(0); vec3 v=-rd,l=L-p; float dl=length(l); l/=dl; float at=amp/(1.+dl*dl*.12);
  vec3 s=q-vec3(0,1.44,0); bool glass=q.z>.7&&abs(s.x)<.96&&abs(s.y)<.72&&s.z<.9&&length(s-vec3(0,0,-1.75))<2.635;
  float nl=max(dot(n,l),0.),sh=nl>0.?shadow(p+n*.004,l,dl):0.; vec3 h=normalize(l+v); float nh=max(dot(n,h),0.),f=pow(1.-max(dot(n,v),0.),4.);
  float grain=fract(sin(dot(floor(q.xy*160.),vec2(12.9,78.2)))*43758.5)*.12+.9;
  if(glass){c+=vec3(1.)*pow(nh,240.)*3.*sh*at; c+=nl*.012*at*sh; vec2 u=vec2(s.x/1.9,s.y/1.44)+.5; vec3 g=texture(scr,u).rgb; float line=.88+.12*sin(u.y*520.); c+=pow(g,vec3(1.6))*1.25*on*line; }
  else if(fl>.5){c+=vec3(.045)*nl*sh*at*exp(-dot(p.xz,p.xz)*.16); }
  else {c+=vec3(.17)*grain*nl*sh*at+vec3(1.)*(pow(nh,26.)*.6+f*1.2*nl)*sh*at;}
  // the screen's own light on whatever stands near it
  vec3 sp=vec3(0,1.3,1.05); sp.xz=sp.xz*R(yaw); vec3 sf=vec3(0,0,1); sf.xz=sf.xz*R(yaw); vec3 w=sp-p; float dw=length(w); w/=dw; if(!glass) c+=vec3(.85,.93,1.)*on*max(dot(n,w),0.)*max(dot(-w,sf)+.12,0.)*(fl>.5?.55:.7)/(.35+dw*dw);
  if(fl<.5&&!glass){vec3 bl=normalize(vec3(1.6,2.4,-2.6));c+=vec3(1.)*pow(max(dot(n,bl),0.),2.)*pow(1.-max(dot(n,v),0.),1.5)*on*.9;}
  return c;}
void main(){
  vec3 col=vec3(0); for(int a=0;a<2;a++){ vec2 u=(gl_FragCoord.xy+vec2(a==0?-.25:.25,a==0?.25:-.25)-vec2(400,225))/225.;
    vec3 ro=vec3(0,1.2,6.),rd=normalize(vec3(u.x,u.y-.0,-3.45)); float m=march(ro,rd,16.); vec3 c=vec3(0);
    if(m<15.){vec3 p=ro+rd*m; float fl; c=shade(p,rd,fl); c*=fl>.5?exp(-max(0.,length(p.xz)-2.)*.5):1.;
      if(fl>.5){vec3 r=reflect(rd,vec3(0,1,0)); r=normalize(r+vec3(sin(p.x*60.+p.z*31.),0,cos(p.x*47.))*.006); float k=.02;for(int i=0;i<80;i++){float h=obj(loc(p+r*k));if(h<.002)break;k+=h;if(k>7.)break;} vec3 b=p+r*k; float f2; if(k<6.5&&b.y>.01) c+=shade(b,r,f2)*.3*exp(-b.y*.75);} }
    col+=c*.5; }
  col=1.-exp(-col*1.5); o=vec4(pow(col,vec3(1./2.2)),1);}`;
  const cv = document.createElement('canvas'); cv.width = 800; cv.height = 450; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv);
  const gl = cv.getContext('webgl2', { preserveDrawingBuffer: true, antialias: false }), P = gl.createProgram();
  [[gl.VERTEX_SHADER, '#version 300 es\nvoid main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0,1);}'], [gl.FRAGMENT_SHADER, FS]].forEach(([k0, s]) => { const h = gl.createShader(k0); gl.shaderSource(h, s); gl.compileShader(h); if (!gl.getShaderParameter(h, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(h)); gl.attachShader(P, h) }); gl.linkProgram(P); gl.useProgram(P);
  const U = (n, ...v) => gl['uniform' + v.length + 'f'](gl.getUniformLocation(P, n), ...v), tex = (i, n, src) => { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, gl.createTexture()); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, src); [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T].forEach(w => gl.texParameteri(gl.TEXTURE_2D, w, gl.CLAMP_TO_EDGE)); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.uniform1i(gl.getUniformLocation(P, n), i) };
  const m = me(S, 'left:0;top:0;width:10px;opacity:0'); let ready = 0;
  const load = () => { const c = document.createElement('canvas'); c.width = 760; c.height = 576; const g = c.getContext('2d'), b = g.createRadialGradient(380, 260, 30, 380, 288, 470); b.addColorStop(0, '#fff'); b.addColorStop(1, '#a9b4bc'); g.fillStyle = b; g.fillRect(0, 0, 760, 576); g.filter = 'grayscale(1) contrast(1.15) brightness(1.1)'; g.drawImage(m, 60, 34, 640, 648); tex(0, 'scr', c); ready = 1 };
  return t => {
    if (!ready) load(); const out = 1 - io(t, 2.82, .34);
    // behind him on the right, over the top, across the front, then low on the left
    const a = mix(-2.35, .95, io(t, -.35, 2.5)); U('L', -Math.sin(a) * 4.6, mix(3.4, 2.7, cl(t / 1.6)), Math.cos(a) * 4.2); U('amp', mix(4.6, 1.5, io(t, 1.35, .7)) * out * cl(.5 + t * 2)); U('yaw', mix(-.62, -.42, t / 3.2));
    const f = t > 1.62 && t < 1.7 ? .5 : t < 1.62 ? 0 : t < 1.76 ? .15 : k(t, 1.74, .4); U('on', f * out); U('T', t); gl.drawArrays(gl.TRIANGLES, 0, 3);
  };
};
