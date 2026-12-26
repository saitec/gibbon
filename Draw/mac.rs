//! The few doors into macOS that the renderer needs, opened by hand. No packages.
#![allow(non_upper_case_globals)]
use std::ffi::{c_char, c_void, CStr, CString};

pub type Id = *mut c_void;
pub const NIL: Id = std::ptr::null_mut();

#[link(name = "objc")]
extern "C" {
    fn objc_getClass(name: *const c_char) -> Id;
    fn sel_registerName(name: *const c_char) -> Id;
    pub fn objc_msgSend();
    fn objc_retain(o: Id) -> Id;
    fn objc_release(o: Id);
    pub fn objc_autoreleasePoolPush() -> Id;
    pub fn objc_autoreleasePoolPop(p: Id);
}
pub fn sel(name: &'static CStr) -> Id {
    unsafe { sel_registerName(name.as_ptr()) }
}
pub fn class(name: &'static CStr) -> Id {
    unsafe { objc_getClass(name.as_ptr()) }
}

/// `msg!(object, c"doThis:with:", a => A, b => B; Answer)`
#[macro_export]
macro_rules! msg {
    ($o:expr, $s:literal $(, $a:expr => $t:ty)* ; $r:ty) => {{
        let f: extern "C" fn($crate::mac::Id, $crate::mac::Id $(, $t)*) -> $r = std::mem::transmute($crate::mac::objc_msgSend as *const ());
        f($o, $crate::mac::sel($s) $(, $a)*)
    }};
}

/// Something of the Mac's that we hold on to, and let go of when we're done.
pub struct Own(pub Id);
impl Own {
    /// It was made for us, so it's already ours.
    pub fn new(o: Id) -> Option<Own> {
        (!o.is_null()).then_some(Own(o))
    }
    /// Somebody else's. Hold it too.
    pub fn keep(o: Id) -> Option<Own> {
        (!o.is_null()).then(|| unsafe { Own(objc_retain(o)) })
    }
}
impl Clone for Own {
    fn clone(&self) -> Own {
        unsafe { Own(objc_retain(self.0)) }
    }
}
impl Drop for Own {
    fn drop(&mut self) {
        unsafe { objc_release(self.0) }
    }
}
unsafe impl Send for Own {}
unsafe impl Sync for Own {}

pub struct Pool(Id);
impl Pool {
    pub fn new() -> Pool {
        unsafe { Pool(objc_autoreleasePoolPush()) }
    }
}
impl Drop for Pool {
    fn drop(&mut self) {
        unsafe { objc_autoreleasePoolPop(self.0) }
    }
}

pub fn string(s: &str) -> Id {
    let s = CString::new(s.replace('\0', "")).unwrap();
    unsafe { msg!(class(c"NSString"), c"stringWithUTF8String:", s.as_ptr() => *const c_char; Id) }
}
pub fn text(o: Id) -> String {
    unsafe {
        if o.is_null() {
            return String::new();
        }
        let p = msg!(o, c"UTF8String"; *const c_char);
        if p.is_null() { String::new() } else { CStr::from_ptr(p).to_string_lossy().into_owned() }
    }
}
pub fn whole(n: i64) -> Id {
    unsafe { msg!(class(c"NSNumber"), c"numberWithLongLong:", n => i64; Id) }
}
pub fn real(n: f64) -> Id {
    unsafe { msg!(class(c"NSNumber"), c"numberWithDouble:", n => f64; Id) }
}
pub fn dict(pairs: &[(Id, Id)]) -> Id {
    unsafe {
        let d = msg!(class(c"NSMutableDictionary"), c"dictionary"; Id);
        for (k, v) in pairs {
            msg!(d, c"setObject:forKey:", *v => Id, *k => Id; ());
        }
        d
    }
}
pub fn file(path: &str) -> Id {
    unsafe { msg!(class(c"NSURL"), c"fileURLWithPath:", string(path) => Id; Id) }
}
pub fn trouble(e: Id, otherwise: &str) -> String {
    if e.is_null() { otherwise.into() } else { unsafe { text(msg!(e, c"localizedDescription"; Id)) } }
}

#[repr(C)]
#[derive(Clone, Copy)]
pub struct Time { pub value: i64, pub scale: i32, pub flags: u32, pub epoch: i64 }
impl Time {
    pub const FOREVER: Time = Time { value: 0, scale: 0, flags: 5, epoch: 0 };
    pub fn at(value: i64, scale: i32) -> Time {
        Time { value, scale, flags: 1, epoch: 0 }
    }
    pub fn seconds(self) -> f64 {
        if self.flags & 0x1d == 1 && self.scale != 0 { self.value as f64 / self.scale as f64 } else { f64::NAN }
    }
}
#[repr(C)]
#[derive(Clone, Copy)]
pub struct Range { pub start: Time, pub length: Time }
#[repr(C)]
pub struct Rect { pub x: f64, pub y: f64, pub w: f64, pub h: f64 }
#[repr(C)]
pub struct Size { pub w: f64, pub h: f64 }
#[repr(C)]
#[derive(Clone, Copy, PartialEq)]
pub struct Turn { pub a: f64, pub b: f64, pub c: f64, pub d: f64, pub x: f64, pub y: f64 }

#[link(name = "Foundation", kind = "framework")]
#[link(name = "CoreFoundation", kind = "framework")]
extern "C" {
    pub fn CFEqual(a: Id, b: Id) -> u8;
}
#[link(name = "Metal", kind = "framework")]
extern "C" {
    pub fn MTLCreateSystemDefaultDevice() -> Id;
}
#[link(name = "CoreMedia", kind = "framework")]
extern "C" {
    pub fn CMSampleBufferGetImageBuffer(s: Id) -> Id;
    pub fn CMSampleBufferGetPresentationTimeStamp(s: Id) -> Time;
}
#[link(name = "CoreVideo", kind = "framework")]
extern "C" {
    pub static kCVPixelBufferPixelFormatTypeKey: Id;
    pub static kCVPixelBufferWidthKey: Id;
    pub static kCVPixelBufferHeightKey: Id;
    pub static kCVPixelBufferIOSurfacePropertiesKey: Id;
    pub static kCVPixelBufferMetalCompatibilityKey: Id;
    pub static kCVMetalTextureUsage: Id;
    pub static kCVImageBufferTransferFunctionKey: Id;
    pub static kCVImageBufferTransferFunction_ITU_R_709_2: Id;
    pub static kCVImageBufferTransferFunction_sRGB: Id;
    pub static kCVImageBufferColorPrimariesKey: Id;
    pub static kCVImageBufferColorPrimaries_P3_D65: Id;
    pub static kCVImageBufferYCbCrMatrixKey: Id;
    pub static kCVImageBufferYCbCrMatrix_ITU_R_601_4: Id;
    pub fn CVBufferCopyAttachment(b: Id, key: Id, mode: *mut u32) -> Id;
    pub fn CVPixelBufferGetWidth(b: Id) -> usize;
    pub fn CVPixelBufferGetHeight(b: Id) -> usize;
    pub fn CVPixelBufferPoolCreatePixelBuffer(a: Id, pool: Id, out: *mut Id) -> i32;
    pub fn CVMetalTextureCacheCreate(a: Id, attrs: Id, device: Id, tex: Id, out: *mut Id) -> i32;
    pub fn CVMetalTextureCacheCreateTextureFromImage(
        a: Id, cache: Id, image: Id, attrs: Id, format: usize, w: usize, h: usize, plane: usize, out: *mut Id,
    ) -> i32;
    pub fn CVMetalTextureGetTexture(t: Id) -> Id;
    pub fn CVMetalTextureCacheFlush(cache: Id, options: u64);
}
#[link(name = "AVFoundation", kind = "framework")]
extern "C" {
    pub static AVMediaTypeVideo: Id;
    pub static AVFileTypeMPEG4: Id;
    pub static AVVideoCodecKey: Id;
    pub static AVVideoCodecTypeH264: Id;
    pub static AVVideoWidthKey: Id;
    pub static AVVideoHeightKey: Id;
    pub static AVVideoColorPropertiesKey: Id;
    pub static AVVideoColorPrimariesKey: Id;
    pub static AVVideoColorPrimaries_ITU_R_709_2: Id;
    pub static AVVideoTransferFunctionKey: Id;
    pub static AVVideoTransferFunction_ITU_R_709_2: Id;
    pub static AVVideoYCbCrMatrixKey: Id;
    pub static AVVideoYCbCrMatrix_ITU_R_709_2: Id;
    pub static AVVideoCompressionPropertiesKey: Id;
    pub static AVVideoAverageBitRateKey: Id;
    pub static AVVideoProfileLevelKey: Id;
    pub static AVVideoProfileLevelH264HighAutoLevel: Id;
    pub static AVVideoMaxKeyFrameIntervalKey: Id;
}
#[link(name = "CoreGraphics", kind = "framework")]
extern "C" {
    pub fn CGColorSpaceCreateDeviceRGB() -> Id;
    pub fn CGBitmapContextCreate(data: *mut u8, w: usize, h: usize, bits: usize, row: usize, space: Id, info: u32) -> Id;
    pub fn CGContextScaleCTM(c: Id, x: f64, y: f64);
    pub fn CGContextSetRGBFillColor(c: Id, r: f64, g: f64, b: f64, a: f64);
    pub fn CGContextSaveGState(c: Id);
    pub fn CGContextRestoreGState(c: Id);
    pub fn CGContextAddPath(c: Id, path: Id);
    pub fn CGContextFillPath(c: Id);
    pub fn CGPathCreateWithRoundedRect(r: Rect, across: f64, down: f64, m: *const Turn) -> Id;
    pub fn CGContextSetShadowWithColor(c: Id, by: Size, blur: f64, colour: Id);
    pub fn CGColorCreateSRGB(r: f64, g: f64, b: f64, a: f64) -> Id;
    pub fn CGContextSetTextPosition(c: Id, x: f64, y: f64);
    pub fn CGContextSetShouldSmoothFonts(c: Id, on: bool);
    pub fn CGContextSetAllowsFontSmoothing(c: Id, on: bool);
    pub fn CGContextSetShouldSubpixelPositionFonts(c: Id, on: bool);
    pub fn CGContextSetShouldSubpixelQuantizeFonts(c: Id, on: bool);
}
#[link(name = "CoreText", kind = "framework")]
extern "C" {
    pub static kCTFontAttributeName: Id;
    pub static kCTKernAttributeName: Id;
    pub static kCTLigatureAttributeName: Id;
    pub static kCTForegroundColorFromContextAttributeName: Id;
    pub fn CTFontCreateWithName(name: Id, size: f64, m: *const Turn) -> Id;
    pub fn CTLineCreateWithAttributedString(s: Id) -> Id;
    pub fn CTLineGetTypographicBounds(l: Id, up: *mut f64, down: *mut f64, gap: *mut f64) -> f64;
    pub fn CTLineDraw(l: Id, c: Id);
}
#[link(name = "AppKit", kind = "framework")]
extern "C" {
    pub static NSFontWeightSemibold: f64;
    pub static NSFontDescriptorSystemDesignRounded: Id;
    pub static NSFontDescriptorSystemDesignSerif: Id;
    pub static NSFontDescriptorSystemDesignMonospaced: Id;
}
