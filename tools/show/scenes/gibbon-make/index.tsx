import names from '../gibbon-parts/art/names.json'
import { Icon, Meter, Stage, Text, type Act } from '../../kit'
import { Clip, Glyph, Home, Key, Label, PaneRow, Take, pic } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './make.css'

// The whole trick in one window. A take has just ended: Gibbon asks what it
// should become, Motion Video is picked, a style is picked, the gibbon swings
// while it works, the film plays. New film goes back to the question, which is
// where the loop began. Every word is the app's own.

type Step = 'choose' | 'style' | 'wait' | 'film'
type S = { step: Step; over: string; pick: string; done: number; drafts: number; film: boolean }
const initial: S = { step: 'choose', over: '', pick: '', done: 0, drafts: 0, film: false }
const poster: S = { ...initial, over: 'motion' }
const ORDER: Step[] = ['choose', 'style', 'wait', 'film']

const KINDS = [
  ['quick', 'Quick Edit', 'Cuts the silences, the ums and the retakes.', 'quick'],
  ['motion', 'Motion Video', 'Claude or ChatGPT turns it into a motion film.', 'motion'],
  ['world', 'Immersive Video', 'Builds a 3D world around what you said.', 'world'],
] as const
const STYLES = ['object-lab', 'giant-words', 'cutout-proof', 'torn-paper', 'growing-diagram'] as const

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(900)
  a.mark('choose')
  await a.move({ at: 'k-quick', x: 0.62, y: 0.4 })
  await a.set({ over: 'quick' })
  await a.wait(700)
  await a.move({ at: 'k-motion', x: 0.7, y: 0.62 })
  await a.set({ over: 'motion' })
  await a.wait(1100)
  await a.click()
  await a.set({ step: 'style', over: '' })
  a.mark('style')
  await a.wait(500)
  await a.click({ at: 's-giant-words', x: 0.72, y: 0.5 })
  await a.set({ pick: 'giant-words' })
  await a.wait(450)
  await a.click({ at: 'make', x: 0.86, y: 0.72 })
  await a.set({ step: 'wait' })
  a.mark('wait')
  void a.move({ x: 838, y: 470 })
  await a.wait(500)
  for (let i = 1; i <= 5; i++) { await a.set({ done: i / 5, drafts: i }); await a.wait(520) }
  await a.set({ step: 'film', film: true })
  a.mark('film')
  await a.wait(4300)
  await a.click({ at: 'again', x: 0.86, y: 0.7 })
  await a.set({ step: 'choose' })
  await a.wait(500)
  await a.snap({ pick: '', done: 0, drafts: 0, film: false })
  await a.move({ x: 838, y: 470 })
  await a.wait(500)
}

export default function GibbonMake() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} cursor={{ at: { x: 838, y: 470 }, style: 'large', idle: false }} className="gb gm">
      {(s) => {
        const page = (step: Step) => ({ className: `gb-page gm-page-${step}`, 'data-show': s.step === step || undefined, 'data-past': ORDER.indexOf(step) < ORDER.indexOf(s.step) || undefined })
        return (
          <Home
            style={{ position: 'absolute', left: 64, top: 48, width: 832, height: 640 }}
            pane={<>
              <Label>Folders</Label>
              <PaneRow name="For the team" icon="folder" />
              <PaneRow name="Demos" icon="folder" />
              <Label>Today</Label>
              <PaneRow name="Why gibbons never miss" thumb="screen" />
              <PaneRow name="Recording" icon="take" deep on={s.step !== 'film'} />
              <PaneRow name="Pop" deep on={s.step === 'film'} away={s.step !== 'film'} />
            </>}
          >
            <div {...page('choose')}>
              <div className="gb-h">Nice take. What should it become?</div>
              <Text className="gb-sub">34 sec</Text>
              <div className="gb-film gm-take"><Take /></div>
              <div className="gm-kinds">
                {KINDS.map(([id, name, line, clip]) => (
                  <div key={id} className="gm-kind" data-target={`k-${id}`} data-over={s.over === id || undefined}>
                    <Clip id={clip} play={s.over === id} from={id === 'motion' ? 1.6 : 0.6} className="gb-fill gm-kind__pic" />
                    <div className="gm-kind__foot"><div className="gm-kind__name"><Glyph name={id} size={16} />{name}</div><div className="gm-kind__line">{line}</div></div>
                  </div>
                ))}
              </div>
            </div>

            <div {...page('style')}>
              <div className="gb-h">Motion Video</div>
              <Text className="gb-sub">Pick a style. Claude draws the film on your own plan.</Text>
              <div className="gm-styles">
                <div className="gm-style gm-add"><Icon name="plus" size={22} stroke={2} /><div className="gm-style__name">Add a style</div></div>
                {STYLES.map((id) => (
                  <div key={id} className="gm-style" data-target={`s-${id}`} data-on={s.pick === id || undefined}>
                    <Clip id={id} play={s.step === 'style'} className="gm-style__pic" />
                    <div className="gm-style__name">{names[id][0]}</div>
                  </div>
                ))}
              </div>
              <div className="gm-bar"><Key>Wide</Key><Key>30 sec</Key><Key>Claude</Key><span style={{ flex: 1 }} /><Key main icon="motion" target="make">Make it</Key></div>
            </div>

            <div {...page('wait')}>
              <img src={pic('hang.webp')} className="gm-hang" alt="" />
              <div className="gm-words">
                <div className="gm-big">Yeah, working on it.</div>
                <div className="gm-prog"><Meter value={s.done} className="gm-meter" /></div>
                <div className="gm-drafts">{[0, 1.2, 2.4, 3.6, 4.8].map((at, i) => <Clip key={at} id="motion" play={false} from={at} className="gm-draft" style={{ opacity: s.drafts > i ? 1 : 0, scale: s.drafts > i ? '1' : '.94' }} />)}</div>
              </div>
            </div>

            <div {...page('film')}>
              <div className="gb-film gm-made"><Clip id="motion" play={s.film} from={1.1} className="gb-fill" /></div>
              <div className="gm-foot">
                <div><div className="gb-h">Why gibbons never miss</div><Text className="gb-sub">Just now, 21 sec</Text></div>
                <span style={{ flex: 1 }} />
                <Key icon="motion" target="again">New film</Key><Key main icon="copy">Copy video</Key>
              </div>
            </div>
          </Home>
        )
      }}
    </Stage>
  )
}
