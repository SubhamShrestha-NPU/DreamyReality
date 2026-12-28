// Made in Bloxdhub Shader Studio (bloxdhub.com/shader-studio).
#ifndef BLOXD_STRICT
// Rolling swell: every water vertex moves by the same function of x and z, so
// faces never split, and the surface only sinks, never pokes above a block.
fn bloxdLiquidVertex(vertex: BloxdVertexIn) -> BloxdVertex {
    var o = bloxdDefaultVertex(vertex);
    let world = worldPos(vertex.position);
    let height = select(0.0, 0.975 * 0.61, isWater(vertex.flags));
    o.position.y += (waves(turn2(world.xz, 1.5359) / 3.0, clockTime() * 0.5).x - 1.0) * 0.07 * height;
    let p = world;
    let w = clockTime() * 0.5;
    o.position += 0.05 * vec3f(sin(p.y * 1.3 + p.z * 0.7 + w * 2.0), sin(p.x * 0.9 + p.z * 0.4 + w * 1.7), cos(p.x * 1.1 + p.y * 0.5 + w * 2.3)) * 0.08;
    return o;
}
#endif
// How close this bit of water is to a bank: Bloxd shades the corners of a
// water face next to higher land (the shading is baked into the water's
// colour, (0.5, 0.5, 0.8) times the corner shading), so open water reads 0
// and water touching the bank 1, fading over a block. Set by the surface hook
// and read by the light hook, which run one after the other.
var<private> waterEdge: f32;

fn bloxdLiquidSurface(surface: BloxdSurfaceIn) -> BloxdSurface {
    var o = bloxdDefaultSurface(surface);
if (isLava(surface.flags)) {
    let world = worldPos(surface.position);
    let pulse = 1.0 + 1.0 * 0.35 * sin(phase(clockTime(), 2700.0) + tiledNoise(world.xz / 4.0, 1024) * TAU);
    o.emission = surface.colour * surface.colour * 3.0 * pulse;
}
if (isWater(surface.flags)) {
    waterEdge = clamp((0.9 - surface.colour.b / 0.8) / 0.35, 0.0, 1.0) * step(0.5, surface.normal.y);
    o.colour = mix(surface.colour, toGamma(vec3f(0.022, 0.1768, 0.5924)) * 1.4, 0.55) * 0.75;
#ifdef BLOXD_ALPHA
    let view = normalize(bloxdEyePosition() - surface.position);
    let facing = abs(dot(normalize(surface.normal), view));
    var clear = mix(0.9, 0.3, 1.0);
    var foamAlpha = 0.0;
#ifdef BLOXD_SCENE_DEPTH
    let behind = bloxdOpaqueBehind();
    let depth = select(64.0, behind.distance - length(bloxdEyePosition() - surface.position), behind.hit);
    clear = mix(mix(0.9, 0.12, 0.95), min(clear + 0.35, 0.97), smoothstep(0.5, 10.0 * (0.4 + 1.0), depth));
    // Edge foam is white water, not see-through: it keeps the surface solid where it lies.
    foamAlpha = (1.0 - smoothstep(0.02, 4.0 + 0.01, depth)) * min(2.0, 1.0) * 0.85 * step(0.5, surface.normal.y) * 1.0;
#endif
    foamAlpha = max(foamAlpha, waterEdge * min(2.0, 1.0) * 0.85 * 1.0);
    o.alpha = max(clamp(mix(1.0, clear, facing), 0.2, 0.98), foamAlpha);
#endif
}
    return o;
}
fn studioWater(s: BloxdSurface, l: BloxdLightIn, e: Env, geo: vec3f) -> vec3f {
    var n = geo;
    if (geo.y > 0.5) {
        let wxz = turn2(e.world.xz, 1.5359) / 3.0;
        let wave = waves(wxz, e.time * 0.5);
        let calm = 1.0 - smoothstep(20.0, 70.0, e.dist) * 0.7;
        let rp = select(e.world.xz, (floor(e.world.xz * 16.0) + 0.5) / max(16.0, 1.0), 16.0 > 0.5) / 3.0;
        let rt = e.time * 0.55;
        let a = rp * 1.75 + vec2f(37.0, 0.0) * (rt / 3600.0) * 4.0;
        let b = rp.yx * 2.75 - vec2f(0.0, 53.0) * (rt / 3600.0) * 4.0;
        let fine = vec2f(tiledNoise(a, 7168) - tiledNoise(a + vec2f(0.5, 0.0), 7168), tiledNoise(b, 11264) - tiledNoise(b + vec2f(0.0, 0.5), 11264));
        let tilt = (turn2(wave.yz, -1.5359) / 3.0 * 0.35 * 0.975 + fine * 0.9 * calm) * 1.5385 * 1.5;
        n = normalize(vec3f(-tilt.x, 1.0, -tilt.y));
    }
    let r = reflect(-e.view, n);
    let up = clamp(abs(r.y), 0.0, 1.0);
    var sky = mix(horizonOf(l), mix(vec3f(0.006, 0.01, 0.03), vec3f(0.3392, 0.5605, 1.0) * 0.6, e.day), pow(up, 0.55));
let starCell = vec2i(floor(r.xz / max(up, 0.1) * 60.0));
sky += vec3f(0.9, 0.95, 1.0) * step(0.985, hash2(starCell)) * (1.0 - e.day) * smoothstep(0.1, 0.4, up) * 1.5;
    var depth = 64.0;
#ifdef BLOXD_SCENE_DEPTH
    let behind = bloxdOpaqueBehind();
    depth = select(64.0, behind.distance - e.dist, behind.hit);
#endif
    let deep = smoothstep(0.0, 12.0, depth);
    let fresnel = schlick(dot(n, e.view), 0.02) * 0.0625;
    let tint = mix(vec3f(0.022, 0.1768, 0.5924), vec3f(0.0029, 0.0385, 0.1975), smoothstep(0.5, 8.0, depth)) * mix(0.95, 0.55, deep);
    let inside = vec3f(0.01, 0.06, 0.1) * mix(0.15, 1.0, e.day) + tint * 0.6 * (e.skyFill + e.lightColour * 0.25 * e.sunVisible);
    var c = mix(inside + toLinear(s.colour) * e.torch * vec3f(1.0, 0.5054, 0.1636) * 1.5, sky * mix(0.25, 1.0, e.open), fresnel);
c += e.lightColour * ggx(n, e.view, e.light, 0.107) * e.sunVisible * 1.6 * 3.0;
let crest = waves(turn2(e.world.xz, 1.5359) / 3.0, e.time * 0.5).x;
let froth = tiledNoise(e.world.xz * 3.0 + vec2f(0.0, 96.0) * (e.time / 3600.0), 12288);
let edge = max(1.0 - smoothstep(0.02, 4.0 + 0.01, depth), smoothstep(0.0, 0.6, waterEdge) * min(4.0, 1.0)) * step(0.5, geo.y);
let breakup = mix(1.0, smoothstep(0.45, 0.7, froth), 1.0);
let rolling = 1.0 - 1.0 + 1.0 * smoothstep(0.55, 0.95, 0.5 + 0.5 * sin(depth / max(4.0, 0.1) * 9.0 - e.time * 2.2));
let edgeFoam = edge * breakup * rolling * 2.0;
let crestFoam = smoothstep(0.62, 0.8, crest) * 0.975 * smoothstep(0.45, 0.7, froth) * step(0.5, geo.y) * 1.0;
c = mix(c, vec3f(0.8913, 0.9406, 1.0) * (e.skyFill * 1.3 + e.lightColour * (0.25 + 0.5 * e.sunVisible)), clamp(max(edgeFoam, crestFoam) * 0.96, 0.0, 0.95));
    if (geo.y > 0.5) {
        let cp = e.world.xz * 1.3;
        let ripple = tiledNoise(cp + vec2f(e.time * 0.3, 0.0), 4096) - tiledNoise(cp * 1.7 - vec2f(0.0, e.time * 0.25), 4096);
        c += e.lightColour * pow(1.0 - min(abs(ripple) * 2.0, 1.0), 6.0) * 0.0 * 0.35 * e.sunVisible * (1.0 - deep * 0.6);
        c += toLinear(rainbow(dot(n, e.view) * 3.0 + e.world.x * 0.02 + e.time * 0.02)) * fresnel * 1.0 * 0.8;
        c += vec3f(0.586, 0.924, 1.0) * (1.0 - smoothstep(0.0, 0.8, depth)) * 0.1 * 1.2;
        let rc = vec2i(floor(e.world.xz / 4.0));
        let rh = hash2(rc);
        let age = fract(e.time / 5.0 + rh);
        let centre = (vec2f(rc) + vec2f(hash2(rc + vec2i(7)), hash2(rc + vec2i(13)))) * 4.0;
        let ring = (1.0 - smoothstep(0.0, 0.12, abs(length(e.world.xz - centre) - age * 2.5 * 4.0))) * (1.0 - age) * step(0.55, rh);
        c += (e.skyFill + e.lightColour * 0.3) * ring * 0.21 * 0.8;
        let dc = vec2i(floor(e.world.xz));
        let dh = hash2(dc + vec2i(5, 9));
        let drop = fract(e.time / 1.3 + dh);
        let dcentre = vec2f(dc) + 0.2 + 0.6 * vec2f(hash2(dc + vec2i(3)), hash2(dc + vec2i(11)));
        let splash = (1.0 - smoothstep(0.0, 0.06, abs(length(e.world.xz - dcentre) - drop * 0.6))) * (1.0 - drop) * step(1.0 - 0.07 * 0.7, dh);
        c += (e.skyFill * 1.2 + e.lightColour * 0.3) * splash * 0.9;
        c += vec3f(0.043, 0.7519, 1.0) * 0.0 * 1.5;
        if (0.0 > 0.5) {
            let y = max(luma(c), 1e-4);
            c *= (floor(y * 0.0 * 2.0) + 0.5) / (0.0 * 2.0) / y;
            let crest = waves(turn2(e.world.xz, 1.5359) / 3.0, e.time * 0.5).x;
            c = mix(c, e.skyFill + e.lightColour * 0.6, (1.0 - smoothstep(0.03, 0.08, abs(crest - 0.45))) * 0.7);
        }
    }
    return c;
}

fn bloxdLiquidLight(surface: BloxdSurface, light: BloxdLightIn) -> BloxdLight {
    var o = bloxdDefaultLight(surface, light);
    let s = surface;
    let l = light;
    let e = studioEnv(l);
    let geo = unitOr(l.normal, vec3f(0.0, 1.0, 0.0));
    var c: vec3f;
    if (isLava(l.flags)) {
        c = toLinear(s.colour) * (0.55 + e.skyFill * 0.3) + toLinear(s.emission) * 2.4;
    } else if (isWater(l.flags)) {
        c = studioWater(s, l, e, geo);
    } else {
        c = studioBlock(s, l, e, geo);
    }
c = floatingBits(c, l, e, 0.0);
    o.colour = studioGrade(studioAir(c, l, e), l, e);
    return o;
}
