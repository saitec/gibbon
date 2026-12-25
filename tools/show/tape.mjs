// node tape.mjs gibbon-make out.mp4
// Records one exact loop of a scene, 30 frames a second, 1920 wide. Run it from the stageshow folder.
// It drives the kit's own clock frame by frame, so a slow Mac still gives a smooth film.
import { chromium } from 'playwright-core'
import { spawn } from 'node:child_process'
import { transformSync } from 'esbuild'
import { readFileSync } from 'node:fs'
const [name, out] = process.argv.slice(2), FPS = 30
const src = transformSync(readFileSync('kit/clock.ts', 'utf8'), { loader: 'ts', format: 'cjs' }).code
const b = await chromium.launch({ executablePath: process.env.CHROME_PATH, args: ['--force-color-profile=srgb', '--hide-scrollbars'] })
// Taller than the picture: Chrome leaves the foot of a window white when it is exactly as tall as the scene
const p = await b.newPage({ viewport: { width: 960, height: 800 }, deviceScaleFactor: 2 })
p.on('pageerror', (e) => console.log('ERR', e.message))
await p.addInitScript(`(()=>{const module={exports:{}},exports=module.exports;${src};window.__loops=[];new MutationObserver((ms)=>{for(const m of ms){const f=window.__stageshow.clock.frame,l=window.__loops;if(m.target.getAttribute('data-mark')==='loop'){if(l.length&&f-l.at(-1)<30)l[l.length-1]=f;else l.push(f)}}}).observe(document,{subtree:true,attributes:true,attributeFilter:['data-mark']});module.exports.installVirtualClock({fps:${FPS},epoch:Date.UTC(2026,0,1)})})()`)
const lost = []; p.on('requestfailed', (r) => lost.push(r.url())) // a card without its picture is a bad take
await p.goto(`http://127.0.0.1:5391/?capture=${name}`)
await p.waitForSelector('.ss-stage', { state: 'attached' }); await p.waitForLoadState('networkidle'); await p.evaluate(() => document.fonts.ready)
await p.waitForTimeout(1500) // pictures
const step = () => p.evaluate(() => window.__stageshow.clock.step().then(() => window.__loops))
let loops = [], tries = 0; while (!loops.length && tries++ < 90) loops = await step()
if (!loops.length) { console.log('never started'); process.exit(1) }
const cdp = await p.context().newCDPSession(p)
const ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'image2pipe', '-r', FPS, '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], { stdio: ['pipe', 'inherit', 'inherit'] })
const done = new Promise((r) => ff.on('close', (c) => { if (c) { console.log('ffmpeg stopped'); process.exit(1) } r() }))
let n = 0
for (; loops.length < 2 && n < (+process.env.MAX || 900); n++) {
  const jpg = Buffer.from((await cdp.send('Page.captureScreenshot', { format: 'jpeg', quality: 95, optimizeForSpeed: true, clip: { x: 0, y: 0, width: 960, height: 600, scale: 2 } })).data, 'base64')
  if (!ff.stdin.write(jpg)) await new Promise((r) => ff.stdin.once('drain', r))
  loops = await step()
}
ff.stdin.end(); await done; await b.close(); console.log(name, n, 'frames', (n / FPS).toFixed(2), 's')
if (lost.length) { console.log('Record it again, these never loaded:', lost.join(' ')); process.exit(1) }
