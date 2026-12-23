import { Avatar, Collapse, Stage, Text, Window, type Act } from '../../kit'
import { Clip, Home, Key, Label, PaneRow } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './share.css'

// Tidy, then send. The new take is dragged from Today into the Demos folder,
// Copy video is pressed, and the film is pasted into a team chat. The pane,
// the buttons and "Copied. Paste it into any chat." are the app's own. The
// people are made up.

type S = { held: { x: number; y: number } | null; over: boolean; filed: boolean; copied: boolean; chat: boolean; sent: boolean }
const initial: S = { held: null, over: false, filed: false, copied: false, chat: false, sent: false }
const poster: S = { ...initial, filed: true, copied: true, chat: true, sent: true }
const NAME = 'Why gibbons never miss'

async function script(a: Act<S>) {
  a.mark('loop')
  await a.wait(900)
  await a.move({ at: 'take', x: 0.7, y: 0.6 })
  await a.wait(150)
  a.mark('drag')
  const row = a.rect('take')
  const from = { x: row.x + row.width * 0.7, y: row.y + row.height * 0.6 }
  await a.drag({ at: 'demos', x: 0.75, y: 0.7 }, (at) => {
    const d = a.rect('demos')
    a.put({ held: { x: row.x + at.x - from.x, y: row.y + at.y - from.y }, over: at.y < d.y + d.height + 4 })
  }, { duration: 1000 })
  await a.set({ held: null, over: false, filed: true })
  await a.wait(900)
  await a.click({ at: 'copy', x: 0.86, y: 0.72 })
  await a.set({ copied: true })
  a.mark('copy')
  await a.wait(900)
  await a.set({ chat: true })
  void a.move({ x: 838, y: 560 })
  await a.wait(1000)
  await a.key('cmd+v')
  await a.set({ sent: true })
  a.mark('paste')
  await a.wait(3600)
  await a.set({ chat: false, copied: false })
  await a.wait(120)
  await a.set({ filed: false })
  await a.wait(500)
  await a.snap({ sent: false })
  await a.wait(300)
}

export default function GibbonShare() {
  return (
    <Stage<S> width={960} height={600} initial={initial} poster={poster} script={script} cursor={{ at: { x: 838, y: 560 }, style: 'large' }} keys="bottom-left" className="gb gs">
      {(s) => (
        <>
          <Home
            style={{ position: 'absolute', left: 64, top: 48, width: 832, height: 640 }}
            pane={<>
              <Label>Folders</Label>
              <PaneRow name="For the team" icon="folder" />
              <PaneRow name="Bug: the menu jumps" thumb="quick" deep />
              <PaneRow name="Week 51 update" thumb="world" deep />
              <div className="gs-drop" data-over={s.over || undefined}><PaneRow name="Demos" icon="folder" target="demos" /></div>
              <PaneRow name="How the new key works" thumb="calm-chapters" deep />
              <Collapse open={s.filed}><PaneRow name={NAME} thumb="motion" deep on /></Collapse>
              <Label>Today</Label>
              <Collapse open={!s.filed && !s.held}><PaneRow name={NAME} thumb="motion" on target="take" /></Collapse>
              <PaneRow name="Hello from the forest" thumb="fireside" />
            </>}
          >
            <div className="gs-page">
              <div className="gb-film gs-film"><Clip key={String(s.chat)} id="motion" play={!s.chat} from={s.chat ? 2.6 : 0.9} className="gb-fill gs-pic" /></div>
              <div className="gs-foot">
                <div><div className="gb-h">{NAME}</div><Text className="gb-sub">Just now, 21 sec</Text></div>
                <span style={{ flex: 1 }} /><Key icon="save">Save</Key><Key main icon="copy" target="copy">Copy video</Key>
              </div>
              <Text className="gs-note" style={{ opacity: s.copied ? 1 : 0 }}>Copied. Paste it into any chat.</Text>
            </div>
          </Home>
          {s.held && <div className="gs-held" style={{ left: s.held.x, top: s.held.y }}><PaneRow name={NAME} thumb="motion" /></div>}
          <div className="gs-chat" data-show={s.chat || undefined}>
            <Window title="Team chat" lightsSize="large" className="gb-win gs-chatwin">
              <div className="gs-thread">
                <div className="gs-msg"><Avatar name="Maya" size={30} /><div><div className="gs-who">Maya</div><Text wrap className="gs-text">Anyone got a demo of the tab thing?</Text></div></div>
                <Collapse open={s.sent} reveal="drop" from="below">
                  <div className="gs-msg"><Avatar name="Theo" size={30} /><div style={{ flex: 1 }}><div className="gs-who">Theo</div><div className="gb-film gs-sent"><Clip id="motion" play={s.sent} from={0.9} className="gb-fill" /></div></div></div>
                </Collapse>
              </div>
            </Window>
          </div>
        </>
      )}
    </Stage>
  )
}
