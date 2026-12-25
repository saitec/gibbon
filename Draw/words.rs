//! Captions. The page says where every word goes. The Mac's own type engine draws them there, one small picture for each caption.
use crate::json::Json;
use crate::mac::*;

pub struct Line { pub picture: Own, pub page: [f32; 4] }

/// The page's list of fonts, as the Mac knows them. The first one is the one the browser takes.
fn font(list: &str, size: f64) -> Result<Own, String> {
    let first = list.split(',').next().unwrap_or("").trim().trim_matches(['"', '\'']);
    let named = |name: &str| unsafe { Own::new(CTFontCreateWithName(string(name), size, std::ptr::null())) };
    // A look's own weight never reaches a caption: they are all 600, which is semibold to the Mac.
    let system = |design: Option<Id>| unsafe {
        let f = msg!(class(c"NSFont"), c"systemFontOfSize:weight:", size => f64, NSFontWeightSemibold => f64; Id);
        let Some(design) = design else { return Own::keep(f) };
        let d = msg!(msg!(f, c"fontDescriptor"; Id), c"fontDescriptorWithDesign:", design => Id; Id);
        if d.is_null() { return None }
        Own::keep(msg!(class(c"NSFont"), c"fontWithDescriptor:size:", d => Id, size => f64; Id))
    };
    unsafe {
        match first {
            "-apple-system" | "system-ui" => system(None),
            "ui-rounded" => system(Some(NSFontDescriptorSystemDesignRounded)),
            "ui-serif" => system(Some(NSFontDescriptorSystemDesignSerif)),
            "ui-monospace" => system(Some(NSFontDescriptorSystemDesignMonospaced)),
            "Helvetica Neue" => named("HelveticaNeue-Bold"),
            "Arial Black" => named("Arial-Black"),
            "Times New Roman" => named("TimesNewRomanPS-BoldMT"),
            "Marker Felt" => named("MarkerFelt-Wide"),
            "Avenir Next" => named("AvenirNext-DemiBold"),
            "Avenir Next Condensed" => named("AvenirNextCondensed-DemiBold"),
            "Gill Sans" => named("GillSans-SemiBold"),
            _ => None,
        }
    }
    .ok_or_else(|| format!("Captions in {first} need the other way of drawing."))
}

impl Line {
    /// `unit` is pixels in one unit, `dots` is pixels in one of the page's own points.
    pub fn set(device: &Own, c: &Json, unit: f64, dots: f64) -> Result<Line, String> {
        let at: Vec<f64> = c.get("at").list().iter().filter_map(Json::num).collect();
        let [left, top, right, bottom] = at[..] else { return Err("A caption has no place.".into()) };
        // The picture starts on a whole pixel, so letters keep their exact place between pixels.
        let (px, py) = ((left * unit).floor(), (top * unit).floor());
        let (pw, ph) = (((right - left) * unit).ceil() as usize + 2, ((bottom - top) * unit).ceil() as usize + 2);
        let ink: Vec<f64> = c.get("ink").list().iter().filter_map(Json::num).collect();
        if !(4..=16000).contains(&pw) || !(4..=16000).contains(&ph) || ink.len() < 3 { return Err("A caption has no place.".into()) }
        unsafe {
            let font = font(c.get("font").text(), c.n("size"))?;
            let mut bytes = vec![0u8; pw * ph * 4];
            let space = Own::new(CGColorSpaceCreateDeviceRGB()).ok_or("A caption could not be set.")?;
            let page = Own::new(CGBitmapContextCreate(bytes.as_mut_ptr(), pw, ph, 8, pw * 4, space.0, 2 | 2 << 12)).ok_or("A caption could not be set.")?; // BGRA
            CGContextSetAllowsFontSmoothing(page.0, false);
            CGContextSetShouldSmoothFonts(page.0, false);
            CGContextSetShouldSubpixelPositionFonts(page.0, true);
            CGContextSetShouldSubpixelQuantizeFonts(page.0, false);
            CGContextScaleCTM(page.0, dots, dots);
            CGContextSetRGBFillColor(page.0, ink[0], ink[1], ink[2], 1.0);
            for w in c.get("words").list() {
                let text = w.get("w").text();
                if text.is_empty() { continue }
                let line = |track: f64| {
                    let how = dict(&[(kCTFontAttributeName, font.0), (kCTKernAttributeName, real(track)), (kCTLigatureAttributeName, whole(0)), (kCTForegroundColorFromContextAttributeName, whole(1))]);
                    let rich = Own::new(msg!(msg!(class(c"NSAttributedString"), c"alloc"; Id), c"initWithString:attributes:", string(text) => Id, how => Id; Id))?;
                    Own::new(CTLineCreateWithAttributedString(rich.0))
                };
                let wide = |l: &Own| { let (mut a, mut b, mut c) = (0.0, 0.0, 0.0); CTLineGetTypographicBounds(l.0, &mut a, &mut b, &mut c) };
                let (track, want) = (c.n("track"), w.n("wide") * unit / dots);
                let mut set = line(track).ok_or("A caption could not be set.")?;
                // The browser and the type engine can space a font a hair apart. The page has the last word.
                let off = (want - wide(&set)) / text.chars().count() as f64;
                if off.abs() > 0.002 && off.abs() < c.n("size") * 0.1 { set = line(track + off).ok_or("A caption could not be set.")? }
                CGContextSetTextPosition(page.0, (w.n("x") * unit - px) / dots, (ph as f64 + py - (w.n("base") * unit).round()) / dots);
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
