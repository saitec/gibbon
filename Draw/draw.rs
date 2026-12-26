//! Draws a whole film on the graphics chip. The page in Film/ still decides where everything goes and when.
//! This only paints it, and says so when a film needs something it can't paint yet.
#[macro_use]
mod mac;
mod footage;
mod json;
mod reel;
mod words;
use footage::{Footage, Picture};
use json::Json;
use mac::*;
use std::collections::VecDeque;
use std::ffi::{c_char, c_void, CStr};
use std::sync::Arc;

fn seg(t: f64, from: f64, long: f64) -> f64 { ((t - from) / long).clamp(0.0, 1.0) }
fn out(k: f64) -> f64 { 1.0 - (1.0 - k).powi(4) }
fn io(k: f64) -> f64 { if k < 0.5 { 4.0 * k * k * k } else { 1.0 - (-2.0 * k + 2.0).powi(3) / 2.0 } }
fn mix(a: f64, b: f64, k: f64) -> f64 { a + (b - a) * k }

fn list<const N: usize>(j: &Json) -> [f64; N] { std::array::from_fn(|i| j.list().get(i).and_then(Json::num).unwrap_or(0.0)) }

/// A box as the page measured it.
struct Shape { mid: [f64; 2], half: [f64; 2], corner: f64, line: f64, colour: [f64; 4], fill: [f64; 4] }
impl Shape {
    /// Boxes that stand still lie on whole pixels, the way the browser puts them.
    fn read(j: &Json, snap: Option<f64>) -> Shape {
        let [l, t, r, b] = list::<4>(j.get("at")).map(|v| snap.map_or(v, |u| (v * u).round() / u));
        Shape { mid: [(l + r) / 2.0, (t + b) / 2.0], half: [(r - l) / 2.0, (b - t) / 2.0], corner: j.n("corner"), line: j.n("line"), colour: list(j.get("lineColour")), fill: list(j.get("fill")) }
    }
}
struct Caption { from: f64, to: f64, shape: Shape, words: Vec<[f64; 4]>, rest: f64 }
/// When each word is said, where it starts, and how high and tall its line is. A line is as tall as its tallest word.
fn rows(words: &[Json]) -> Vec<[f64; 4]> {
    let mut all: Vec<[f64; 4]> = words.iter().map(|w| [w.n("t"), w.n("left"), w.n("y"), w.n("y") + w.n("tall")]).collect();
    let mut from = 0;
    for i in 0..=all.len() {
        if i < all.len() && (i == from || all[i][1] > all[i - 1][1]) { continue }
        let (top, foot) = all[from..i].iter().fold((1e6f64, 0f64), |(a, b), w| (a.min(w[2]), b.max(w[3])));
        for w in &mut all[from..i] { (w[2], w[3]) = (top, foot - top) }
        from = i;
    }
    all
}
struct Scene {
    at: f64, dur: f64, join: bool, next_joins: bool, voice: Vec<[f64; 3]>, own: Option<[f64; 2]>,
    pane: Shape, camera: bool, talks: bool, full: bool, crop: [f64; 4], casts: [[f64; 3]; 2], point: [f64; 2], far: f64, when: f64, back: bool, tilt: f64,
    face: Option<(Shape, [f64; 4])>, says: Vec<Caption>,
}
impl Scene {
    fn read(j: &Json, unit: f64) -> Scene {
        let p = j.get("pane");
        let casts = p.get("casts").list();
        Scene {
            at: j.n("at"), dur: j.n("dur"), join: j.yes("join"), next_joins: j.yes("nextJoins"),
            voice: j.get("voice").list().iter().map(list).collect(),
            own: j.get("own").list().first().map(|_| list(j.get("own"))),
            pane: Shape::read(p, None), camera: p.get("from").text() == "camera", talks: p.yes("face"), full: p.yes("full"), crop: list(p.get("crop")),
            casts: std::array::from_fn(|i| casts.get(i).map_or([0.0, 1.0, 0.0], list)),
            point: list(p.get("point")), far: p.get("far").num().unwrap_or(1.0), when: p.n("when"), back: p.yes("back"), tilt: p.n("tilt"),
            face: matches!(j.get("face"), Json::Map(_)).then(|| (Shape::read(j.get("face"), Some(unit)), list(j.get("face").get("crop")))),
            says: j.get("says").list().iter().map(|c| Caption {
                from: c.n("from"), to: c.n("to"), shape: Shape::read(c, Some(unit)), rest: c.n("rest"),
                words: rows(c.get("words").list()),
            }).collect(),
        }
    }
    /// Which moment of the recording shows, `t` into the scene.
    fn source(&self, t: f64) -> f64 {
        if let Some([from, speed]) = self.own { return from + t * speed }
        let Some(first) = self.voice.first() else { return 0.0 };
        let now = self.at + t;
        let mut r = first[1] - (first[0] - self.at);
        for [at, from, to] in &self.voice {
            if now >= *at { r = from + (now - at).min(to - from) }
        }
        if now < first[0] { r = first[1] - (first[0] - now) }
        r.max(0.0)
    }
}

/// Four tiles of noise, the same ones the page makes, down to how its numbers round.
fn grain(k: u32) -> Vec<u8> {
    let mut s = (k * 7919 + 13) as f64;
    (0..256 * 256).map(|_| {
        s = ((s * 1103515245.0 + 12345.0) as u128 & 0x7fffffff) as f64;
        (s as u64 >> 16) as u8
    }).collect()
}

type Flat = [[f64; 3]; 3];
/// From the picture back to a pane that may be tilted: undoes `perspective() translate() rotateX() rotateY() scale()` around its middle.
fn flat(mid: [f64; 2], down: f64, rx: f64, ry: f64, scale: f64, eye: f64) -> Flat {
    let ((sx, cx), (sy, cy)) = (rx.to_radians().sin_cos(), ry.to_radians().sin_cos());
    // Where a point of the pane lands: x, y, and how far away it is.
    let (x, y, z) = ([cy * scale, 0.0], [sx * sy * scale, cx * scale], [-cx * sy * scale, sx * scale]);
    let far = [-z[0] / eye, -z[1] / eye, 1.0];
    let m: Flat = [
        [x[0] + mid[0] * far[0], x[1] + mid[0] * far[1], mid[0]],
        [y[0] + mid[1] * far[0], y[1] + mid[1] * far[1], mid[1] + down],
        far,
    ];
    let c = |a: usize, b: usize, c: usize, d: usize| m[a][b] * m[c][d] - m[a][d] * m[c][b];
    let all = m[0][0] * c(1, 1, 2, 2) - m[0][1] * c(1, 0, 2, 2) + m[0][2] * c(1, 0, 2, 1);
    [
        [c(1, 1, 2, 2), -c(0, 1, 2, 2), c(0, 1, 1, 2)],
        [-c(1, 0, 2, 2), c(0, 0, 2, 2), -c(0, 0, 1, 2)],
        [c(1, 0, 2, 1), -c(0, 0, 2, 1), c(0, 0, 1, 1)],
    ].map(|r| r.map(|v| v / all))
}
/// `object-fit: cover`: how much of the picture shows when it fills a box of another shape.
fn cover(box_: f64, picture: f64) -> [f64; 2] { [(box_ / picture).min(1.0), (picture / box_).min(1.0)] }

/// The rooms, straight out of the page's own file, so there is only ever one of each.
fn rooms() -> Option<String> {
    let page = include_str!("../Film/ground.js");
    let code = page.split_once("const FS = `")?.1.split_once('`')?.0;
    let (before, main) = code.split_once("void main(){")?;
    let (_, helpers) = before.split_once("uniform vec3 g;")?;
    let main = main.trim_end().strip_suffix('}')?;
    Some(format!(
        "#include <metal_stdlib>\nusing namespace metal;\n#define vec2 float2\n#define vec3 float3\n#define vec4 float4\n#define mat2 float2x2\n{}\n{}\n\
         fragment float4 room(Spot in [[stage_in]], constant float4 *U [[buffer(0)]]) {{ float2 R = U[0].xy; float t = U[0].z, sc = U[0].w; int m = int(U[1].w); float3 g = U[1].xyz;\n\
         float4 gl_FragColor, gl_FragCoord = float4(in.at.x, R.y - in.at.y, 0, 1);\n{main}\nreturn gl_FragColor; }}\n",
        helpers, include_str!("look.metal")
    ))
}

struct Chip { device: Own, queue: Own, cache: Own, room: Own, look: Own }
impl Chip {
    fn new() -> Result<Chip, String> {
        unsafe {
            let device = Own::new(MTLCreateSystemDefaultDevice()).ok_or("This Mac has no graphics chip to draw with.")?;
            let queue = Own::new(msg!(device.0, c"newCommandQueue"; Id)).ok_or("The graphics chip is busy.")?;
            let mut e = NIL;
            let lib = Own::new(msg!(device.0, c"newLibraryWithSource:options:error:", string(&rooms().ok_or("The room could not be prepared.")?) => Id, NIL => Id, &mut e => *mut Id; Id)).ok_or_else(|| trouble(e, "The look could not be prepared."))?;
            let part = |name: &str, format: usize| {
                let d = Own::new(msg!(class(c"MTLRenderPipelineDescriptor"), c"new"; Id)).unwrap();
                for (set, name) in [(c"setVertexFunction:", "corners"), (c"setFragmentFunction:", name)] {
                    let f = Own::new(msg!(lib.0, c"newFunctionWithName:", string(name) => Id; Id)).ok_or("The look could not be prepared.")?;
                    let send: extern "C" fn(Id, Id, Id) = std::mem::transmute(objc_msgSend as *const ());
                    send(d.0, sel(set), f.0);
                }
                let target = msg!(msg!(d.0, c"colorAttachments"; Id), c"objectAtIndexedSubscript:", 0usize => usize; Id);
                msg!(target, c"setPixelFormat:", format => usize; ());
                let mut e = NIL;
                Own::new(msg!(device.0, c"newRenderPipelineStateWithDescriptor:error:", d.0 => Id, &mut e => *mut Id; Id)).ok_or_else(|| trouble(e, "The look could not be prepared."))
            };
            let (room, look) = (part("room", 115)?, part("look", 80)?); // half floats, BGRA
            let mut cache = NIL;
            CVMetalTextureCacheCreate(NIL, NIL, device.0, dict(&[(kCVMetalTextureUsage, whole(5))]), &mut cache);
            Ok(Chip { cache: Own::new(cache).ok_or("The graphics chip is out of memory.")?, device, queue, room, look })
        }
    }
    unsafe fn paint(&self, jobs: Id, with: &Own, onto: Id, numbers: &[f32], pictures: &[Id]) {
        let pass = msg!(class(c"MTLRenderPassDescriptor"), c"renderPassDescriptor"; Id);
        let target = msg!(msg!(pass, c"colorAttachments"; Id), c"objectAtIndexedSubscript:", 0usize => usize; Id);
        msg!(target, c"setTexture:", onto => Id; ());
        msg!(target, c"setLoadAction:", 0usize => usize; ());
        msg!(target, c"setStoreAction:", 1usize => usize; ());
        let pen = msg!(jobs, c"renderCommandEncoderWithDescriptor:", pass => Id; Id);
        msg!(pen, c"setRenderPipelineState:", with.0 => Id; ());
        msg!(pen, c"setFragmentBytes:length:atIndex:", numbers.as_ptr() => *const f32, std::mem::size_of_val(numbers) => usize, 0usize => usize; ());
        for (i, p) in pictures.iter().enumerate() {
            msg!(pen, c"setFragmentTexture:atIndex:", *p => Id, i => usize; ());
        }
        msg!(pen, c"drawPrimitives:vertexStart:vertexCount:", 3usize => usize, 0usize => usize, 3usize => usize; ());
        msg!(pen, c"endEncoding"; ());
    }
}

/// A frame on its way through the graphics chip. It keeps everything it's drawn from until it's done.
struct Going { jobs: Own, picture: Own, frame: i64, _from: (Own, Arc<Picture>, Arc<Picture>) }

struct Order<'a> { plan: &'a str, screen: &'a str, camera: Option<&'a str>, lead: f64, to: &'a str, w: usize, h: usize, fps: i32, frames: i64 }

fn film(o: &Order, mut tick: impl FnMut(i64) -> bool) -> Result<(), String> {
    let (_pool, since) = (Pool::new(), std::time::Instant::now());
    let plan = Json::read(o.plan).ok_or("The film's plan could not be read.")?;
    let unit = o.w.min(o.h) as f64 / 1080.0;
    let scenes: Vec<Scene> = plan.get("scenes").list().iter().map(|j| Scene::read(j, unit)).collect();
    let ([wide, high], whole_) = (list::<2>(plan.get("size")), plan.n("dur"));
    if scenes.is_empty() || (wide * unit - o.w as f64).abs() > 1.0 || (high * unit - o.h as f64).abs() > 1.0 || plan.n("point") <= 0.0 || whole_ <= 0.0 { return Err("This film needs the other way of drawing.".into()) }
    let dots = unit / plan.n("point");
    let ground = plan.get("ground");
    let (hue, cut) = (list::<3>(ground.get("colour")), plan.get("cut").text());
    let chip = Chip::new()?;
    // The page draws its room this small too, and lets it grow soft.
    let small = |v: usize| ((v as f64 / dots * ground.n("part")) as usize).max(1);
    let (rw, rh) = (small(o.w), small(o.h));
    let noise = (0..4).map(|k| words::texture(&chip.device, 10, 256, 256, &grain(k), 256)).collect::<Result<Vec<_>, _>>()?;
    let empty = words::texture(&chip.device, 80, 1, 1, &[0; 4], 4)?;
    // One room for each frame on its way, so no frame paints over another's.
    let ahead = 4;
    let rooms = (0..ahead + 1).map(|_| words::texture(&chip.device, 115, rw, rh, &[], 0)).collect::<Result<Vec<_>, _>>()?;
    let mut screen = if scenes.iter().all(|s| s.camera) { None } else { Some(Footage::open(o.screen, &chip.cache)?) };
    let mut camera = match o.camera { Some(c) if scenes.iter().any(|s| s.camera || s.face.is_some()) => Some(Footage::open(c, &chip.cache)?), _ => None };
    // Every caption is set before the first frame, so a film that can't be painted says so right away.
    let mut lines = Vec::with_capacity(scenes.len());
    for s in plan.get("scenes").list() {
        lines.push(s.get("says").list().iter().map(|c| words::Line::set(&chip.device, c, unit, dots, usize::MAX)).collect::<Result<Vec<_>, _>>()?);
    }
    let says = |at: usize, i: usize| plan.get("scenes").list().get(at).and_then(|s| s.get("says").list().get(i));
    let mut part: Option<((usize, usize, usize), words::Line)> = None;
    let reel = reel::Reel::open(o.to, o.w, o.h, o.fps)?;
    let mut going: VecDeque<Going> = VecDeque::new();
    let land = |g: Going| -> Result<(), String> {
        unsafe {
            watch(5, || msg!(g.jobs.0, c"waitUntilCompleted"; ()));
            if msg!(g.jobs.0, c"status"; usize) != 4 { return Err(trouble(msg!(g.jobs.0, c"error"; Id), "The graphics chip could not draw a frame.")) }
        }
        watch(6, || reel.add(&g.picture, g.frame))
    };
    SPENT[0].store(since.elapsed().as_nanos() as u64, std::sync::atomic::Ordering::Relaxed);
    let mut at = 0;
    for frame in 0..o.frames {
        let _pool = Pool::new();
        let t = (frame as f64 / o.fps as f64).clamp(0.0, whole_ - 0.001);
        while at + 1 < scenes.len() && t >= scenes[at].at + scenes[at].dur { at += 1 }
        let (s, last) = (&scenes[at], at + 1 == scenes.len());
        let l = t - s.at;
        let arrive = if at > 0 && !s.join { seg(l, 0.0, 0.34) } else { 1.0 };
        let leave = if last { seg(l, s.dur - 0.5, 0.5) } else if s.next_joins { 0.0 } else { seg(l, s.dur - 0.17, 0.17) };
        // The hand-over between two scenes, the same as `CUT` in Film/film.js.
        let (solid, slid, grown) = if leave > 0.0 {
            match cut {
                "dark" => (1.0 - leave, 0.0, 1.0 + 0.05 * leave),
                "slide" => (1.0 - leave, -out(leave) * 0.07 * high, 1.0),
                "cut" | "wipe" => (1.0, 0.0, 1.0),
                _ => (1.0 - leave, 0.0, 1.0),
            }
        } else if arrive < 1.0 {
            match cut { "slide" => ((arrive * 2.0).min(1.0), (1.0 - out(arrive)) * 0.09 * high, 1.0), "cut" => (1.0, 0.0, 1.0), _ => (arrive, 0.0, 1.0) }
        } else { (1.0, 0.0, 1.0) };
        let moment = (s.source(l) * 30.0).round() / 30.0;
        let from_camera = match &mut camera { Some(c) if s.camera || s.face.is_some() => Some(watch(2, || c.at(moment - o.lead))?), _ => None };
        let picture = if s.camera { from_camera.clone() } else { match &mut screen { Some(f) => Some(watch(1, || f.at(moment))?), None => None } }.ok_or("The recording has no picture.")?;
        let you = from_camera.unwrap_or_else(|| picture.clone());

        // The pane: the same sums as `screen` and `camera` in Film/film.js.
        let drift = l / s.dur;
        let (seen, back, zoom) = if s.talks {
            let e = if s.join { 1.0 } else { out(seg(l, 0.0, 0.7)) };
            ((e * 3.0).min(1.0), flat(s.pane.mid, if s.full { 0.0 } else { (1.0 - e) * 50.0 }, 0.0, 0.0, 1.0, 2200.0), [0.5, 0.5, 1.02 + 0.05 * drift])
        } else {
            let e = if s.join { 1.0 } else { out(seg(l, 0.0, 0.9)) };
            let k = io(seg(l, s.when, 1.0)) * (1.0 - if s.back { io(seg(l, s.dur - 1.1, 0.8)) } else { 0.0 });
            let (rx, ry) = (s.tilt * (1.0 - e * 0.82) * (1.0 - k), -s.tilt * 0.32 * (1.0 - drift) * (1.0 - k));
            ((e * 2.5).min(1.0), flat(s.pane.mid, (1.0 - e) * 140.0, rx, ry, mix(0.94, 1.0, e) * (1.0 + 0.018 * drift), 2200.0), [s.point[0], s.point[1], mix(1.0, s.far, k)])
        };
        let shown = |shape: &Shape, crop: &[f64; 4], p: &Picture| cover(shape.half[0] / shape.half[1], p.shape * crop[2] / crop[3]);
        let beat = (t * 12.0).floor() as i64;
        let f = |b: bool| b as u8 as f64;
        let mut n: Vec<f64> = Vec::with_capacity(120);
        n.extend([o.w as f64, o.h as f64, unit, dots]);
        n.extend([grown, slid, solid, 0.0]);
        n.extend([seg(t, whole_ - 0.45, 0.45), (beat * 71 % 256) as f64, (beat * 37 % 256) as f64, wide / 2.0]);
        n.extend([high / 2.0, f(picture.video_light), f(you.video_light), 0.0]);
        for (i, r) in back.iter().enumerate() { n.extend([r[0], r[1], r[2], if i == 2 { s.pane.colour[3] } else { 0.0 }]) }
        n.extend([s.pane.half[0], s.pane.half[1], s.pane.corner, seen]);
        n.extend([s.pane.colour[0], s.pane.colour[1], s.pane.colour[2], s.pane.line]);
        n.extend(s.pane.fill);
        for [down, blur, dark] in s.casts { n.extend([down, blur, dark, 0.0]) }
        n.extend([zoom[0], zoom[1], zoom[2], 0.0]);
        n.extend(s.crop);
        let c = shown(&s.pane, &s.crop, &picture);
        n.extend([c[0], c[1], 0.0, 0.0]);
        if let Some((shape, crop)) = &s.face {
            n.extend([shape.mid[0], shape.mid[1], shape.half[0], shape.half[1], shape.corner, shape.line, 0.0, 0.0]);
            n.extend(shape.colour);
            n.extend(crop);
            let c = shown(shape, crop, &you);
            n.extend([c[0], c[1], 0.0, 0.0]);
        } else { n.extend([0.0; 20]) }
        let mut words = empty.0;
        if let Some(i) = s.says.iter().position(|c| l >= c.from && l < c.to) {
            let (c, line) = (&s.says[i], &lines[at][i]);
            let ([x, y], [w, h]) = (c.shape.mid, c.shape.half);
            n.extend([x - w, y - h, x + w, y + h, (1.0 - out(seg(l, c.from, 0.22))) * 14.0, c.shape.corner, c.shape.line, 1.0]);
            n.extend(c.shape.fill.into_iter().chain(c.shape.colour).chain(line.page.map(f64::from)));
            // The first word not said yet. Half a space before it, so no letter is cut.
            let next = c.words.iter().position(|w| l < w[0]);
            words = line.picture.0;
            n.extend(match next {
                // Words that wait out of sight aren't painted yet. Hiding them would still show the edge of a big one's halo.
                Some(k) if c.rest == 0.0 => {
                    if part.as_ref().is_none_or(|p| p.0 != (at, i, k)) {
                        let json = says(at, i).ok_or("A caption has gone missing.")?;
                        part = Some(((at, i, k), words::Line::set(&chip.device, json, unit, dots, k)?));
                    }
                    if let Some((_, some)) = &part { words = some.picture.0 }
                    [0.0, 1e6, 0.0, 1.0]
                }
                Some(k) => { let w = c.words[k]; [w[1] - 4.0, w[2], w[3], c.rest] }
                None => [0.0, 1e6, 0.0, 1.0],
            });
        } else { n.extend([0.0; 24]) }
        n.extend([f(picture.wide), f(picture.old), f(you.wide), f(you.old)]);
        let n: Vec<f32> = n.into_iter().map(|v| v as f32).collect();

        let blank = watch(3, || reel.blank())?;
        watch(4, || unsafe {
            let mut hold = NIL;
            CVMetalTextureCacheCreateTextureFromImage(NIL, chip.cache.0, blank.0, NIL, 80, o.w, o.h, 0, &mut hold);
            let hold = Own::new(hold).ok_or("A frame could not reach the graphics chip.")?;
            let jobs = Own::keep(msg!(chip.queue.0, c"commandBuffer"; Id)).ok_or("The graphics chip is busy.")?;
            let room = &rooms[frame as usize % rooms.len()];
            let how = [rw as f64, rh as f64, t, rh as f64 / 1080.0, hue[0], hue[1], hue[2], ground.n("mode") + ground.n("turn") * (at % 2) as f64].map(|v| v as f32);
            chip.paint(jobs.0, &chip.room, room.0, &how, &[]);
            let from = [room.0, picture.luma.0, picture.chroma.0, you.luma.0, you.chroma.0, words, noise[beat as usize % 4].0];
            chip.paint(jobs.0, &chip.look, CVMetalTextureGetTexture(hold.0), &n, &from);
            msg!(jobs.0, c"commit"; ());
            going.push_back(Going { jobs, picture: blank, frame, _from: (hold, picture, you) });
            Ok::<_, String>(())
        })?;
        if going.len() >= ahead { land(going.pop_front().unwrap())? }
        if frame % 60 == 0 { unsafe { CVMetalTextureCacheFlush(chip.cache.0, 0) } }
        if !tick(frame + 1) { return Err("stopped".into()) }
    }
    for g in going { land(g)? }
    watch(7, || reel.finish())
}

/// What Gibbon calls. 0 when the film is there, 1 when somebody pressed Stop, 2 when it has to be drawn the other way, with the reason in `why`.
/// # Safety
/// Every string ends in a zero, `camera` may be empty, and `why` has `room` bytes.
#[no_mangle]
pub unsafe extern "C" fn gibbon_draw(
    plan: *const c_char, screen: *const c_char, camera: *const c_char, lead: f64, to: *const c_char, w: i32, h: i32, fps: i32, frames: i32,
    tick: extern "C" fn(*mut c_void, i32) -> bool, whose: *mut c_void, why: *mut c_char, room: usize,
) -> i32 {
    let read = |p: *const c_char| CStr::from_ptr(p).to_string_lossy().into_owned();
    let (plan, screen, camera, to) = (read(plan), read(screen), read(camera), read(to));
    let order = Order { plan: &plan, screen: &screen, camera: (!camera.is_empty()).then_some(&camera), lead, to: &to, w: w as usize, h: h as usize, fps, frames: frames as i64 };
    // A mistake in here must never take the app down with it.
    let made = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| film(&order, |n| tick(whose, n as i32)))).unwrap_or_else(|_| Err("The drawing stopped by itself.".into()));
    match made {
        Ok(()) => 0,
        Err(e) if e == "stopped" => 1,
        Err(e) => {
            let mut n = e.len().min(room.saturating_sub(1));
            while !e.is_char_boundary(n) { n -= 1 }
            std::ptr::copy_nonoverlapping(e.as_ptr(), why.cast(), n);
            if room > 0 { *why.add(n) = 0 }
            2
        }
    }
}

/// Draws one kept film again and says where the time went. `test/draw.sh` runs it.
#[allow(dead_code)]
fn main() {
    let a: Vec<String> = std::env::args().collect();
    let kept = std::fs::read_to_string(&a[1]).expect("a kept plan");
    let l: Vec<&str> = kept.lines().collect();
    let n = |i: usize| l[i].parse::<f64>().unwrap();
    let size = a.get(3).map_or(1, |x| x.parse().unwrap());
    let o = Order { plan: l[0], screen: l[1], camera: (!l[2].is_empty()).then_some(l[2]), lead: n(3), to: &a[2], w: n(4) as usize * size, h: n(5) as usize * size, fps: n(6) as i32, frames: n(7) as i64 };
    let _ = std::fs::remove_file(&a[2]);
    let since = std::time::Instant::now();
    let made = film(&o, |_| true);
    let took = since.elapsed().as_secs_f64();
    println!("{made:?}: {} frames in {took:.2} s, {:.0} a second", o.frames, o.frames as f64 / took);
    for (what, spent) in SPENT.iter().enumerate() {
        println!("  {:<22}{:.2} s", ["getting ready", "reading the screen", "reading the camera", "a blank picture", "asking the chip", "waiting for the chip", "waiting for the file", "closing the file"][what], spent.load(std::sync::atomic::Ordering::Relaxed) as f64 / 1e9);
    }
}
/// A stopwatch for `main`. It costs nothing worth measuring.
static SPENT: [std::sync::atomic::AtomicU64; 8] = [const { std::sync::atomic::AtomicU64::new(0) }; 8];
fn watch<T>(what: usize, work: impl FnOnce() -> T) -> T {
    let since = std::time::Instant::now();
    let v = work();
    SPENT[what].fetch_add(since.elapsed().as_nanos() as u64, std::sync::atomic::Ordering::Relaxed);
    v
}

#[cfg(test)]
mod checks {
    use super::*;
    #[test]
    fn json_reads_what_javascript_writes() {
        let j = Json::read(r#" {"a":[1,-2.5e1,"\u00e9\n\ud83d\ude00\""],"b":true,"c":null,"d":{}} "#).unwrap();
        assert_eq!(j.get("a").list()[1].num(), Some(-25.0));
        assert_eq!(j.get("a").list()[2].text(), "é\n😀\"");
        assert!(j.yes("b") && !j.yes("c") && j.get("nope").list().is_empty());
        for bad in ["", "{", "[1,]", "{\"a\"}", "\"\\u12", "1 2", "tru"] { assert!(Json::read(bad).is_none(), "{bad}") }
    }
    #[test]
    fn a_cut_jumps_in_the_recording() {
        let s = Scene::read(&Json::read(r#"{"at":10,"dur":5,"voice":[[10.5,3,4],[12,8,9]]}"#).unwrap(), 1.0);
        for (t, want) in [(0.0, 2.5), (0.5, 3.0), (1.0, 3.5), (1.9, 4.0), (2.0, 8.0), (4.0, 9.0)] { assert!((s.source(t) - want).abs() < 1e-9, "{t}") }
    }
    #[test]
    fn a_tilted_pane_comes_back_flat() {
        // The same sums forwards, one point at a time.
        let (mid, down, rx, ry, k, eye) = ([960.0, 506.0], 40.0, 10.0f64, -3.2f64, 0.97, 2200.0);
        let back = flat(mid, down, rx, ry, k, eye);
        let ((sx, cx), (sy, cy)) = (rx.to_radians().sin_cos(), ry.to_radians().sin_cos());
        for p in [[0.0, 0.0], [700.0, -400.0], [-700.0, 410.0]] {
            let (a, b) = (p[0] * k, p[1] * k);
            let (x, z) = (a * cy, -a * sy);
            let (y, z) = (b * cx - z * sx, b * sx + z * cx);
            let (y, w) = (y + down, 1.0 - z / eye);
            let on = [x / w + mid[0], y / w + mid[1], 1.0];
            let r = back.map(|r| r[0] * on[0] + r[1] * on[1] + r[2] * on[2]);
            for i in 0..2 { assert!((r[i] / r[2] - p[i]).abs() < 1e-6, "{p:?} came back as {r:?}") }
        }
    }
    #[test]
    fn the_rooms_are_still_in_the_page() { assert!(rooms().unwrap().contains("fragment float4 room")) }
    #[test]
    fn a_bad_plan_is_an_answer_not_a_crash() {
        for plan in ["", "{}", r#"{"scenes":[]}"#, r#"{"scenes":[{}],"dur":1}"#] {
            let o = Order { plan, screen: "/nowhere.mov", camera: None, lead: 0.0, to: "/nowhere/film.mp4", w: 1920, h: 1080, fps: 30, frames: 3 };
            assert!(film(&o, |_| true).is_err());
        }
    }
}
