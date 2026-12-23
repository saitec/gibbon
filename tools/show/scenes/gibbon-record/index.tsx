import { Stage, Text, Window, clock, type Act } from '../../kit'
import { useEffect, useState } from 'react'
import { Clip, Glyph, Home, Key, Label, PaneRow } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './record.css'

// One key. Option 2 drops the round mirror in, the time runs, Option 2 again
// stops it and the take lands in Gibbon, asking what it should become. Closing
// the window is the reset. The mirror, its clock and its Stop button are drawn
// from CameraTake.swift.

type S = { live: boolean; run: boolean; home: boolean }
const initial: S = { live: false, run: false, home: false }
const poster: S = { live: true, run: true, home: false }

function Time({ run }: { run: boolean }) {
  const [t, set] = useState(0)
  useEffect(() => {
    if (!run) return
    set(0)
    let n = 0, id = 0
    const next = () => { id = clock.timeout(() => { set(++n); next() }, 1000) }
    next()
    return () => clock.clearTimeout(id)
  }, [run])
  return <span className="gr-time">0:{String(t).padStart(2, '0')}</span>
}

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(700)
  a.mark('start')
  await a.key('option+2')
  await a.set({ live: true, run: true })
  await a.wait(5250)
  a.mark('stop')
  await a.key('option+2')
  await a.set({ run: false })
  await a.wait(180)
  await a.set({ live: false, home: true })
  a.mark('land')
  await a.wait(3000)
  await a.click({ at: 'close', x: 0.6, y: 0.6 })
  await a.set({ home: false })
  void a.move({ x: 850, y: 520 })
  await a.wait(1100)
}

export default function GibbonRecord() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} cursor={{ at: { x: 850, y: 520 }, style: 'large' }} keys="bottom-left" className="gb gr">
      {(s) => (
        <>
          <Window title="Notes" lightsSize="large" className="gb-win gr-notes" receded={s.home}>
            <div className="gr-page">
              <div className="gr-title">Things to say</div>
              {['You have 40 tabs open.', 'One is playing music.', 'Click this one button.'].map((t) => <Text key={t} wrap className="gr-line">{t}</Text>)}
            </div>
          </Window>

          <div className="gr-mirror" data-show={s.live || undefined}>
            <Clip id="square" play={s.live} className="gr-round" />
            <div className="gr-pill"><Time run={s.run} /><span className="gr-stop"><i />Stop</span></div>
          </div>

          <div className="gr-home" data-show={s.home || undefined}>
            <Home style={{ width: 832, height: 640 }} pane={<><Label>Today</Label><PaneRow name="New take" thumb="face" /><PaneRow name="Recording" icon="take" deep on /></>}>
              <div className="gr-in">
                <div className="gb-h">Nice take. What should it become?</div>
                <Text className="gb-sub">5 sec</Text>
                <div className="gb-film gr-take"><Clip id="face" play={s.home} className="gb-fill" /></div>
                <div className="gr-keys"><Key icon="quick">Quick Edit</Key><Key icon="motion">Motion Video</Key><Key icon="world">Immersive Video</Key></div>
                <div className="gr-close" data-target="close"><Glyph name="close" size={14} /></div>
              </div>
            </Home>
          </div>
        </>
      )}
    </Stage>
  )
}
