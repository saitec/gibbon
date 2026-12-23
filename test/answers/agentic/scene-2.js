export default function (k) {
  k.div("inset:0;background:#0a0a0a");
  const d = k.depth(), colors = ["#d9573f", "#1f6f4a", "#3f74b5", "#c96f9a", "#f08a24", "#8a8f3a"];
  const layers = [d.layer(-1500, "filter:blur(5px)"), d.layer(-900), d.layer(-350), d.layer(330, "filter:blur(11px)")];
  const names = ["Launch notes", "Desk lamp", "Taller trees", "Same lamp, blue", "Banana bread", "That one form", "Longer article", "Bananas", "Team board", "Trees near me"];
  const tab = (layer, x, y, i, w = 470) => {
    const e = k.div(`left:${x}px;top:${y}px;width:${w}px;height:${w * 0.62}px;background:#fff;border-radius:26px;overflow:hidden`, layer);
    k.div(`left:0;top:0;width:100%;height:${w * 0.15}px;background:#ebe9e2`, e); k.div(`left:22px;top:${w * 0.045}px;width:${w * 0.06}px;height:${w * 0.06}px;border-radius:8px;background:${colors[i % 6]}`, e);
    k.div(`left:28px;top:${w * 0.2}px;width:${w - 50}px;font-size:${w * 0.105}px;font-weight:800;letter-spacing:-.04em;color:#0a0a0a;white-space:nowrap`, e, names[i % 10]);
    [0.8, 0.62, 0.7].forEach((n, j) => k.div(`left:28px;top:${w * (0.37 + j * 0.075)}px;width:${(w - 60) * n}px;height:${w * 0.032}px;border-radius:8px;background:#dedbd2`, e)); return e;
  };
  for (let i = 0; i < 18; i++) tab(layers[0], -900 + (i % 6) * 640, -520 + Math.floor(i / 6) * 640, i);
  for (let i = 0; i < 12; i++) if (i !== 6) tab(layers[1], -520 + (i % 4) * 760 + (Math.floor(i / 4) % 2) * 200, -300 + Math.floor(i / 4) * 560, i + 3, 520);
  const loud = tab(layers[1], 1200, 260, 3, 520); loud.style.background = "#fecc15"; loud.children[2].textContent = "La la la";
  const notes = k.svg('<g fill="#fecc15"><path d="M0 60V8l46-10v50"/><path d="M0 60V8l46-10v50" stroke="#fecc15" stroke-width="9" fill="none"/><ellipse cx="-11" cy="62" rx="16" ry="12"/><ellipse cx="35" cy="50" rx="16" ry="12"/></g>', layers[1]);
  tab(layers[2], -260, 560, 7, 560); tab(layers[2], 1580, -120, 4, 560); tab(layers[2], 640, 830, 9, 560);
  tab(layers[3], -330, -160, 1, 640); tab(layers[3], 1640, 700, 5, 640);
  k.div("left:0;bottom:0;width:1920px;height:420px;background:linear-gradient(#0a0a0a00,#0a0a0ae6 70%)");
  k.words("One of them is playing music.", { x: 110, y: 850, w: 1700, h: 150, size: 112, color: "#fff" });
  k.sound("card", k.said("music") ?? 1.3);
  return t => {
    const p = k.io(t / k.dur), beat = Math.abs(Math.sin(t * Math.PI * 2));
    d.look({ x: k.mix(-420, 470, p), y: k.mix(40, -40, p), push: k.mix(0, 260, p), turn: k.mix(-9, 7, p) });
    loud.style.transform = `translateY(${-26 * beat}px) rotate(${Math.sin(t * Math.PI * 2) * 2.4}deg)`;
    notes.style.transform = `translate(${1600 + Math.sin(t * 5) * 14}px,${150 - (t % 1) * 90}px)`; notes.style.opacity = Math.sin((t % 1) * Math.PI);
  };
}
