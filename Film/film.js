// Gibbon film engine. A film is data; every frame is a pure function of its time. No clocks, no CSS transitions, no randomness.
import { TEMPLATES } from './templates.js';
import { ground } from './ground.js';
import { CAPTIONS, hot, small } from './captions.js';
const $ = (t, c, p, x) => {
  const e = document.createElement(t);
  if (c) e.className = c;
  if (x != null) e.textContent = x;
  p && p.append(e);
  return e;
};
const cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)),
  mix = (a, b, k) => a + (b - a) * k,
  seg = (t, a, d) => cl((t - a) / d);
const out = (k) => 1 - Math.pow(1 - k, 4),
  io = (k) => (k < 0.5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2),
  back = (k) => 1 + 2.2 * Math.pow(k - 1, 3) + 1.2 * Math.pow(k - 1, 2);
const rnd = (n) => {
  const s = Math.sin(n * 127.1 + 311.7) * 43758.5453;
  return s - Math.floor(s);
};
const norm = (s) =>
  String(s)
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]+/gu, '');
let F = null,
  root,
  G,
  media,
  W = 1920,
  H = 1080,
  U = 1;

/** film {template, scenes, aspect}, words [{text,start,end}] in recording seconds, host.frame(track,time,crop) -> image URL */
export async function load(film, words, host) {
  const T = { ...(TEMPLATES[film.template] || TEMPLATES.stage) };
  media = host;
  await document.fonts.ready;
  [W, H] = { '9:16': [1080, 1920], '1:1': [1080, 1080] }[film.aspect] || [1920, 1080];
  W *= film.unit || 1;
  H *= film.unit || 1;
  U = Math.min(W, H) / 1080;
  document.body.innerHTML = '';
  root = $('div', 'film', document.body);
  root.style.cssText = `width:${W}px;height:${H}px;--u:${U}px;--uu:${U}px;--ink:${T.ink};--mute:${T.mute};--ground:${T.ground};--accent:${T.accent};--card:${T.card};--r:${T.radius * U}px;--shade:${T.shade};font-family:${T.font};font-weight:${T.weight};letter-spacing:${T.track}em`;
  root.dataset.t = film.template;
  root.dataset.align = T.align;
  root.dataset.place = T.place || 'mid';
  if (H > W) root.dataset.tall = 1;
  if (H === W) root.dataset.square = 1;
  if (T.paper) root.dataset.paper = 1;
  if (T.line) root.dataset.line = 1;
  for (const k of ['caps', 'slant', 'slab', 'hard']) if (T[k]) root.dataset[k] = 1;
  if (CAPTIONS[film.say]) T.say = film.say;
  if (['fast', 'medium', 'slow'].includes(film.pace)) T.pace = film.pace;
  G = ground(root, T, W, H);
  const written = film.scenes.some((s) => s.module) ? await import('./made.js') : null;
  for (const m of Object.values(host.made || {}))
    if (m.type === 'image' && !m.image) {
      m.image = new Image();
      m.image.src = m.url;
      await m.image.decode();
    }
  // timeline: each scene lasts as long as the words it carries, plus breath
  let at = 0;
  const segments = [],
    scenes = [],
    events = [];
  const gap = { fast: 0.12, medium: 0.2, slow: 0.32 }[T.pace];
  for (const [i, s] of film.scenes.entries()) {
    const lead = s.join ? 0.03 : i ? gap : 0.35,
      after = film.scenes[i + 1]?.join ? 0.03 : gap,
      ws = [];
    let t = lead;
    for (const [a, b] of s.say || []) {
      const A = words[a],
        B = words[b];
      if (!A || !B || b < a) continue;
      const p = words[a - 1],
        n = words[b + 1],
        s0 = Math.max(A.start - 0.08, p ? (p.end + A.start) / 2 : 0),
        s1 = n ? Math.min(B.end + 0.16, Math.max(B.end, (B.end + n.start) / 2)) : B.end + 0.2;
      segments.push({ src0: s0, src1: s1, at: at + t });
      for (let k = a; k <= b; k++) ws.push({ w: words[k].text, n: norm(words[k].text), t: t + words[k].start - s0, e: t + words[k].end - s0 });
      t += s1 - s0 + 0.05;
    }
    const dur = Math.max(ws.length ? t + after + (s.hold || 0) : s.hold || 1.8, s.join || film.scenes[i + 1]?.join ? 0.5 : 1.3);
    scenes.push({ ...s, i, at, dur, ws, src: s.say && s.say[0] && words[s.say[0][0]] ? words[s.say[0][0]].start - lead : s.at || 0, lead });
    at += dur;
  }
  at += 0.6;
  scenes.at(-1).dur += 0.6;
  F = { film, T, scenes, dur: at, segments };
  for (const s of scenes) {
    s.el = $('section', 'scene ' + s.kind, root);
    s.in = $('div', 'in', s.el);
    if (T.turn && s.i % 2) for (const k in T.turn) s.el.style.setProperty('--' + k, T.turn[k]);
    if (T.turn) s.el.style.color = 'var(--ink)';
    globalThis.webkit?.messageHandlers?.building?.postMessage(s.i);
    const ev = (k, t) => events.push({ t: s.at + t, kind: k, scene: s.i });
    let done = false;
    if (s.module) {
      try {
        const make = (await import(s.module)).default;
        done = written.build(make, { W, H, U, T, s, media, footage, srcAt, times, reveal: REVEAL[T.move], event: ev, film });
        if (!done) {
          s.el.querySelectorAll(':scope>div:not(.in)').forEach((e) => e.remove());
        }
      } catch (e) {
        s.dead = true;
        s.made = { full: s.el, said: () => [], faults: new Set(['the code could not be read: ' + e.message]) };
      }
    }
    if (!done) {
      const keep = s.made;
      (KIND[s.kind] || KIND.words)(s, T, ev);
      if (keep) ((s.broken = [...keep.faults]), (s.made = null));
    }
    if (s.kind === 'media' && !s.made) {
      s.el.style.display = '';
      const b = s.in.querySelector('.plate')?.getBoundingClientRect();
      if (!b || b.width * b.height < W * H * 0.12) (s.broken ||= []).push('its picture does not show');
    }
    if (film.captions && !s.text && !s.made) captions(s);
    s.el.style.display = 'none';
  }
  const faults = [
    ...F.scenes.flatMap((s) => (s.broken || []).map((f) => `Scene ${s.i}: ${f}.`)),
    ...(written ? await written.inspect(F.scenes, W, H, U) : []),
  ];
  F.events = events.sort((a, b) => a.t - b.t);
  return {
    duration: at,
    width: W,
    height: H,
    segments,
    events: F.events,
    palette: `background ${T.ground}, words ${T.ink}, quiet ${T.mute}, accent ${T.accent}, cards ${T.card}, corner radius ${T.radius}, headline weight ${T.weight}, words arrive with "${T.move}"`,
    scenes: scenes.map((s) => ({
      kind: s.kind,
      at: s.at,
      dur: s.dur,
      heard: s.ws.map((w) => [w.n, +w.t.toFixed(2)]),
      drawn: s.made ? s.made.said().slice(0, 60) : undefined,
    })),
    bed: film.bed || T.bed,
    sounds: T.sounds,
    overflow: overflow(),
    faults,
    plan: plan(at),
    broken: F.scenes.filter((s) => s.dead).map((s) => s.i),
  };
}
/** Everything Draw/ needs to paint this film on the graphics chip: measured here, painted there, on a picture whose short side is 1080.
 *  Null when it can't paint it yet. */
function plan(dur) {
  const { T, scenes } = F;
  if (!scenes.every((s, i) => s.shot && (!i || s.join || ['cut', 'dark', 'dissolve', 'slide'].includes(T.cut)))) return null;
  const px = (v) => (parseFloat(v) || 0) / U,
    rgb = (c) => {
      const n = (c.match(/-?[\d.]+(e-?\d+)?/g) || [0, 0, 0]).map(Number),
        k = c.startsWith('color') ? 1 : 255;
      return [n[0] / k, n[1] / k, n[2] / k, n[3] ?? 1];
    },
    box = (e) => {
      const b = e.getBoundingClientRect(),
        c = getComputedStyle(e),
        line = c.outlineStyle === 'none' ? 0 : px(c.outlineWidth);
      return {
        at: [b.left / U, b.top / U, b.right / U, b.bottom / U],
        corner: c.borderTopLeftRadius.endsWith('%') ? b.width / U / 2 : Math.min(px(c.borderTopLeftRadius), b.width / U / 2, b.height / U / 2),
        line,
        lineColour: rgb(c.outlineColor),
        fill: rgb(c.backgroundColor),
      };
    };
  return {
    dur,
    size: [W / U, H / U],
    point: U,
    ground: G.plan,
    cut: T.cut,
    scenes: scenes.map((s, i) => {
      const { el, casts, you, ...shot } = s.shot;
      s.el.style.display = '';
      // One caption at a time. A taller one still showing would push the others out of place.
      for (const c of s.says || []) c.p.style.display = 'none';
      const pane = { ...box(el), ...shot, casts: casts.map(([y, b, a]) => [y, b, T.shade * a]) },
        face = you ? { ...box(you.el), crop: you.crop } : null,
        says = (s.says || []).map(({ p, words, rest, glow, from, to }) => {
          p.style.display = '';
          const size = parseFloat(getComputedStyle(p).fontSize),
            out = {
              from,
              to,
              ...box(p),
              rest,
              glow: glow && [...[1, 3, 5].map((i) => parseInt((glow.length === 4 ? glow.replace(/\w/g, '$&$&') : glow).slice(i, i + 2), 16) / 255), size * 0.3],
              words: words.map(({ e, w, t }) => {
                const st = getComputedStyle(e),
                  foot = $('i', '', e);
                foot.style.cssText = 'display:inline-block;width:0;height:0;letter-spacing:0';
                const base = foot.getBoundingClientRect().bottom / U;
                foot.remove();
                const b = e.getBoundingClientRect(),
                  pad = px(st.paddingLeft),
                  fill = rgb(st.backgroundColor);
                return {
                  w,
                  t,
                  x: b.left / U + pad,
                  y: b.top / U,
                  wide: b.width / U - 2 * pad,
                  tall: b.height / U,
                  left: b.left / U,
                  base,
                  ink: rgb(st.color),
                  font: st.fontFamily,
                  weight: +st.fontWeight,
                  italic: st.fontStyle === 'italic',
                  size: parseFloat(st.fontSize),
                  track: parseFloat(st.letterSpacing) || 0,
                  glow: !!glow && st.textShadow !== 'none',
                  box: st.backgroundColor.endsWith(', 0)') ? null : { at: [b.left / U, b.top / U, b.right / U, b.bottom / U], corner: Math.min(px(st.borderTopLeftRadius), b.height / U / 2, b.width / U / 2), fill },
                };
              }),
            };
          p.style.display = 'none';
          return out;
        });
      s.el.style.display = 'none';
      return {
        at: s.at,
        dur: s.dur,
        join: !!s.join,
        nextJoins: !!scenes[i + 1]?.join,
        pane,
        face,
        says,
        own: s.at0 != null ? [s.at0, s.speed || 1] : null,
        voice: F.segments.filter((q) => q.at < s.at + s.dur && q.at >= s.at - 0.01).map((q) => [q.at, q.src0, q.src1]),
      };
    }),
  };
}
function overflow() {
  // names every scene whose words leave the frame or were shrunk too far, so the planner can fix it
  const bad = [];
  for (const s of F.scenes) {
    s.el.style.display = '';
    if (s.made) {
      s.el.style.display = 'none';
      continue;
    }
    for (const e of s.el.querySelectorAll('.fit')) {
      const r = e.getBoundingClientRect();
      if (r.left < -2 || r.right > W + 2 || r.top < -2 || r.bottom > H + 2) bad.push({ scene: s.i, text: e.textContent.slice(0, 60) });
    }
    s.el.style.display = 'none';
  }
  return bad;
}

// when does a word on screen get said? walk both lists together; words never spoken share the gaps
function times(s, list, strict) {
  let j = 0;
  const got = list.map((w) => {
    const n = norm(w);
    for (let k = j; k < s.ws.length; k++)
      if (n && (s.ws[k].n === n || (n.length > 3 && s.ws[k].n.startsWith(n.slice(0, 4)) && n.startsWith(s.ws[k].n.slice(0, 4))))) {
        j = k + 1;
        return s.ws[k].t;
      }
    return null;
  });
  const hit = got.filter((x) => x != null).length;
  if (strict ? hit < Math.max(1, list.length * 0.34) : hit < list.length * 0.6 || got.find((x) => x != null) > 1.1) {
    const d = Math.min(0.24, (s.dur * 0.42) / list.length);
    return list.map((_, i) => 0.12 + i * d);
  } // paraphrase, not speech: arrive early, in order
  const end = s.ws.length ? s.ws.at(-1).t : s.dur * 0.5;
  let last = 0.12;
  return got.map((t, i) => {
    if (t == null) {
      let k = i;
      while (k < got.length && got[k] == null) k++;
      const nx = k < got.length ? got[k] : Math.min(end, last + 0.35 * (k - i + 1));
      t = Math.min(last + (nx - last) / (k - i + 1), last + 0.3);
    }
    t = Math.max(t - 0.06, last - (i ? 0 : 0.12));
    last = t;
    return t;
  });
}
function type(s, parent, text, cls, scale = 1) {
  const p = $('div', 'fit type ' + (cls || ''), parent),
    ws = [],
    T = F.T;
  const lines = String(text).split('\n');
  for (const l of lines) {
    const L = $('div', 'line', p);
    for (const w of l.split(/\s+/).filter(Boolean)) {
      const o = $('span', 'w', L),
        i = $('span', 'wi', o, w);
      ws.push({ o, i, w });
      L.append(' ');
    }
  }
  const n = Math.max(...lines.map((l) => l.length)),
    base = (n < 9 ? 290 : n < 15 ? 230 : n < 24 ? 186 : n < 40 ? 150 : 112) * T.size * scale * (H === W ? 0.8 : 1);
  let px = base;
  p.style.fontSize = px * U + 'px';
  const box = parent.getBoundingClientRect();
  s.el.style.display = '';
  const max = () => ({ w: p.scrollWidth, h: p.offsetHeight });
  for (let g = 0; g < 30; g++) {
    const m = max();
    if (m.w <= p.clientWidth + 1 && m.h <= (H - 190 * U) * (cls === 'sub' ? 0.4 : 0.74)) break;
    px *= 0.93;
    p.style.fontSize = px * U + 'px';
  }
  s.el.style.display = 'none';
  const ts = times(
    s,
    ws.map((x) => x.w),
  );
  ws.forEach((x, i) => (x.t = ts[i]));
  return { p, ws, first: ts[0] || 0, last: ts.at(-1) || 0, px };
}
const REVEAL = {
  // how a word arrives, one per look
  rise: (x, k) => {
    const e = out(k);
    x.i.style.transform = `translateY(${(1 - e) * 105}%)`;
    x.o.style.overflow = k < 1 ? 'clip' : 'visible';
    x.o.style.opacity = k > 0 ? 1 : 0;
  },
  settle: (x, k) => {
    const e = out(k);
    x.i.style.transform = `translateY(${(1 - e) * 22 * U}px)`;
    x.i.style.opacity = e;
  },
  snap: (x, k) => {
    x.i.style.opacity = k > 0 ? 1 : 0;
    x.i.style.transform = `translateX(${(1 - out(k)) * -28 * U}px)`;
  },
  focus: (x, k) => {
    const e = out(k);
    x.i.style.opacity = e;
    x.i.style.filter = e < 1 ? `blur(${(1 - e) * 16 * U}px)` : '';
    x.i.style.transform = `scale(${mix(1.06, 1, e)})`;
  },
  pop: (x, k, n) => {
    x.i.style.opacity = k > 0 ? 1 : 0;
    x.i.style.transform = `scale(${k > 0 ? mix(0.7, 1, back(k)) : 0.7}) rotate(${(1 - out(k)) * (n % 2 ? 5 : -5)}deg)`;
  },
  print: (x, k) => {
    x.i.style.opacity = k > 0 ? mix(0.35, 1, Math.min(1, k * 2)) : 0;
  },
  draw: (x, k) => {
    const e = io(k);
    x.i.style.clipPath = `inset(-10% ${(1 - e) * 100}% -20% 0)`;
  },
  type: (x, k) => {
    const n = x.w.length,
      c = k <= 0 ? 0 : Math.ceil(cl(k * 1.6) * n);
    x.i.textContent = x.w.slice(0, c);
    x.i.style.visibility = c ? 'visible' : 'hidden';
    x.o.style.minWidth = x.min || (x.min = x.o.offsetWidth + 'px');
  },
  drop: (x, k, n) => {
    const e = out(k);
    x.i.style.opacity = k > 0 ? 1 : 0;
    x.i.style.transform = `translateY(${(1 - e) * -60 * U}px) rotate(${mix(9, (rnd(n) - 0.5) * 4, e)}deg)`;
  },
};
const say = (ty, t, d = 0.5) => ty.ws.forEach((x, n) => REVEAL[F.T.move](x, seg(t, x.t, d), n));
const show = (e, k, y = 40) => {
  const o = out(k);
  e.style.opacity = o;
  e.style.transform = `translateY(${(1 - o) * y * U}px) scale(${mix(0.965, 1, o)})`;
};

// How bright a colour looks, 0 to 1, and how far two are apart, 1 to 21.
const light = (c) => {
  const f = [1, 3, 5].map((i) => parseInt(c.length === 4 ? c[(i + 1) / 2] + c[(i + 1) / 2] : c.slice(i, i + 2), 16) / 255).map((v) => (v <= 0.04 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * f[0] + 0.7152 * f[1] + 0.0722 * f[2];
};
const apart = (a, b) => (Math.max(light(a), light(b)) + 0.05) / (Math.min(light(a), light(b)) + 0.05);
/** The same colour, moved towards black or white until it can be read on `on`. */
function readable(c, on, least = 3) {
  const end = light(on) > 0.3 ? 0 : 255,
    n = [1, 3, 5].map((i) => parseInt(c.length === 4 ? c[(i + 1) / 2] + c[(i + 1) / 2] : c.slice(i, i + 2), 16));
  for (let k = 0; k <= 1; k += 0.08) {
    const v = '#' + n.map((x) => Math.round(mix(x, end, k)).toString(16).padStart(2, '0')).join('');
    if (apart(v, on) >= least) return v;
  }
  return end ? '#ffffff' : '#000000';
}
// running captions: the words themselves, a few at a time, in the look's own way of saying them (captions.js)
function captions(s) {
  const T = F.T.turn && s.i % 2 ? { ...F.T, ...F.T.turn } : F.T,
    C = CAPTIONS[T.say] || CAPTIONS.plain,
    most = (C.words || [3, 5])[H > W ? 0 : 1],
    rest = C.rest ?? 0.38,
    groups = [];
  let g = [];
  s.ws.forEach((w, i) => {
    g.push(w);
    const n = s.ws[i + 1];
    if (!n || g.length >= most || /[.,!?;:]$/.test(w.w) || n.t - w.e > 0.45) {
      groups.push(g);
      g = [];
    }
  });
  if (!groups.length) return;
  const loud = T.accent === T.ink ? (light(T.ground) > 0.3 ? '#d8402a' : '#ffb02e') : T.accent,
    colour = (c) => (c === 'accent' ? loud : T[c] || c),
    under = colour(C.box || 'ground'),
    box = $('div', 'said', s.el),
    old = s.draw,
    how = (e, h) => {
      if (h.font) e.style.fontFamily = h.font;
      if (h.weight) e.style.fontWeight = h.weight;
      if (h.italic) e.style.fontStyle = 'italic';
      if (h.size) e.style.fontSize = h.size + 'em';
      if (h.track != null) e.style.letterSpacing = h.track + 'em';
      if (h.box) {
        e.style.background = colour(h.box);
        e.style.padding = '.02em .2em .06em';
        e.style.borderRadius = (h.corner || 0) * U + 'px';
        if (C.glow) e.style.textShadow = 'none';
      }
      if (h.ink) e.style.color = readable(colour(h.ink), h.box ? colour(h.box) : under);
    },
    all = groups.map((g, i) => {
      const p = $('div', C === CAPTIONS.plain ? '' : 'styled', box),
        big = hot(g.map((w) => w.w), C);
      if (C !== CAPTIONS.plain) {
        how(p, { font: C.font, weight: C.weight, size: C.size, track: C.track });
        p.style.color = C.box ? readable(C.over ? (light(under) > 0.3 ? '#111111' : '#ffffff') : colour(C.ink), under) : T.ink;
        p.style.background = C.box ? under : 'none';
        if (C.box) p.style.borderRadius = (C.corner || 0) * U + 'px';
        if (C.pad) p.style.padding = `${C.pad[0]}em ${C.pad[1]}em ${C.pad[0] + 0.05}em`;
        if (C.glow) p.style.textShadow = Array(5).fill(`0 0 .3em ${T.ground}`).join();
        if (C.stack) p.style.lineHeight = 1;
      }
      return {
        p,
        from: g[0].t - 0.05,
        to: groups[i + 1] ? groups[i + 1][0].t - 0.05 : s.dur,
        ws: g.map((w, k) => {
          const on = big.includes(k),
            text = C.caps || (on && C.hot?.caps) ? w.w.toUpperCase() : w.w;
          if (C.stack && on && k && !big.includes(k - 1)) $('br', '', p);
          const e = $('span', '', p, text);
          if (on && C.hot) how(e, C.hot);
          else if (C.soft && small(w.w)) how(e, C.soft);
          p.append(' ');
          if (C.stack && on && k + 1 < g.length && !big.includes(k + 1)) $('br', '', p);
          return { e, t: w.t - 0.04 };
        }),
      };
    });
  s.says = all.map((c) => ({ from: c.from, to: c.to, rest, glow: C.glow ? T.ground : null, p: c.p, words: c.ws.map((w) => ({ e: w.e, t: w.t, w: w.e.textContent })) }));
  s.draw = async (t) => {
    await old(t);
    for (const c of all) {
      const on = t >= c.from && t < c.to;
      c.p.style.display = on ? '' : 'none';
      if (on) {
        c.p.style.transform = `translateY(${(1 - out(seg(t, c.from, 0.22))) * 14 * U}px)`;
        c.ws.forEach((w) => (w.e.style.opacity = t >= w.t ? 1 : rest));
      }
    }
  };
}

// footage: a canvas that always holds the right source frame before the film frame is taken
function footage(parent, s, track, crop) {
  const c = $('canvas', 'foot', parent),
    a = crop || [0, 0, 1, 1],
    r = media.size[track] || (media.size.camera && track === 'cutout' && media.size.camera) || media.size.screen,
    w = 1600,
    h = Math.round((w * (a[3] * r[1])) / (a[2] * r[0]));
  c.width = w;
  c.height = h;
  const x = c.getContext('2d');
  let last = '';
  return {
    c,
    ratio: w / h,
    async draw(st) {
      const u = media.frame(track, Math.max(0, st));
      if (u === last) return;
      last = u;
      const im = new Image();
      im.src = u;
      try {
        await im.decode();
      } catch {
        return;
      }
      if (track === 'cutout') x.clearRect(0, 0, w, h);
      x.drawImage(im, a[0] * im.width, a[1] * im.height, a[2] * im.width, a[3] * im.height, 0, 0, w, h);
    },
  };
}
// A soft shadow painted once, on a layer of its own. As a box-shadow, WebKit blurs it again for every frame, and that was
// most of the time a film took to draw.
function shade(el, soft) {
  const c = document.createElement('canvas');
  c.className = 'shade';
  // Out of the way from the start, or it pushes its own window aside before the window is measured.
  c.style.position = 'absolute';
  el.before(c);
  let done = false;
  return () => {
    if (!done) {
      done = true;
      const css = getComputedStyle(el).boxShadow;
      if (!css || css === 'none') {
        c.remove();
        return;
      }
      el.style.boxShadow = 'none';
      // Both are measured from the same parent, or the shadow lands beside its window.
      if (getComputedStyle(el.parentNode).position === 'static') el.parentNode.style.position = 'relative';
      const w = el.offsetWidth,
        h = el.offsetHeight,
        m = Math.ceil((soft[1] * 1.5 + soft[0]) * U),
        k = 0.5,
        r = Math.min(parseFloat(getComputedStyle(el).borderTopLeftRadius) || 0, w / 2, h / 2) * k;
      c.width = (w + m * 2) * k;
      c.height = (h + m * 2) * k;
      c.style.cssText = `position:absolute;left:${el.offsetLeft - m}px;top:${el.offsetTop - m}px;width:${w + m * 2}px;height:${h + m * 2}px`;
      // A blurred box is one soft edge across times one soft edge down.
      const x = c.getContext('2d'),
        d = x.createImageData(c.width, c.height),
        rise = (v) => 1 / (1 + Math.exp(-1.7 * v)),
        edge = (n, from, to, soft) => Float32Array.from({ length: n }, (_, i) => rise((i + 0.5 - from) / soft) * rise((to - i - 0.5) / soft));
      const casts = [
        [soft[0], soft[1], 1],
        [3, 8, 0.8],
      ].map(([y, b, a]) => {
        const s = Math.max(0.5, (b * U * k) / 2),
          l = m * k,
          t = (m + y * U) * k;
        return [edge(c.width, l, l + w * k, s), edge(c.height, t, t + h * k, s), F.T.shade * a, l, t, s];
      });
      // Round corners cast round shadows, or a phone gets grey ears.
      const cast = (q, y, [ax, ay, a, l, t, s]) => {
        const dx = Math.max(l + r - q - 0.5, q + 0.5 - (l + w * k - r)),
          dy = Math.max(t + r - y - 0.5, y + 0.5 - (t + h * k - r)),
          flat = ax[q] * ay[y];
        return a * (dx > 0 && dy > 0 ? Math.min(flat, rise((r - Math.hypot(dx, dy)) / s)) : flat);
      };
      for (let y = 0, i = 3; y < c.height; y++)
        for (let q = 0; q < c.width; q++, i += 4) d.data[i] = 255 * (1 - casts.reduce((v, one) => v * (1 - cast(q, y, one)), 1));
      x.putImageData(d, 0, 0);
    }
    c.style.transform = el.style.transform;
    c.style.opacity = el.style.opacity;
  };
}
const srcAt = (s, t) => {
  const g = F.segments.filter((q) => q.at < s.at + s.dur && q.at >= s.at - 0.01);
  if (s.at0 != null) return s.at0 + t * (s.speed || 1);
  let r = g[0] ? g[0].src0 - (g[0].at - s.at) : 0;
  for (const q of g) if (s.at + t >= q.at) r = q.src0 + Math.min(s.at + t - q.at, q.src1 - q.src0);
  if (g[0] && s.at + t < g[0].at) r = g[0].src0 - (g[0].at - s.at - t);
  return Math.max(0, r);
};

const KIND = {
  made(s, T, ev) {
    s.text = s.text || '';
    KIND.words(s, T, ev);
  },
  media(s, T, ev) {
    // a generated picture or clip. "front" is the same subject cut out, so the words can stand behind it
    const all = media.made || {},
      m = all[s.media],
      front = all[s.front];
    if (!m) {
      s.text = s.text || s.media || '';
      return KIND.words(s, T, ev);
    }
    const full = !s.framed,
      box = $('div', 'plate' + (full ? ' bleed' : ''), s.in),
      put = (x, p) => {
        if (x.type === 'video') {
          const f = footage(p, s, 'media:' + (x === m ? s.media : s.front));
          return { e: f.c, draw: (t) => f.draw(Math.min(t, ((media.length || {})['media:' + (x === m ? s.media : s.front)] || 9e9) - 0.05)) };
        }
        const e = x.image.cloneNode();
        e.className = 'foot';
        p.append(e);
        return { e, draw() {} };
      };
    const back = put(m, box),
      veil = s.text && full ? $('div', 'veil', box) : null,
      ty = s.text ? type(s, s.in, s.text, full ? 'on' : 'cap', full ? 0.9 : 0.62) : null,
      over = front ? put(front, $('div', 'plate bleed', s.in)) : null;
    if (!full) {
      const r = m.type === 'video' ? 16 / 9 : m.image.naturalWidth / m.image.naturalHeight,
        mw = W * (H > W ? 0.88 : 0.76),
        mh = H * (ty ? 0.64 : 0.82),
        w = Math.min(mw, mh * r);
      box.style.width = w + 'px';
      box.style.height = w / r + 'px';
    }
    if (s.i === 0 && ty) ev('land', ty.first);
    const dir = { in: [1, 1.1], out: [1.12, 1], left: [1.1, 1.1], right: [1.1, 1.1], still: [1.02, 1.02] }[s.move] || [1, 1.08];
    s.draw = async (t) => {
      await back.draw(t);
      over && (await over.draw(t));
      const d = t / s.dur,
        z = mix(dir[0], dir[1], d),
        x = s.move === 'left' ? mix(3, -3, d) : s.move === 'right' ? mix(-3, 3, d) : 0;
      back.e.style.transform = `translateX(${x}%) scale(${z})`;
      if (over) over.e.style.transform = `translateX(${x * 1.5}%) scale(${1 + (z - 1) * 1.7})`;
      ty && say(ty, t);
    };
  },
  words(s, T, ev) {
    const ty = type(s, s.in, s.text);
    if (s.i === 0 || s.big) ev('land', ty.first);
    s.draw = (t) => say(ty, t);
  },
  number(own, T, ev) {
    let s = own;
    const range = /^\D*([\d.,]+)\s*(?:to|–|-)\s*([\d.,]+)/.exec(String(s.value));
    if (range) s = { ...s, value: range[2], prefix: (s.prefix || '') + range[1] + ' to ', from: +range[1].replace(/,/g, '') || 0 };
    const n = $('div', 'fit num', s.in),
      v = parseFloat(String(s.value).replace(/[^\d.\-]/g, '')) || 0,
      f = s.from == null ? 0 : +s.from,
      dec = (String(s.value).split('.')[1] || '').replace(/\D/g, '').length;
    const pre = s.prefix || '',
      suf = s.unit || '';
    const w = (pre + Number(v).toLocaleString('en-US') + suf).length;
    n.style.fontSize = Math.min(430, (2000 / Math.max(3, w)) * (H > W ? 0.78 : 1.15)) * Math.min(1.1, T.size) * U + 'px';
    n.textContent = pre + Number(v).toLocaleString('en-US', { minimumFractionDigits: dec, maximumFractionDigits: dec }) + suf;
    n.style.whiteSpace = 'nowrap';
    {
      const r = document.createRange();
      r.selectNodeContents(n);
      const have = r.getBoundingClientRect().width,
        room = s.in.clientWidth * 0.97;
      if (have > room) n.style.fontSize = (parseFloat(n.style.fontSize) * room) / have + 'px';
    }
    const ty = s.text ? type(s, s.in, s.text, 'sub', 0.52) : null;
    const t0 = times(s, [String(s.value)])[0];
    ev('count', t0 + 0.75);
    own.draw = (t) => {
      const k = seg(t, t0, 0.9);
      n.textContent =
        pre + Number(mix(f, v, io(k)).toFixed(dec)).toLocaleString('en-US', { minimumFractionDigits: dec, maximumFractionDigits: dec }) + suf;
      show(n, seg(t, Math.max(0, t0 - 0.25), 0.5));
      ty && say(ty, t);
    };
  },
  list(s, T, ev) {
    const ty = s.text ? type(s, s.in, s.text, '', 0.74) : null,
      L = $('div', 'cards', s.in),
      it = (s.items || []).slice(0, 7).map((x, i) => {
        const c = $('div', 'card row', L);
        $('i', 'tick', c);
        $('span', '', c, x);
        return c;
      });
    const ts = times(
      s,
      (s.items || []).slice(0, 7).map((x) => x.split(' ').sort((a, b) => b.length - a.length)[0]),
    );
    const step = (s.dur - 1.1) / Math.max(1, it.length);
    it.forEach((c, i) => {
      c.t = Math.max(0.25, Math.min(ts[i], 0.35 + i * step));
      ev('card', c.t);
    });
    s.draw = (t) => {
      ty && say(ty, t);
      it.forEach((c, i) => {
        const k = seg(t, c.t, 0.55),
          o = out(k);
        c.style.opacity = k > 0 ? Math.min(1, k * 3) : 0;
        c.style.transform = `translateY(${(1 - o) * 60 * U}px) rotate(${T.paper ? (rnd(i) - 0.5) * 3 : 0}deg)`;
        c.classList.toggle('on', t > c.t + 0.75);
      });
    };
  },
  pile(s, T, ev) {
    const P = $('div', 'pile', s.in),
      base = s.items || [],
      N = 26,
      cs = [...Array(N)].map((_, i) => {
        const c = $('div', 'card slip', P, base[i % Math.max(1, base.length)] || '');
        c.x = (rnd(i) * 1.05 - 0.02) * W;
        c.y = (rnd(i + 50) * 1.05 - 0.02) * H;
        c.r = (rnd(i + 90) - 0.5) * 26;
        c.style.fontSize = mix(26, 46, rnd(i + 7)) * U + 'px';
        return c;
      });
    const ty = s.text ? type(s, s.in, s.text, 'over', W === H ? 0.66 : 1) : null;
    ev('pile', 0.3);
    s.draw = (t) => {
      cs.forEach((c, i) => {
        const a = 0.1 + s.dur * 0.62 * Math.pow(i / N, 0.6),
          k = seg(t, a, 0.4),
          o = out(k);
        c.style.opacity = k > 0 ? 1 : 0;
        c.style.transform = `translate(${c.x - c.offsetWidth / 2}px,${c.y - (1 - o) * 160 * U}px) rotate(${mix(c.r + 14, c.r, o)}deg)`;
      });
      ty && say(ty, t);
    };
  },
  compare(s, T, ev) {
    const w = $('div', 'vs', s.in),
      side = (d, c) => {
        const p = $('div', 'side ' + c, w),
          y = type(s, p, d.title, '', 0.62),
          L = $('div', 'cards', p),
          it = (d.items || []).slice(0, 4).map((x) => $('div', 'card row', L, x));
        return { p, y, it };
      };
    const a = side(s.left || { title: '' }, 'l'),
      b = side(s.right || { title: '' }, 'r');
    const mid = Math.max(0.5, b.y.first);
    ev('snap', mid);
    s.draw = (t) => {
      const k = io(seg(t, mid - 0.35, 0.7));
      w.style.setProperty('--k', k);
      say(a.y, t);
      say(b.y, t);
      a.it.forEach((c, i) => show(c, seg(t, a.y.last + 0.25 + i * 0.14, 0.5)));
      b.it.forEach((c, i) => show(c, seg(t, mid + 0.45 + i * 0.14, 0.5)));
    };
  },
  steps(s, T, ev) {
    const ty = s.text ? type(s, s.in, s.text, '', 0.7) : null,
      L = $('div', 'track', s.in),
      it = (s.items || []).slice(0, 5).map((x, i) => {
        const c = $('div', 'card step', L);
        $('b', '', c, String(i + 1));
        $('span', '', c, x);
        return c;
      });
    const line = $('div', 'rail', L);
    const d = (s.dur - 0.9) / Math.max(1, it.length);
    it.forEach((c, i) => i && ev('step', 0.4 + i * d));
    s.draw = (t) => {
      ty && say(ty, t);
      it.forEach((c, i) => {
        show(c, seg(t, 0.2 + i * 0.1, 0.5));
        c.classList.toggle('on', t >= 0.4 + i * d);
      });
      line.style.setProperty('--k', seg(t, 0.4, s.dur - 1.3));
    };
  },
  screen(s, T, ev) {
    if (s.source != null) s.at0 = s.source;
    const stage = $('div', 'stage3', s.in),
      win = $('div', 'win', stage),
      f = footage(win, s, 'screen', s.crop),
      under = shade(win, [50, 120]);
    const ty = s.text ? type(s, s.in, s.text, 'cap', 0.62) : null,
      tall = H > W;
    const said = F.film.captions && !ty,
      two = s.face && media.size.camera,
      mw = W * (tall ? 0.9 : ty ? 0.72 : 0.84),
      mh = H * (tall ? (two ? 0.4 : 0.5) : ty ? 0.68 : said ? 0.76 : 0.84),
      w = Math.min(mw, mh * f.ratio);
    win.style.width = w + 'px';
    win.style.height = w / f.ratio + 'px';
    if (said && !tall) stage.style.transform = `translateY(${-34 * U}px)`;
    const you = two ? $('div', 'you', s.el) : null,
      eye = you ? footage(you, s, 'camera') : null;
    if (two && tall) stage.style.transform = `translateY(${-H * 0.2}px)`;
    if (T.mirror) win.style.webkitBoxReflect = `below ${6 * U}px linear-gradient(transparent 72%,#0004)`;
    const c = s.crop || [0, 0, 1, 1],
      z = s.focus ? [cl((s.focus[0] - c[0]) / c[2]), cl((s.focus[1] - c[1]) / c[3])] : [0.5, 0.5],
      zt = s.zoom || 1,
      zs = s.zoomAt != null ? cl(s.zoomAt, 0.2, Math.max(0.3, s.dur - 1.4)) : 0.5 + (s.dur - 1) * 0.25;
    if (zt > 1.05) ev('click', zs + 0.45);
    if (!ty && !T.mirror)
      s.shot = {
        el: win,
        from: 'screen',
        crop: c,
        casts: T.line ? [] : [[50, 120, 1], [3, 8, 0.8]],
        point: z,
        far: zt,
        when: zs,
        back: !!s.zoomOut,
        tilt: T.tilt,
        you: you && { el: you, crop: [0, 0, 1, 1] },
      };
    s.draw = async (t) => {
      await f.draw(srcAt(s, t));
      if (eye) await eye.draw(srcAt(s, t));
      const e = s.join ? 1 : out(seg(t, 0, 0.9)),
        k = io(seg(t, zs, 1.0)) * (1 - (s.zoomOut ? io(seg(t, s.dur - 1.1, 0.8)) : 0)),
        Z = mix(1, zt, k),
        drift = t / s.dur;
      win.style.transform = `perspective(${2200 * U}px) translate3d(0,${(1 - e) * 140 * U}px,0) rotateX(${T.tilt * (1 - e * 0.82) * (1 - k)}deg) rotateY(${-T.tilt * 0.32 * (1 - drift) * (1 - k)}deg) scale(${mix(0.94, 1, e) * (1 + 0.018 * drift)})`;
      win.style.opacity = cl(e * 2.5);
      under();
      f.c.style.transform = `scale(${Z})`;
      f.c.style.transformOrigin = `${z[0] * 100}% ${z[1] * 100}%`;
      ty && say(ty, t);
    };
  },
  camera(s, T, ev) {
    const full = !s.text && !T.face,
      wrap = $('div', 'face ' + (full ? 'full' : ''), s.in),
      f = footage(wrap, s, media.size.camera ? 'camera' : 'screen', s.crop),
      under = shade(wrap, [40, 90]);
    if (!s.text)
      s.shot = { el: wrap, from: media.size.camera ? 'camera' : 'screen', face: true, full, crop: s.crop || [0, 0, 1, 1], casts: full ? [] : [[40, 90, 1], [3, 8, 0.8]] };
    const ty = s.text ? type(s, s.in, s.text, '', 0.8) : null;
    if (s.i === 0 && ty) ev('land', ty.first);
    s.draw = async (t) => {
      await f.draw(srcAt(s, t));
      const e = s.join ? 1 : out(seg(t, 0, 0.7));
      f.c.style.transform = `scale(${1.02 + (0.05 * t) / s.dur})`;
      wrap.style.opacity = cl(e * 3);
      wrap.style.transform = full ? '' : `translateY(${(1 - e) * 50 * U}px)`;
      under();
      ty && say(ty, t);
    };
  },
  ui(s, T, ev) {
    // a believable screen drawn from scratch: real words where the story is, quiet bars elsewhere
    const stage = $('div', 'stage3', s.in),
      win = $('div', 'win ui ' + (s.screen || 'board'), stage),
      under = shade(win, [50, 120]),
      ty = s.text ? type(s, s.in, s.text, 'cap', 0.62) : null;
    const bar = $('div', 'bar', win);
    for (let i = 0; i < 3; i++) $('i', '', bar);
    $('span', '', bar, s.title || '');
    const body = $('div', 'body', win),
      rows = (s.items || []).slice(0, 6),
      els = [];
    const q = (p, w) => {
      const b = $('u', '', p);
      b.style.width = w + '%';
      return b;
    };
    if (s.screen === 'chat') rows.forEach((x, i) => els.push($('div', 'msg ' + (i % 2 ? 'ai' : 'me'), body, x)));
    else if (s.screen === 'dashboard') {
      const top = $('div', 'kpis', body);
      rows.slice(0, 3).forEach((x) => {
        const c = $('div', 'kpi', top);
        const [a, ...b] = x.split(':');
        $('span', '', c, b.length ? a : '');
        $('b', '', c, b.length ? b.join(':').trim() : a);
        els.push(c);
      });
      const g = $('div', 'graph', body);
      for (let i = 0; i < 18; i++) {
        const b = $('i', '', g);
        b.h = 38 + rnd(i + 3) * 24;
        els.push(b);
        b.bar = 1;
      }
    } else if (s.screen === 'store') {
      const l = $('div', 'shot', body),
        r = $('div', 'info', body);
      $('h4', '', r, rows[0] || '');
      $('b', '', r, rows[1] || '');
      q(r, 90);
      q(r, 78);
      q(r, 52);
      els.push(l, r);
      s.btn = $('div', 'btn', r, s.action || 'Buy');
    } else if (s.screen === 'phone') {
      rows.forEach((x) => {
        const c = $('div', 'note', body);
        $('i', '', c);
        $('span', '', c, x);
        els.push(c);
      });
    } else {
      const n = Math.min(4, Math.max(3, Math.ceil(rows.length / 2)));
      const cols = [...Array(n)].map((_, i) => {
        const c = $('div', 'col', body);
        $('h5', '', c, ['To do', 'Doing', 'Your call', 'Done'][i]);
        return c;
      });
      rows.forEach((x, i) => {
        const c = $('div', 'tile', cols[i % n]);
        $('span', '', c, x);
        q(c, 80);
        q(c, 55);
        els.push(c);
      });
      s.move = els[0] && { e: els[0], to: cols[n - 1] };
    }
    if (s.action && !s.btn) s.btn = $('div', 'btn float', win, s.action);
    const press = s.dur * 0.68;
    if (s.btn) ev('button', press);
    else els.length && ev('card', 0.5);
    s.draw = (t) => {
      const e = out(seg(t, 0, 0.9)),
        d = t / s.dur;
      win.style.transform = `perspective(${2200 * U}px) translateY(${(1 - e) * 120 * U}px) rotateX(${T.tilt * (1 - e * 0.7)}deg) rotateY(${T.tilt * 0.4 * (1 - d)}deg) scale(${1 + 0.03 * d})`;
      win.style.opacity = cl(e * 2.5);
      under();
      const n = els.length;
      els.forEach((c, i) => {
        const a = 0.35 + s.dur * 0.5 * (i / Math.max(1, n));
        if (c.bar) c.style.height = c.h * out(seg(t, a * 0.8, 0.7)) + '%';
        else show(c, seg(t, a, 0.5), 26);
      });
      if (s.btn) {
        const k = seg(t, press, 0.22);
        s.btn.style.transform = `scale(${1 - 0.07 * Math.sin(Math.PI * k)})`;
        s.btn.classList.toggle('on', k >= 0.5);
      }
      if (s.move && n > 1) {
        const k = io(seg(t, s.dur * 0.62, 0.8));
        if (k > 0)
          s.move.e.style.transform = `translate(${k * (s.move.to.offsetLeft - s.move.e.parentNode.offsetLeft)}px,${-Math.sin(Math.PI * k) * 50 * U}px) rotate(${Math.sin(Math.PI * k) * 4}deg)`;
      }
      ty && say(ty, t);
    };
  },
  quote(s, T, ev) {
    const ty = type(s, s.in, '\u201c' + s.text + '\u201d', '', 0.86),
      by = s.by ? $('div', 'by', s.in, s.by) : null;
    s.draw = (t) => {
      say(ty, t);
      by && show(by, seg(t, ty.last + 0.4, 0.5), 16);
    };
  },
  end(s, T, ev) {
    const ty = type(s, s.in, s.text),
      sub = s.line ? $('div', 'by', s.in, s.line) : null;
    ev('end', ty.first);
    s.draw = (t) => {
      say(ty, t);
      sub && show(sub, seg(t, ty.last + 0.45, 0.6), 16);
    };
  },
};
const CUT = {
  // the hand-over between two scenes. Nothing sweeps, so nothing needs a sweep sound
  cut: () => ['', ''],
  dark: (i, o) => [`opacity:${i}`, `opacity:${1 - o};transform:scale(${1 + 0.05 * o})`],
  dissolve: (i, o) => [`opacity:${i}`, `opacity:${1 - o}`],
  slide: (i, o) => [`transform:translateY(${(1 - out(i)) * 9}%);opacity:${cl(i * 2)}`, `transform:translateY(${-out(o) * 7}%);opacity:${1 - o}`],
  wipe: (i, o) => [i < 1 ? `clip-path:inset(0 0 ${(1 - io(i)) * 100}% 0)` : '', ''],
  page: (i, o) => [
    `transform-origin:0 100%;transform:rotate(${(1 - out(i)) * 4}deg) translateY(${(1 - out(i)) * 12}%);opacity:${cl(i * 3)}`,
    `opacity:${1 - o}`,
  ],
};
export async function seek(t) {
  t = cl(t, 0, F.dur - 0.001);
  G.draw(
    t,
    F.dur,
    F.scenes.findIndex((s) => t < s.at + s.dur),
  );
  const c = CUT[F.T.cut];
  for (const s of F.scenes) {
    const on = t >= s.at && t < s.at + s.dur;
    s.el.style.display = on ? '' : 'none';
    if (!on) continue;
    const l = t - s.at,
      i = s.i && !s.join ? seg(l, 0, 0.34) : 1,
      last = s === F.scenes.at(-1),
      o = last ? seg(l, s.dur - 0.5, 0.5) : F.scenes[s.i + 1].join ? 0 : seg(l, s.dur - 0.17, 0.17);
    await s.draw(l);
    const [a, b] = s.made || s.kind === 'media' ? [`opacity:${i}`, `opacity:${1 - o}`] : c(i, o);
    s.el.style.cssText = (s.tone ||= F.T.turn ? (s.i % 2 ? Object.entries(F.T.turn).map(([k, v]) => `--${k}:${v};`).join('') : '') + 'color:var(--ink);' : '') + (o > 0 ? b || '' : i < 1 ? a : '');
    s.in.style.setProperty('--d', l / s.dur);
  }
  const e = F.scenes.at(-1),
    f = seg(t, F.dur - 0.45, 0.45);
  root.style.setProperty('--fade', f);
  return true;
}

/** What a careful editor would send back, in plain words the planner can act on. */
export function check(film, words, layout) {
  const out = [],
    S = film.scenes,
    said = ' ' + words.map((w) => norm(w.text)).join(' ') + ' ',
    n = (layout || {}).duration || 0;
  if (!TEMPLATES[film.template]) out.push(`"${film.template}" is not a look.`);
  out.push(...((layout || {}).faults || []));
  for (const o of (layout || {}).overflow || []) out.push(`Scene ${o.scene}: "${o.text}" does not fit. Use fewer words.`);
  const shown = (s) =>
    [s.text, s.value, s.line, ...(s.items || []), ...((s.left || {}).items || []), ...((s.right || {}).items || [])]
      .filter((x) => x != null)
      .map(String);
  const spokenNumber = new Set(
    (
      words
        .map((w) => w.text)
        .join(' ')
        .match(/\d[\d,.]*/g) || []
    ).map((x) => x.replace(/[,.]+$/, '').replace(/,/g, '')),
  );
  const small = 'zero one two three four five six seven eight nine ten eleven twelve'.split(' '),
    tens = { twenty: 20, thirty: 30, forty: 40, fifty: 50, sixty: 60, seventy: 70, eighty: 80, ninety: 90, hundred: 100, thousand: 1000 };
  small.forEach((w, i) => said.includes(` ${w} `) && spokenNumber.add(String(i)));
  for (const w in tens) said.includes(` ${w} `) && spokenNumber.add(String(tens[w]));
  for (const w in tens) small.forEach((u, i) => said.includes(` ${w} ${u} `) && spokenNumber.add(String(tens[w] + i)));
  S.forEach((s, i) => {
    for (const x of ((layout || {}).scenes || [])[i]?.drawn || [])
      for (const m of x.match(/\d[\d,.]*/g) || []) {
        const v = m.replace(/[,.]+$/, '').replace(/,/g, '');
        if (!spokenNumber.has(v)) out.push(`Scene ${i}: the number ${m} is drawn but was never said. Remove it.`);
      }
    for (const [a, b] of s.say || [])
      if (!words[a] || !words[b] || b < a) out.push(`Scene ${i}: words ${a} to ${b} are not in the transcript (0 to ${words.length - 1}).`);
    if (s.kind !== 'quote' && s.text && s.text.split(/\s+/).length > 9) out.push(`Scene ${i}: "${s.text}" is too long to read. Nine words at most.`);
    if (s.kind === 'quote') {
      const q = norm2(s.text);
      if (!said.includes(' ' + q + ' ')) out.push(`Scene ${i}: the quote is not word for word what was said.`);
    }
    for (const x of shown(s))
      for (const m of x.match(/\d[\d,.]*/g) || []) {
        const v = m.replace(/[,.]+$/, '').replace(/,/g, '');
        if (!spokenNumber.has(v)) out.push(`Scene ${i}: the number ${m} was never said. Remove it.`);
      }
    if (!['made', 'media'].includes(s.kind) && i && S[i - 1].kind === s.kind && i > 1 && S[i - 2].kind === s.kind)
      out.push(`Scenes ${i - 2} to ${i} are all "${s.kind}". Change one.`);
  });
  const used = S.flatMap((s) => s.say || []).sort((a, b) => a[0] - b[0]);
  used.forEach((r, i) => i && r[0] <= used[i - 1][1] && out.push(`Words ${r[0]} to ${used[i - 1][1]} are heard twice.`));
  if (S.at(-1).kind !== 'end') out.push('The last scene must be "end".');
  if (words.length > 40 && n > (film.limit || 75)) out.push(`The film runs ${Math.round(n)} seconds. Keep it under ${film.limit || 60}.`);
  return [...new Set(out)];
}
const norm2 = (s) => String(s).split(/\s+/).map(norm).filter(Boolean).join(' ');
window.FILM = { load, seek, check, TEMPLATES, CAPTIONS };
