import { Check, Collapse, Field, Meter, Stage, Swap, Text, Window, type Act } from '../../kit'
import { Clip, Take, pic } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './chat.css'

// The film made from a chat. "Use Gibbon to edit my last recording." is sent,
// the chat works through Gibbon's questions, and the film lands in Gibbon's
// own window, which hangs over the chat's edge from the first frame. A new chat is the reset.
// Copied from examples/ai-chat: the thread moves as one, nothing pops.

const Q = 'Use Gibbon to edit my last recording.'
type S = { draft: string; sent: boolean; step: number; gib: boolean; film: boolean }
const initial: S = { draft: '', sent: false, step: 0, gib: false, film: false }
const poster: S = { draft: '', sent: true, step: 4, gib: true, film: true }
const STEPS = ['Listen to the take', 'Plan the story', 'Draw 7 scenes']

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(700)
  a.mark('type')
  await a.type('draft', Q, { interval: 42 })
  await a.wait(350)
  await a.key('enter')
  await a.set({ sent: true, draft: '' })
  await a.wait(450)
  a.mark('work')
  await a.set({ step: 1, gib: true })
  await a.wait(1200)
  await a.set({ step: 2 })
  await a.wait(1200)
  await a.set({ step: 3 })
  await a.wait(1500)
  a.mark('film')
  await a.set({ step: 4, film: true })
  await a.wait(4300)
  a.mark('new')
  await a.key('cmd+n')
  await a.set({ sent: false, step: 0, gib: false })
  await a.wait(700)
  await a.snap({ film: false })
}

export default function GibbonChat() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} keys="bottom-right" className="gb gc">
      {(s) => {
        const state = !s.gib ? 'Recording, 34 sec' : s.film ? 'Motion Video, 21 sec' : 'Claude is on it'
        return <>
          <Window title="Claude" lightsSize="large" className="gb-win gc-win">
            <div className="gc-body">
              <div className="gc-hello" data-off={s.sent || undefined}>What are we making?</div>
              <div className="gc-thread">
                <Collapse open={s.sent} reveal="drop"><div className="gc-q"><Text wrap>{Q}</Text></div></Collapse>
                {STEPS.map((t, i) => (
                  <Collapse key={t} open={s.step > i} reveal="drop">
                    <div className="gc-step"><Check on={s.step > i + 1} pending={s.step === i + 1} size={18} /><Text>{t}</Text></div>
                  </Collapse>
                ))}
                <Collapse open={s.step > 3} reveal="drop"><div className="gc-a"><Text wrap>Done. It opens on the 40 tabs and ends with one home for all of them. 21 seconds.</Text></div></Collapse>
              </div>
              <Field value={s.draft} placeholder="Reply to Claude" focused={!s.sent} className="gc-field" />
            </div>
          </Window>
          <div className="gc-gib">
            <Window title="Gibbon" lightsSize="large" className="gb-win gc-gibwin">
              <div className="gc-stage">
                <div className="gc-film" style={{ opacity: s.gib ? 0 : 1 }}><Take play={!s.gib} /></div>
                <div className="gc-wait" style={{ opacity: s.gib && !s.film ? 1 : 0 }}>
                  <img src={pic('hang.webp')} alt="" className="gc-hang" />
                  <div className="gc-line">Yeah, working on it.</div>
                  <Meter value={[0, 0.2, 0.5, 0.9, 1][s.step]!} className="gc-meter" />
                </div>
                <div className="gc-film" style={{ opacity: s.film && s.gib ? 1 : 0 }}><Clip id="motion" play={s.film} from={1.1} className="gb-fill" /></div>
              </div>
              <div className="gc-name">Why gibbons never miss</div>
              <div className="gc-sub"><Swap id={state}>{state}</Swap></div>
            </Window>
          </div>
        </>
      }}
    </Stage>
  )
}
