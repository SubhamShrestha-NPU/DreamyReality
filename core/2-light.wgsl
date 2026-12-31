// Made in Bloxdhub Shader Studio (bloxdhub.com/shader-studio).
struct Env {
    light: vec3f,
    lightColour: vec3f,
    day: f32,
    dusk: f32,
    skyFill: vec3f,
    skyLevel: f32,
    open: f32,
    sunVisible: f32,
    leafShade: f32,
    torch: vec3f,
    view: vec3f,
    dist: f32,
    world: vec3f,
    height: f32,
    time: f32,
}

// Bloxd only sends a sun direction with an "earth" sky; every other game sends
// zero, so those use the pack's own sun and read day and night from the sky light.
fn studioEnv(l: BloxdLightIn) -> Env {
    var e: Env;
    let sunIn = bloxdSunDirection();
    let hasSun = dot(sunIn, sunIn) > 1e-6;
    let sun = select(vec3f(0.6233, 0.5446, 0.5612), normalize(sunIn + vec3f(0.0, 1e-4, 0.0)), hasSun);
    // With lighting on the sky light has the game's colour; without it, the fog's.
    let fogTint = select(vec3f(1.0), clamp(l.fogColour * 1.4, vec3f(0.0), vec3f(1.0)), dot(l.fogColour, l.fogColour) > 1e-5);
    let skyTint = select(fogTint, l.skyLightColour, bloxdLit());
    e.skyLevel = l.skyLight;
    e.torch = toLinear(max(l.blockLight, l.heldLight));
    let gameDay = smoothstep(0.12, 0.75, luma(skyTint));
    e.day = select(gameDay, smoothstep(-0.12, 0.18, sun.y), hasSun);
    e.dusk = select(1.0 - smoothstep(0.55, 0.95, gameDay), 1.0 - smoothstep(0.08, 0.5, sun.y), hasSun) * e.day;
    e.light = select(normalize(vec3f(-sun.x, abs(sun.y) + 0.35, -sun.z)), sun, e.day > 0.02 || !hasSun);
    let dayColour = vec3f(1.0, 0.2977, 0.0546) * mix(vec3f(1.0), vec3f(1.0, 0.62, 0.42), e.dusk * 0.7) * 5.0;
    e.lightColour = mix(vec3f(0.1604, 0.2716, 0.7519) * 0.25 * 1.0, dayColour, e.day);
    e.open = smoothstep(0.55, 0.98, e.skyLevel);
    // Shade from leaves: the sky light dips a little under a tree but not under open sky.
    let guess = smoothstep(mix(0.975, 0.9, 0.35), 0.997, e.skyLevel);
    e.sunVisible = studioShadow(l, guess);
    e.leafShade = (1.0 - guess) * smoothstep(0.9, 0.99, e.skyLevel);
    let night = vec3f(0.05, 0.07, 0.14) * 1.0;
    e.skyFill = mix(night, vec3f(0.2801, 0.4647, 1.0) * 0.62, e.day) * 0.00 * mix(vec3f(1.0), toLinear(skyTint), 0.5) * mix(0.18, 1.0, e.open);
    let toEye = bloxdEyePosition() - l.position;
    e.dist = length(toEye);
    e.view = toEye / max(e.dist, 1e-3);
    e.world = worldPos(l.position);
    e.height = l.position.y + f32(bloxdRenderOffset().y);
    e.time = clockTime();
    return e;
}

// Bloxd's own shadows from blocks, players, mobs and items. bloxdShadow() also
// fades as the light sets or a face turns away; the pack does its own shading,
// so that part is taken back out, leaving only what blocks the light. Low light
// and faces turned away use the old guess from the sky light instead.
fn studioShadow(l: BloxdLightIn, guess: f32) -> f32 {
    let toLight = -bloxdShadowDirection();
    if (dot(toLight, toLight) < 1e-6) {
        return guess;
    }
    let L = normalize(toLight);
    let reach = smoothstep(0.0, 0.5, dot(l.normal, L)) * smoothstep(0.0, 0.1, L.y);
    let blocked = clamp(bloxdShadow() / max(reach, 1e-3), 0.0, 1.0);
    return mix(guess, blocked, smoothstep(0.05, 0.2, reach));
}

fn horizonOf(l: BloxdLightIn) -> vec3f {
    return toLinear(select(vec3f(0.6, 0.72, 0.9), l.fogColour, dot(l.fogColour, l.fogColour) > 1e-5));
}

// How leafy a block is: leaves by their block flags, grass tops by colour.
fn leafiness(c: vec3f, flags: BloxdFlags) -> f32 {
    return max(select(0.0, 1.0, isLeaf(flags)), foliageMask(c) * 0.6);
}

fn studioAlbedo(c: vec3f, e: Env, n: vec3f, flags: BloxdFlags) -> vec3f {
    var a = c;
let leaf = leafiness(c, flags);
a = mix(a, max(mix(vec3f(luma(a)), a, 1.25), vec3f(0.0)), leaf);
a = mix(a, vec3f(a.g * 1.25, a.g * 0.7 + a.r * 0.2, a.b * 0.6), leaf * 0.0);
if (onBlocks(127.0, flags)) {
    let k = smoothstep(10.0, 34.0, e.height);
    a = mix(a, a * hueOf(mix(vec3f(0.7012, 0.3993, 0.145), vec3f(0.4045, 0.586, 1.0), k)), 0.0);
}
    return a;
}

fn blockGroup(f: BloxdFlags) -> u32 {
    if (f.vegetation && f.dirt) {
        return 1u;
    }
    if (f.vegetation) {
        return 2u;
    }
    if (f.dirt) {
        return 4u;
    }
    if (f.sand) {
        return 8u;
    }
    if (f.rock) {
        return 16u;
    }
    if (f.emissive) {
        return 32u;
    }
    return 64u;
}

fn onBlocks(mask: f32, f: BloxdFlags) -> bool {
    return (u32(mask + 0.5) & blockGroup(f)) != 0u;
}

fn bitColour(kind: f32, pick: f32) -> vec3f {
    let i = i32(pick * 4.999);
    var leaves = array<vec3f, 5>(vec3f(0.36, 0.62, 0.16), vec3f(0.5, 0.72, 0.2), vec3f(0.72, 0.78, 0.22), vec3f(0.88, 0.62, 0.18), vec3f(0.8, 0.38, 0.14));
    var petals = array<vec3f, 5>(vec3f(1.0, 0.72, 0.84), vec3f(1.0, 0.85, 0.92), vec3f(0.98, 0.6, 0.75), vec3f(1.0, 0.95, 0.97), vec3f(0.9, 0.7, 0.95));
    var embers = array<vec3f, 5>(vec3f(1.0, 0.55, 0.15), vec3f(1.0, 0.35, 0.08), vec3f(1.0, 0.75, 0.3), vec3f(0.95, 0.25, 0.1), vec3f(1.0, 0.65, 0.2));
    if (kind > 3.5) {
        return embers[i];
    }
    if (kind > 2.5) {
        return vec3f(1.0, 0.95, 0.82);
    }
    if (kind > 1.5) {
        return vec3f(0.96, 0.98, 1.0);
    }
    if (kind > 0.5) {
        return petals[i];
    }
    return leaves[i];
}

// What a pixel shows once the floating bits in front of it are drawn over it.
fn floatingBits(c: vec3f, l: BloxdLightIn, e: Env, trees: f32) -> vec3f {
    if (1.0 > 0.5 && trees < 0.2) {
        return c;
    }
    let eye = bloxdEyePosition();
    let toSurface = l.position - eye;
    let surfaceDistance = length(toSurface);
    let d = toSurface / max(surfaceDistance, 0.001);
    let reach = min(surfaceDistance, 5.0);
    let t = e.time;
    let dots = 0.0 > 1.5;
    let size = select(0.09, select(0.05, 0.025, 0.0 > 2.5), dots) * 0.5;
    let cellSize = select(3.0, 1.6, dots);
    let fall = t * 0.75;
    var across = cross(d, vec3f(0.0, 1.0, 0.0));
    if (dot(across, across) < 0.0001) {
        across = vec3f(1.0, 0.0, 0.0);
    }
    across = normalize(across);
    let along = cross(across, d);
    let origin = vec3f(bloxdRenderOffset() % vec3i(3072));
    let stride = 5.0 / 8.0;
    for (var i = 0; i < 8; i++) {
        let s = (f32(i) + 0.5) * stride;
        if (s > reach + cellSize) {
            break;
        }
        let sliding = eye + origin + d * s + vec3f(0.0, fall, 0.0);
        let cell = vec3i(floor(sliding / cellSize));
        let h = hash3(cell + vec3i(0, 0, 7919));
        if (h > 1.0 * 0.6) {
            continue;
        }
        let h2 = hash3(cell + vec3i(11, 3, 5));
        let h3 = hash3(cell + vec3i(-7, 13, 2));
        let phase = h2 * TAU;
        let inCell = 0.25 + 0.5 * vec3f(h2, h3, hash3(cell + vec3i(4, -9, 21)));
        let sway = vec3f(sin(t * 1.3 + phase), 0.0, cos(t * 0.9 + phase * 1.7)) * 0.35 * 2.0;
        let bit = (vec3f(cell) + inCell) * cellSize - vec3f(0.0, fall, 0.0) + sway - origin;
        let offset = bit - eye;
        let depth = dot(offset, d);
        if (depth < 0.3 || depth > surfaceDistance - 0.05) {
            continue;
        }
        let off = offset - d * depth;
        var on = vec2f(dot(off, across), dot(off, along));
        let spin = t * 1.6 + phase;
        on = vec2f(cos(spin) * on.x - sin(spin) * on.y, sin(spin) * on.x + cos(spin) * on.y);
        let flip = select(max(abs(cos(t * 2.2 + phase * 2.3)), 0.25), 1.0, dots);
        let hit = select(abs(on.x) < size * flip && abs(on.y) < size, length(on) < size, dots);
        if (hit) {
            let colour = mix(bitColour(0.0, h3), vec3f(0.4902, 0.8392, 0.3529), 1.0);
            let lit = toLinear(colour) * (e.skyFill * 0.9 + e.lightColour * 0.6 * e.day + 0.05);
            return lit + toLinear(colour) * 1.0 * 2.5;
        }
    }
    return c;
}




// Fireflies: little lights that blink on leaves, grass and walls.
fn fireflyDots(world: vec3f, n: vec3f, time: f32) -> f32 {
    let uv = select(select(world.xy, world.zy, abs(n.x) > 0.5), world.xz, abs(n.y) > 0.5) * 1.5;
    let cell = vec2i(floor(uv));
    let h = hash2(cell);
    let centre = vec2f(hash2(cell + vec2i(17, 3)), hash2(cell + vec2i(5, 29))) * 0.6 + 0.2;
    let blink = pow(max(sin(phase(time, 2400.0 + floor(h * 8.0) * 300.0) + h * TAU), 0.0), 3.0);
    return smoothstep(0.1, 0.0, length(fract(uv) - centre)) * step(0.72, h) * blink;
}

// Aurora light: slow coloured bands sweeping over the land at night.
fn auroraGlow(world: vec3f, n: vec3f, time: f32) -> vec3f {
    let p = world.xz / 32.0;
    let wobble = tiledNoise(p + vec2f(0.0, 128.0) * (time / 3600.0), 128);
    let band = pow(0.5 + 0.5 * sin(world.x * 0.045 + world.z * 0.02 + wobble * 6.0 + phase(time, 90.0)), 4.0);
    let blend = tiledNoise(p * 2.0 + vec2f(128.0, 0.0) * (time / 3600.0), 256);
    return mix(vec3f(0.043, 1.0, 0.3297), vec3f(0.259, 0.1062, 1.0), blend) * band * (0.35 + 0.65 * max(n.y, 0.0));
}

// One turn of the colour wheel for every 1.0.
fn rainbow(t: f32) -> vec3f {
    return 0.5 + 0.5 * cos(TAU * (vec3f(t) + vec3f(0.0, 0.33, 0.67)));
}

fn faceUv(world: vec3f, n: vec3f) -> vec2f {
    let a = abs(n);
    return fract(select(select(world.xy, world.xz, a.y > a.z), world.zy, a.x > max(a.y, a.z)));
}

// How far a point is from its face's nearest edge: 0 on the edge, 0.5 in the middle.
fn edgeDistance(uv: vec2f) -> f32 {
    let d = min(uv, vec2f(1.0) - uv);
    return min(d.x, d.y);
}

// Where on its face a point is, in blocks (faceUv without the fract).
fn faceXY(world: vec3f, n: vec3f) -> vec2f {
    let a = abs(n);
    return select(select(world.xy, world.xz, a.y > a.z), world.zy, a.x > max(a.y, a.z));
}

// The rainbow part's band colour: the rainbow, or the maker's own 2 or 3 colours round and round.
fn bandColour(t: f32) -> vec3f {
    if (0.0 > 1.5) {
        let k = fract(t) * 3.0;
        return select(select(mix(vec3f(1.0, 0.8471, 0.3098), vec3f(1.0, 0.3725, 0.6353), k - 2.0), mix(vec3f(0.3098, 0.8471, 1.0), vec3f(1.0, 0.8471, 0.3098), k - 1.0), k < 2.0), mix(vec3f(1.0, 0.3725, 0.6353), vec3f(0.3098, 0.8471, 1.0), k), k < 1.0);
    }
    if (0.0 > 0.5) {
        return mix(vec3f(1.0, 0.3725, 0.6353), vec3f(0.3098, 0.8471, 1.0), 0.5 + 0.5 * sin(TAU * t));
    }
    return rainbow(t);
}

fn blockOf(l: BloxdLightIn) -> vec3i {
    return bloxdFragmentBlockPosition(l.position, l.normal) + bloxdRenderOffset();
}

fn candyColour(i: i32, palette: f32) -> vec3f {
    var pastel = array<vec3f, 5>(vec3f(1.0, 0.72, 0.85), vec3f(0.7, 0.88, 1.0), vec3f(0.78, 1.0, 0.8), vec3f(1.0, 0.95, 0.68), vec3f(0.86, 0.76, 1.0));
    var neon = array<vec3f, 5>(vec3f(1.0, 0.2, 0.75), vec3f(0.2, 0.9, 1.0), vec3f(0.5, 1.0, 0.25), vec3f(1.0, 0.85, 0.1), vec3f(0.65, 0.3, 1.0));
    var sunset = array<vec3f, 5>(vec3f(1.0, 0.55, 0.3), vec3f(1.0, 0.35, 0.45), vec3f(0.95, 0.75, 0.35), vec3f(0.7, 0.35, 0.7), vec3f(1.0, 0.65, 0.55));
    var ocean = array<vec3f, 5>(vec3f(0.3, 0.75, 1.0), vec3f(0.25, 0.95, 0.85), vec3f(0.45, 0.55, 1.0), vec3f(0.7, 0.95, 1.0), vec3f(0.3, 0.85, 0.6));
    if (palette > 2.5) {
        return ocean[i];
    }
    if (palette > 1.5) {
        return sunset[i];
    }
    if (palette > 0.5) {
        return neon[i];
    }
    return pastel[i];
}

// Block texture's rough bumps: the face's normal tilted a little, differently
// across each block (pixel by pixel, or smoothly), so faces catch the sun
// unevenly and look rough. Only the light sees it; the block's colour stays.
fn studioBump(n: vec3f, e: Env, l: BloxdLightIn) -> vec3f {
    var o = n;
if (onBlocks(29.0, l.flags)) {
    let bp = faceXY(e.world, n) * 16.0;
    let cellAt = vec2i(floor(bp));
    let pixelTilt = vec2f(hash2(cellAt + vec2i(n.xz * 7.0)), hash2(cellAt + vec2i(19, 3))) - 0.5;
    let smoothTilt = vec2f(tiledNoise(bp + vec2f(0.35, 0.0), 4096) - tiledNoise(bp - vec2f(0.35, 0.0), 4096), tiledNoise(bp + vec2f(0.0, 0.35), 4096) - tiledNoise(bp - vec2f(0.0, 0.35), 4096));
    let tilt = select(smoothTilt * 1.4, pixelTilt * 1.2, 1.0 > 0.5) * 0.1 * 1.6 * (1.0 - smoothstep(24.0, 64.0, e.dist));
    let a = abs(n);
    let tu = select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, 1.0), a.x > max(a.y, a.z));
    let tv = select(select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), a.y > a.z), vec3f(0.0, 1.0, 0.0), a.x > max(a.y, a.z));
    o = normalize(n - tu * tilt.x - tv * tilt.y);
}
    return o;
}

// A block's own colour (0..1, before light): rainbow bands, candy tints,
// big colour patches, a little variety from block to block, and the dream
// world's far rainbow and glitches.
fn studioColourFx(c: vec3f, l: BloxdLightIn, e: Env, n: vec3f) -> vec3f {
    var a = c;
    let h = hash3(blockOf(l));
if (onBlocks(29.0, l.flags)) {
    let fp = faceXY(e.world, n);
    let blotch = tiledFbm(fp / 4.0 + vec2f(n.x * 31.0, n.z * 17.0), 1024);
    a *= 1.0 + (blotch - 0.5) * 0.7 * 0.2;
    a = mix(a, a * hueOf(toGamma(vec3f(0.8122, 0.6941, 0.5356))), smoothstep(0.45, 0.75, blotch) * 0.0);
    a *= 1.0 + (hash3(vec3i(floor(e.world * 8.0 - n * 0.5))) - 0.5) * 0.3 * 0.06;
    let mp = (fp + vec2f(n.x * 31.0, n.z * 17.0)) * 5.0;
    let mist = tiledNoise(mp, 4096) * 0.625 + tiledNoise(mp * 2.3, 4096) * 0.375;
    a *= 1.0 + (mist - 0.5) * 0.4 * 0.5 * (1.0 - smoothstep(29.0, 48.0, e.dist));
    let y0 = luma(a);
    a *= mix(1.0, (y0 * 0.5 + 0.28) / max(y0, 0.02), 0.12 * 0.8);
}
if (onBlocks(15.0, l.flags)) {
    let melt = smoothstep(67.0, 67.0 * 2.5, e.dist) * 1.0;
    a = mix(a, rainbow(e.dist * 0.015 + e.time * 0.02) * (0.4 + luma(a)), melt);
}
    return clamp(a, vec3f(0.0), vec3f(1.0));
}

// After light (linear colour): gloss, rounded edges, material shine,
// glitter, twinkles, glowing edges, heartbeats, hologram and comic ink.
fn studioShineFx(lit: vec3f, albedo: vec3f, base: vec3f, l: BloxdLightIn, e: Env, n: vec3f, sunlit: f32) -> vec3f {
    var o = lit;
    let uv = faceUv(e.world, n);
    let edge = edgeDistance(uv);
    let h = hash3(blockOf(l));
    let near = 1.0 - smoothstep(40.0, 110.0, e.dist);
    let toSun = e.lightColour * sunlit;
if (onBlocks(2.0, l.flags)) {
    let gc = vec3i(floor(e.world * 10.0));
    let gh = hash3(gc);
    let micro = normalize(n + (vec3f(hash3(gc + vec3i(1)), hash3(gc + vec3i(2)), hash3(gc + vec3i(3))) - 0.5) * 0.9);
    let glint = pow(max(dot(reflect(-e.light, micro), e.view), 0.0), 80.0) * step(0.5, gh);
    o += toSun * mix(vec3f(1.0), toLinear(rainbow(gh * 3.0)), 0.63) * glint * 0.3 * 4.0 * near;
    let tc = vec3i(floor(e.world * 6.0 - n * 0.01));
    let th = hash3(tc + vec3i(17));
    let cell = fract(uv * 6.0) - 0.5;
    let star = (1.0 - smoothstep(0.0, 0.07, min(abs(cell.x), abs(cell.y)))) * (1.0 - smoothstep(0.1, 0.45, length(cell)));
    let blink = pow(0.5 + 0.5 * sin(e.time * 3.0 + th * TAU * 7.0), 8.0);
    o += vec3f(1.0, 0.9075, 0.548) * star * blink * step(0.93, th) * 0.05 * 3.0 * near;
}
    return o;
}

// Select the #eac765 pixels from chiseled_sandstone.png.
// Compare in both sRGB-like and linear space because atlas sampling can
// expose either representation depending on the texture path.
fn chiseledSandstoneGoldReflectMask(l: BloxdLightIn) -> f32 {
    if (l.textureId != bloxdTextureIdChiseledSandstone) {
        return 0.0;
    }

    // Use the same mip level as the rendered surface so the mask follows the
    // visible texel when the block is viewed from farther away.
    let texel = bloxdTexel(l.textureId, l.uv, l.mipLevel).rgb;
    let goldSrgb = vec3f(234.0, 199.0, 101.0) / 255.0;
    let goldLinear = toLinear(goldSrgb);
    let errorSrgb = distance(texel, goldSrgb);
    let errorLinear = distance(texel, goldLinear);
    let error = min(errorSrgb, errorLinear);

    // A deliberately wider threshold catches bilinear filtering, colour-space
    // conversion and mip blending. The texture-ID gate keeps this local to this
    // one texture; darker sandstone pixels remain outside the gold colour band.
    let tolerance = 0.095 + min(l.mipLevel, 4.0) * 0.018;
    return 1.0 - smoothstep(tolerance * 0.22, tolerance, error);
}

// Linear-light colour of a lit block, before haze and grading.
fn studioBlock(s: BloxdSurface, l: BloxdLightIn, e: Env, n: vec3f) -> vec3f {
    let base = studioColourFx(studioAlbedo(s.colour, e, n, l.flags), l, e, n);
    var albedo = toLinear(base);
    let foliage = leafiness(s.colour, l.flags);
    let shiny = isGlass(l.flags) || isIce(l.flags);
    let bn = studioBump(n, e, l);
    let k = 0.05 + 0.55 * 0.35;
    let wrap = clamp((dot(bn, e.light) + k) / (1.0 + k), 0.0, 1.0);
    var sunlit = e.sunVisible;
    let canopy = min(1.0 - e.sunVisible, e.leafShade);
    let spots = smoothstep(0.55, 0.75, tiledNoise(e.world.xz * 0.7 + vec2f(e.time * 0.25, e.time * 0.1), 4096));
    sunlit = max(sunlit, canopy * spots * 1.0);
    let direct = e.lightColour * wrap * wrap * sunlit;
    let hemi = mix(vec3f(0.3587, 0.2508, 0.1166) * 1.0 * (0.6 * e.day + 0.05), e.skyFill * 1.15, n.y * 0.5 + 0.5);
    let bounce = e.lightColour * 0.07 * e.open * e.day * (1.0 - sunlit * wrap);
    let corners = mix(1.0, 0.3 + 0.7 * smoothstep(0.7, 0.995, e.skyLevel), 0.45);
    var ambient = (hemi + bounce) * (1.0 - 1.0 * 0.75) * mix(vec3f(1.0), hueOf(vec3f(0.0, 0.0, 0.0)), 0.3) * corners;
    var light = direct + ambient + vec3f(0.012, 0.014, 0.02) * 1.0;
let behind = pow(max(dot(-e.view, e.light), 0.0), 4.0);
light += e.lightColour * foliage * (0.06 + behind * 0.6) * 0.26 * 2.0 * sunlit * e.day;
light *= 1.0 + foliage * (tiledNoise(e.world.xz * 0.45 + vec2f(e.time * 0.6, 0.0), 4096) - 0.5) * 1.0 * 0.9;
let grassTop = foliageMask(s.colour) * step(0.5, n.y) * select(0.0, 1.0, l.flags.dirt);
let gust = smoothstep(0.55, 1.0, sin(dot(e.world.xz, vec2f(0.6, 0.8)) * 0.3 - e.time * 1.6 + tiledNoise(e.world.xz * 0.08, 1024) * 4.0));
light *= 1.0 + grassTop * gust * 1.0 * 0.45;
let cell = vec3i(floor(e.world * 0.5));
let flicker = 1.0 + 0.14 * (0.18 * sin(phase(e.time, 37000.0) + hash3(cell) * TAU) + 0.1 * sin(phase(e.time, 61000.0) + hash3(cell + vec3i(3)) * TAU));
light += pow(e.torch, vec3f(mix(2.4, 0.8, 0.25))) * vec3f(1.0, 0.5054, 0.1636) * 2.4 * 1.0 * flicker;
light = max(light, vec3f(0.1011, 0.043, 0.2801) * 0.2 * 0.35 * (1.0 - e.day));
    var c = albedo * light;
    let rough = select(mix(0.7, 0.45, smoothstep(0.55, 0.85, luma(base))) + foliage * 0.2, 0.12, shiny);
    let goldReflect = chiseledSandstoneGoldReflectMask(l);

    // Give the selected gold texels a visibly polished, metallic response.
    // A wider, stronger highlight makes the selected gold pixels visibly glossy.
    let reflectiveRoughness = mix(rough, 0.14, goldReflect);
    let ordinarySpecular = select(0.12, 0.5, shiny);
    let reflectiveSpecular = mix(ordinarySpecular, 3.6, goldReflect);
    c += e.lightColour * ggx(bn, e.view, e.light, reflectiveRoughness) * sunlit * reflectiveSpecular;

    // Strong environment reflection on the selected texels only. This samples
    // the sky/skybox, not nearby geometry, and does not use the emission channel.
    if (goldReflect > 0.001) {
        let reflectedDirection = normalize(reflect(-e.view, bn));
        let reflectedSky = toLinear(bloxdSky(reflectedDirection));
        let ndotv = max(dot(bn, e.view), 0.0);
        // Gold-like metallic reflectance, increasing at grazing angles.
        let goldF0 = vec3f(0.76, 0.57, 0.20);
        let fresnel = goldF0 + (vec3f(1.0) - goldF0) * pow(1.0 - ndotv, 5.0);
        c += reflectedSky * fresnel * 2.25 * goldReflect;

        // A broader, bright sun glint makes the selected pixels catch daylight.
        let sunGlint = pow(max(dot(reflect(-e.light, bn), e.view), 0.0), 18.0);
        c += vec3f(1.0, 0.88, 0.60) * sunGlint * sunlit * e.day * 3.2 * goldReflect;
    }
let dark = 1.0 - e.day;
c += albedo * smoothstep(0.35, 0.6, chroma(s.colour)) * (1.0 - foliage) * (1.0 - e.open) * 0.5 * 1.5;
c += albedo * select(0.0, 1.0, isGlowing(l.flags)) * 0.6 * 2.5;
c += vec3f(0.6941, 1.0, 0.145) * fireflyDots(e.world, n, e.time) * 0.0 * dark * 4.0 * mix(0.4, 1.0, e.open);
c += (albedo * 1.5 + 0.02) * auroraGlow(e.world, n, e.time) * 0.0 * dark * e.open * 2.0;
    c = studioShineFx(c, albedo, base, l, e, n, sunlit);
c = floatingBits(c, l, e, max(foliage, canopy * 3.0));
    return c + toLinear(s.emission);
}
