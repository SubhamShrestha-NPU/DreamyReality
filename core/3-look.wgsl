// Made in Bloxdhub Shader Studio (bloxdhub.com/shader-studio).
fn studioShafts(e: Env) -> f32 {
    let nudge = hash3(vec3i(floor(e.world * 3.0)));
    var lit = 0.0;
    for (var i = 0; i < 8; i++) {
        lit += bloxdAirShadow((f32(i) + nudge) / 8.0);
    }
    return lit / 8.0;
}
fn studioAir(c: vec3f, l: BloxdLightIn, e: Env) -> vec3f {
    var o = c;
let toward = pow(max(dot(-e.view, e.light), 0.0), 6.0) * e.day;
let facing = pow(max(dot(-e.view, e.light), 0.0), 4.0) * e.day;
let haze = (1.0 - exp(-max(e.dist - 20.0, 0.0) * 0.0075 * 0.1667)) * mix(0.35, 1.0, e.open);
let tint = mix(horizonOf(l), vec3f(0.5605, 0.6941, 1.0) * mix(0.08, 1.0, e.day), 0.5);
o = mix(o, tint + e.lightColour * toward * 0.45 * 0.0, haze) + e.lightColour * toward * 0.06 * 0.0 * (1.0 - haze);
let shaft = studioShafts(e) * (1.0 - exp(-e.dist * 0.02)) * facing;
o += e.lightColour * shaft * 1.0 * 0.3;
let valley = smoothstep(0.0, 24.0, bloxdEyePosition().y - l.position.y);
o = mix(o, tint, valley * (1.0 - exp(-e.dist * 0.025)) * 0.25 * 0.75);
let below = 1.0 - smoothstep(13.0 - 4.0, 13.0 + 4.0, e.height);
let lowFog = 0.25 * below * (1.0 - exp(-e.dist * 0.04)) * 0.9;
o = mix(o, vec3f(0.7742, 0.8434, 0.9406) * mix(0.06, 1.0, e.day) * (0.6 + 0.4 * e.open), lowFog);
    return o;
}

fn hueTurn(c: vec3f, angle: f32) -> vec3f {
    let k = vec3f(0.57735);
    let cosA = cos(angle);
    return c * cosA + cross(k, c) * sin(angle) + k * dot(k, c) * (1.0 - cosA);
}

fn studioGrade(c: vec3f, l: BloxdLightIn, e: Env) -> vec3f {
    let x = max(c * vec3f(1.0098, 0.9987, 0.9843) * 1.454 * mix(1.3, 1.0, e.day), vec3f(0.0));
    let g0 = toGamma(filmic(x * 2.0) / filmic(vec3f(5.0)));
    var g = clamp(g0, vec3f(0.0), vec3f(1.0));
    g = clamp(hueTurn(g, 0.0), vec3f(0.0), vec3f(1.0));
    let sat = 0.7 + 0.462 * (1.0 - smoothstep(0.1, 0.45, chroma(g)));
    g = max(mix(vec3f(luma(g)), g, sat), vec3f(0.0));
    let s = g * g * (3.0 - 2.0 * g);
    g = clamp(mix(g, s, 1.12 - 1.0 + 0.0), vec3f(0.0), vec3f(1.0));
    g = pow(max(g * (1.0 + 0.0) + -0.2 * (1.0 - g), vec3f(0.0)), vec3f(1.0 / (1.0 + -0.1)));
    let y = luma(g);
    g = mix(g, g * hueOf(vec3f(0.0189, 0.0658, 0.259)), (1.0 - y) * (1.0 - y) * 0.18);
    g = mix(g, g * hueOf(vec3f(1.0, 0.632, 0.2801)), y * y * 0.18);
    let bright = smoothstep(0.55, 1.0, y);
    g += vec3f(1.0, 0.632, 0.2801) * bright * bright * 0.12 * 0.35;
    g = mix(g, g * 0.86 + vec3f(0.09, 0.085, 0.08), 0.0);
    g = mix(g, g * hueOf(toGamma(vec3f(1.0, 0.4423, 0.1636))), e.dusk * 0.3 * 0.6);
    return mix(l.fogColour, clamp(g, vec3f(0.0), vec3f(1.0)), clamp(1.0 - l.fogAlpha, 0.0, 1.0));
}
