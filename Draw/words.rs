//! Captions. The page says where every word goes. The Mac's own type engine draws them there, one small picture for each caption.
use crate::json::Json;
use crate::mac::*;

pub struct Line { pub picture: Own, pub page: [f32; 4] }

/// The page's list of fonts, as the Mac knows them. The first one is the one the browser takes, in the weight the browser would take.
fn font(list: &str, weight: f64, italic: bool, size: f64) -> Result<Own, String> {
    let first = list.split(',').next().unwrap_or("").trim().trim_matches(['"', '\'']);
    let system = |design: Option<Id>| unsafe {
        let heavy = match weight as i32 { ..=300 => -0.4, ..=400 => 0.0, ..=500 => 0.23, ..=600 => NSFontWeightSemibold, ..=700 => 0.4, ..=800 => 0.56, _ => 0.62 };
        let f = msg!(class(c"NSFont"), c"systemFontOfSize:weight:", size => f64, heavy => f64; Id);
        let Some(design) = design else { return Own::keep(f) };
        let d = msg!(msg!(f, c"fontDescriptor"; Id), c"fontDescriptorWithDesign:", design => Id; Id);
        if d.is_null() { return None }
        Own::keep(msg!(class(c"NSFont"), c"fontWithDescriptor:size:", d => Id, size => f64; Id))
    };
    let bold = weight >= 600.0;
    let either = |thin: &'static str, thick: &'static str| Some(if bold { thick } else { thin });
    let name = unsafe {
        match first {
            "-apple-system" | "system-ui" if !italic => return system(None).ok_or("A caption could not be set.".into()),
            "ui-rounded" if !italic => return system(Some(NSFontDescriptorSystemDesignRounded)).ok_or("A caption could not be set.".into()),
            "ui-serif" if !italic => return system(Some(NSFontDescriptorSystemDesignSerif)).ok_or("A caption could not be set.".into()),
            "ui-monospace" if !italic => return system(Some(NSFontDescriptorSystemDesignMonospaced)).ok_or("A caption could not be set.".into()),
            "Helvetica Neue" => match (weight as i32, italic) {
                (..=300, false) => Some("HelveticaNeue-Light"), (..=300, true) => Some("HelveticaNeue-LightItalic"),
                (..=599, false) => Some("HelveticaNeue"), (..=599, true) => Some("HelveticaNeue-Italic"),
                (_, false) => Some("HelveticaNeue-Bold"), (_, true) => Some("HelveticaNeue-BoldItalic"),
            },
            "Baskerville" => match (weight as i32, italic) {
                (..=599, false) => Some("Baskerville"), (..=599, true) => Some("Baskerville-Italic"),
                (..=699, false) => Some("Baskerville-SemiBold"), (..=699, true) => Some("Baskerville-SemiBoldItalic"),
                (_, false) => Some("Baskerville-Bold"), (_, true) => Some("Baskerville-BoldItalic"),
            },
            _ if italic => None,
            "Avenir Next" => Some(match weight as i32 { ..=400 => "AvenirNext-Regular", ..=500 => "AvenirNext-Medium", ..=600 => "AvenirNext-DemiBold", ..=700 => "AvenirNext-Bold", _ => "AvenirNext-Heavy" }),
            "Avenir Next Condensed" => Some("AvenirNextCondensed-DemiBold"),
            "Futura" => either("Futura-Medium", "Futura-Bold"),
            "Verdana" => either("Verdana", "Verdana-Bold"),
            "Snell Roundhand" => either("SnellRoundhand", "SnellRoundhand-Bold"),
            "Chalkboard SE" => either("ChalkboardSE-Regular", "ChalkboardSE-Bold"),
            "Noteworthy" => either("Noteworthy-Light", "Noteworthy-Bold"),
            "Marker Felt" => either("MarkerFelt-Thin", "MarkerFelt-Wide"),
            "Rockwell" => either("Rockwell-Regular", "Rockwell-Bold"),
            "Impact" => Some("Impact"),
            "DIN Condensed" => Some("DINCondensed-Bold"),
            "Chalkduster" => Some("Chalkduster"),
            "Arial Black" => Some("Arial-Black"),
            "Times New Roman" => Some("TimesNewRomanPS-BoldMT"),
            "Gill Sans" => Some("GillSans-SemiBold"),
            _ => None,
        }
    };
    name.and_then(|n| unsafe { Own::new(CTFontCreateWithName(string(n), size, std::ptr::null())) }).ok_or_else(|| format!("Captions in {first} need the other way of drawing."))
}

impl Line {
    /// `unit` is pixels in one unit, `dots` is pixels in one of the page's own points.
    /// Only the first `said` words are painted, in the places they'll keep.
    pub fn set(device: &Own, c: &Json, unit: f64, dots: f64, said: usize) -> Result<Line, String> {
        let at: Vec<f64> = c.get("at").list().iter().filter_map(Json::num).collect();
        let [left, top, right, bottom] = at[..] else { return Err("A caption has no place.".into()) };
        // Letters lean out of their box, and a halo reaches further still.
        let glow: Vec<f64> = c.get("glow").list().iter().filter_map(Json::num).collect();
        let room = c.get("words").list().iter().map(|w| w.n("size")).fold(0.0, f64::max) * 0.6 * dots / unit;
        let (left, top, right, bottom) = (left - room, top - room, right + room, bottom + room);
        // The picture starts on a whole pixel, so letters keep their exact place between pixels.
        let (px, py) = ((left * unit).floor(), (top * unit).floor());
        let (pw, ph) = (((right - left) * unit).ceil() as usize + 2, ((bottom - top) * unit).ceil() as usize + 2);
        if !(4..=16000).contains(&pw) || !(4..=16000).contains(&ph) { return Err("A caption has no place.".into()) }
        unsafe {
            let mut bytes = vec![0u8; pw * ph * 4];
            let space = Own::new(CGColorSpaceCreateDeviceRGB()).ok_or("A caption could not be set.")?;
            let page = Own::new(CGBitmapContextCreate(bytes.as_mut_ptr(), pw, ph, 8, pw * 4, space.0, 2 | 2 << 12)).ok_or("A caption could not be set.")?; // BGRA
            CGContextSetAllowsFontSmoothing(page.0, false);
            CGContextSetShouldSmoothFonts(page.0, false);
            CGContextSetShouldSubpixelPositionFonts(page.0, true);
            CGContextSetShouldSubpixelQuantizeFonts(page.0, false);
            CGContextScaleCTM(page.0, dots, dots);
            let down = |y: f64| (ph as f64 + py - y * unit) / dots;
            for w in c.get("words").list().iter().take(said) {
                let text = w.get("w").text();
                if text.is_empty() { continue }
                let some = |j: &Json| -> Vec<f64> { j.list().iter().filter_map(Json::num).collect() };
                let font = font(w.get("font").text(), w.n("weight"), w.yes("italic"), w.n("size"))?;
                let (ink, b, fill) = (some(w.get("ink")), some(w.get("box").get("at")), some(w.get("box").get("fill")));
                if ink.len() < 3 { return Err("A caption has no colour.".into()) }
                // A word that matters can sit in a box of its own.
                if let ([l, t, r, b], [red, green, blue, ..]) = (&b[..], &fill[..]) {
                    let place = Rect { x: (l * unit - px) / dots, y: down(*b), w: (r - l) * unit / dots, h: (b - t) * unit / dots };
                    let corner = (w.get("box").n("corner") * unit / dots).min(place.w / 2.0).min(place.h / 2.0).max(0.0);
                    let path = Own::new(CGPathCreateWithRoundedRect(place, corner, corner, std::ptr::null())).ok_or("A caption could not be set.")?;
                    CGContextSetRGBFillColor(page.0, *red, *green, *blue, 1.0);
                    CGContextAddPath(page.0, path.0);
                    CGContextFillPath(page.0);
                }
                let line = |track: f64| {
                    let how = dict(&[(kCTFontAttributeName, font.0), (kCTKernAttributeName, real(track)), (kCTLigatureAttributeName, whole(0)), (kCTForegroundColorFromContextAttributeName, whole(1))]);
                    let rich = Own::new(msg!(msg!(class(c"NSAttributedString"), c"alloc"; Id), c"initWithString:attributes:", string(text) => Id, how => Id; Id))?;
                    Own::new(CTLineCreateWithAttributedString(rich.0))
                };
                let wide = |l: &Own| { let (mut a, mut b, mut c) = (0.0, 0.0, 0.0); CTLineGetTypographicBounds(l.0, &mut a, &mut b, &mut c) };
                // Exactly zero would switch off the font's own kerning, which the page leaves on.
                let (mut track, want) = (w.n("track"), w.n("wide") * unit / dots);
                if track == 0.0 { track = 1e-4 }
                let mut set = line(track).ok_or("A caption could not be set.")?;
                // The browser and the type engine can space a font a hair apart. The page has the last word.
                for _ in 0..2 {
                    let off = (want - wide(&set)) / text.chars().count() as f64;
                    if off.abs() <= 0.002 || off.abs() >= w.n("size") * 0.1 { break }
                    track += off;
                    set = line(track).ok_or("A caption could not be set.")?;
                }
                let (x, y) = ((w.n("x") * unit - px) / dots, (ph as f64 + py - (w.n("base") * unit).round()) / dots);
                // The halo first: the word is drawn far outside the picture, and only its shadow falls inside. Five times, like the page.
                if let (true, [red, green, blue, blur]) = (w.yes("glow"), &glow[..]) {
                    let (away, colour) = (pw as f64 * 2.0, Own::new(CGColorCreateSRGB(*red, *green, *blue, 1.0)).ok_or("A caption could not be set.")?);
                    CGContextSaveGState(page.0);
                    CGContextSetShadowWithColor(page.0, Size { w: away, h: 0.0 }, blur * dots, colour.0);
                    CGContextSetRGBFillColor(page.0, 0.0, 0.0, 0.0, 1.0);
                    for _ in 0..5 { CGContextSetTextPosition(page.0, x - away / dots, y); CTLineDraw(set.0, page.0) }
                    CGContextRestoreGState(page.0);
                }
                CGContextSetRGBFillColor(page.0, ink[0], ink[1], ink[2], 1.0);
                CGContextSetTextPosition(page.0, x, y);
                CTLineDraw(set.0, page.0);
            }
            drop(page);
            Ok(Line { picture: texture(device, 80, pw, ph, &bytes, pw * 4)?, page: [px / unit, py / unit, pw as f64 / unit, ph as f64 / unit].map(|v| v as f32) })
        }
    }
}

pub fn texture(device: &Own, format: usize, w: usize, h: usize, bytes: &[u8], row: usize) -> Result<Own, String> {
    #[repr(C)]
    struct Region { from: [usize; 3], size: [usize; 3] }
    unsafe {
        let d = msg!(class(c"MTLTextureDescriptor"), c"texture2DDescriptorWithPixelFormat:width:height:mipmapped:", format => usize, w => usize, h => usize, false => bool; Id);
        msg!(d, c"setUsage:", 5usize => usize; ());
        let t = Own::new(msg!(device.0, c"newTextureWithDescriptor:", d => Id; Id)).ok_or("The graphics chip is out of memory.")?;
        if !bytes.is_empty() {
            msg!(t.0, c"replaceRegion:mipmapLevel:withBytes:bytesPerRow:", Region { from: [0; 3], size: [w, h, 1] } => Region, 0usize => usize, bytes.as_ptr() => *const u8, row => usize; ());
        }
        Ok(t)
    }
}
