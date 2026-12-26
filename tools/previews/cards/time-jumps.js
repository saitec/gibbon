// best 2.75
PREVIEWS['time-jumps'] = () => {
  // One model town from one spot. Only the years change.
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c);
  const g = c.getContext('webgl', {preserveDrawingBuffer: true}), p = g.createProgram(), mk = (type, src) => {const s = g.createShader(type); g.shaderSource(s, src); g.compileShader(s); if (!g.getShaderParameter(s, g.COMPILE_STATUS)) throw Error(g.getShaderInfoLog(s)); g.attachShader(p, s)};
  mk(g.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}');
  mk(g.FRAGMENT_SHADER, `precision highp float;
float h31(vec3 p){return fract(sin(dot(p,vec3(17.1,113.5,71.7)))*43758.5);}
float h21(vec2 p){return h31(vec3(p,3.7));}
float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);vec2 e=vec2(0,1);
 return mix(mix(mix(h31(i),h31(i+e.yxx),f.x),mix(h31(i+e.xyx),h31(i+e.yyx),f.x),f.y),mix(mix(h31(i+e.xxy),h31(i+e.yxy),f.x),mix(h31(i+e.xyy),h31(i+e.yyy),f.x),f.y),f.z);}
float box(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
float seg(vec3 p,vec3 a,vec3 b){vec3 d=b-a;return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));}
uniform float era,sun,flash;
float m;vec2 cell;
float hh(vec2 c){float d=length(c-vec2(0.));float f=.55+1.7*pow(h21(c),1.3);return c.x+c.y>.5&&c.x>-1.5&&c.y>-1.5?.4+.35*h21(c):f+.3;}
bool here(vec2 c){if(abs(c.x)<.5&&abs(c.y)<.5)return era<.5;float k=h21(c+4.);return era<1.5?true:era<2.5?k>.62:false;}
float grow(){return era<2.5?.62:1.;}
float world(vec3 p){
 float d=p.y;m=1.;vec2 c=floor(p.xz/1.5+.5);
 for(int i=0;i<4;i++){vec2 o=vec2(mod(float(i),2.),floor(float(i)/2.));vec2 s=sign(p.xz-c*1.5);vec2 q2=c+o*s;vec3 q=p;q.xz-=q2*1.5;float r=length(q2);
  float curb=box(q,vec3(.58,.05,.58),.03);if(curb<d){d=curb;m=2.;cell=q2;}
  if(abs(q2.x)<.5&&abs(q2.y)<.5&&era>.5){vec3 h=q-vec3(0,.33,0);float b=box(h,vec3(.4,.33,.36),.02);float k=dot(vec2(abs(h.x),h.y),vec2(.62,.785));b=min(b,max(max(k-.42,abs(h.z)-.36),.2-h.y));float ro=max(max(k-.5,.42-k),max(abs(h.z)-.44,.12-h.y));if(b<d){d=b;m=5.;}if(ro<d){d=ro*.9;m=6.;}float ch=box(h-vec3(.22,.62,.05),vec3(.06,.2,.06),.01);if(ch<d){d=ch;m=6.;}}
  else if(here(q2)){float H_=hh(q2);float w=.36+.12*h21(q2+2.);float b=box(q-vec3(0,H_*.5,0),vec3(w,H_*.5,w),.025);b=min(b,box(q-vec3(.1,H_+.06,.05),vec3(.12,.07,.1),.01));if(b<d){d=b;m=3.;cell=q2;}}
  else {float g=grow();for(int j=0;j<3;j++){vec2 w=vec2(h21(q2+float(j)*3.1),h21(q2+float(j)*5.7+1.))-.5;vec3 z=q-vec3(w.x*.7,0,w.y*.7);float R=(.2+.1*h21(q2+float(j)))*g;float tr=max(length(z.xz)-.03,abs(z.y-.2*g)-.22*g);float le=length((z-vec3(0,.36*g+R*.6,0))*vec3(1.,.85,1.))-R;le=min(le,length(z-vec3(R*.4,.36*g+R*1.35,.02))-R*.68);le+=.022*sin(p.x*22.)*sin(p.y*19.)*sin(p.z*21.)*g;if(tr<d){d=tr;m=7.;}if(le*.8<d){d=le*.8;m=4.;cell=q2+float(j);}}}
 }
 return d;}
vec3 nw(vec3 p){vec2 e=vec2(.002,0);return normalize(vec3(world(p+e.xyy)-world(p-e.xyy),world(p+e.yxy)-world(p-e.yxy),world(p+e.yyx)-world(p-e.yyx)));}
vec3 pixel(vec2 fc){vec2 u=(fc-vec2(505,205))/225.;vec3 ro=vec3(5.6,6.4,9.6),ta=vec3(0,.45,0),w=normalize(ta-ro),x=normalize(cross(w,vec3(0,1,0))),y=cross(x,w),rd=normalize(u.x*x+u.y*y+5.5*w);
 float t=5.;for(int i=0;i<150;i++){float d=world(ro+rd*t);if(d<.0008*t||t>40.)break;t+=min(d*.8,.55);}
 vec3 p=ro+rd*t,n=nw(p);world(p);float id=m;vec2 ce=cell;vec3 al;float g=noise(p*5.);float gr=era<1.5?0.:era<2.5?.6:1.;
 if(id<1.5){al=mix(vec3(.3,.32,.35),vec3(.36,.45,.24),gr*(era>2.5?1.:.35*g))*(.85+.25*g);vec2 f=abs(fract(p.xz/1.5)-.5);float li=(step(f.x,.012)*step(.25,abs(fract(p.z*2.6)-.5))+step(f.y,.012)*step(.25,abs(fract(p.x*2.6)-.5)));al=mix(al,vec3(.8),li*(era>2.5?0.:1.)*step(.1,max(f.x,f.y)));if(era>2.5){float pa=smoothstep(.09,.07,abs(p.x-.35*sin(p.z*.9))+0.)*step(0.4,p.z);al=mix(al,vec3(.82,.72,.52),pa);}}
 else if(id<2.5){al=mix(vec3(.6,.62,.63),vec3(.42,.55,.26),era>2.5?1.:here(ce)?0.:.85)*(.88+.2*g);}
 else if(id<3.5){float hu=h21(ce+5.);al=mix(vec3(.50,.55,.61),vec3(.7,.69,.66),hu);if(n.y<.5){float a=abs(n.x)>.5?p.z:p.x;vec2 f=fract(vec2(a*4.6,p.y*3.8));float wi=step(.22,f.x)*step(f.x,.78)*step(.25,f.y)*step(f.y,.8)*step(.14,p.y);al=mix(al,vec3(.16,.22,.3),wi*.85);}}
 else if(id<4.5)al=mix(vec3(.25,.44,.2),vec3(.5,.6,.24),h21(ce+3.))*(.85+.25*noise(p*7.));
 else if(id<5.5){al=vec3(.97,.9,.82);vec3 h=p;if(n.z>.5){float dr=step(abs(h.x+.02),.08)*step(h.y,.34);float wi=step(abs(abs(h.x)-.24),.07)*step(abs(h.y-.38),.08);al=mix(al,vec3(.55,.2,.18),dr);al=mix(al,vec3(1.6,1.1,.5),wi);}}
 else if(id<6.5)al=vec3(.93,.34,.3);else al=vec3(.36,.24,.16);
 float a=sun;vec3 L=normalize(vec3(cos(a),.35+.75*sin(a),.55));vec3 sc=mix(vec3(1.35,.85,.5),vec3(1.2,1.12,1.),smoothstep(.2,1.1,sin(a)));
 float s=1.,q=.03;for(int i=0;i<50;i++){float h=world(p+n*.01+L*q);s=min(s,12.*h/q);q+=clamp(h,.02,.3);if(s<.01||q>7.)break;}
 float ao=1.;for(int i=1;i<5;i++){float h=.09*float(i);ao-=(h-world(p+n*h))*.8/float(i);}ao=clamp(ao,.2,1.);
 vec3 col=al*(max(dot(n,L),0.)*clamp(s,0.,1.)*sc*1.15+ao*(.32+.2*n.y)*vec3(.72,.86,1.1));
 vec3 sky=era>2.5?vec3(.98,.80,.62):vec3(.72,.78,.84);col=mix(col,sky,smoothstep(12.,24.,t)*.75);return col;}
void main(){vec3 c=(pixel(gl_FragCoord.xy+vec2(-.25,.25))+pixel(gl_FragCoord.xy+vec2(.25,-.25)))*.5;c=pow(clamp(c,0.,1.),vec3(.85));gl_FragColor=vec4(mix(c,vec3(1),flash),1);}`);
  g.linkProgram(p); g.useProgram(p); g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW); const at = g.getAttribLocation(p, 'a'); g.enableVertexAttribArray(at); g.vertexAttribPointer(at, 2, g.FLOAT, false, 0, 0);
  const set = (n, v) => g.uniform1f(g.getUniformLocation(p, n), v), paint = () => {g.drawArrays(g.TRIANGLES, 0, 3); g.finish()};
  add('inset:0;background:linear-gradient(90deg,#17202b 8%,#17202b00 56%)');
  const w = add('left:36px;top:140px;font:italic 700 92px/.86 Georgia,serif;letter-spacing:-.03em;color:#ffb3b8;text-shadow:0 4px 14px #0a101880');
  return t => {
    const e = t < .7 ? 0 : t < 1.35 ? 1 : t < 2.1 ? 2 : 3, a = [0, .7, 1.35, 2.1][e], u = t - a; set('era', e); set('sun', e === 3 ? mix(.5, 2.35, k(u, 0, .34)) : mix(.6, 2.2, k(u, 0, .3))); set('flash', e === 1 ? cl(1 - u / .2) : 0); paint();
    w.innerHTML = ['Today', 'One<br>change', 'Later', 'Much<br>later'][e];
  };
};
