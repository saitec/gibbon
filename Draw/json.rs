//! Just enough JSON to read a plan that Gibbon wrote itself.
use std::collections::HashMap;

#[derive(Debug, Clone)]
pub enum Json { Nil, Bool(bool), Num(f64), Text(String), List(Vec<Json>), Map(HashMap<String, Json>) }
static NOTHING: Json = Json::Nil;

impl Json {
    pub fn read(s: &str) -> Option<Json> {
        let mut p = Reader { b: s.as_bytes(), i: 0 };
        let v = p.value(0)?;
        p.gap();
        (p.i == p.b.len()).then_some(v)
    }
    pub fn get(&self, k: &str) -> &Json {
        if let Json::Map(m) = self { m.get(k).unwrap_or(&NOTHING) } else { &NOTHING }
    }
    pub fn list(&self) -> &[Json] {
        if let Json::List(l) = self { l } else { &[] }
    }
    pub fn num(&self) -> Option<f64> {
        if let Json::Num(n) = self { Some(*n) } else { None }
    }
    pub fn n(&self, k: &str) -> f64 {
        self.get(k).num().unwrap_or(0.0)
    }
    pub fn yes(&self, k: &str) -> bool {
        matches!(self.get(k), Json::Bool(true))
    }
    pub fn text(&self) -> &str {
        if let Json::Text(t) = self { t } else { "" }
    }
}
struct Reader<'a> { b: &'a [u8], i: usize }
impl Reader<'_> {
    fn gap(&mut self) {
        while self.b.get(self.i).is_some_and(|c| c.is_ascii_whitespace()) { self.i += 1 }
    }
    fn eat(&mut self, c: u8) -> Option<()> {
        self.gap();
        (*self.b.get(self.i)? == c).then(|| self.i += 1)
    }
    fn word(&mut self, w: &str, v: Json) -> Option<Json> {
        self.b[self.i..].starts_with(w.as_bytes()).then(|| { self.i += w.len(); v })
    }
    fn value(&mut self, deep: usize) -> Option<Json> {
        if deep > 32 { return None }
        self.gap();
        match *self.b.get(self.i)? {
            b'{' => {
                self.i += 1;
                let mut m = HashMap::new();
                if self.eat(b'}').is_some() { return Some(Json::Map(m)) }
                loop {
                    self.gap();
                    let k = self.string()?;
                    self.eat(b':')?;
                    m.insert(k, self.value(deep + 1)?);
                    if self.eat(b',').is_none() { self.eat(b'}')?; return Some(Json::Map(m)) }
                }
            }
            b'[' => {
                self.i += 1;
                let mut l = vec![];
                if self.eat(b']').is_some() { return Some(Json::List(l)) }
                loop {
                    l.push(self.value(deep + 1)?);
                    if self.eat(b',').is_none() { self.eat(b']')?; return Some(Json::List(l)) }
                }
            }
            b'"' => self.string().map(Json::Text),
            b't' => self.word("true", Json::Bool(true)),
            b'f' => self.word("false", Json::Bool(false)),
            b'n' => self.word("null", Json::Nil),
            _ => {
                let from = self.i;
                while self.b.get(self.i).is_some_and(|c| b"+-.eE0123456789".contains(c)) { self.i += 1 }
                std::str::from_utf8(&self.b[from..self.i]).ok()?.parse().ok().map(Json::Num)
            }
        }
    }
    fn four(&mut self) -> Option<u32> {
        let s = std::str::from_utf8(self.b.get(self.i..self.i + 4)?).ok()?;
        self.i += 4;
        u32::from_str_radix(s, 16).ok()
    }
    fn string(&mut self) -> Option<String> {
        if *self.b.get(self.i)? != b'"' { return None }
        self.i += 1;
        let mut out = vec![];
        loop {
            let c = *self.b.get(self.i)?;
            self.i += 1;
            match c {
                b'"' => return String::from_utf8(out).ok(),
                b'\\' => {
                    let e = *self.b.get(self.i)?;
                    self.i += 1;
                    let ch = match e {
                        b'n' => '\n', b't' => '\t', b'r' => '\r', b'b' => '\u{8}', b'f' => '\u{c}',
                        b'u' => {
                            let mut v = self.four()?;
                            if (0xd800..0xdc00).contains(&v) && self.b.get(self.i..self.i + 2) == Some(b"\\u") {
                                self.i += 2;
                                let low = self.four()?;
                                v = 0x10000 + ((v - 0xd800) << 10) + low.wrapping_sub(0xdc00).min(0x3ff);
                            }
                            char::from_u32(v).unwrap_or('\u{fffd}')
                        }
                        other => other as char,
                    };
                    out.extend_from_slice(ch.encode_utf8(&mut [0; 4]).as_bytes());
                }
                _ => out.push(c),
            }
        }
    }
}
