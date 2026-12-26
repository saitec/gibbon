// best 2.85
// A world made of card, really 3D and traced from down on the floor. One red thread runs through it, the light goes cold and comes back, and the title stands up.
PREVIEWS['opening-credits'] = () => {
  const FS = `#version 300 es
precision highp float; out vec4 o; uniform float cold,title,man,pull; uniform vec3 ro,ta; uniform vec4 B[7]; uniform vec2 K[7]; uniform sampler2D txt,gib;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
mat2 R(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float bx(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
// a card: B = x, z, turn, height above the floor; K = half width, how far it has fallen over
vec3 lc(vec3 p,int i){p-=vec3(B[i].x,0,B[i].y);p.xz=R(B[i].z)*p.xz;p.yz=R(K[i].y)*p.yz;p.y-=B[i].w;return p;}
float card(vec3 p,float w){float h=w*.74;float d=bx(p-vec3(0,h-2.,0),vec3(w,2.,.045));return min(d,bx(p-vec3(-w*.55,h,0),vec3(w*.36,w*.13,.045)))-.008;}
float word(vec3 p){vec3 q=p-vec3(-.62,(title-1.)*1.9,2.1);vec2 u=q.xy/vec2(2.9,1.63125);u=vec2(u.x+.5,u.y);vec2 g=max(vec2(0),max(-u,u-1.));float s=texture(txt,clamp(u,0.,1.)).r;float d=(.5-s)*.5+length(g*vec2(2.9,1.63));vec2 w=vec2(d,abs(q.z)-.13);return min(max(w.x,w.y),0.)+length(max(w,0.))-.006;}
vec2 tc(float z){return vec2(sin(z*1.15+.6)*.75+.15,.035+pull*(.35+.3*sin(z*1.7)));}
float yarn(vec3 p){vec2 c=tc(p.z);return (length(p.xy-c)-.028)*.62;}
float man3(vec3 p){vec3 q=p-vec3(1.32,(man-1.)*2.+.68,1.55);q.xz=R(.18)*q.xz;return bx(q,vec3(.75,.76,.03));}
vec2 map(vec3 p){vec2 r=vec2(p.y,0.); for(int i=0;i<7;i++){vec3 q=p-vec3(B[i].x,1.,B[i].y);float far=length(q)-K[i].x*1.5-1.6;float d=far>.6?far:card(lc(p,i),K[i].x);if(d<r.x)r=vec2(d,1.+float(i));}
  if(title>.01){float d=word(p);if(d<r.x)r=vec2(d,20.);} float y=yarn(p); if(y<r.x)r=vec2(y,30.); return r;}
vec3 mq(vec3 p){vec3 q=p-vec3(1.32,(man-1.)*2.,1.55);q.xz=R(.18)*q.xz;return q;}
vec4 mt(vec3 q){vec2 u=vec2(q.x/1.62+.5,q.y/1.64);if(u.x<0.||u.x>1.||u.y<0.||u.y>1.)return vec4(0);return texture(gib,u);}
float hitMan(vec3 a,vec3 d){vec3 n=vec3(0,0,1);n.xz=n.xz*R(.18);vec3 c=vec3(1.32,0,1.55);return dot(c-a,n)/dot(d,n);}
vec3 nrm(vec3 p){vec2 e=vec2(.002,0);return normalize(vec3(map(p+e.xyy).x-map(p-e.xyy).x,map(p+e.yxy).x-map(p-e.yxy).x,map(p+e.yyx).x-map(p-e.yyx).x));}
float shadow(vec3 p,vec3 l){float r=1.,t=.03;for(int i=0;i<46;i++){float h=map(p+l*t).x;r=min(r,14.*h/t);t+=clamp(h,.03,.35);if(r<.01||t>8.)break;} float k=hitMan(p,l);if(man>.01&&k>.02&&k<8.)r=min(r,1.-mt(mq(p+l*k)).a); return clamp(r,0.,1.);}
float ao(vec3 p,vec3 n){float s=0.;for(int i=1;i<5;i++){float h=float(i)*.07;s+=(h-map(p+n*h).x)/float(i);}return clamp(1.-s*2.,.15,1.);}
void main(){
  vec3 tot=vec3(0); for(int a=0;a<2;a++){ vec2 u=(gl_FragCoord.xy+(a==0?vec2(-.25,.25):vec2(.25,-.25))-vec2(400,225))/225.;
  vec3 f=normalize(ta-ro),r=normalize(cross(f,vec3(0,1,0))),up=cross(r,f),rd=normalize(f*2.05+r*u.x+up*u.y);
  vec3 sun=normalize(vec3(-.82,.5,.42)),sc=mix(vec3(4.2,2.45,1.1),vec3(.75,1.25,2.1),cold),am=mix(vec3(.2,.11,.085),vec3(.07,.13,.27),cold),fog=mix(vec3(.40,.17,.06),vec3(.07,.15,.29),cold);
  float t=.02;vec2 h;bool hit=false;for(int i=0;i<130;i++){h=map(ro+rd*t);if(h.x<.0009*t+.0005){hit=true;break;}t+=h.x*.85;if(t>16.)break;}
  float km=hitMan(ro,rd);vec4 g=vec4(0);if(man>.01&&km>0.&&km<t)g=mt(mq(ro+rd*km));
  vec3 c=fog*(1.5-.6*u.y-.45*u.x); vec3 p=ro+rd*t;
  if(g.a>.5){p=ro+rd*km;t=km;vec3 n=vec3(0,0,1);n.xz=n.xz*R(.18);c=pow(g.rgb,vec3(2.))*(am*1.5+sc*max(dot(n,sun),0.)*1.25*shadow(p+n*.05,sun));}
  else if(hit){vec3 n=nrm(p),base=vec3(.50,.285,.135);float m=h.y;vec3 q=p;vec3 ln=n;
    if(m>.5&&m<10.){int i=int(m-1.);q=lc(p,i);ln.xz=R(B[i].z)*ln.xz;ln.yz=R(K[i].y)*ln.yz;float w=K[i].x,hh=w*.74;base*=.88+.28*hash(vec2(m,3.));
      if(ln.z>.7){float ink=0.;if(q.y>hh-w*.16&&q.y<hh-w*.13&&abs(q.x)<w*.9)ink=1.;for(int j=0;j<3;j++)ink=max(ink,step(length(q.xy-vec2(-w*.82+float(j)*w*.13,hh-w*.07)),w*.036));for(int j=0;j<4;j++){float y=hh-w*(.36+float(j)*.2);if(abs(q.y-y)<w*.035&&q.x>-w*.8&&q.x<w*(.65-.35*hash(vec2(m,float(j)))))ink=.7;}base=mix(base,base*.3,ink*.85);}
      if(abs(ln.z)<.5){float s=abs(ln.y)>.5?q.x:q.y;float v=abs(q.z+.022*sin(s*75.));base*=mix(.35,1.1,smoothstep(.012,.0,v)+step(.036,abs(q.z)));}}
    if(m>19.&&m<21.){base=vec3(.92,.64,.36);if(abs(n.z)<.5){float s=abs(n.y)>.5?p.x:p.y;float lay=mod(p.z-1.97,.087)-.043;base*=mix(.4,1.,smoothstep(.014,.0,abs(lay+.018*sin(s*70.)))+step(.034,abs(lay)));}}
    vec2 fu=m<.5?p.xz:q.xy;float fib=ns(fu*vec2(9.,60.))*.5+ns(fu*vec2(70.,14.))*.3+ns(fu*140.)*.2;base*=.8+.4*fib;
    if(m>29.)base=vec3(.72,.03,.025)*(.7+.5*step(.0,sin(p.z*150.+atan(p.y-tc(p.z).y,p.x-tc(p.z).x)*2.)));
    float d=max(dot(n,sun),0.),s=d>0.?shadow(p+n*.012,sun):0.;c=base*(am*ao(p,n)*(1.4+n.y*.5)+sc*d*s+fog*.18*max(0.,-n.x*.0+n.z*.4));
    c=mix(fog,c,exp(-max(0.,t-2.6)*.17));}
  tot+=c*.5;}
  vec2 v=gl_FragCoord.xy/vec2(800,450)-.5;tot*=1.-dot(v,v)*.95;tot=tot/(1.+tot*.32);o=vec4(pow(tot,vec3(1./2.2)),1);}`;
  const cv = document.createElement('canvas'); cv.width = 800; cv.height = 450; cv.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(cv);
  const gl = cv.getContext('webgl2', { preserveDrawingBuffer: true, antialias: false }), P = gl.createProgram();
  [[gl.VERTEX_SHADER, '#version 300 es\nvoid main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0,1);}'], [gl.FRAGMENT_SHADER, FS]].forEach(([k0, s]) => { const h = gl.createShader(k0); gl.shaderSource(h, s); gl.compileShader(h); if (!gl.getShaderParameter(h, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(h)); gl.attachShader(P, h) }); gl.linkProgram(P); gl.useProgram(P);
  const U = (n, ...v) => gl['uniform' + v.length + 'f'](gl.getUniformLocation(P, n), ...v), tex = (i, n, src) => { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, gl.createTexture()); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, src); [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T].forEach(w => gl.texParameteri(gl.TEXTURE_2D, w, gl.CLAMP_TO_EDGE)); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.uniform1i(gl.getUniformLocation(P, n), i) };
  document.fonts.load('800 200px Outfit'); const m = me(S, 'left:0;top:0;width:10px;opacity:0'); let ready = 0;
  const load = () => {
    // the title as a distance field: blur-free edges, so the letters can be cut thick
    const W = 928, Hh = 522, c = document.createElement('canvas'); c.width = W; c.height = Hh; const g = c.getContext('2d', { willReadFrequently: true }); g.fillStyle = '#fff'; g.font = '800 285px Outfit'; g.textAlign = 'center'; g.letterSpacing = '-6px'; g.fillText('ONE', W / 2, 252); g.font = '800 285px Outfit'; g.save(); g.translate(W / 2, 492); g.scale(.98, 1); g.fillText('PLACE', 0, 0); g.restore();
    const d = g.getImageData(0, 0, W, Hh), n = W * Hh, INF = 1e9, run = inside => { const D = new Float32Array(n); for (let i = 0; i < n; i++) D[i] = (d.data[i * 4 + 3] > 127) === inside ? INF : 0; for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (x) D[i] = Math.min(D[i], D[i - 1] + 1); if (y) { D[i] = Math.min(D[i], D[i - W] + 1); if (x) D[i] = Math.min(D[i], D[i - W - 1] + 1.414); if (x < W - 1) D[i] = Math.min(D[i], D[i - W + 1] + 1.414) } } for (let y = Hh - 1; y >= 0; y--) for (let x = W - 1; x >= 0; x--) { const i = y * W + x; if (x < W - 1) D[i] = Math.min(D[i], D[i + 1] + 1); if (y < Hh - 1) { D[i] = Math.min(D[i], D[i + W] + 1); if (x) D[i] = Math.min(D[i], D[i + W - 1] + 1.414); if (x < W - 1) D[i] = Math.min(D[i], D[i + W + 1] + 1.414) } } return D }, I = run(true), O = run(false), px = 2.9 / W;
    for (let i = 0; i < n; i++) { const s = (I[i] - O[i]) * px, v = Math.max(0, Math.min(255, 127.5 + s * 2 * 255)); d.data[i * 4] = d.data[i * 4 + 1] = d.data[i * 4 + 2] = v; d.data[i * 4 + 3] = 255 } g.putImageData(d, 0, 0); tex(0, 'txt', c); tex(1, 'gib', m); ready = 1;
  };
  const B = [[-1.75, 1., .62, 1.15, .1], [1.95, .5, -.62, 1.35, .25], [-.5, -1.5, .14, 1.5, .0], [3.1, -2.2, -.3, 1.9, .3], [-3.5, -1.9, .45, 1.9, .15], [1.3, -4., -.1, 2.5, .2], [-2.2, -5.4, .25, 3., .1]];
  return t => {
    if (!ready) load(); const ti = io(t, 1.95, .6), rise = i => k(t, -.25 + B[i][4] * 1.6, .7), fall = i => [1.45, 1.5, 0, 0, 0, 0, 0][i] * io(t, 1.12 + i * .12, .42) ** 2;
    gl.uniform4fv(gl.getUniformLocation(P, 'B'), B.flatMap((b, i) => [b[0], b[1], b[2], mix(-b[3] * 1.7, b[3] * .74, rise(i)) ])); gl.uniform2fv(gl.getUniformLocation(P, 'K'), B.flatMap((b, i) => [b[3], -fall(i)]));
    U('cold', io(t, 1.02, .3) - io(t, 1.95, .5)); U('title', ti); U('man', io(t, 2.1, .5)); U('pull', io(t, 1.05, .3) * (1 - io(t, 1.9, .3)));
    const s = io(t, 1.75, .8), d = t / 3.2; U('ro', mix(mix(.5, -.15, d * 1.6), .3, s), mix(.24, .5, s), mix(mix(3.9, 3.2, d * 1.6), 5.05 - d * .25, s)); U('ta', mix(-.05, .05, s), mix(1.02, .8, s), mix(0, 1.8, s));
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  };
};
