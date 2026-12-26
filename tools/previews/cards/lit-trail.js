// best 2.6
PREVIEWS['lit-trail'] = () => {
  // A dark room with its floor cut open, marched on the graphics chip. The line is the only lamp.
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
uniform float go,home,T;
vec3 P(int i){if(i==0)return vec3(-1.75,.5,.1);if(i==1)return vec3(-1.75,.07,.75);if(i==2)return vec3(-.55,.07,1.25);if(i==3)return vec3(-.55,-.72,1.25);if(i==4)return vec3(2.35,-.72,1.25);if(i==5)return vec3(2.35,.07,1.25);return vec3(2.35,.35,.45);}
float m;
float world(vec3 p){
 float d=box(p-vec3(0,-.8,-2.),vec3(9.,.8,3.2),.02);
 float ch=min(seg(p,vec3(-.55,.3,1.25),P(3)),min(seg(p,P(3),P(4)),seg(p,P(4),vec3(2.35,.3,1.25))))-.17;d=max(d,-ch);m=1.;
 float pipe=max(abs(ch+.0)-.035,p.z-1.26);pipe=max(pipe,p.y-.05);if(pipe<d){d=pipe;m=5.;}
 float w=p.z+2.6;if(w<d){d=w;m=2.;}
 vec3 q=p-vec3(-1.75,1.72,-.15);q.xz=mat2(.966,-.259,.259,.966)*q.xz;
 float s=box(q,vec3(1.5,1.02,.09),.07);s=min(s,box(p-vec3(-1.75,.45,-.15),vec3(.13,.4,.08),.04));s=min(s,box(p-vec3(-1.75,.06,.0),vec3(.62,.06,.42),.05));if(s<d){d=s;m=3.;}
 vec3 h=p-vec3(2.35,.52,.2);float b=box(h,vec3(.6,.5,.5),.05);float roof=max(dot(vec2(abs(h.x),h.y),vec2(.62,.785))-.86,max(abs(h.z)-.6,.42-h.y));roof=max(roof,-(dot(vec2(abs(h.x),h.y),vec2(.62,.785))-.74));b=min(b,max(max(dot(vec2(abs(h.x),h.y),vec2(.62,.785))-.76,abs(h.z)-.5),.4-h.y));
 if(b<d){d=b;m=4.;}if(roof<d){d=roof;m=6.;}
 float f=box(p-vec3(.55,.42,-1.9),vec3(.5,.42,.35),.03);f=min(f,box(p-vec3(.55,1.12,-1.95),vec3(.05,.35,.05),.02));if(f<d){d=f;m=6.;}
 return d;}
vec3 nw(vec3 p){vec2 e=vec2(.002,0);return normalize(vec3(world(p+e.xyy)-world(p-e.xyy),world(p+e.yxy)-world(p-e.yxy),world(p+e.yyx)-world(p-e.yyx)));}
float shadow(vec3 p,vec3 n,vec3 l){vec3 d=l-p;float L=length(d);d/=L;float t=.05,s=1.;for(int i=0;i<22;i++){float h=world(p+n*.02+d*t);s=min(s,10.*h/t);t+=clamp(h,.04,.5);if(s<.01||t>L-.12)break;}return clamp(s,0.,1.);}
vec3 lamp(vec3 p,vec3 n,vec3 rd,vec3 l,vec3 c,float k){vec3 d=l-p;float r=dot(d,d);d/=sqrt(r);float s=pow(max(dot(reflect(rd,n),d),0.),18.);return c*(max(dot(n,d)*.85+.15,0.)+s*.8)/(r+k);}
vec3 lit(vec2 q){ // the screen: a wall of tabs
 vec2 u=(q+vec2(1.4,.92))/vec2(2.8,1.84);vec2 z=vec2(u.x*8.,u.y*5.),i=floor(z),f=fract(z);float on=smoothstep(.06,.1,min(min(f.x,1.-f.x),min(f.y,1.-f.y)));
 float a=h21(i);vec3 c=a<.4?vec3(1.,.42,.1):a<.7?vec3(1.,.62,.25):vec3(1.,.3,.16);c*=.55+.6*h21(i+7.);c*=.9+.25*sin(T*8.+a*40.);if(f.y>.7)c*=1.5;else c*=.72;
 return mix(vec3(.12,.03,.01),c,on);}
vec3 pixel(vec2 fc){vec2 u=(fc-vec2(400,225))/225.;float z=mix(1.0,.93,go/6.);vec3 ro=vec3(1.0,2.5,9.6)*z,ta=vec3(.25,.76,0),w=normalize(ta-ro),x=normalize(cross(w,vec3(0,1,0))),y=cross(x,w),rd=normalize(u.x*x+u.y*y+4.25*w);
 float t=4.;for(int i=0;i<130;i++){float d=world(ro+rd*t);if(d<.0012*t||t>24.)break;t+=d*.9;}
 vec3 p=ro+rd*t,n=nw(p);world(p);float id=m;vec3 al=vec3(.2,.25,.36);float g=noise(p*6.)*.6+noise(p*28.)*.4;
 if(id<1.5){al=p.y>-.03?vec3(.27,.31,.42)*(.75+.4*g)*(1.-.45*smoothstep(.96,.985,abs(fract(p.x*1.3)*2.-1.))):vec3(.2,.2,.24)*(.75+.4*g);}else if(id<2.5)al=vec3(.15,.2,.32)*(.85+.25*g);else if(id<3.5)al=vec3(.06,.07,.1);else if(id<4.5)al=vec3(.55,.56,.58);else if(id<5.5)al=vec3(.75,.5,.26);else al=vec3(.24,.27,.36);
 vec3 warm=vec3(1.,.4,.1),mint=vec3(.25,1.,.68),line=mix(warm,mint,home);
 float ao=1.;for(int i=1;i<5;i++){float h=.09*float(i);ao-=(h-world(p+n*h))*.8/float(i);}ao=clamp(ao,.15,1.);
 vec3 col=al*ao*vec3(.09,.14,.27)*(.65+.5*n.y+.25*n.x);
 vec3 sc=vec3(-1.45,1.75,1.1);col+=al*lamp(p,n,rd,sc,mix(warm*1.9,warm*.5+mint*.15,home),.8)*(.3+.7*shadow(p,n,sc))*ao;
 float glow=0.;vec3 tip=P(0);
 for(int i=0;i<6;i++){float k=clamp(go-float(i),0.,1.);if(k<=0.)break;vec3 a=P(i),b=mix(a,P(i+1),k);tip=b;
  vec3 d=b-a;float s=clamp(dot(p-a,d)/dot(d,d),0.,1.);col+=al*lamp(p,n,rd,a+d*s+vec3(0,.02,.05),line*.09,.05)*ao;
  vec3 w0=ro-a;float bb=dot(rd,d),cc=dot(d,d),ee=dot(d,w0);float sg=clamp((ee-bb*dot(rd,w0))/max(cc-bb*bb,1e-4),0.,1.);vec3 q=a+d*sg;float tt=dot(q-ro,rd),r=length(ro+rd*tt-q);float vis=smoothstep(-.5,-.1,t-tt);glow=max(glow,vis*(.0011/(r*r+.00022)+.028/(r+.05)*exp(-r*2.6)));}
 if(id>2.5&&id<3.5){vec3 q=p-vec3(-1.75,1.72,-.15);q.xz=mat2(.966,-.259,.259,.966)*q.xz;if(q.z>.08&&abs(q.x)<1.4&&abs(q.y)<.92)col=lit(q.xy)*mix(1.15,.22,home);}
 if(id>3.5&&id<4.5){vec3 h=p-vec3(2.35,.52,.2);if(h.z>.45){float win=step(abs(h.x),.33)*step(abs(h.y-.06),.27)*step(.022,abs(h.x))*step(.022,abs(h.y-.06));col=mix(col,vec3(.75,1.,.88)*1.25,win*home);}}
 vec3 hl=vec3(2.35,.7,1.35);col+=al*home*lamp(p,n,rd,hl,mint*1.5,.5)*ao;
 col+=home*mint*.05/(.12+pow(length(ro+rd*dot(hl-ro,rd)-hl),2.));
 float ti=dot(tip-ro,rd);if(ti<t+.2&&home<.5&&go>0.)glow+=.02/(pow(length(ro+rd*ti-tip),2.)+.008);
 col+=line*glow+vec3(1.)*smoothstep(1.,4.,glow)*.8;
 return col;}
void main(){vec3 c=(pixel(gl_FragCoord.xy+vec2(-.25,.25))+pixel(gl_FragCoord.xy+vec2(.25,-.25)))*.5;c=1.-exp(-c*1.7);gl_FragColor=vec4(pow(c,vec3(.82)),1);}`);
  g.linkProgram(p); g.useProgram(p); g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW); const at = g.getAttribLocation(p, 'a'); g.enableVertexAttribArray(at); g.vertexAttribPointer(at, 2, g.FLOAT, false, 0, 0);
  const set = (n, v) => g.uniform1f(g.getUniformLocation(p, n), v), paint = () => {g.drawArrays(g.TRIANGLES, 0, 3); g.finish()};
  const w = add(`right:44px;top:34px;${H}font-size:84px;color:#fff;text-align:right`);
  return t => {
    const u = cl((t - .2) / 1.55); set('T', t); set('go', [0, .5, 1.1, 1.8, 3, 4.2, 5, 6].reduce((_, v, i, a) => {const x = u * 7, n = Math.min(6, Math.floor(x)); return mix(a[n], a[n + 1], x - n)}, 0)); set('home', io(t, 1.75, .35)); paint();
    const two = t > 1.75; w.innerHTML = two ? '<i style="color:#7dffc9">One</i> place' : '<i style="color:#ff9a4d">Forty</i> tabs'; pop(w, t, two ? 1.8 : -1, .3);
  };
};
