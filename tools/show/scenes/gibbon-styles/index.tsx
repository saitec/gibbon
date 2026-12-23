import names from '../gibbon-parts/art/names.json'
import { Bar, Stage, type Act } from '../../kit'
import { Clip } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './styles.css'

// Every style is a moving picture, all at once, the grid running off every
// edge. One at a time comes forward and says its name. From many-of-one.

const GRID = [
  ['scrap', 'grid-card', 'night', 'pop', 'step-cards'],
  ['cutout-proof', 'object-lab', 'islands', 'giant-words', 'daylight'],
  ['theatre', 'press', 'torn-paper', 'planet', 'fireside'],
  ['stage', 'place', 'growing-diagram', 'onward', 'marked-page'],
] as const
const TOUR = ['object-lab', 'planet', 'giant-words', 'torn-paper', 'islands'] as const
type S = { on: string }

async function script(a: Act<S>) {
  a.mark('loop')
  for (const on of TOUR) { await a.set({ on }); await a.wait(2400) }
}

export default function GibbonStyles() {
  return (
    <Stage<S> width={960} height={600} initial={{ on: TOUR[0] }} poster={{ on: 'torn-paper' }} script={script} className="gb gt">
      {(s) => (
        <div className="gt-grid">
          {GRID.flat().map((id, i) => (
            <div key={id} className="gt-tile" data-on={s.on === id || undefined}>
              <Clip id={id} className="gt-pic" />
              {i % 5 === 0 || i % 5 === 4
                ? <div className="gt-bars"><Bar w={[92, 116, 80, 104][Math.floor(i / 5)]} h={9} r={4.5} tone={4} /><Bar w={[150, 128, 142, 120][Math.floor(i / 5)]} h={7} r={3.5} tone={2} /></div>
                : <><div className="gt-name">{names[id][0]}</div><div className="gt-line">{names[id][1]}</div></>}
            </div>
          ))}
        </div>
      )}
    </Stage>
  )
}
