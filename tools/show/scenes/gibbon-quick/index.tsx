import { Count, Segmented, Stage, Window, type Act } from '../../kit'
import voice from '../gibbon-parts/art/voice.json'
import { Clip, Take } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './quick.css'

// What Quick Edit takes out, drawn from the demo take. The words struck are
// the ones QuickCut.swift drops, the voice is the real recording (one bar a
// quarter second), and 0:34 to 0:27 is the length of docs/films/quick.mp4.
// Beats: the switch goes to Quick Edit, the ums are struck, words and silences
// close up, the length rolls down. Switching back to Recording is the reset.

type S = { quick: boolean; struck: boolean; shut: boolean; sec: number }
const initial: S = { quick: false, struck: false, shut: false, sec: 34 }
const poster: S = { quick: true, struck: true, shut: false, sec: 34 }

// Lines are fixed, so nothing hops from one to the next as words close up
const LINES: [string, 1?][][] = [
  [['Hi, '], ['um,', 1], ["so I'm Gibbon. "], ['I edit,', 1], ['I edit videos, ']],
  [['okay,', 1], ['so this is your screen. You have 40 tabs open.']],
  [['One of them is playing music and '], ['uh,', 1], ['you will never find it.']],
]
// Seconds of the take that Quick Edit throws away
const OUT: [number, number][] = [[0.4, 0.65], [2.2, 2.6], [3.9, 5.3], [11.85, 12.3], [13.5, 14.5], [17.2, 18.6], [28.1, 30.1]]
const gone = (i: number) => OUT.some(([a, b]) => i * 0.25 >= a - 0.12 && i * 0.25 < b)

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(1100)
  a.mark('on')
  await a.click({ at: 'seg-quick', x: 0.86, y: 0.7 })
  await a.set({ quick: true })
  await a.wait(350)
  await a.set({ struck: true })
  void a.move({ x: 862, y: 300 })
  await a.wait(1500)
  a.mark('shut')
  await a.set({ shut: true, sec: 27 })
  await a.wait(3900)
  a.mark('off')
  await a.click({ at: 'seg-take', x: 0.86, y: 0.7 })
  await a.set({ quick: false, shut: false, sec: 34 })
  await a.wait(450)
  await a.set({ struck: false })
  void a.move({ x: 862, y: 300 })
  await a.wait(900)
}

export default function GibbonQuick() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} cursor={{ at: { x: 862, y: 300 }, style: 'large' }} className="gb gq">
      {(s) => (
        <Window title="Why gibbons never miss" lightsSize="large" className="gb-win gq-win">
          <div className="gq-body">
            <div className="gb-film gq-film">
              <Take />
              <Clip id="quick" className="gb-fill gq-cut" style={{ opacity: s.quick ? 1 : 0 }} />
            </div>
            <div className="gq-side">
              <Segmented items={['Recording', 'Quick Edit']} value={s.quick ? 1 : 0} targets={['seg-take', 'seg-quick']} className="gq-seg" />
              <div className="gq-long"><Count value={s.sec} format={(n) => `0:${String(Math.round(n)).padStart(2, '0')}`} duration={900} /></div>
            </div>
            <div className="gq-words">
              {LINES.map((line, n) => <div key={n} className="gq-line">{line.map(([t, bad], i) => bad
                ? <span key={i} className="gq-bad" data-struck={s.struck || undefined} data-shut={s.shut || undefined}><span>{t}</span></span>
                : <span key={i}>{t}</span>)}</div>)}
            </div>
            <div className="gq-voice" data-struck={s.struck || undefined} data-shut={s.shut || undefined}>
              {voice.map((v, i) => <i key={i} data-out={gone(i) || undefined} style={{ height: Math.max(4, v * 66) }} />)}
            </div>
          </div>
        </Window>
      )}
    </Stage>
  )
}
