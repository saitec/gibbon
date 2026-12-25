//! Writes the finished frames to H.264. The graphics chip draws straight into the pictures the encoder reads.
use crate::mac::*;
use std::time::{Duration, Instant};

pub struct Reel { writer: Own, input: Own, adaptor: Own, fps: i32, done: bool }
impl Reel {
    pub fn open(path: &str, w: usize, h: usize, fps: i32) -> Result<Reel, String> {
        unsafe {
            let mut e = NIL;
            let writer = Own::keep(msg!(class(c"AVAssetWriter"), c"assetWriterWithURL:fileType:error:", file(path) => Id, AVFileTypeMPEG4 => Id, &mut e => *mut Id; Id)).ok_or_else(|| trouble(e, "The film file could not be created."))?;
            let how = dict(&[
                (AVVideoCodecKey, AVVideoCodecTypeH264), (AVVideoWidthKey, whole(w as i64)), (AVVideoHeightKey, whole(h as i64)),
                (AVVideoColorPropertiesKey, dict(&[
                    (AVVideoColorPrimariesKey, AVVideoColorPrimaries_ITU_R_709_2), (AVVideoTransferFunctionKey, AVVideoTransferFunction_ITU_R_709_2),
                    (AVVideoYCbCrMatrixKey, AVVideoYCbCrMatrix_ITU_R_709_2),
                ])),
                (AVVideoCompressionPropertiesKey, dict(&[
                    (AVVideoAverageBitRateKey, whole((w * h * 3) as i64)), (AVVideoProfileLevelKey, AVVideoProfileLevelH264HighAutoLevel),
                    (AVVideoMaxKeyFrameIntervalKey, whole(fps as i64 * 2)),
                ])),
            ]);
            let input = Own::keep(msg!(class(c"AVAssetWriterInput"), c"assetWriterInputWithMediaType:outputSettings:", AVMediaTypeVideo => Id, how => Id; Id)).ok_or("The film file could not be created.")?;
            msg!(input.0, c"setExpectsMediaDataInRealTime:", false => bool; ());
            let pictures = dict(&[
                (kCVPixelBufferPixelFormatTypeKey, whole(0x42475241)), // BGRA
                (kCVPixelBufferWidthKey, whole(w as i64)), (kCVPixelBufferHeightKey, whole(h as i64)),
                (kCVPixelBufferIOSurfacePropertiesKey, dict(&[])), (kCVPixelBufferMetalCompatibilityKey, whole(1)),
            ]);
            let adaptor = Own::keep(msg!(class(c"AVAssetWriterInputPixelBufferAdaptor"), c"assetWriterInputPixelBufferAdaptorWithAssetWriterInput:sourcePixelBufferAttributes:", input.0 => Id, pictures => Id; Id)).ok_or("The film file could not be created.")?;
            if !msg!(writer.0, c"canAddInput:", input.0 => Id; bool) { return Err("The film file could not be created.".into()) }
            msg!(writer.0, c"addInput:", input.0 => Id; ());
            if !msg!(writer.0, c"startWriting"; bool) { return Err(trouble(msg!(writer.0, c"error"; Id), "The film file could not be created.")) }
            msg!(writer.0, c"startSessionAtSourceTime:", Time::at(0, fps) => Time; ());
            Ok(Reel { writer, input, adaptor, fps, done: false })
        }
    }
    fn fault(&self, otherwise: &str) -> String {
        unsafe { trouble(msg!(self.writer.0, c"error"; Id), otherwise) }
    }
    pub fn blank(&self) -> Result<Own, String> {
        unsafe {
            let (pool, mut b) = (msg!(self.adaptor.0, c"pixelBufferPool"; Id), NIL);
            if !pool.is_null() { CVPixelBufferPoolCreatePixelBuffer(NIL, pool, &mut b); }
            Own::new(b).ok_or_else(|| self.fault("The Mac ran out of memory while drawing."))
        }
    }
    pub fn add(&self, picture: &Own, frame: i64) -> Result<(), String> {
        unsafe {
            let since = Instant::now();
            while !msg!(self.input.0, c"isReadyForMoreMediaData"; bool) {
                if msg!(self.writer.0, c"status"; isize) != 1 { return Err(self.fault("A frame could not be saved.")) }
                if since.elapsed() > Duration::from_secs(20) { return Err("The Mac's video encoder stopped answering.".into()) }
                std::thread::sleep(Duration::from_micros(300));
            }
            if msg!(self.adaptor.0, c"appendPixelBuffer:withPresentationTime:", picture.0 => Id, Time::at(frame, self.fps) => Time; bool) { Ok(()) } else { Err(self.fault("A frame could not be saved.")) }
        }
    }
    pub fn finish(mut self) -> Result<(), String> {
        unsafe {
            self.done = true;
            msg!(self.input.0, c"markAsFinished"; ());
            if msg!(self.writer.0, c"finishWriting"; bool) { Ok(()) } else { Err(self.fault("The film could not be saved.")) }
        }
    }
}
impl Drop for Reel {
    fn drop(&mut self) {
        unsafe {
            if !self.done && msg!(self.writer.0, c"status"; isize) == 1 { msg!(self.writer.0, c"cancelWriting"; ()) }
        }
    }
}
