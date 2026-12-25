import { useContext, useEffect, useRef, type CSSProperties, type ReactNode } from 'react'
import { CircleDot, Copy, Download, Earth, Film, Folder, LayoutGrid, Pause, RotateCcw, Scan, Scissors, Search, Share, Trash2, Video, WandSparkles, X } from 'lucide-react'
import { Bar, Text, Window, clock } from '../../kit'
import { StillContext } from '../../kit/reduced-motion'
import thumbs from './art/thumbs.json'
import './parts.css'

// What every Gibbon scene shares: the window with its one pane, the buttons,
// and Clip, a moving picture that runs on the stage's clock so a film of the
// scene lands on the same frame every time. The pictures come from the clay
// gibbon demo (see art.sh). Icons are lucide, one family at one stroke.

const art = import.meta.glob<string>('./art/*.{jpg,webp}', { eager: true, query: '?url', import: 'default' })
export const pic = (name: string) => art[`./art/${name}`]!

type Sheet = { file: string; n: number; fps: number; cols: number }
const SHEETS: Record<string, Sheet> = {
  screen: { file: 'screen.jpg', n: 60, fps: 12, cols: 8 },
  face: { file: 'face.jpg', n: 96, fps: 10, cols: 10 },
  square: { file: 'square.jpg', n: 96, fps: 10, cols: 10 },
  quick: { file: 'quick.jpg', n: 60, fps: 12, cols: 8 },
  motion: { file: 'motion.jpg', n: 72, fps: 12, cols: 9 },
  world: { file: 'world.jpg', n: 60, fps: 12, cols: 8 },
}
for (const [id, [n, fps]] of Object.entries(thumbs as unknown as Record<string, [number, number]>)) SHEETS[id] = { file: `t-${id}.jpg`, n, fps, cols: 8 }

/** A moving picture. `play` false holds its frame; turning true starts from `from` (seconds). */
export function Clip({ id, play = true, from = 0, className, style, children }: { id: string; play?: boolean; from?: number; className?: string; style?: CSSProperties; children?: ReactNode }) {
  const el = useRef<HTMLDivElement>(null)
  // Paused, it holds the frame it is on; only a fresh start goes back
  const seen = useRef(false)
  const still = useContext(StillContext)
  const s = SHEETS[id]!
  const rows = Math.ceil(s.n / s.cols)
  useEffect(() => {
    const show = (t: number) => {
      const f = Math.floor((t + from) * s.fps) % s.n
      if (el.current) el.current.style.backgroundPosition = `${((f % s.cols) / (s.cols - 1)) * 100}% ${rows > 1 ? (Math.floor(f / s.cols) / (rows - 1)) * 100 : 0}%`
    }
    if (still || !seen.current) { seen.current = true; show(0) }
    if (!play || still) return
    const began = clock.now()
    let id = 0
    const tick = () => { show((clock.now() - began) / 1000); id = clock.raf(tick) }
    id = clock.raf(tick)
    return () => clock.cancelRaf(id)
  }, [play, from, still, s, rows])
  return <div ref={el} className={`gb-clip ${className ?? ''}`} style={{ backgroundImage: `url(${pic(s.file)})`, backgroundSize: `${s.cols * 100}% ${rows * 100}%`, ...style }}>{children}</div>
}

const ICONS = { film: Film, take: CircleDot, folder: Folder, all: LayoutGrid, search: Search, share: Share, copy: Copy, save: Download, cam: Video, area: Scan, close: X, quick: Scissors, motion: WandSparkles, world: Earth, bin: Trash2, again: RotateCcw, pause: Pause }
export function Glyph({ name, size = 16 }: { name: keyof typeof ICONS; size?: number }) {
  const I = ICONS[name]
  return <I size={size} strokeWidth={1.75} absoluteStrokeWidth aria-hidden />
}

/** The Mac's glass button. `main` is the system accent. */
export function Key({ icon, children, main, target }: { icon?: keyof typeof ICONS; children: ReactNode; main?: boolean; target?: string }) {
  return <div className="gb-key" data-main={main || undefined} data-target={target}>{icon && <Glyph name={icon} />}<span className="gb-key__t">{children}</span></div>
}

export type Item = { name: string; thumb?: string; on?: boolean; deep?: boolean; icon?: keyof typeof ICONS; target?: string; away?: boolean }
export function PaneRow({ name, thumb, on, deep, icon, target, away }: Item) {
  return (
    <div className="gb-row" data-on={on || undefined} data-deep={deep || undefined} data-away={away || undefined} data-target={target}>
      {thumb ? <Clip id={thumb} play={false} from={1.5} className="gb-row__pic" /> : <span className="gb-row__icon"><Glyph name={icon ?? 'film'} size={13} /></span>}
      <Text className="gb-row__t">{name}</Text>
    </div>
  )
}

/** The window: one pane on the left, the rest is the recording. */
export function Home({ pane, children, className, style }: { pane: ReactNode; children: ReactNode; className?: string; style?: CSSProperties }) {
  return (
    <Window
      className={`gb-win ${className ?? ''}`}
      lightsSize="large"
      sidebarWidth={222}
      style={style}
      sidebar={
        <div className="gb-pane">
          <div className="gb-find"><Glyph name="search" size={12} /><Text className="gb-find__t">Find anything you said</Text></div>
          <div className="gb-row gb-row--all"><span className="gb-row__icon"><Glyph name="all" size={13} /></span><Text className="gb-row__t">Everything</Text></div>
          {pane}
        </div>
      }
    >
      <div className="gb-main">{children}</div>
    </Window>
  )
}
export const Label = ({ children }: { children: string }) => <Text className="gb-label">{children}</Text>
export const Filler = ({ w }: { w: number }) => <div className="gb-row"><Bar w={26} h={17} r={4} tone={3} /><Bar w={w} h={7} r={3.5} tone={3} /></div>

/** The recording as it comes off the Mac: the screen, with the face in the corner. */
export function Take({ play = true }: { play?: boolean }) {
  return <><Clip id="screen" play={play} className="gb-fill" /><Clip id="square" play={play} className="gb-face" /></>
}
