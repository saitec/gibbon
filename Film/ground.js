// The room each look happens in: one small fragment shader with a light for every look, plus moving grain so nothing bands.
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
  'glow',
  'sketch',
  'studio',
  'bloom',
  'squared',
  'hide',
  'room',
  'signal',
  'citrus',
  'dusklight',
  'lime',
  'cells',
  'slats',
  'aged',
  'sundesk',
  'mesh',
  'rays',
  'skyline',
  'mat',
  'strip',
  'kraft',
  'ruled',
  'slate',
  'fable',
  'cubes',
  'soft',
  'bench',
  'chart',
  'stars',
  'mosaic',
  'kiln',
];
const FS = `precision highp float; uniform vec2 R; uniform float t,sc; uniform int m; uniform vec3 g;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
float fb(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n(p);p=p*2.03+7.1;a*=.5;}return s;} float gl(vec2 p,vec2 r){p/=r;return exp(-dot(p,p));}
float ln(float x,float w){return 1.-smoothstep(0.,w,abs(fract(x+.5)-.5));}
void main(){ vec2 uv=gl_FragCoord.xy/R, p=(gl_FragCoord.xy-.5*R)/R.y; vec3 c=g; float T=t*.06,A=R.x/R.y;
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
if(m==16){ c=mix(vec3(.05,.028,.014),vec3(.10,.05,.02),smoothstep(-.5,.5,p.y)); c+=vec3(.62,.30,.08)*gl(p-vec2(-.55,.22+.02*sin(T*3.)),vec2(.55,.42))*.75; c+=vec3(.25,.12,.04)*gl(p-vec2(.7,-.2),vec2(.4,.5))*.5; for(int i=0;i<7;i++){ float f=float(i); vec2 q=p-vec2(-.8+1.6*h(vec2(f,2.)),.05+.38*h(vec2(f,7.))+.008*sin(T*5.+f)); float r=.022+.035*h(vec2(f,4.)); c+=vec3(1.,.58,.22)*(1.-smoothstep(r*.86,r,length(q)))*.075; } }
if(m==17){ c*=.975+.035*n(gl_FragCoord.xy/sc*.22)+.04*fb(p*4.); float y=p.y+.36+.004*sin(p.x*9.); c=mix(c,c*vec3(.90,.885,.86),step(y,0.)); c=mix(c,vec3(.07,.045,.04),1.-smoothstep(.0022,.0036,abs(y))); }
if(m==18){ float d=length(p*vec2(.62,.86)); c=mix(vec3(.975),vec3(.36),smoothstep(.12,.74,d)); c+=.012*fb(p*3.+T); }
if(m==19){ c=vec3(0.); c+=vec3(.11)*gl(p-vec2(0.,.02+.01*sin(T*3.)),vec2(.62,.26)); }
if(m==20){ vec2 q=p*8.; float w=1.5/R.y*8.*sc; float l=max(ln(q.x,w*1.4),ln(q.y,w*1.4)); float v=smoothstep(1.05,.55,length(p*vec2(.8,1.5))); c=mix(c,vec3(.78,.79,.78),l*.6*v); float d=length(p-vec2(.35*A,.46)); c=mix(c,vec3(.043,.51,.965),1.-smoothstep(.30,.302,d)); c=mix(c,vec3(.98),(1.-smoothstep(.002,.004,abs(d-.325)))*0.); c=mix(c,vec3(.80,.82,.82),1.-smoothstep(.0016,.003,abs(d-.36-.01*sin(T*3.)))); }
if(m==21){ vec2 q=p*46.; float a=n(q),b=n(q+vec2(.35,-.45)); c=vec3(.028)+vec3(.085)*max(0.,a-b)*(.35+gl(p-vec2(0.,.4),vec2(.9,.5))); float x=abs(p.x)/(.05+.52*(.5-p.y)); c+=vec3(.72,.05,.05)*(1.-smoothstep(.90,1.02,x))*(.30+.35*smoothstep(-.6,.5,p.y))*(.85+.3*a)*(.94+.06*sin(T*20.)); }
if(m==22){ c=mix(vec3(.022,.032,.048),vec3(.075,.105,.145),smoothstep(-.55,.4,p.y)); c+=vec3(.05,.06,.075)*step(.5,fract(p.x*1.7+.2))*smoothstep(-.15,.1,p.y)*.35; vec2 q=p-vec2(.30*A,.26); float d=length(q); c=mix(c,vec3(1.,.80,.60),(1.-smoothstep(.105,.122,d))*.9); c+=vec3(.55,.28,.13)*exp(-d*d*16.)*.55; c+=vec3(.40,.02,.05)*gl(p-vec2(-.8,-.45),vec2(.5,.4))*.45; }
if(m==23){ float f=-.24; c=mix(vec3(.045,.035,.027),vec3(.115,.082,.06),smoothstep(-.5,.45,p.y)); c+=vec3(.42,.20,.07)*gl(p-vec2(-.72,.2),vec2(.42,.5))*.55; vec2 q=p*13.; float w=13.*1.5/R.y*sc; if(p.y>f){ c+=vec3(.16)*max(ln(q.x,w),ln(q.y,w))*.55; vec2 z=abs(fract(q+.5)-.5); c+=vec3(.5)*step(max(z.x,z.y),.11)*step(min(z.x,z.y),w)*.6; } else { float d=.13/(f-p.y+.004); vec2 g2=vec2(p.x*d*9.,d*6.+T*3.); float l=max(ln(g2.x,.05+d*.03),ln(g2.y,.05+d*.03)); c=vec3(.03,.035,.012)+vec3(.42,.70,.02)*l*smoothstep(1.9,.25,d)*.75; } }
if(m==24){ c=mix(vec3(.068,.070,.074),vec3(.135,.092,.055),smoothstep(.5,-.5,p.y)); vec2 q=p*15.; float w=15.*1.5/R.y*sc; c+=vec3(.9,.8,.62)*max(ln(q.x,w),ln(q.y,w))*.055; vec2 b=p-vec2(.22*A,-1.18); float d=length(b); float e=.86+.0015*sin(b.x*17.); float pore=n(b*62.)*.6+n(b*120.)*.4; vec3 o=mix(vec3(.80,.27,.015),vec3(1.,.56,.12),smoothstep(-.2,.75,b.x*.3+b.y*.75)); o*=.80+.34*pore; c=mix(c,o,1.-smoothstep(e-.003,e,d)); }
if(m==25){ c=mix(vec3(.028,.018,.013),vec3(.12,.062,.028),smoothstep(-.5,.5,p.y)); float a=fb(vec2(p.x*1.6+T*.8,p.y*2.6-T*.3)); c+=vec3(.62,.36,.08)*smoothstep(.42,.95,a)*smoothstep(.02,-.6,p.y)*.55; c+=vec3(.85,.52,.12)*gl(p-vec2(.62,.42),vec2(.42,.34))*.42; }
if(m==26){ float d=length(p*vec2(.9,1.)); c=mix(vec3(.90,1.,.32),vec3(.66,.81,.05),smoothstep(0.,.85,d)); vec2 q=gl_FragCoord.xy/sc/24.; q.x+=.5*step(.5,fract(q.y*.5)); float r=length(fract(q)-.5); vec2 z=(floor(q)+.5)*24.*sc; vec2 zp=(z-.5*R)/R.y; float a=.40*pow(.5+.5*sin(length(zp)*13.-T*16.),2.)*smoothstep(.10,.5,length(zp)); c=mix(c,vec3(.55,.70,.03),1.-smoothstep(a-.05,a+.05,r)); }
if(m==27){ vec2 q=p*20.; float w=20.*1.4/R.y*sc; vec2 i=floor(q+.5); float b=h(i*1.7+3.); float near=gl((i/20.)-vec2(.55,-.32),vec2(.42,.26)); float on=step(1.-near*.72,b); c=mix(vec3(0.),vec3(.043,.435,.87)*(.65+.35*sin(T*8.+b*20.)),on*.9); c=max(c,vec3(.17)*max(ln(q.x,w),ln(q.y,w))); }
if(m==28){ c=vec3(.012); float l=ln(p.x*17.,.10); c+=vec3(.055)*l*smoothstep(-.6,.4,p.y); c+=vec3(1.,.80,.19)*gl(p-vec2(0.,-.62),vec2(.72+.03*sin(T*3.),.24))*.42; }
if(m==29){ float a=fb(p*2.6),b=n(gl_FragCoord.xy/sc*.4); c=mix(vec3(.90,.865,.66),vec3(.80,.765,.53),smoothstep(.3,.8,a)); c*=.97+.05*b; c*=1.-.34*smoothstep(.45,1.05,length(p*vec2(.72,1.15))); float d=length(p-vec2(.34*A,.20)); c=mix(c,vec3(.792,.871,0.),1.-smoothstep(.235,.237,d)); }
if(m==30){ c*=.985+.02*n(gl_FragCoord.xy/sc*.3); vec2 q=mat2(.80,-.60,.60,.80)*p; float s=0.; for(int i=0;i<5;i++){ float f=float(i); vec2 z=q-vec2(-.55+f*.27+.012*sin(T*6.+f),.10-f*.05); z=mat2(.92,-.39,.39,.92)*z; s=max(s,gl(z,vec2(.035+.012*f,.34))); } s=max(s,.7*gl(q-vec2(.1,-.5),vec2(1.2,.07))); c=mix(c,c*vec3(.74,.72,.72),s*.62); c+=vec3(.05,.045,.03)*gl(p-vec2(-.5,.4),vec2(.6));  }
if(m==31){ float f=-.22; c=mix(vec3(.045,.030,.026),vec3(.10,.062,.050),smoothstep(-.3,.5,p.y)); vec2 q=p*vec2(7.,7.); float w=7.*1.5/R.y*sc; float fade=smoothstep(.42,-.35,p.x/A+.03*sin(T*3.)); if(p.y>f){ float l=max(ln(q.x,w),max(ln(q.y,w),ln(q.x+q.y,w))); c+=vec3(1.,.9,.78)*l*.32*fade; } else { c=mix(vec3(.055,.034,.028),vec3(.03,.02,.018),(f-p.y)*3.); c+=vec3(1.,.48,.17)*gl(p-vec2(.45,f),vec2(.5,.13))*.42; } c+=vec3(1.,.48,.17)*exp(-abs(p.x-.41*A+.35*p.y)*220.)*.8*step(f,p.y); }
if(m==32){ vec2 q=p-vec2(0.,.06); float a=q.x==0.?1.5708:atan(q.y/q.x); float k=sin(a*24.+T*1.6); vec3 lo=vec3(.055,.36,.41),hi=vec3(.095,.51,.555); c=mix(lo,hi,smoothstep(-.06,.06,k)); vec2 g2=mat2(.707,-.707,.707,.707)*gl_FragCoord.xy/sc/13.; float d=length(fract(g2)-.5); c=mix(c,vec3(.04,.29,.33),(1.-smoothstep(.20,.28,d))*.55*smoothstep(.10,.55,length(q))); }
if(m==33){ c=mix(vec3(.62,.60,.43),vec3(.075,.40,.44),smoothstep(-.32,.30,p.y)); vec2 s=p-vec2(.24*A,.13+.004*sin(T*4.)); float d=length(s); c+=vec3(.9,.55,.22)*exp(-d*d*11.)*.55; c=mix(c,mix(vec3(1.,.54,.36),vec3(1.,.82,.45),smoothstep(-.15,.15,s.y)),1.-smoothstep(.158,.161,d)); for(int i=0;i<2;i++){ float f=float(i); float x=p.x*(7.+f*2.5)+f*3.3; float b=floor(x); float top=-.23+f*-.09+.26*h(vec2(b,f+2.))*(1.-f*.45); float on=step(p.y,top)*step(.05,fract(x)); vec3 w=mix(vec3(.075,.34,.37),vec3(.04,.24,.275),f); vec2 z=vec2(fract(x)*4.,p.y*30.); float lit=step(.62,h(floor(z)+b*3.))*step(.28,fract(z.x))*step(fract(z.x),.72)*step(.3,fract(z.y))*step(fract(z.y),.7)*step(.5,z.x)*step(z.x,3.6); c=mix(c,mix(w,vec3(1.,.80,.45),lit*(.75-.25*f)),on); } c=mix(c,vec3(.032,.17,.195),step(p.y,-.425)); }
if(m==34){ vec2 q=p*23.; float w=23.*1.4/R.y*sc; float a=max(ln(q.x,w),ln(q.y,w)),b=max(ln(q.x/5.,w/5.*1.7),ln(q.y/5.,w/5.*1.7)); c*=.93+.13*fb(p*3.); c+=vec3(.62,.72,.9)*(a*.075+b*.17); c+=vec3(.5,.6,.8)*ln((q.x-q.y)/10.,w*.12)*.09; c+=vec3(.16,.21,.30)*gl(p-vec2(-.5,.45),vec2(.8,.55)); c*=1.-.45*smoothstep(.4,1.05,length(p*vec2(.75,1.))); }
if(m==35){ c*=.985+.02*n(gl_FragCoord.xy/sc*.35); float e=.70+.012*sin(T*3.); float x=p.x/(R.x/R.y); c=mix(c,vec3(1.,.42,.102),step(e-.36,x)); c*=1.-.07*dot(p,p); }
if(m==36){ float r=.5+.5*sin(p.x*190.); c*=.90+.12*r; c*=.88+.20*fb(vec2(p.x*3.,p.y*9.)+2.); c*=.96+.07*n(gl_FragCoord.xy/sc*.5); float y=p.y+.33+.006*n(vec2(p.x*22.,1.)); float e=step(y,0.); c=mix(c,vec3(.80,.60,.40)*(.86+.14*fb(p*5.)),e); float wv=abs(y+.014-.009*sin(p.x*120.)); c=mix(c,vec3(.40,.26,.15),(1.-smoothstep(.0022,.004,wv))*step(-.028,y)*step(y,0.)); c*=1.-.30*gl(vec2(0.,y+.045),vec2(4.,.022))*e; c*=1.-.35*dot(p*vec2(.6,1.),p*vec2(.6,1.)); }
if(m==37){ c*=.985+.02*n(gl_FragCoord.xy/sc*.4); float w=13.*1.8/R.y*sc; float l=ln(p.y*13.+.25,w); c=mix(c,vec3(.62,.74,.88),l*.62); float x=p.x+.5*R.x/R.y; c=mix(c,vec3(.92,.45,.45),(1.-smoothstep(.0012,.0026,abs(x-.055*A)))*.8); vec2 z=vec2(x-.024*A,fract(p.y*3.+.5)/3.-.1667); c=mix(c,vec3(.70,.69,.67),1.-smoothstep(.0135,.0155,length(z))); c*=1.-.09*dot(p,p); }
if(m==38){ float a=fb(p*vec2(1.6,3.)+3.),b=fb(mat2(.88,-.47,.47,.88)*p*vec2(2.,14.)); c*=.86+.26*a; c+=vec3(.12)*smoothstep(.48,.85,b)*smoothstep(.35,.7,a); c+=vec3(.025)*n(gl_FragCoord.xy/sc*.6); }
if(m==39){ float y=p.y; c=mix(vec3(.17,.19,.25),vec3(.035,.042,.075),smoothstep(-.25,.45,y)); float d=length(p-vec2(.41*A,.33)); c=mix(c,vec3(.93,.89,.74)*(.86+.18*fb(p*14.)),1.-smoothstep(.088,.091,d)); c+=vec3(.40,.38,.30)*exp(-d*d*17.)*.42; for(int i=0;i<4;i++){ float f=float(i); float r=-.02-f*.115+(.21-.03*f)*(fb(vec2(p.x*(1.5+f*.5)+f*5.3,1.))-.45); float e=smoothstep(r+.003,r-.003,y); vec3 w=mix(vec3(.16,.18,.235),vec3(.022,.026,.042),f/3.); w+=vec3(.09,.10,.13)*smoothstep(r-.02,r-.20,y)*fb(vec2(p.x*2.-T*(1.+f),y*5.))*(1.4-f*.35); c=mix(c,w,e); } }
if(m==40){ vec2 q=floor(p*54.)/54.; c=mix(vec3(.72,.88,1.),vec3(.36,.63,.98),smoothstep(-.25,.5,q.y)); vec2 z=vec2(q.x*1.1+T*.5,q.y*3.2); float cl_=step(.60,n(floor(z*8.)/8.*2.6+4.))*step(.03,q.y); c=mix(c,vec3(1.),cl_*.55); float u=.062; float x=floor(p.x/u); float top=-.30+u*floor(2.6*n(vec2(x*.23,3.))-.5); vec2 px=floor(p/u*8.); float r=h(px); if(p.y<top){ float dp=top-p.y; vec3 g2=dp<u*(.24+.12*step(.5,h(vec2(px.x,1.))))?vec3(.40,.68,.25):vec3(.50,.35,.23); c=g2*(.84+.28*r); vec2 ed=fract(vec2(p.x,p.y-top)/u); c*=1.-.13*step(min(min(ed.x,1.-ed.x),min(ed.y,1.-ed.y)),.035); } }
if(m==41){ float y=p.y+.17+.03*sin(p.x*2.4+.6); vec3 a=mix(vec3(.985,.86,.75),vec3(.96,.74,.63),smoothstep(-.1,.55,p.y)); vec3 b=mix(vec3(.93,.60,.48),vec3(.86,.50,.40),smoothstep(0.,-.4,y)); c=mix(a,b,smoothstep(.004,-.004,y)); c*=1.-.16*exp(-abs(y)*15.)*step(y,0.); c+=vec3(.10,.09,.07)*gl(p-vec2(-.45,.35+.01*sin(T*3.)),vec2(.5,.4)); c*=.985+.025*fb(p*9.); }
if(m==42){ float y=p.y+.20; c=mix(vec3(.62,.645,.67),vec3(.80,.82,.835),smoothstep(-.1,.55,p.y+.12*gl(p,vec2(.7,.6)))); c=mix(c,mix(vec3(.74,.755,.77),vec3(.50,.52,.545),smoothstep(0.,-.34,y)),smoothstep(.09,-.09,y)); c+=vec3(.12)*gl(p-vec2(0.,.12),vec2(.72,.42)); float x=p.x*20.; float w=20.*1.5/R.y*sc; float k=ln(x,w)*step(.462-.014*step(.5,ln(x/5.,w/5.)),abs(p.y)); c=mix(c,vec3(.93,.36,.12),k*.75); }
if(m==43){ vec2 q=p*1.55+vec2(2.3+T*.05,5.1); float a=fb(q)+.35*fb(q*2.7)-.17; float s=smoothstep(.500,.504,a); vec3 sea=mix(vec3(.30,.60,.72),vec3(.44,.72,.80),smoothstep(.30,.50,a)); vec3 land=mix(vec3(.93,.87,.70),vec3(.80,.77,.55),smoothstep(.52,.74,a)); c=mix(sea,land,s); c=mix(c,vec3(.36,.30,.22),(1.-smoothstep(.0,.0045,abs(a-.502)))*.8); c=mix(c,vec3(1.),ln(a*26.,.10)*.16*(1.-s)); float w=4.*1.6/R.y*sc; c=mix(c,vec3(1.),max(ln(p.x*4.,w),ln(p.y*4.+.1*p.x*p.x*4.,w))*.32); c*=.975+.03*n(gl_FragCoord.xy/sc*.4); }
if(m==44){ c=vec3(.008,.010,.022); float a=fb(p*2.1+vec2(T*.12,3.)),b=fb(p*3.3+vec2(9.,-T*.1)); c+=vec3(.10,.13,.30)*smoothstep(.42,.9,a)*1.1+vec3(.26,.11,.16)*smoothstep(.55,.95,b)*.75; for(int i=0;i<3;i++){ float f=float(i); vec2 q=p*(26.+f*22.)+f*7.; vec2 k=floor(q); float r=h(k+f); vec2 o=fract(q)-.5-.36*vec2(h(k+3.),h(k+5.))+.18; float tw=.72+.28*sin(T*(16.+r*20.)+r*40.); c+=vec3(.9,.94,1.)*step(.86,r)*exp(-dot(o,o)*(160.+f*60.))*(1.-f*.22)*tw; } float d=length(p-vec2(.34,-1.27)); float rim=1.-smoothstep(.935,.938,d); vec3 g2=mix(vec3(.02,.05,.12),vec3(.18,.40,.66),smoothstep(.80,.94,d))*(.75+.5*fb(p*6.+vec2(T*.4,0.))); c=mix(c,g2,rim); c+=vec3(.30,.58,1.)*exp(-max(0.,d-.937)*26.)*.42*(1.-rim); }
if(m==45){ vec2 q=p*17.; vec2 k=floor(q); float b=h(k*1.3),v=h(floor(k/vec2(1.,2.))+9.),u=h(floor(k/vec2(2.,1.))+21.); float tone=.032+.055*step(.55,v)*v+.075*step(.72,u)*u; vec2 e=abs(fract(q)-.5); float join=step(.42,max(e.x,e.y)); float r=length(max(e-.27,0.)); c=vec3(.012)+vec3(1.,1.02,1.05)*tone*(1.-smoothstep(.19,.215,r)); c+=vec3(.07)*(1.-smoothstep(.0,.03,abs(r-.19)))*smoothstep(-.1,.4,fract(q).y-.35)*step(.4,b); c*=.62+1.05*gl(p-vec2(.4*sin(T*2.),.28),vec2(.85,.55)); }
if(m==46){ vec2 q=mat2(.86,-.51,.51,.86)*p; float b=smoothstep(-.35,.55,sin(q.x*6.2+.5+T*.7)*.6+.4*fb(p*2.2)); c=mix(vec3(.46,.075,.018),vec3(.93,.43,.15),b); vec2 z=p*12.; vec2 e=abs(fract(z+.5)-.5); float w=12.*1.5/R.y*sc; c+=vec3(1.,.8,.62)*step(max(e.x,e.y),.12)*step(min(e.x,e.y),w)*.42; c+=vec3(1.,.78,.58)*(1.-smoothstep(.0012,.0026,abs(p.y-p.x*.9+.12)))*.35; c*=1.-.22*dot(p,p); }
gl_FragColor=vec4(c,1.); }`;
export function ground(root, T, W, H) {
  const c = document.createElement('canvas');
  c.className = 'ground';
  // The soft ones are drawn at half size and lose nothing.
  const q = ['spot', 'window', 'mist', 'horizon', 'ribbon', 'beams', 'classic', 'ember', 'glow', 'studio', 'bloom', 'dusklight', 'slats', 'soft'].includes(T.bg) ? 0.5 : 1;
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
    plan: { mode: MODES.indexOf(T.bg), colour: hex, part: q, turn: T.turn ? 1 : 0 },
    draw(t, _, scene) {
      // Some looks have two rooms side by side in the list, and every other scene is in the second.
      if (T.turn) gl.uniform1i(u('m'), MODES.indexOf(T.bg) + (Math.max(0, scene) % 2));
      gl.uniform1f(u('t'), t);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      const k = Math.floor(t * 12);
      n.style.backgroundImage = urls[k % 4];
      n.style.backgroundPosition = `${(k * 71) % 256}px ${(k * 37) % 256}px`;
    },
  };
}
