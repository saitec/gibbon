// The ways a film can say its words out loud. Each look names one, and Quick Edit lets you swap it.
// A colour is a hex, or a name from the look: ink, mute, ground, accent, card. Fonts come with every Mac.
// Draw/words.rs sets the same words on the graphics chip, so a font used here has to be in its list too.
// Measured on the caption styles in the AI Video Library (MIT, see NOTICE.md) and redrawn for a film that is always in sync.
const SANS = '"Helvetica Neue",Helvetica,sans-serif',
  SF = '-apple-system,"SF Pro Display",system-ui,sans-serif',
  AVENIR = '"Avenir Next","Helvetica Neue",sans-serif',
  FUTURA = 'Futura,"Avenir Next",sans-serif',
  IMPACT = 'Impact,"Arial Narrow",sans-serif',
  MARKER = '"Marker Felt","Chalkboard SE",cursive',
  SERIF = 'Baskerville,Georgia,serif';
/** words: how many at once in [tall, wide]. rest: how much a word shows before it's said. stack: the hot word gets a line of its own.
 *  hot: how the word that matters looks. pick: which one that is. soft: how the small joining words look. glow: a halo instead of a box. */
export const CAPTIONS = {
  plain: { name: 'Quiet pill', use: 'Words light up as you say them' },
  skew: { name: 'Hot slant', use: 'One big slanted word a line', words: [3, 4], stack: 1, glow: 1, rest: 0, font: SANS, weight: 700, hot: { size: 1.9, weight: 700, italic: 1, caps: 1, ink: 'accent' } },
  cobalt: { name: 'Big and small', use: 'Tight stack, the key word tall', words: [4, 5], stack: 1, glow: 1, rest: 0, font: SANS, weight: 700, hot: { size: 1.75, weight: 700, caps: 1, ink: 'accent' } },
  bigword: { name: 'The one word', use: 'Thin line, then one huge word', words: [3, 4], stack: 1, glow: 1, rest: 0, font: SANS, weight: 300, size: 0.95, hot: { size: 2.3, weight: 700, caps: 1 } },
  boxed: { name: 'Word by word', use: 'One word at a time, in a box', words: [1, 1], font: SANS, weight: 700, size: 1.3, box: 'accent', ink: '#ffffff', corner: 7, pad: [0.12, 0.34], over: 1 },
  two: { name: 'Two tones', use: 'It starts pale and ends in colour', words: [4, 6], glow: 1, font: AVENIR, weight: 800, size: 1.12, pick: 'end', hot: { ink: 'accent' } },
  marker: { name: 'Marker word', use: 'A calm line, one word scribbled', words: [4, 5], glow: 1, font: SANS, weight: 300, size: 1.12, hot: { font: MARKER, weight: 700, size: 1.28, caps: 1, ink: 'accent' } },
  goldword: { name: 'Gold hero', use: 'Small, big in gold, small', words: [4, 5], stack: 1, glow: 1, rest: 0, font: 'Verdana,"Helvetica Neue",sans-serif', weight: 400, size: 0.86, track: -0.04, hot: { size: 2.05, weight: 700, ink: '#fdb022' } },
  mint: { name: 'Mint card', use: 'Soft card, key words in black', words: [4, 6], font: FUTURA, weight: 700, size: 0.94, box: '#e2fae6', ink: '#1d2a20', corner: 22, hot: { box: '#0c0f07', ink: '#d3f528', corner: 9 } },
  select: { name: 'Selected text', use: 'The point, picked out in blue', words: [4, 6], glow: 1, font: SERIF, weight: 400, size: 1.18, track: -0.01, pick: 'end', hot: { italic: 1, box: '#0b5cc0', ink: '#ffffff', corner: 0 } },
  mixed: { name: 'Mixed type', use: 'Poster caps and one glowing word', words: [3, 4], stack: 1, glow: 1, rest: 0, font: IMPACT, weight: 400, size: 1.1, track: 0, caps: 1, hot: { font: SERIF, italic: 1, weight: 400, size: 1.7, ink: '#ffcd30' } },
  script: { name: 'Gold script', use: 'One word in proper handwriting', words: [3, 4], stack: 1, glow: 1, rest: 0, font: SANS, weight: 700, hot: { font: '"Snell Roundhand",cursive', weight: 700, size: 2.05, ink: '#c39a4e', track: 0 } },
  strip: { name: 'Ink strip', use: 'White on black, the point in red', words: [4, 6], font: AVENIR, weight: 600, size: 0.98, box: '#141210', ink: '#ffffff', corner: 5, pad: [0.24, 0.5], rest: 0.5, hot: { weight: 800, ink: '#ff7a62' } },
  accent: { name: 'One in colour', use: 'Bold white, one word glows', words: [4, 5], glow: 1, font: FUTURA, weight: 700, size: 1.06, hot: { ink: 'accent' } },
  inkstrip: { name: 'Comic strip', use: 'Straight from a comic panel', words: [4, 6], font: '"Chalkboard SE","Comic Sans MS",cursive', weight: 700, size: 1, box: '#120f0e', ink: '#fbf1d6', corner: 0, pad: [0.2, 0.55], rest: 0.5, hot: { ink: '#ff5c4f' } },
  amberpill: { name: 'Amber pill', use: 'The key word gets its own pill', words: [4, 5], font: AVENIR, weight: 600, size: 1, box: '#0b2e33', ink: '#fbf3e6', corner: 40, pad: [0.34, 0.7], hot: { weight: 800, box: '#ffb765', ink: '#0b2e33', corner: 30 } },
  track: { name: 'Highlighter', use: 'White card, amber over the point', words: [4, 6], font: FUTURA, weight: 700, size: 0.94, box: '#fdfdfb', ink: '#10151f', corner: 14, rest: 0.22, hot: { box: '#ffbe2e', ink: '#10151f', corner: 5 } },
  duo: { name: 'Two fonts', use: 'Quiet words lean, loud ones stand', words: [4, 5], glow: 1, rest: 0, font: AVENIR, weight: 800, size: 1.12, soft: { font: SERIF, italic: 1, weight: 400, size: 1.12 } },
  comic: { name: 'Marker shout', use: 'All in felt tip', words: [4, 6], glow: 1, rest: 0, font: MARKER, weight: 700, size: 1.22, track: 0, hot: { ink: 'accent' } },
  label: { name: 'Paper label', use: 'A strip of paper with your words', words: [4, 6], font: MARKER, weight: 700, size: 1.05, track: 0, box: '#fffdf7', ink: '#1a1a1a', corner: 2, pad: [0.22, 0.6], rest: 0.4, hot: { ink: '#d5372a' } },
  pen: { name: 'Yellow pen', use: 'Notebook words, one highlighted', words: [4, 6], font: 'Noteworthy,"Marker Felt",cursive', weight: 700, size: 1.08, track: 0, box: '#ffffff', ink: '#22304a', corner: 6, hot: { box: '#ffe45c', corner: 3 } },
  book: { name: 'Bedtime book', use: 'Old serif, soft light', words: [4, 6], glow: 1, font: SERIF, weight: 600, size: 1.16, track: -0.005, rest: 0, hot: { italic: 1 } },
};
const SMALL = new Set(
  "a an and are as at because be been but by can can't could did do does don't every for from get got had has have he her here him his how i i'd i'll i'm i've if in into is it it's its just let let's like me my no not now of off on one or our out over she so some still than that that's the their them then there there's these they they're this those to too up us very was we we're were what when where which who why will with would you you're your".split(' '),
);
const bare = (w) => w.toLowerCase().replace(/[^\p{L}\p{N}']+/gu, '');
/** Which words of a caption matter most. */
export function hot(words, style) {
  if (!style.hot) return [];
  if (words.length === 1) return [0];
  if (style.pick === 'end') return words.map((_, i) => i).slice(Math.ceil(words.length / 2));
  const worth = words.map((w, i) => (SMALL.has(bare(w)) ? 0 : /\d/.test(w) ? 40 : 10) + Math.min(12, bare(w).length) + i * 0.01);
  return [worth.indexOf(Math.max(...worth))];
}
export const small = (w) => SMALL.has(bare(w));
