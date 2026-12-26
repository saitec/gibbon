// best 1.25
PREVIEWS['through-the-wall'] = () => {
  // A house wall and the room behind it, marched on the graphics chip. The camera goes through and never cuts.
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
uniform float cz,hole,rays,stack,T;
float m;
float edge(vec2 p){float a=atan(p.y,p.x);vec2 b=p*vec2(2.2,4.4);float row=floor(b.y);vec2 i=vec2(floor(b.x+mod(row,2.)*.5),row);return hole*(1.+.1*sin(a*3.+1.)+.07*sin(a*7.))+(h21(i)-.5)*.42*min(hole,1.);}
vec3 sheet(int i,out float r){float f=float(i);float a=f*2.399;vec3 o=vec3(cos(a)*(1.25+.55*h21(vec2(f,1.))),.35+.85*sin(a*1.7),-3.6+1.0*sin(a));r=mix(a,0.,stack);return mix(o,vec3(0,-.42+f*.1,-3.2),stack);}
float world(vec3 p){
 float d=p.y+1.45;m=1.;                                           // floor
 float w=min(p.z+6.,min(3.1-abs(p.x),2.-p.y));if(p.z>-.1)w=p.z+6.;if(w<d){d=w;m=2.;}
 vec2 b=p.xy*vec2(2.2,4.4);b.x+=mod(floor(b.y),2.)*.5;vec2 f=abs(fract(b)-.5);float mo=max(smoothstep(.44,.49,f.x),smoothstep(.4,.48,f.y));
 float wl=abs(p.z)-.2+mo*.03*step(0.,p.z);wl=max(wl,(edge(p.xy)-length(p.xy))*.55);if(wl<d){d=wl;m=3.;}
 vec3 t=p-vec3(0,-.72,-3.2);float tb=box(t,vec3(1.,.05,.6),.03);tb=min(tb,box(vec3(abs(t.x)-.86,t.y+.38,abs(t.z)-.48),vec3(.05,.36,.05),.02));if(tb<d){d=tb;m=4.;}
 vec3 s=p-vec3(-2.05,-1.,-4.4);float so=min(box(s,vec3(.95,.3,.6),.14),min(box(s-vec3(0,.5,-.5),vec3(.95,.55,.18),.14),box(vec3(abs(s.x)-.9,s.y-.22,s.z),vec3(.17,.36,.6),.12)));if(so<d){d=so;m=5.;}
 vec3 l=p-vec3(2.2,-.3,-4.8);float la=min(length(l.xz)-.035,max(length(l.xz)-.3,abs(l.y+1.1)-.04));la=max(la,l.y-1.);float sh=max(abs(length(l.xz)-(.5-.28*(l.y-.75)))-.02,abs(l.y-1.)-.32);if(la<d){d=la;m=4.;}if(sh<d){d=sh*.8;m=6.;}
 vec3 pf=p-vec3(-1.7,.75,-5.95);float pi=box(pf,vec3(.62,.45,.05),.02);if(pi<d){d=pi;m=4.;}
 for(int i=0;i<12;i++){float r;vec3 o=sheet(i,r),q=p-o;q.xy=mat2(cos(r*.12),-sin(r*.12),sin(r*.12),cos(r*.12))*q.xy;vec3 z=mix(vec3(.36,.25,.025),vec3(.52,.025,.36),stack);float k=box(q,z,.02);if(k<d){d=k;m=20.+float(i);}}
 return d;}
vec3 nw(vec3 p){vec2 e=vec2(.0025,0);return normalize(vec3(world(p+e.xyy)-world(p-e.xyy),world(p+e.yxy)-world(p-e.yxy),world(p+e.yyx)-world(p-e.yyx)));}
float shadow(vec3 p,vec3 n,vec3 l){vec3 d=l-p;float L=length(d);d/=L;float t=.06,s=1.;for(int i=0;i<24;i++){float h=world(p+n*.02+d*t);s=min(s,8.*h/t);t+=clamp(h,.05,.6);if(s<.01||t>L-.1)break;}return clamp(s,0.,1.);}
vec3 pixel(vec2 fc){vec2 u=(fc-vec2(400,225))/225.;vec3 ro=vec3(.5*(1.-stack)*sin(T*.7),.22,cz),ta=vec3(0,-.05,cz-5.),w=normalize(ta-ro),x=normalize(cross(w,vec3(0,1,0))),y=cross(x,w),rd=normalize(u.x*x+u.y*y+2.05*w);
 float t=.02;for(int i=0;i<140;i++){float d=world(ro+rd*t);if(d<.0012*t+.0004||t>24.)break;t+=d*.85;}
 vec3 p=ro+rd*t,n=nw(p);world(p);float id=m;vec3 al=vec3(.5);float g=noise(p*7.)*.55+noise(p*30.)*.45;
 bool out_=p.z>.12;
 if(id<1.5)al=vec3(.5,.28,.14)*(.7+.5*noise(p*vec3(3.,1.,26.)))*(1.-.5*smoothstep(.94,.98,abs(fract(p.z*1.6)*2.-1.)));
 else if(id<2.5)al=vec3(.72,.5,.3)*(.94+.1*g);
 else if(id<3.5){vec2 b=p.xy*vec2(2.2,4.4);float row=floor(b.y);b.x+=mod(row,2.)*.5;vec2 f=abs(fract(b)-.5);float mo=max(smoothstep(.44,.49,f.x),smoothstep(.4,.48,f.y));al=mix(vec3(.62,.27,.19)*(.6+.75*h21(floor(b)))*(.7+.5*g),vec3(.5,.46,.44),mo);if(abs(n.z)<.7)al=vec3(.78,.36,.22)*(.6+.7*g);}
 else if(id<4.5)al=vec3(.36,.2,.11)*(.8+.4*g);else if(id<5.5)al=vec3(.2,.36,.37)*(.8+.35*g);else if(id<6.5)al=vec3(1.,.8,.5);
 else {float q=id-20.;float c=mod(floor(q+.5),4.);al=c<.5?vec3(.98,.95,.88):c<1.5?vec3(.95,.5,.32):c<2.5?vec3(.45,.75,.85):vec3(.98,.95,.88);for(int i=0;i<12;i++)if(abs(float(i)-q)<.4){float r;vec3 o=sheet(i,r),z=p-o;z.xy=mat2(cos(r*.12),-sin(r*.12),sin(r*.12),cos(r*.12))*z.xy;if(stack<.5){if(z.y>.13)al*=vec3(.42,.36,.36);else if(abs(z.y+.02)<.028&&z.x<.16&&z.x>-.28||abs(z.y+.12)<.028&&z.x<.04&&z.x>-.28)al*=.6;}}}
 float ao=1.;for(int i=1;i<5;i++){float h=.1*float(i);ao-=(h-world(p+n*h))*.8/float(i);}ao=clamp(ao,.2,1.);
 vec3 L=vec3(1.7,1.35,-4.2),d=L-p;float r=dot(d,d);d/=sqrt(r);vec3 lam=vec3(1.,.62,.27);
 vec3 col=al*lam*(max(dot(n,d),0.)*shadow(p,n,L)*6./(r+1.6)+.17*ao);
 vec3 L2=vec3(-.4,1.5,-1.6),e=L2-p;float r2=dot(e,e);e/=sqrt(r2);col+=al*vec3(1.,.72,.42)*max(dot(n,e),0.)*(.3+.7*shadow(p,n,L2))*2.1/(r2+1.2)*ao*(out_?0.:1.);
 if(out_)col=al*ao*(vec3(.2,.3,.6)*(.6+.9*max(dot(n,normalize(vec3(-.5,.7,.6))),0.)))+al*lam*.25*smoothstep(.5,0.,length(p.xy)-hole)*step(.05,hole);
 if(id>5.5&&id<6.5)col=vec3(1.5,1.02,.5);
 vec3 bx=vec3(0,-.62,-3.2);
 col+=al*vec3(.35,.75,1.)*rays*.35/(.3+dot(p-bx,p-bx))*(out_?0.:1.);
 for(int i=0;i<12;i++){float rr;vec3 q=sheet(i,rr),v=(q-bx);for(int j=0;j<1;j++){ // light from the table to every sheet
   vec3 w0=ro-bx;float a=1.,b=dot(rd,v),c=dot(v,v),dd=dot(rd,w0),ee=dot(v,w0);float den=a*c-b*b;float s=clamp((ee-b*dd)/max(den,1e-4),0.,1.);float tc=dot(bx+v*s-ro,rd);if(tc>0.&&tc<t+.05){float l=length(ro+rd*tc-bx-v*s);col+=vec3(.4,.8,1.)*rays*(1.-stack)*(.00016/(l*l+.00012)+.0022/(l+.03));}}}
 float gl=length(ro+rd*dot(L+vec3(.5,.1,-.6)-ro,rd)-L-vec3(.5,.1,-.6));if(t>length(L-ro)-.9)col+=lam*.12/(.25+gl*gl);
 return col;}
void main(){vec3 c=(pixel(gl_FragCoord.xy+vec2(-.25,.25))+pixel(gl_FragCoord.xy+vec2(.25,-.25)))*.5;c=1.-exp(-c*1.75);gl_FragColor=vec4(pow(c,vec3(.8)),1);}`);
  g.linkProgram(p); g.useProgram(p); g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW); const at = g.getAttribLocation(p, 'a'); g.enableVertexAttribArray(at); g.vertexAttribPointer(at, 2, g.FLOAT, false, 0, 0);
  const set = (n, v) => g.uniform1f(g.getUniformLocation(p, n), v), paint = () => {g.drawArrays(g.TRIANGLES, 0, 3); g.finish()};
  const w = add(`left:36px;bottom:26px;${H}font-size:80px;color:#fff;text-shadow:0 4px 16px #1a0c04cc`), bits = [...Array(16)].map((_, i) => add(`left:380px;top:200px;width:${46 + i % 3 * 16}px;height:${26 + i % 4 * 6}px;border-radius:4px;background:linear-gradient(160deg,#a8543a,#5b2a22)`));
  return t => {
    const inn = io(t, 1.5, .75); set('T', t); set('hole', 1.5 * k(t, .15, .4)); set('cz', mix(mix(4.4, 2.3, io(t, 0, .8)) - .2 * cl(t - .8), -.35, inn)); set('rays', k(t, .4, .4)); set('stack', io(t, 2, .7)); paint();
    bits.forEach((b, i) => {const u = cl((t - .15) / .55), a = i * 2.4 + .4, R = (90 + 560 * u) * (.6 + i % 5 * .16); b.style.transform = `translate(${Math.cos(a) * R}px,${Math.sin(a) * R * .7 + 260 * u * u}px) rotate(${i * 50 + u * 420}deg) scale(${.7 + u * 2})`; b.style.opacity = u > 0 && u < 1 ? 1 : 0});
    const two = t > 2.2; w.innerHTML = two ? 'One <i style="color:#c9b0ff">place</i>' : 'Forty <i style="color:#9be1ff">tabs</i>'; pop(w, t, two ? 2.3 : .45, .3);
  };
};
