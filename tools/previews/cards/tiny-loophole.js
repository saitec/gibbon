// best 1.35
// A clay page that says NO, and somebody coming through the O. Drawn as real 3D: every pixel walks a ray into the scene.
PREVIEWS['tiny-loophole'] = () => {
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;left:0;top:0'; S.append(c);
  const x2 = c.getContext('2d'), g = document.createElement('canvas'); g.width = 800; g.height = 450;
  const gl = g.getContext('webgl'), src = `precision highp float;
uniform float cam, pitch, wave, step_, blink; uniform vec3 at;
float h(vec3 p){return fract(sin(dot(p,vec3(12.9,78.2,37.7)))*43758.5);}
float n(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
float cap(vec3 p,vec3 a,vec3 b,float r){vec3 q=p-a,d=b-a;return length(q-d*clamp(dot(q,d)/dot(d,d),0.,1.))-r;}
float smin(float a,float b,float k){float m=max(k-abs(a-b),0.)/k;return min(a,b)-m*m*k*.25;}
float bx(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
vec2 un(vec2 a,vec2 b){return a.x<b.x?a:b;}
vec2 map(vec3 p){
  vec2 r=vec2(p.y+.05*n(p*1.3)-.03,1.);
  vec3 q=p-vec3(0,1.78,0); q.z+=.05*sin(q.x*1.1)*sin(q.y*1.3);
  vec2 o=(p.xy-vec2(1.2,1.42))/vec2(1.,1.12); float hole=length(o)-.8;
  float s=bx(q,vec3(2.75,1.78,.24),.13); s=max(s,-hole);
  for(int i=0;i<3;i++){float y=1.42-float(i)*.27;s=max(s,-bx(q-vec3(-.15+float(i)*-.35,y,.27),vec3(2.2-float(i)*.35,.055,.07),.05));}
  r=un(r,vec2(s*.9,2.));
  float t=length(vec2(length(o)-.95,p.z-.2))-.2; r=un(r,vec2(t*.88,3.));
  float N=min(min(cap(p,vec3(-2.05,.62,.27),vec3(-2.05,2.22,.27),.21),cap(p,vec3(-.75,.62,.27),vec3(-.75,2.22,.27),.21)),cap(p,vec3(-2.05,2.22,.27),vec3(-.75,.62,.27),.2)); r=un(r,vec2(N,3.));
  vec3 l=p-at; float a=cos(pitch),b=sin(pitch); l=vec3(l.x,a*l.y+b*l.z,-b*l.y+a*l.z); l/=1.22; l.y+=.7;
  if(length(l-vec3(0,.7,0))<1.5){
  float sx=sign(l.x),ph=step_*sx; vec3 m=vec3(abs(l.x),l.yz);
  float body=cap(l,vec3(0,.52,0),vec3(0,.76,0),.235);
  vec3 ha=mix(vec3(.4,.45,.12),vec3(.5,1.25,.12),wave); float arm=smin(cap(m,vec3(.2,.8,0),mix(vec3(.38,.66,.03),vec3(.46,.95,.03),wave),.085),cap(m,mix(vec3(.38,.66,.03),vec3(.46,.95,.03),wave),ha,.08),.06);
  r=un(r,vec2(smin(body,arm,.08)*1.12,4.));
  r=un(r,vec2(cap(m,vec3(.12,.4,0),vec3(.14,.1,ph*.28),.105)*1.12,5.));
  r=un(r,vec2(cap(m,vec3(.14,.07,ph*.28),vec3(.15,.07,ph*.28+.13),.09)*1.12,7.));
  float hd=length((l-vec3(0,1.18,0))/vec3(1.,1.03,.97))-.3; hd=min(hd,length(l-vec3(0,1.15,.31))-.06); hd=min(hd,length(m-vec3(ha.x,ha.y+.05,ha.z))-.095); hd=min(hd,length(m-vec3(.3,1.17,0))-.07);
  r=un(r,vec2(hd*1.1,6.));
  float hr=max(length(l-vec3(0,1.23,-.03))-.325,-(l.y-1.33+l.z*.1)); r=un(r,vec2(hr,7.));
  r=un(r,vec2(length((m-vec3(.115,1.22,.275))/vec3(1.,blink,1.))-.042,8.));
  vec3 mo=l-vec3(0,1.07,.27); r=un(r,vec2(max(length(vec2(length(mo.xy)-.09,mo.z))-.022,mo.y+.02),8.));}
  return r;}
vec3 nor(vec3 p){vec2 e=vec2(.004,0);return normalize(vec3(map(p+e.xyy).x-map(p-e.xyy).x,map(p+e.yxy).x-map(p-e.yxy).x,map(p+e.yyx).x-map(p-e.yyx).x));}
void main(){
  vec2 u=(gl_FragCoord.xy-vec2(400,225))/225.; vec3 ro=vec3(-1.5+cam,1.25,6.9),ta=vec3(.02,1.72,0),w=normalize(ta-ro),r=normalize(cross(w,vec3(0,1,0))),v=cross(r,w),rd=normalize(u.x*r+u.y*v+3.35*w);
  vec3 sky=mix(vec3(.72,.88,.95),vec3(.22,.55,.86),clamp(rd.y*2.2+.35,0.,1.)),col=sky; float d=2.; vec2 m; bool hit=false;
  for(int i=0;i<110;i++){m=map(ro+rd*d);if(m.x<.002*1.5){hit=true;break;}d+=m.x*.85;if(d>26.)break;}
  if(hit){vec3 p=ro+rd*d,N=nor(p); vec3 b=p; if(m.y>3.5)b=p-at;
    float e=.03; vec3 bump=vec3(n(b*7.+e)-n(b*7.),n(b*7.+vec3(0,.2,0))-n(b*7.),n(b*7.+vec3(0,0,.2))-n(b*7.)); N=normalize(N+bump*(m.y<1.5?.5:.28));
    vec3 L=normalize(vec3(-.55,.8,.62)),a=m.y<1.5?mix(vec3(.55,.31,.17),vec3(.67,.4,.22),n(p*2.)):m.y<2.5?vec3(.96,.89,.74):m.y<3.5?vec3(.86,.17,.12):m.y<4.5?vec3(1.,.55,.08):m.y<5.5?vec3(.18,.3,.55):m.y<6.5?vec3(.95,.7,.53):m.y<7.5?vec3(.27,.15,.1):vec3(.05);
    a*=.94+.1*n(b*22.); float sh=1.,t=.04; for(int i=0;i<30;i++){float q=map(p+N*.01+L*t).x;sh=min(sh,9.*q/t);t+=clamp(q,.03,.25);if(sh<.01||t>6.)break;} sh=clamp(sh,0.,1.);
    float ao=0.,k=1.; for(int i=1;i<6;i++){float f=.07*float(i);ao+=k*(f-map(p+N*f).x);k*=.75;} ao=clamp(1.-1.5*ao,.15,1.);
    float df=max(dot(N,L),0.),rim=pow(1.-max(dot(N,-rd),0.),3.);
    col=a*(vec3(1.25,1.12,.95)*df*sh+vec3(.36,.45,.58)*(.55+.45*N.y)*ao+vec3(.35,.2,.1)*max(-N.y,0.)*ao+vec3(.08))+rim*.12*ao+pow(max(dot(reflect(rd,N),L),0.),18.)*.12*sh;
    if(m.y<1.5)col=mix(col,sky,smoothstep(9.,24.,d)*.8);
  }
  col=pow(clamp(col,0.,1.),vec3(.88)); gl_FragColor=vec4(col*(1.-.12*dot(u*.5,u*.5)),1);}`;
  const sh = (k, s) => { const o = gl.createShader(k); gl.shaderSource(o, s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(o)); return o };
  const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}')); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, src)); gl.linkProgram(p); gl.useProgram(p);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.bindAttribLocation(p, 0, 'a'); gl.vertexAttribPointer(gl.getAttribLocation(p, 'a'), 2, gl.FLOAT, false, 0, 0);
  const U = (n, ...v) => gl['uniform' + v.length + 'f'](gl.getUniformLocation(p, n), ...v);
  return t => {
    const run = cl(t / .6), climb = io(t, .6, .6), out = cl((t - 1.6) / .45), stuck = t > 1.1 && t < 1.65, land = cl((t - 2.05) / .25);
    let z = mix(mix(-3.2, -1.05, run), .22, climb), y = mix(.8 + Math.abs(Math.sin(t * 13)) * .1 * (1 - climb), 1.42, climb), a = .7 * climb, x = 1.2;
    if (out > 0) { z = mix(.22, 1.75, out); y = mix(1.42, .8, out * out) + Math.sin(out * 3.14) * .35; a = .7 * (1 - out); x = mix(1.2, .75, out) }
    if (t > 2.3) y += Math.abs(Math.sin((t - 2.3) * 8)) * .22;
    U('at', x + (stuck ? Math.sin(t * 26) * .04 : 0), y - (land > 0 && land < 1 ? Math.sin(land * 3.14) * .08 : 0), z); U('pitch', a); U('cam', .2);
    U('wave', climb > .5 ? t > 2.05 ? 1 : .9 : 0); U('step_', climb < .3 || stuck ? Math.sin(t * 20) : .25); U('blink', t > 2.62 && t < 2.72 ? .2 : 1.25);
    gl.drawArrays(gl.TRIANGLES, 0, 3); x2.drawImage(g, 0, 0);
  };
};
