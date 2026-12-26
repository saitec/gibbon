// One whole frame in one go: the room, the window or the face with its shadow, the small face, the words, the grain.
// Everything is measured on a picture whose short side is 1080, whatever size it comes out.
// The rooms themselves come from Film/ground.js and are put in front of this when the film starts.
struct Frame {
    float4 size;     // width and height in pixels, pixels in one unit, how many pixels the page's own point is
    float4 scene;    // its size, how far up it has slid, how solid it is
    float4 last;     // to black, grain x, grain y, the scene's middle: x
    float4 middle;   // the scene's middle: y, then the light of the pane and the face, then nothing
    float4 back0, back1, back2; // from the picture to the pane, lying flat
    float4 pane;     // half width, half height, corner, how solid
    float4 edge;     // its line's colour and width
    float4 fill;     // what is behind the footage, and how solid
    float4 cast0, cast1; // shadows: down, blur, how dark
    float4 zoom;     // point x, y, how far
    float4 crop;     // the part of the footage: x, y, width, height
    float4 cover;    // how much of that shows, x and y
    float4 you;      // the small face: middle x, y, half width, half height
    float4 round;    // its corner, its line's width, then whether its footage is wide or old
    float4 youEdge, youCrop, youCover;
    float4 box;      // the caption: left, top, right, bottom
    float4 word;     // how far down it still is, corner, line, on or off
    float4 boxFill, boxEdge;
    float4 page;     // where the caption's picture lies, and its size
    float4 split;    // where the words not said yet start: x, top of that line, its height, how much of them shows
    float4 kind;     // the pane's footage: wide, old. The face's: wide, old
};
struct Spot { float4 at [[position]]; };
vertex Spot corners(uint i [[vertex_id]]) { return { float4(i == 1 ? 3 : -1, i == 2 ? 3 : -1, 0, 1) }; }

// Makes a big picture small, or a small one big, without shimmer or mush.
float cubic(float x) { x = abs(x); return x < 1 ? (1.5 * x - 2.5) * x * x + 1 : x < 2 ? ((-.5 * x + 2.5) * x - 4) * x + 2 : 0; }
float2 shrink(texture2d<float> t, float2 c, float step) {
    float s = clamp(step, 1.0, 8.0), r = 2 * s;
    int2 from = int2(ceil(c - r - .5)), to = int2(floor(c + r - .5)), end = int2(t.get_width(), t.get_height()) - 1;
    float2 sum = 0; float all = 0;
    for (int y = from.y; y <= to.y; y++) {
        float wy = cubic((y + .5 - c.y) / s);
        if (wy == 0) continue;
        for (int x = from.x; x <= to.x; x++) {
            float w = wy * cubic((x + .5 - c.x) / s);
            sum += w * t.read(uint2(clamp(int2(x, y), 0, end))).rg;
            all += w;
        }
    }
    return sum / all;
}
float3 footage(texture2d<float> luma, texture2d<float> chroma, float2 uv, float step, float light, float wide, float old) {
    float2 at = uv * float2(luma.get_width(), luma.get_height());
    float y = (shrink(luma, at, step).r * 255 - 16) / 219;
    float2 c = (shrink(chroma, float2(at.x * .5 + .25, at.y * .5), step * .5) * 255 - 128) / 224;
    float3 rgb = old > .5 ? float3(y + 1.402 * c.y, y - .344136 * c.x - .714136 * c.y, y + 1.772 * c.x)
                          : float3(y + 1.5748 * c.y, y - .187324 * c.x - .468124 * c.y, y + 1.8556 * c.x);
    rgb = saturate(rgb);
    if (light < .5 && wide < .5) return rgb;
    float3 l = light > .5 ? pow(rgb, 1.961) : select(pow((rgb + .055) / 1.055, 2.4), rgb / 12.92, rgb <= .04045);
    if (wide > .5) l = saturate(float3(dot(l, float3(1.22494, -.22494, 0)), dot(l, float3(-.04206, 1.04206, 0)), dot(l, float3(-.01964, -.07864, 1.09828))));
    return select(1.055 * pow(l, 1 / 2.4) - .055, l * 12.92, l <= .0031308);
}
float round_box(float2 p, float2 half_, float r) { float2 q = abs(p) - half_ + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
// A line around a box. Square boxes get square lines.
float line_box(float2 p, float2 half_, float r, float wide) { return round_box(p, half_ + wide, r > 0 ? r + wide : 0); }
float rise(float v) { return 1 / (1 + exp(-1.7 * v)); }
// A blurred box is one soft edge across times one soft edge down. Round corners cast round shadows.
float cast(float2 p, float2 h, float r, float4 c) {
    if (c.z <= 0) return 0;
    p.y -= c.x;
    float soft = c.y * .5;
    float2 far = abs(p) - h + r;
    float flat = rise((p.x + h.x) / soft) * rise((h.x - p.x) / soft) * rise((p.y + h.y) / soft) * rise((h.y - p.y) / soft);
    return c.z * (far.x > 0 && far.y > 0 ? min(flat, rise((r - length(far)) / soft)) : flat);
}
float4 over(float4 below, float3 c, float a) { return float4(c * a, a) + below * (1 - a); }

fragment float4 look(Spot in [[stage_in]], constant Frame &f [[buffer(0)]],
                     texture2d<float> room [[texture(0)]], texture2d<float> paneY [[texture(1)]], texture2d<float> paneC [[texture(2)]],
                     texture2d<float> youY [[texture(3)]], texture2d<float> youC [[texture(4)]], texture2d<float> words [[texture(5)]], texture2d<float> grain [[texture(6)]]) {
    constexpr sampler soft(filter::linear, address::clamp_to_edge), tiles(filter::linear, address::repeat), clear(filter::linear, address::clamp_to_zero);
    float2 middle = float2(f.last.w, f.middle.x);
    float2 p = (in.at.xy / f.size.z - middle - float2(0, f.scene.y)) / f.scene.x + middle;
    float unit = f.size.z * f.scene.x;
    float4 s = 0;

    float3 flat = float3(dot(f.back0.xyz, float3(p, 1)), dot(f.back1.xyz, float3(p, 1)), dot(f.back2.xyz, float3(p, 1)));
    float2 l = flat.xy / flat.z, h_ = f.pane.xy;
    // How many pixels one step on the pane is, here. A tilted pane is not the same everywhere.
    float2 dx = (float2(f.back0.x, f.back1.x) - l * f.back2.x) / flat.z, dy = (float2(f.back0.y, f.back1.y) - l * f.back2.y) / flat.z;
    float sharp = unit / sqrt(max(1e-6, abs(dx.x * dy.y - dx.y * dy.x)));
    float inside = saturate(.5 - round_box(l, h_, f.pane.z) * sharp), solid = f.pane.w;
    if (inside < 1 || solid < 1) {
        float2 reach = h_ + max(f.cast0.x + f.cast0.y * 1.5, f.cast1.x + f.cast1.y * 1.5);
        if (all(abs(l) < reach)) s = over(s, 0, solid * (1 - (1 - cast(l, h_, f.pane.z, f.cast0)) * (1 - cast(l, h_, f.pane.z, f.cast1))));
        if (f.edge.w > 0) s = over(s, f.edge.rgb, f.back2.w * solid * saturate(saturate(.5 - line_box(l, h_, f.pane.z, f.edge.w) * sharp) - inside));
    }
    if (inside > 0) {
        float2 at = f.zoom.xy + (l / (h_ * 2) + .5 - f.zoom.xy) / f.zoom.z;
        at = f.crop.xy + (.5 + (at - .5) * f.cover.xy) * f.crop.zw;
        float step = paneY.get_width() * f.crop.z * f.cover.x / (h_.x * 2 * sharp * f.zoom.z);
        s = over(s, footage(paneY, paneC, at, step, f.middle.y, f.kind.x, f.kind.y), inside * solid);
    }
    if (f.you.z > 0) {
        float2 q = p - f.you.xy;
        float face = saturate(.5 - round_box(q, f.you.zw, f.round.x) * unit);
        if (f.round.y > 0) s = over(s, f.youEdge.rgb, f.youEdge.a * saturate(saturate(.5 - line_box(q, f.you.zw, f.round.x, f.round.y) * unit) - face));
        if (face > 0) {
            float2 at = f.youCrop.xy + (.5 + q / (f.you.zw * 2) * f.youCover.xy) * f.youCrop.zw;
            s = over(s, footage(youY, youC, at, youY.get_width() * f.youCrop.z * f.youCover.x / (f.you.z * 2 * unit), f.middle.z, f.kind.z, f.kind.w), face);
        }
    }
    if (f.word.w > 0) {
        float2 q = p - float2(0, f.word.x), half_ = (f.box.zw - f.box.xy) * .5, m = q - f.box.xy - half_;
        float in_ = saturate(.5 - round_box(m, half_, f.word.y) * unit);
        if (f.word.z > 0) s = over(s, f.boxEdge.rgb, f.boxEdge.a * saturate(saturate(.5 - line_box(m, half_, f.word.y, f.word.z) * unit) - in_));
        s = over(s, f.boxFill.rgb, f.boxFill.a * in_);
        bool said = q.y < f.split.y || (q.y < f.split.y + f.split.z && q.x < f.split.x);
        float4 ink = words.sample(clear, (q - f.page.xy) / f.page.zw) * (said ? 1 : f.split.w);
        s = s * (1 - ink.a) + ink;
    }
    float3 c = s.rgb * f.scene.z + room.sample(soft, in.at.xy / f.size.xy).rgb * (1 - s.a * f.scene.z);
    float g = grain.sample(tiles, (in.at.xy - f.last.yz * f.size.w) / (256 * f.size.w)).r;
    c = mix(c, select(1 - 2 * (1 - c) * (1 - g), 2 * c * g, c <= .5), .055);
    return float4(c * (1 - f.last.x), 1);
}
