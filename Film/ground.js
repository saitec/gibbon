// The room each look happens in: one small fragment shader with sixteen lights, plus moving grain so nothing bands.
const MODES = [
  'spot',
  'window',
  'mist',
  'paper',
  'grid',
  'horizon',
  'blocks',
  'ribbon',
  'beams',
  'classic',
  'news',
  'blueprint',
  'tube',
  'halftone',
  'desk',
  'ember',
];
const FS = `precision highp float; uniform vec2 R; uniform float t,sc; uniform int m; uniform vec3 g;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
float fb(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n(p);p=p*2.03+7.1;a*=.5;}return s;} float gl(vec2 p,vec2 r){p/=r;return exp(-dot(p,p));}
float ln(float x,float w){return 1.-smoothstep(0.,w,abs(fract(x+.5)-.5));}
void main(){ vec2 uv=gl_FragCoord.xy/R, p=(gl_FragCoord.xy-.5*R)/R.y; vec3 c=g; float T=t*.06;
if(m==0){ c+=vec3(.13,.135,.15)*gl(p-vec2(.25*sin(T*2.),.62),vec2(.9,.55)); c+=vec3(.05)*gl(p-vec2(0.,-.62),vec2(1.1,.16)); }
if(m==1){ vec2 q=p; q.x+=q.y*.55+T*.12; float s=smoothstep(-.22,.34,sin(q.x*4.2+.6))*smoothstep(-.7,.5,p.x+p.y*.4); c=mix(c,vec3(1.,.99,.965),s*.75); c-=vec3(.035,.03,.02)*(1.-s)*smoothstep(-.6,.7,p.x); }
if(m==2){ float a=fb(p*1.3+vec2(T,T*.6)),b=fb(p*1.1-vec2(T*.7,.4)+4.); c=mix(vec3(.80,.87,.90),vec3(.96,.93,.88),smoothstep(.3,.75,a)); c=mix(c,vec3(.70,.80,.90),smoothstep(.45,.8,b)*.7); }
if(m==3){ c*=.965+.05*n(gl_FragCoord.xy*.35)+.03*fb(p*7.); c*=1.-.16*dot(p,p); c+=vec3(.04,.035,.02)*gl(p-vec2(-.6,.5),vec2(.9)); }
if(m==4){ vec2 q=p*7.5; float w=.9/R.y*7.5*sc; float l=max(ln(q.x,w*1.6),ln(q.y+T*.5,w*1.6)); c+=vec3(.16)*l*(.35+.9*gl(p-vec2(.5*sin(T*3.),.1),vec2(.7,.5))); }
if(m==5){ float y=p.y+.30+.035*p.x*p.x*4.; c+=vec3(.16,.19,.34)*exp(-abs(y)*9.)*exp(-p.x*p.x*1.1); c+=vec3(.55,.62,.85)*exp(-abs(y)*260.)*exp(-p.x*p.x*3.)*.6; c+=vec3(.02,.022,.035)*fb(p*3.+T); }
if(m==6){ float e=step(.62+.06*sin(T*2.),uv.x), f=step(uv.y,.30+.05*cos(T*2.)); c=mix(c,vec3(.725,.60,1.),e); c=mix(c,vec3(.61,.86,.37),f*e); c=mix(c,vec3(.98,.82,.36),f*(1.-e)*step(uv.x,.26)); }
if(m==7){ float v=p.y*1.0+p.x*.62-.42; float w=.06*sin(p.x*3.+T*5.)+.05*sin(p.x*5.7-T*3.); float b=smoothstep(.0,.02,v+w), k=clamp((v+w)*1.5,0.,1.); vec3 r=mix(vec3(1.,.74,.35),vec3(.97,.42,.50),smoothstep(0.,.35,k)); r=mix(r,vec3(.35,.70,.95),smoothstep(.35,.9,k)); r*=.93+.1*sin((v+w)*42.+p.x*4.); c=mix(c,r,b); }
if(m==8){ for(int i=0;i<6;i++){ float f=float(i); float x=-.95+f*.38; float a=.35*sin(T*4.+f*1.7); vec2 q=p-vec2(x,.62); float d=q.x+q.y*a; float wd=.03-.16*q.y; c+=vec3(.38,.62,.12)*exp(-d*d/(wd*wd))*smoothstep(-1.25,.1,q.y)*.26; } c+=vec3(.05,.07,.02)*gl(p-vec2(0.,-.55),vec2(1.2,.2)); }
if(m==9){ c=mix(vec3(.02,.04,.07),vec3(.17,.25,.36),smoothstep(-.6,.55,-p.y*.9+.1)); c+=vec3(.12,.16,.22)*gl(p-vec2(0.,-.28),vec2(1.,.22)); }
if(m==10){ c*=.97+.05*n(gl_FragCoord.xy*.5); float l=max(1.-smoothstep(0.,2.2/R.y,abs(uv.y-.925)),1.-smoothstep(0.,2.2/R.y,abs(uv.y-.075))); c=mix(c,vec3(.07),l*step(.05,uv.x)*step(uv.x,.95)); }
if(m==11){ vec2 q=p*24.; float w=24.*1.3/R.y; float a=max(ln(q.x,w),ln(q.y,w)), b=max(ln(q.x/5.,w/5.*1.6),ln(q.y/5.,w/5.*1.6)); c+=vec3(.55,.65,.85)*(a*.10+b*.16); c*=1.-.22*dot(p,p); }
if(m==12){ c+=vec3(.03,.09,.045)*gl(p,vec2(.9,.6)); c*=.9+.1*sin(gl_FragCoord.y*1.6/sc); c*=1.-.5*pow(length(p)*.9,3.); }
if(m==13){ vec2 q=mat2(.866,-.5,.5,.866)*(gl_FragCoord.xy/sc)/17.; float d=length(fract(q)-.5); float a=smoothstep(-.35,.95,p.x*.8-p.y*.7+.12*sin(T*4.))*.46; c=mix(c,vec3(.93,.60,.02),1.-smoothstep(a-.05,a+.05,d)); }
if(m==14){ float w=fb(vec2(p.x*1.6,p.y*22.)+3.); c*=.82+.34*w; c*=.94+.08*n(vec2(p.x*8.,p.y*240.)); c*=1.12-.5*dot(p-vec2(-.3,.3),p-vec2(-.3,.3)); }
if(m==15){ float f=fb(vec2(p.x*2.,p.y*1.6-T*6.)); c+=vec3(.62,.24,.07)*gl(p-vec2(.62,-.62),vec2(.9,.75))*(.7+.6*f); c+=vec3(.20,.07,.03)*gl(p-vec2(-.7,.2),vec2(.6)); }
gl_FragColor=vec4(c,1.); }`;
export function ground(root, T, W, H) {
  const c = document.createElement('canvas');
  c.className = 'ground';
  const q = ['paper', 'grid', 'news', 'blueprint', 'halftone', 'desk', 'tube', 'blocks'].includes(T.bg) ? 1 : 0.5;
  c.width = W * q;
  c.height = H * q;
  root.append(c);
  const gl = c.getContext('webgl', { preserveDrawingBuffer: true, antialias: false });
  const sh = (k, s) => {
    const o = gl.createShader(k);
    gl.shaderSource(o, s);
    gl.compileShader(o);
    if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(o));
    return o;
  };
  const P = gl.createProgram();
  gl.attachShader(P, sh(gl.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}'));
  gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS));
  gl.linkProgram(P);
  gl.useProgram(P);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  const a = gl.getAttribLocation(P, 'a');
  gl.enableVertexAttribArray(a);
  gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
  const u = (n) => gl.getUniformLocation(P, n),
    hex = [1, 3, 5].map((i) => parseInt((T.ground.length === 4 ? T.ground.replace(/\w/g, '$&$&') : T.ground).slice(i, i + 2), 16) / 255);
  gl.viewport(0, 0, c.width, c.height);
  gl.uniform2f(u('R'), c.width, c.height);
  gl.uniform1i(u('m'), MODES.indexOf(T.bg));
  gl.uniform3f(u('g'), ...hex);
  gl.uniform1f(u('sc'), c.height / 1080);
  const g = document.createElement('canvas');
  g.className = 'grain';
  g.width = g.height = 256;
  const x = g.getContext('2d'),
    tiles = [0, 1, 2, 3].map((k) => {
      const d = x.createImageData(256, 256);
      let s = k * 7919 + 13;
      for (let i = 0; i < d.data.length; i += 4) {
        s = (s * 1103515245 + 12345) & 0x7fffffff;
        const v = (s >> 16) & 255;
        d.data[i] = d.data[i + 1] = d.data[i + 2] = v;
        d.data[i + 3] = 255;
      }
      return d;
    });
  const urls = tiles.map((d) => {
    x.putImageData(d, 0, 0);
    return `url(${g.toDataURL()})`;
  });
  const n = document.createElement('div');
  n.className = 'grain';
  root.append(n);
  return {
    plan: { mode: MODES.indexOf(T.bg), colour: hex, part: q },
    draw(t) {
      gl.uniform1f(u('t'), t);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      const k = Math.floor(t * 12);
      n.style.backgroundImage = urls[k % 4];
      n.style.backgroundPosition = `${(k * 71) % 256}px ${(k * 37) % 256}px`;
    },
  };
}
