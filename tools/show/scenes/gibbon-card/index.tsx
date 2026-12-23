import { Stage, Window } from '../../kit'
import { Clip, pic } from '../gibbon-parts/parts'
import '../gibbon-parts/parts.css'
import './card.css'

// The social card: what people see when the repo's link is pasted somewhere.
export default function GibbonCard() {
  return (
    <Stage width={1280} height={640} initial={{}} className="gb gd">
      {() => (
        <>
          <img src={pic('hang.webp')} alt="" className="gd-hang" />
          <div className="gd-words"><div className="gd-name">Gibbon</div><div className="gd-line">Press a key. Talk.<br />Get a film back.</div></div>
          <Window lightsSize="large" className="gb-win gd-win"><div className="gd-in"><div className="gb-film gd-film"><Clip id="motion" play={false} from={2.4} className="gb-fill" /></div><div className="gb-h gd-t">Why gibbons never miss</div></div></Window>
        </>
      )}
    </Stage>
  )
}
