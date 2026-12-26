// best 2.25
PREVIEWS['squeeze-test'] = () => {
  // One real little 3D course, marched on the graphics chip. The camera and the light never move.
  const c = document.createElement('canvas'); c.width = 800; c.height = 450; c.style.cssText = 'position:absolute;inset:0'; S.append(c);
  const g = c.getContext('webgl', {preserveDrawingBuffer: true}), mk = (type, src) => {const s = g.createShader(type); g.shaderSource(s, src); g.compileShader(s); if (!g.getShaderParameter(s, g.COMPILE_STATUS)) throw Error(g.getShaderInfoLog(s)); g.attachShader(p, s)}, p = g.createProgram();
  mk(g.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}');
  mk(g.FRAGMENT_SHADER, `precision highp float;
uniform float y0,len,rad,sq; // the glass: middle, half length, thickness, how much it gives
float h31(vec3 p){return fract(sin(dot(p,vec3(17.1,113.5,71.7)))*43758.5);}
float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);vec2 e=vec2(0,1);
 return mix(mix(mix(h31(i),h31(i+e.yxx),f.x),mix(h31(i+e.xyx),h31(i+e.yyx),f.x),f.y),mix(mix(h31(i+e.xxy),h31(i+e.yxy),f.x),mix(h31(i+e.xyy),h31(i+e.yyy),f.x),f.y),f.z);}
float ring(vec3 p,float y,float hole){float r=length(p.xz);vec2 q=abs(vec2(r-(hole+1.12)*.5,p.y-y))-vec2((1.12-hole)*.5-.09,.09);return length(max(q,0.))+min(max(q.x,q.y),0.)-.09;}
float m; // what was hit
float world(vec3 p){
 float r=ring(p,1.6,.7);r=min(r,ring(p,.25,.54));r=min(r,ring(p,-1.1,.4));
 float d=r;m=1.;
 vec3 b=abs(p-vec3(0,-2.95,0))-vec3(1.45,.75,1.3);float bl=length(max(b,0.))+min(max(b.x,max(b.y,b.z)),0.)-.07;
 bl=max(bl,-(length(p.xz)-.46)); if(bl<d){d=bl;m=2.;}
 float rim=length(vec2(length(p.xz)-.48,p.y+2.12))-.045; if(rim<d){d=rim;m=3.;}
 vec3 q=p-vec3(0,0,-1.32);float po=max(length(q.xz)-.1,abs(q.y-.0)-2.4);
 vec3 a=p;a.z+=1.2;a.y=min(abs(a.y-1.6),min(abs(a.y-.25),abs(a.y+1.1)));po=min(po,max(length(a.xy)-.07,abs(a.z)-.17)); if(po<d){d=po;m=3.;}
 float fl=p.y+3.75;if(fl<d){d=fl;m=4.;} float w=p.z+6.;if(w<d){d=w;m=4.;}
 return d;}
float wide(float y){ // a soft drop that has to go through each hole
 float u=(y-y0)/len; float r=rad*sqrt(max(1.-u*u,0.)); r*=1.+.12*u;
 float lim=9.; 
 lim=min(lim,.67+max(abs(y-1.6)-.12,0.)*1.9);lim=min(lim,.5+max(abs(y-.25)-.12,0.)*1.9);lim=min(lim,.36+max(abs(y+1.1)-.12,0.)*1.9);lim=min(lim,.43+max(y+2.1,0.)*1.6);
 return -log(exp(-r*14.)+exp(-lim*14.))/14.;}
float glass(vec3 p){float dy=abs(p.y-y0)-len;if(dy>.1)return dy;return (length(p.xz)-wide(p.y))*.42;}
vec3 nw(vec3 p){vec2 e=vec2(.002,0);return normalize(vec3(world(p+e.xyy)-world(p-e.xyy),world(p+e.yxy)-world(p-e.yxy),world(p+e.yyx)-world(p-e.yyx)));}
vec3 ng(vec3 p){vec2 e=vec2(.004,0);return normalize(vec3(glass(p+e.xyy)-glass(p-e.xyy),glass(p+e.yxy)-glass(p-e.yxy),glass(p+e.yyx)-glass(p-e.yyx)));}
const vec3 L=vec3(-.56,.68,.47);
float shade(vec3 p,vec3 n){float t=.04,s=1.;for(int i=0;i<44;i++){vec3 q=p+n*.02+L*t;float d=world(q);s=min(s,9.*d/t);vec3 z=(q-vec3(0,y0,0))/vec3(rad,len,rad);float k=(length(z)-1.)*min(rad,len);s=min(s,.4+max(0.,7.*k/t));t+=clamp(d,.035,.22);if(s<.01||t>7.)break;}return smoothstep(0.,1.,s);}
vec3 look(vec3 ro,vec3 rd){float t=0.;for(int i=0;i<110;i++){float d=world(ro+rd*t);if(d<.002*t+.0005||t>30.)break;t+=d*.92;}
 vec3 p=ro+rd*t,n=nw(p);world(p);float id=m;vec3 al;
 float g1=noise(p*9.)*.6+noise(p*24.)*.4,g2=noise(p*55.);
 if(id<1.5){al=vec3(.31,.312,.32)*(.72+.6*g1)+step(.8,g2)*.07;n=normalize(n+.22*(vec3(noise(p*26.),noise(p*26.+9.),noise(p*26.+19.))-.5));}
 else if(id<2.5){al=vec3(.70,.65,.575)*(.9+.17*g1)-step(.86,g2)*.05;n=normalize(n+.08*(vec3(noise(p*20.),noise(p*20.+9.),noise(p*20.+19.))-.5));}
 else if(id<3.5)al=vec3(.72,.42,.24);else al=vec3(.66,.60,.535);
 float ao=1.;for(int i=1;i<5;i++){float h=.09*float(i);ao-=(h-world(p+n*h))*.95/float(i);}ao=clamp(ao,.18,1.);
 float df=max(dot(n,L),0.)*shade(p,n),sky=.5+.5*n.y;
 vec3 col=al*(df*vec3(1.22,1.1,.95)+ao*(.3+.26*sky)*vec3(.92,.98,1.08));
 if(id>2.5&&id<3.5){vec3 r=reflect(rd,n);col=col*.75+vec3(1,.75,.5)*(pow(max(dot(r,L),0.),24.)*.9+smoothstep(.1,.8,r.y)*.22)*ao;}
 if(id>3.5){col=mix(col,vec3(.70,.64,.575),smoothstep(7.,15.,t)*.6);}
 return col;}
vec3 pixel(vec2 f){vec2 u=(f-vec2(535.,225.))/225.;vec3 ro=vec3(1.2,3.2,8.8),ta=vec3(0,.36,0),w=normalize(ta-ro),x=normalize(cross(w,vec3(0,1,0))),y=cross(x,w),rd=normalize(u.x*x+u.y*y+3.3*w);
 float t=6.;bool hit=false;for(int i=0;i<150;i++){float d=glass(ro+rd*t);if(d<.0015){hit=true;break;}t+=d;if(t>13.)break;}
 float tw=0.;for(int i=0;i<90;i++){float d=world(ro+rd*tw);if(d<.002||tw>14.)break;tw+=d;}
 if(!hit||tw<t)return look(ro,rd);
 vec3 p=ro+rd*t,n=ng(p),r=refract(rd,n,.76);if(dot(r,r)<.1)r=rd;
 vec3 back=look(p+r*.05,r);float fr=pow(1.-max(dot(-rd,n),0.),2.6);vec3 rf=reflect(rd,n);
 vec3 tint=mix(vec3(.42,.86,.98),vec3(.02,.34,.6),fr);
 vec3 col=back*tint*1.05+vec3(.0,.10,.15);
 float win=smoothstep(.62,.68,dot(rf,normalize(vec3(-.5,.55,.68))));win*=step(.028,abs(dot(rf,normalize(vec3(.8,.1,-.5)))+.02));
 col+=win*.75+smoothstep(.0,.9,rf.y)*fr*.55; col+=pow(max(dot(rf,normalize(vec3(.8,.2,.5))),0.),30.)*.4; col=mix(col,vec3(.86,.96,1.),fr*.28);
 return col;}
void main(){vec3 c=pixel(gl_FragCoord.xy+vec2(-.25,.25))+pixel(gl_FragCoord.xy+vec2(.25,-.25));c*=.5;c=pow(clamp(c,0.,1.),vec3(.88));gl_FragColor=vec4(c,1);}`);
  g.linkProgram(p); g.useProgram(p); g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW); g.enableVertexAttribArray(0); g.bindAttribLocation(p, 0, 'a'); g.vertexAttribPointer(0, 2, g.FLOAT, false, 0, 0);
  const set = (n, v) => g.uniform1f(g.getUniformLocation(p, n), v);
  const w = add(`left:44px;top:118px;width:330px;${H}font-size:104px;color:#fff;text-shadow:0 5px 16px #54402a88`);
  const drop = (t, a, from, to) => {const x = cl((t - a) / .28); return mix(from, to, x * x)};
  return t => {
    let y, l = .78, r = .74, word;
    if (t < .85) {y = drop(t, -.05, 4.4, 2.3) + .06 * Math.sin(Math.max(0, t - .25) * 26) * Math.exp(-Math.max(0, t - .25) * 9); l = .74 - .08 * k(t, .23, .2); r = .92; word = 'Forty<br>tabs'}
    else if (t < 1.65) {const u = t - .85; y = drop(u, -.05, 4.4, 2.2) - 1.22 * io(u, .28, .24) - .06 * k(u, .52, .3); l = .86; r = .84; word = 'Fewer<br>tabs'}
    else {const u = t - 1.65; y = drop(u, -.05, 4.4, 2.1) - 1.6 * io(u, .2, .3) - .75 * io(u, .5, .5) - 3 * io(u, 1.05, .42); l = mix(.9, 1.2, io(u, .25, .3)); r = .8; word = 'One<br>place'}
    set('y0', y); set('len', l); set('rad', r); g.drawArrays(g.TRIANGLES, 0, 3); g.finish();
    w.innerHTML = word; const a = t < .85 ? -1 : t < 1.65 ? .85 : 1.65; pop(w, t, a, .25);
  };
};
