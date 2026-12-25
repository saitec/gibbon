//! Reads a recording straight through and hands each picture to the graphics chip where it lies. Nothing is copied.
use crate::mac::*;
use std::sync::{atomic::{AtomicBool, AtomicU64, Ordering}, Arc, Mutex};
use std::time::{Duration, Instant};

pub struct Picture { pub shape: f64, pub luma: Own, pub chroma: Own, pub video_light: bool, pub wide: bool, pub old: bool, at: f64, _hold: (Own, Own, Own) }

pub struct Footage {
    asset: Own, track: Own, cache: Own,
    reader: Option<Own>, out: Option<Own>,
    now: Option<Arc<Picture>>, next: Option<Arc<Picture>>, ended: bool,
    guard: Arc<Guard>,
}

/// The Mac has only a few video decoders. When they run out it doesn't say no, it just never answers.
/// So every wait is timed, and one that takes too long is ended from outside.
struct Guard { live: Mutex<Option<Own>>, since: AtomicU64, gave_up: AtomicBool, over: AtomicBool, born: Instant }
impl Guard {
    fn new() -> Arc<Guard> {
        let g = Arc::new(Guard { live: Mutex::new(None), since: AtomicU64::new(0), gave_up: false.into(), over: false.into(), born: Instant::now() });
        let mine = g.clone();
        std::thread::spawn(move || {
            while !mine.over.load(Ordering::Relaxed) {
                std::thread::sleep(Duration::from_millis(200));
                let since = mine.since.load(Ordering::Acquire);
                if since > 0 && mine.born.elapsed().as_millis() as u64 > since + 4000 {
                    mine.gave_up.store(true, Ordering::Release);
                    if let Some(r) = mine.live.lock().unwrap().take() {
                        unsafe { msg!(r.0, c"cancelReading"; ()) }
                    }
                }
            }
        });
        g
    }
    fn timed<T>(&self, work: impl FnOnce() -> T) -> T {
        self.since.store((self.born.elapsed().as_millis() as u64).max(1), Ordering::Release);
        let v = work();
        self.since.store(0, Ordering::Release);
        v
    }
}
impl Drop for Footage {
    fn drop(&mut self) {
        self.stop();
        self.guard.over.store(true, Ordering::Relaxed);
    }
}

impl Footage {
    pub fn open(path: &str, cache: &Own) -> Result<Footage, String> {
        unsafe {
            let asset = Own::keep(msg!(class(c"AVURLAsset"), c"URLAssetWithURL:options:", file(path) => Id, NIL => Id; Id)).ok_or("The recording could not be opened.")?;
            let tracks = msg!(asset.0, c"tracksWithMediaType:", AVMediaTypeVideo => Id; Id);
            let track = Own::keep(msg!(tracks, c"firstObject"; Id)).ok_or("The recording has no picture.")?;
            let turn = msg!(track.0, c"preferredTransform"; Turn);
            if turn != (Turn { a: 1.0, b: 0.0, c: 0.0, d: 1.0, x: 0.0, y: 0.0 }) {
                return Err("The recording is turned.".into());
            }
            Ok(Footage { asset, track, cache: cache.clone(), reader: None, out: None, now: None, next: None, ended: true, guard: Guard::new() })
        }
    }

    /// The picture showing at `time`.
    pub fn at(&mut self, time: f64) -> Result<Arc<Picture>, String> {
        let time = time.max(0.0) + 0.001;
        // A film asks in order. Anything else is a cut, and starts again there.
        let newest = self.next.as_ref().or(self.now.as_ref()).map(|p| p.at);
        let early = self.now.as_ref().is_none_or(|p| time < p.at);
        if early || (!self.ended && newest.is_some_and(|n| time > n + 1.5)) {
            // A still screen may not have sent a picture for a while, so look further back each time.
            for back in [0.5, 4.0, f64::INFINITY] {
                self.begin((time - back).max(0.0))?;
                if time <= back || self.now.as_ref().is_some_and(|p| p.at <= time) { break }
            }
        }
        while self.next.as_ref().is_some_and(|n| n.at <= time) {
            self.now = self.next.take();
            self.next = self.read()?;
        }
        self.now.clone().ok_or_else(|| "The recording's picture could not be read.".into())
    }

    fn stop(&mut self) {
        self.guard.live.lock().unwrap().take();
        if let Some(r) = self.reader.take() {
            unsafe { msg!(r.0, c"cancelReading"; ()) }
        }
        self.out = None;
    }
    fn begin(&mut self, from: f64) -> Result<(), String> {
        self.stop();
        unsafe {
            let mut e = NIL;
            let reader = Own::keep(msg!(class(c"AVAssetReader"), c"assetReaderWithAsset:error:", self.asset.0 => Id, &mut e => *mut Id; Id)).ok_or_else(|| trouble(e, "The recording could not be read."))?;
            let how = dict(&[
                (kCVPixelBufferPixelFormatTypeKey, whole(0x34323076)), // 420v
                (kCVPixelBufferIOSurfacePropertiesKey, dict(&[])),
                (kCVPixelBufferMetalCompatibilityKey, whole(1)),
            ]);
            let out = Own::keep(msg!(class(c"AVAssetReaderTrackOutput"), c"assetReaderTrackOutputWithTrack:outputSettings:", self.track.0 => Id, how => Id; Id)).ok_or("The recording could not be read.")?;
            msg!(out.0, c"setAlwaysCopiesSampleData:", false => bool; ());
            if !msg!(reader.0, c"canAddOutput:", out.0 => Id; bool) { return Err("The recording could not be read.".into()) }
            msg!(reader.0, c"addOutput:", out.0 => Id; ());
            msg!(reader.0, c"setTimeRange:", Range { start: Time::at((from * 600.0) as i64, 600), length: Time::FOREVER } => Range; ());
            if !msg!(reader.0, c"startReading"; bool) { return Err(trouble(msg!(reader.0, c"error"; Id), "The recording could not be read.")) }
            *self.guard.live.lock().unwrap() = Some(reader.clone());
            (self.reader, self.out, self.ended) = (Some(reader), Some(out), false);
        }
        self.now = self.read()?;
        self.next = self.read()?;
        Ok(())
    }
    fn read(&mut self) -> Result<Option<Arc<Picture>>, String> {
        loop {
            let Some(out) = self.out.as_ref().filter(|_| !self.ended) else { return Ok(None) };
            let sample = self.guard.timed(|| unsafe { Own::new(msg!(out.0, c"copyNextSampleBuffer"; Id)) });
            if self.guard.gave_up.load(Ordering::Acquire) { return Err("The Mac's video decoder stopped answering.".into()) }
            let Some(sample) = sample else {
                self.ended = true;
                // 3 is "failed". Running out of pictures is not.
                let failed = self.reader.as_ref().is_some_and(|r| unsafe { msg!(r.0, c"status"; isize) == 3 });
                return if failed { Err("The recording could not be read to its end.".into()) } else { Ok(None) };
            };
            unsafe {
                let Some(image) = Own::keep(CMSampleBufferGetImageBuffer(sample.0)) else { continue };
                return self.picture(image, CMSampleBufferGetPresentationTimeStamp(sample.0).seconds()).map(|p| Some(Arc::new(p)));
            }
        }
    }
    unsafe fn picture(&self, image: Own, at: f64) -> Result<Picture, String> {
        let named = |key: Id| Own::new(CVBufferCopyAttachment(image.0, key, std::ptr::null_mut()));
        let is = |a: &Option<Own>, b: Id| a.as_ref().is_some_and(|a| CFEqual(a.0, b) != 0);
        let light = named(kCVImageBufferTransferFunctionKey);
        let video_light = is(&light, kCVImageBufferTransferFunction_ITU_R_709_2);
        if light.is_some() && !video_light && !is(&light, kCVImageBufferTransferFunction_sRGB) {
            return Err("The recording's colours need the other way of drawing.".into());
        }
        let (w, h) = (CVPixelBufferGetWidth(image.0), CVPixelBufferGetHeight(image.0));
        let plane = |i: usize, format: usize| {
            let mut t = NIL;
            CVMetalTextureCacheCreateTextureFromImage(NIL, self.cache.0, image.0, NIL, format, w.div_ceil(1 + i), h.div_ceil(1 + i), i, &mut t);
            let hold = Own::new(t).ok_or("A picture could not reach the graphics chip.")?;
            let texture = Own::keep(CVMetalTextureGetTexture(hold.0)).ok_or("A picture could not reach the graphics chip.")?;
            Ok::<_, String>((texture, hold))
        };
        let ((luma, a), (chroma, b)) = (plane(0, 10)?, plane(1, 30)?); // R8, RG8
        Ok(Picture {
            shape: w as f64 / h as f64,
            wide: light.is_some() && is(&named(kCVImageBufferColorPrimariesKey), kCVImageBufferColorPrimaries_P3_D65),
            old: is(&named(kCVImageBufferYCbCrMatrixKey), kCVImageBufferYCbCrMatrix_ITU_R_601_4),
            luma, chroma, video_light, at, _hold: (a, b, image),
        })
    }
}
