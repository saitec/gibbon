// best 0.92
// One dashboard that never moves. Only the number inside it changes. Two known points, so the line is straight.
PREVIEWS['chart-relay'] = () => {
  add('inset:0;background:#050608'); const c = document.createElement('canvas'); c.width = 1600; c.height = 900; c.style.cssText = 'position:absolute;inset:0;width:800px;height:450px'; S.append(c); const g = c.getContext('2d');
  document.fonts.load('700 62px Outfit'); document.fonts.load('800 190px Outfit');
  const m = me(S, 'left:0;top:0;width:10px;opacity:0'), X0 = 44, X1 = 700, Y0 = 268, Y1 = 118;
  const I = [q => { q.strokeRect(-20, -17, 40, 34); q.beginPath(); q.moveTo(-20, -5); q.lineTo(20, -5); q.moveTo(-4, -17); q.lineTo(-4, -5); q.stroke() }, q => { q.beginPath(); q.moveTo(-21, 2); q.lineTo(0, -19); q.lineTo(21, 2); q.moveTo(-14, -3); q.lineTo(-14, 18); q.lineTo(14, 18); q.lineTo(14, -3); q.stroke() }, q => { q.beginPath(); q.arc(0, 0, 19, 0, 7); q.moveTo(-6, -4); q.lineTo(-6, -3); q.moveTo(6, -4); q.lineTo(6, -3); q.moveTo(-8, 6); q.quadraticCurveTo(0, 12, 8, 6); q.stroke() }];
  const D = [[0, 1.18, 'Tabs open', '#ffb020', 1, 40], [1.18, 2.36, 'Places to look', '#21d4fd', 40, 1], [2.36, 3.2, 'Gibbons', '#ff4fa0', 1, 1]];
  return t => {
    const n = t < D[1][0] ? 0 : t < D[2][0] ? 1 : 2, [a, b, name, col, from, to] = D[n], p = cl((t - a + .12) / (n === 2 ? .6 : .92)), v = mix(from, to, p), yy = u => mix(Y0, Y1, (u - 1) / 39), px = mix(X0, X1, p), py = yy(v);
    g.setTransform(2, 0, 0, 2, 0, 0); g.clearRect(0, 0, 800, 450);
    g.strokeStyle = '#ffffff26'; g.lineWidth = 2; for (let i = 0; i < 4; i++) { const y = Y1 - 14 + i * (Y0 - Y1 + 14) / 3; g.beginPath(); g.moveTo(X0, y); g.lineTo(756, y); g.stroke() }
    // title and its icon
    g.save(); g.translate(68, 52); g.strokeStyle = col; g.lineWidth = 6; g.lineJoin = g.lineCap = 'round'; I[n](g); g.restore();
    g.fillStyle = '#fff'; g.font = '700 62px Outfit'; g.letterSpacing = '-1.5px'; g.fillText(name, 108, 74);
    // whose turn it is
    D.forEach((d, i) => { g.fillStyle = i === n ? d[3] : d[3] + '55'; g.beginPath(); g.roundRect(i === n ? 690 - 0 : [640, 690, 740][i] + (n === 0 ? 0 : 0), 398, 0, 0, 0); g.fill(); const w = i === n ? 62 : 22; let x = 756 - [0, 1, 2].slice(i).reduce((s, j) => s + (j === n ? 62 : 22) + 10, -10); g.beginPath(); g.roundRect(x, 400, w, 22, 11); g.fill() });
    // the area, the line, the bright dot
    const f = g.createLinearGradient(0, Y1, 0, Y0 + 6); f.addColorStop(0, col + '88'); f.addColorStop(1, col + '08'); g.fillStyle = f; g.beginPath(); g.moveTo(X0, Y0); g.lineTo(X0, yy(from)); g.lineTo(px, py); g.lineTo(px, Y0); g.fill();
    g.strokeStyle = col; g.lineCap = 'round'; g.shadowColor = col; g.shadowBlur = 40; g.lineWidth = 13; g.beginPath(); g.moveTo(X0, yy(from)); g.lineTo(px, py); g.stroke(); g.shadowBlur = 0;
    g.fillStyle = col; g.beginPath(); g.arc(X0, yy(from), 13, 0, 7); g.fill(); g.fillStyle = '#050608'; g.beginPath(); g.arc(X0, yy(from), 5, 0, 7); g.fill();
    const R = n === 2 ? 42 : 19; g.shadowColor = col; g.shadowBlur = 70; g.fillStyle = n === 2 ? col : '#fff'; g.beginPath(); g.arc(px, py - (n === 2 ? 14 : 0), R, 0, 7); g.fill(); g.shadowBlur = 0;
    if (n === 2) { g.save(); g.beginPath(); g.arc(px, py - 14, R - 5, 0, 7); g.clip(); g.fillStyle = '#ffd3e6'; g.fillRect(px - 50, py - 70, 100, 100); g.drawImage(m, px - 58, py - 56, 116, 117); g.restore() }
    // the big value follows the dot exactly
    g.fillStyle = col; g.font = '800 190px Outfit'; g.letterSpacing = '-9px'; g.fillText(String(Math.round(v)), 38, 428); g.letterSpacing = '0px';
  };
};
