// Made in Bloxdhub Shader Studio (bloxdhub.com/shader-studio).
#ifndef BLOXD_STRICT
// Wind: leaves rustle and plants sway. Every vertex moves by the same function
// of its world position, so neighbouring leaves never split apart.
fn bloxdTerrainVertex(vertex: BloxdVertexIn) -> BloxdVertex {
    var o = bloxdDefaultVertex(vertex);
    let leaf = isLeaf(vertex.flags);
    let plant = isPlant(vertex.flags);
    let p = worldPos(vertex.position);
    let w = clockTime() * 0.5;
    o.position += select(vec3f(0.0), 0.05 * vec3f(sin(p.y * 1.3 + p.z * 0.7 + w * 2.0), sin(p.x * 0.9 + p.z * 0.4 + w * 1.7), cos(p.x * 1.1 + p.y * 0.5 + w * 2.3)) * 0.08, onBlocks(127.0, vertex.flags));
    if (!leaf && !plant) {
        return o;
    }
    let t = clockTime() * 3.0;
    let gust = 0.65 + 0.35 * sin(t * 0.37 + p.x * 0.05 + p.z * 0.03);
    let sway = vec2f(sin(t * 1.9 + p.x * 0.7 + p.y * 1.3 + p.z * 0.4), cos(t * 1.4 + p.z * 0.6 + p.y * 1.1 - p.x * 0.3));
    let amount = select(0.05, 0.1, plant) * 1.0 * gust * 1.0;

    o.position += vec3f(sway.x, sway.x * sway.y * 0.3, sway.y) * amount;
    return o;
}
#endif

// Every block: light, then the air in front of it, then the colour grade.
fn bloxdTerrainLight(surface: BloxdSurface, light: BloxdLightIn) -> BloxdLight {
    var o = bloxdDefaultLight(surface, light);
    let e = studioEnv(light);
    let n = unitOr(light.normal, vec3f(0.0, 1.0, 0.0));
    o.colour = studioGrade(studioAir(studioBlock(surface, light, e, n), light, e), light, e);
    return o;
}

// Plants and other models: Bloxd's own light, then the same air and colour as
// blocks, so haze and fog reach them too.
fn bloxdModelLight(surface: BloxdSurface, light: BloxdLightIn) -> BloxdLight {
    var o = bloxdDefaultLight(surface, light);
    let e = studioEnv(light);
    o.colour = studioGrade(studioAir(toLinear(bloxdLitColour(surface, light) + surface.emission), light, e), light, e);
    return o;
}
