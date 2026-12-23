// The same four colours flat and in 3D, side by side: they should match.
export default k => { const C=['#C75B33','#1F5C41','#F6F1E4','#2b2b2b'], r=k.space({distance:11});
 const bs=C.map((c,i)=>{ const x=(i-1.5)*2.1; k.div(`left:${50+x*8.2-5}%;top:14%;width:10%;height:22%;background:${c}`); const b=k.box(1.7,1.9,.4,c); b.position.set(x,-1.1,0); r.add(b); return b }); r.floor(-2.05);
 return t=>{ r.look(0,k.mix(.9,1,t/k.dur),11,0,0,0) } }
