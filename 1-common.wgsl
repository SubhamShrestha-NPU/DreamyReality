// Made in Bloxdhub Shader Studio (bloxdhub.com/shader-studio).
const TAU: f32 = 6.28318530718;

// Seconds, back to 0 every hour so f32 keeps them precise; whole cycles per
// hour land back on 0 there, so nothing jumps.
// Comic & sketch's stop-motion snaps it to a few frames a second.
fn clockTime() -> f32 {
    let t = bloxdSeconds() % 3600.0;
    let fps = 12.0 * 0.0;
    return select(t, floor(t * fps) / max(fps, 1.0), fps > 0.5);
}

fn phase(time: f32, cyclesPerHour: f32) -> f32 {
    return TAU * cyclesPerHour * (time / 3600.0);
}

// World position folded into a 4096-block window so f32 stays precise far from spawn.
fn worldPos(position: vec3f) -> vec3f {
    let folded = ((bloxdRenderOffset() % vec3i(4096)) + vec3i(4096)) % vec3i(4096);
    return vec3f(folded) + position;
}

// Turned round by an angle, for wind directions.
fn turn2(p: vec2f, angle: f32) -> vec2f {
    let c = cos(angle);
    let s = sin(angle);
    return vec2f(c * p.x - s * p.y, s * p.x + c * p.y);
}

fn hash2(p: vec2i) -> f32 {
    var h = (bitcast<u32>(p.x) * 1597334673u) ^ (bitcast<u32>(p.y) * 3812015801u);
    h = (h ^ (h >> 16u)) * 2246822519u;
    h = (h ^ (h >> 13u)) * 3266489917u;
    return f32(h ^ (h >> 16u)) / 4294967295.0;
}

fn hash3(p: vec3i) -> f32 {
    return hash2(vec2i(p.x + p.z * 7919, p.y * 31 - p.z));
}

fn wrapCell(c: vec2i, period: i32) -> vec2i {
    return ((c % vec2i(period)) + vec2i(period)) % vec2i(period);
}

fn tiledNoise(p: vec2f, period: i32) -> f32 {
    let i = vec2i(floor(p));
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash2(wrapCell(i, period));
    let b = hash2(wrapCell(i + vec2i(1, 0), period));
    let c = hash2(wrapCell(i + vec2i(0, 1), period));
    let d = hash2(wrapCell(i + vec2i(1, 1), period));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn tiledFbm(p: vec2f, period: i32) -> f32 {
    return 0.55 * tiledNoise(p, period) + 0.3 * tiledNoise(p * 2.0, period * 2) + 0.15 * tiledNoise(p * 4.0, period * 4);
}

fn luma(c: vec3f) -> f32 {
    return dot(c, vec3f(0.2126, 0.7152, 0.0722));
}

fn chroma(c: vec3f) -> f32 {
    return max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
}

fn toLinear(c: vec3f) -> vec3f {
    return pow(max(c, vec3f(0.0)), vec3f(2.2));
}

fn toGamma(c: vec3f) -> vec3f {
    return pow(max(c, vec3f(0.0)), vec3f(1.0 / 2.2));
}

// A colour with its brightness taken out, for tinting without darkening.
fn hueOf(c: vec3f) -> vec3f {
    return c / max(luma(c), 0.04);
}

// Hable's filmic curve: a dark toe and a soft shoulder.
fn filmic(x: vec3f) -> vec3f {
    let c = max(x, vec3f(0.0));
    return ((c * (0.15 * c + 0.05) + 0.004) / (c * (0.15 * c + 0.5) + 0.06)) - 0.02 / 0.3;
}

fn unitOr(v: vec3f, fallback: vec3f) -> vec3f {
    return select(fallback, normalize(v), dot(v, v) > 1e-6);
}

fn schlick(cosTheta: f32, f0: f32) -> f32 {
    return f0 + (1.0 - f0) * pow(1.0 - clamp(cosTheta, 0.0, 1.0), 5.0);
}

fn ggx(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = normalize(v + l);
    let nh = max(dot(n, h), 0.0);
    let a = rough * rough;
    let d = nh * nh * (a * a - 1.0) + 1.0;
    let nl = max(dot(n, l), 0.0);
    let k = a * 0.5;
    let vis = 1.0 / ((nl * (1.0 - k) + k) * (max(dot(n, v), 1e-3) * (1.0 - k) + k));
    return a * a / (3.14159 * d * d) * vis * nl * 0.25;
}

// Green texels (grass tops and the like), for blocks the groups don't name.
fn foliageMask(c: vec3f) -> f32 {
    return smoothstep(0.02, 0.1, c.g - max(c.r, c.b) * 0.92);
}

// Drifting cloud cover, 0 clear .. 1 thick; tiles every 2048 blocks and drifts
// a whole tile per hour.
fn cloudCover(xz: vec2f, time: f32) -> f32 {
    return smoothstep(0.42, 0.78, tiledFbm(xz / 32.0 + vec2f(64.0, 21.0) * (time / 3600.0), 64));
}

// Five travelling sines: height in -1..1 and its slope along x and z.
fn waves(xz: vec2f, time: f32) -> vec3f {
    var h = 0.0;
    var slope = vec2f(0.0);
    var dirs = array<vec2f, 5>(vec2f(0.8, 0.6), vec2f(-0.4, 0.92), vec2f(0.98, -0.2), vec2f(-0.7, -0.71), vec2f(0.2, 0.98));
    var freqs = array<f32, 5>(0.9, 1.4, 2.3, 3.1, 4.7);
    var speeds = array<f32, 5>(2700.0, 3600.0, 5100.0, 6300.0, 8100.0);
    var amps = array<f32, 5>(0.36, 0.26, 0.17, 0.12, 0.09);
    for (var i = 0; i < 5; i++) {
        let a = dot(dirs[i], xz) * freqs[i] + phase(time, speeds[i]);
        h += amps[i] * sin(a);
        slope += amps[i] * freqs[i] * cos(a) * dirs[i];
    }
    return vec3f(h, slope);
}

fn isWater(flags: BloxdFlags) -> bool {
#ifdef BLOXD_SCENE_DEPTH
    return true;
#else
    return false;
#endif
}

fn isLava(flags: BloxdFlags) -> bool {
#ifdef BLOXD_SCENE_DEPTH
    return false;
#else
    return flags.emissive && !flags.opaque;
#endif
}

fn isLeaf(flags: BloxdFlags) -> bool {
    return flags.vegetation && !flags.dirt;
}

fn isPlant(flags: BloxdFlags) -> bool {
    return false;
}

fn isGlowing(flags: BloxdFlags) -> bool {
    return flags.emissive;
}

fn isGlass(flags: BloxdFlags) -> bool {
#ifdef BLOXD_SCENE_DEPTH
    return false;
#else
    return !flags.opaque && !flags.emissive;
#endif
}

fn isIce(flags: BloxdFlags) -> bool {
    return false;
}
