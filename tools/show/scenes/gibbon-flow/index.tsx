import names from '../gibbon-parts/art/names.json'
import { useEffect, useRef, useState } from 'react'
import { Icon, Meter, Stage, Text, Window, clock, type Act } from '../../kit'
import { Clip, Glyph, Home, Key, Label, PaneRow, Take, pic } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import '../gibbon-make/make.css'
import './flow.css'

// The whole trip in one go: the key, the count in the notch, a take, Stop, Quick Edit, a look,
// the film being drawn, the film. Closing the window is the reset. The notch is drawn from
// Notch.swift and its gibbon is the app's own film of him. Every word is the app's.

type Notch = 'rest' | 'count' | 'live' | 'got'
type Step = 'choose' | 'look' | 'wait' | 'film'
type S = { notch: Notch; n: number; run: boolean; sec: number; home: boolean; step: Step; over: boolean; pick: string; done: number; film: boolean; copied: boolean }
const initial: S = { notch: 'rest', n: 3, run: false, sec: 0, home: false, step: 'choose', over: false, pick: '', done: 0, film: false, copied: false }
const poster: S = { ...initial, home: true, step: 'look', pick: 'daylight' }
const ORDER: Step[] = ['choose', 'look', 'wait', 'film']
const LOOKS = ['daylight', 'fireside', 'stage', 'pop', 'press', 'scrap'] as const
const KINDS = [
  ['quick', 'Quick Edit', 'Cuts the silences, the ums and the retakes.'],
  ['motion', 'Motion Video', 'Claude or ChatGPT turns it into a motion film.'],
  ['world', 'Immersive Video', 'Builds a 3D world around what you said.'],
] as const

const MOVES = { climb: 71, play: 112, cheer: 82 }
/** The app's own sheets: ten pictures a row, 24 a second. */
function Gibbon({ move, from = 0, back, on }: { move: keyof typeof MOVES; from?: number; back?: boolean; on: boolean }) {
  const el = useRef<HTMLDivElement>(null), n = MOVES[move], rows = Math.ceil(n / 10)
  useEffect(() => {
    if (!on) return
    const began = clock.now(); let id = 0
    const show = () => {
      const k = Math.min(n - 1, from + Math.floor(((clock.now() - began) / 1000) * 24)), f = back ? n - 1 - k : k
      if (el.current) el.current.style.backgroundPosition = `${((f % 10) / 9) * 100}% ${(Math.floor(f / 10) / (rows - 1)) * 100}%`
      id = clock.raf(show)
    }
    show()
    return () => clock.cancelRaf(id)
  }, [move, from, back, on, n, rows])
  return <div ref={el} className="gf-gibbon" style={{ backgroundImage: `url(${pic(`move-${move}.webp`)})`, backgroundSize: `1000% ${rows * 100}%` }} />
}

// The take is 34 seconds and nobody wants to watch all of it, so the clock runs fast.
const BARS = [0.35, 0.6, 0.85, 0.5, 0.95, 0.7, 0.4, 0.8]
function Live({ run }: { run: boolean }) {
  const [t, set] = useState(0)
  useEffect(() => {
    if (!run) return
    set(0); let n = 0, id = 0
    const next = () => { id = clock.timeout(() => { set(++n); next() }, 200) }
    next()
    return () => clock.clearTimeout(id)
  }, [run])
  const on = Math.round(BARS[t % BARS.length]! * 5)
  return (
    <div className="gf-top">
      <i className="gf-dot" /><span className="gf-time">0:{String(Math.min(34, Math.round(t * 2.8))).padStart(2, '0')}</span>
      <span className="gf-bars">{[0, 1, 2, 3, 4].map((i) => <i key={i} data-on={i < on || undefined} />)}</span>
    </div>
  )
}

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(500)
  await a.key('option+2')
  await a.set({ notch: 'count', n: 3 })
  a.mark('count')
  await a.wait(700)
  await a.set({ n: 2 })
  await a.wait(600)
  await a.set({ n: 1 })
  await a.wait(600)
  await a.set({ notch: 'live', run: true })
  a.mark('live')
  await a.wait(1900)
  await a.click({ at: 'stop', x: 0.8, y: 0.7 })
  await a.set({ notch: 'got', run: false })
  a.mark('got')
  void a.move({ x: 860, y: 400 })
  await a.wait(1100)
  await a.set({ notch: 'rest', home: true })
  a.mark('choose')
  await a.wait(900)
  await a.move({ at: 'k-quick', x: 0.6, y: 0.4 })
  await a.set({ over: true })
  await a.wait(550)
  await a.click()
  await a.set({ step: 'look', over: false })
  a.mark('look')
  await a.wait(900)
  await a.click({ at: 's-daylight', x: 0.7, y: 0.45 })
  await a.set({ pick: 'daylight' })
  await a.wait(650)
  await a.click({ at: 'make', x: 0.86, y: 0.72 })
  await a.set({ step: 'wait' })
  a.mark('wait')
  void a.move({ x: 860, y: 330 })
  await a.wait(350)
  for (let i = 1; i <= 8; i++) { await a.set({ done: i / 8, sec: i }); await a.wait(230) }
  await a.set({ step: 'film', film: true })
  a.mark('film')
  await a.wait(2300)
  await a.click({ at: 'copy', x: 0.88, y: 0.72 })
  await a.set({ copied: true })
  a.mark('copied')
  await a.wait(1300)
  await a.click({ at: 'close', x: 0.6, y: 0.6 })
  await a.set({ home: false })
  void a.move({ x: 860, y: 470 })
  await a.wait(700)
  await a.snap({ ...initial })
  await a.wait(300)
}

export default function GibbonFlow() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} cursor={{ at: { x: 860, y: 470 }, style: 'large', idle: false }} keys="bottom-left" className="gb gm gf">
      {(s) => {
        const page = (step: Step) => ({ className: `gb-page gf-page-${step}`, 'data-show': s.step === step || undefined, 'data-past': ORDER.indexOf(step) < ORDER.indexOf(s.step) || undefined })
        return (
          <>
            <Window title="Notes" lightsSize="large" className="gb-win gf-notes" receded={s.home}>
              <div className="gf-paper">
                <div className="gf-title">Things to say</div>
                {['You have 40 tabs open.', 'One is playing music.', 'Click this one button.'].map((t) => <Text key={t} wrap className="gf-line">{t}</Text>)}
              </div>
            </Window>

            <div className="gf-home" data-show={s.home || undefined}>
              <Home
                style={{ width: 880, height: 640 }}
                pane={<>
                  <Label>Folders</Label>
                  <PaneRow name="For the team" icon="folder" />
                  <PaneRow name="Demos" icon="folder" />
                  <Label>Today</Label>
                  <PaneRow name="Why gibbons never miss" thumb="screen" />
                  <PaneRow name="Recording" icon="take" deep on={s.step !== 'film'} />
                  <PaneRow name="Daylight" deep on={s.step === 'film'} away={s.step !== 'film'} />
                </>}
              >
                <div {...page('choose')}>
                  <div className="gb-h">Nice take. What should it become?</div>
                  <Text className="gb-sub">34 sec</Text>
                  <div className="gb-film gm-take"><Take play={s.home && s.step === 'choose'} /></div>
                  <div className="gm-kinds">
                    {KINDS.map(([id, name, line]) => (
                      <div key={id} className="gm-kind" data-target={`k-${id}`} data-over={(id === 'quick' && s.over) || undefined}>
                        <Clip id={id} play={id === 'quick' && s.over} from={id === 'motion' ? 1.6 : 0.6} className="gb-fill gm-kind__pic" />
                        <div className="gm-kind__foot"><div className="gm-kind__name"><Glyph name={id} size={16} />{name}</div><div className="gm-kind__line">{line}</div></div>
                      </div>
                    ))}
                  </div>
                </div>

                <div {...page('look')}>
                  <div className="gb-h">Quick Edit</div>
                  <Text className="gb-sub">Pick how it should look. The cutting happens on this Mac.</Text>
                  <div className="gm-styles gf-looks">
                    <div className="gm-style gm-add"><Icon name="plus" size={22} stroke={2} /><div className="gm-style__name">Add a style</div></div>
                    {LOOKS.map((id) => (
                      <div key={id} className="gm-style" data-target={`s-${id}`} data-on={s.pick === id || undefined}>
                        <Clip id={id} play={s.step === 'look'} className="gm-style__pic" />
                        <div className="gm-style__name">{names[id][0]}</div>
                      </div>
                    ))}
                  </div>
                  <div className="gm-bar"><Key>Wide</Key><Key>All the good bits</Key><span style={{ flex: 1 }} /><Key main icon="quick" target="make">Make it</Key></div>
                </div>

                <div {...page('wait')}>
                  <img src={pic('hang.webp')} className="gm-hang" alt="" />
                  <div className="gm-words gf-words">
                    <div className="gm-big">Yeah, working on it.</div>
                    <Text className="gf-soon">This one is quick. Hang on.</Text>
                    <div className="gf-prog">
                      <div className="gf-doing"><Text>Drawing every frame</Text><span>0:{String(s.sec).padStart(2, '0')}</span></div>
                      <Meter value={s.done} className="gm-meter" />
                    </div>
                  </div>
                </div>

                <div {...page('film')}>
                  <div className="gb-film gm-made gf-made"><Clip id="quick" play={s.film} className="gb-fill" /></div>
                  <div className="gm-foot">
                    <div><div className="gb-h">Why gibbons never miss</div><Text className="gb-sub">Just now, 27 sec</Text></div>
                    <span style={{ flex: 1 }} />
                    <Key icon="share">Share</Key><Key main icon="copy" target="copy"><span className="gf-copy">{s.copied ? 'Copied' : 'Copy video'}</span></Key>
                  </div>
                </div>
                <div className="gf-close" data-target="close"><Glyph name="close" size={14} /></div>
              </Home>
            </div>

            <div className="gf-notch" data-is={s.notch}>
              <div className="gf-glow" />
              <div className="gf-in gf-count" data-show={s.notch === 'count' || undefined}>
                <Gibbon move="climb" from={18} back on={s.notch === 'count'} />
                <div className="gf-n">{s.n}</div>
                <div className="gf-small"><Glyph name="close" size={18} /><span>Not yet</span></div>
              </div>
              <div className="gf-in gf-live" data-show={s.notch === 'live' || undefined}>
                <Live run={s.run} />
                <div className="gf-row">
                  <div className="gf-small"><Glyph name="bin" size={20} /><span>Throw away</span></div>
                  <div className="gf-small"><Glyph name="again" size={20} /><span>Start over</span></div>
                  <div className="gf-small"><Glyph name="pause" size={20} /><span>Pause</span></div>
                  <Gibbon move="play" on={s.notch === 'live'} />
                  <div className="gf-stop" data-target="stop"><i />Stop</div>
                </div>
              </div>
              <div className="gf-in gf-got" data-show={s.notch === 'got' || undefined}>
                <Gibbon move="cheer" from={34} on={s.notch === 'got'} />
                <div><div className="gf-done">Got it</div><div className="gf-long">0:34</div></div>
                <div className="gf-tick"><Icon name="check" size={18} stroke={3} /></div>
              </div>
            </div>
          </>
        )
      }}
    </Stage>
  )
}
