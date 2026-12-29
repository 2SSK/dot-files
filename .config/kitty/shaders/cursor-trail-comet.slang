// From github.com/noomz/kitty-shaders (shaders/cursor-trail-comet.slang, 2026-10-18), unchanged:
// GPLv3, as its header says; used by the desktop theme's kitty-cursor.pipeline.
#language slang 2026
// Copyright (C) 2026 kitty-shaders contributors
// Distributed under terms of the GPLv3 license.
//
// Name: cursor-trail-comet
// Look: A thin tapered tail behind the cursor that fades fast, in the cursor color or the text color where the cursor color would be hard to see.
// Requires: cursor_trail 1
// Option: TAIL_LENGTH (float, default 0.4): tail length as a fraction of the jump
// Option: FADE_MS (int, default 150): how fast the tail fades, at most 200
// Source: Inspired by sahaj-b cursor_tail (MIT)

import kitty_custom_shader_types;

static const float TAIL_LENGTH = 0.4;
static const int FADE_MS = 150;

static float
luminance(float3 c) {
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}

static float2
edge_center(float4 edge, float2 pixelDims) {
    return float2((edge.x + edge.y) * 0.5 * pixelDims.x,
                  (edge.z + edge.w) * 0.5 * pixelDims.y);
}

static float
edge_height(float4 edge, float2 pixelDims) {
    return max((edge.z - edge.w) * pixelDims.y, 1.0);
}

static float
tapered_capsule(float2 p, float2 a, float2 b, float ra, float rb) {
    float2 pa = p - a;
    float2 ba = b - a;
    float h = saturate(dot(pa, ba) / max(dot(ba, ba), 1e-6));
    return length(pa - ba * h) - lerp(ra, rb, h);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (d.cursor_color.a <= 0.0) return color;
    if (d.cursor_trail_history_age[0].x < 0.0) return color;

    float fade = 1.0 - saturate(d.cursor_trail_history_age[0].x * 1000.0 / clamp(float(FADE_MS), 1.0, 200.0));
    if (fade <= 0.0) return color;

    float2 pixelDims = max(float2(d.viewport_size_pixels) * t.viewport.zw, float2(1.0));
    float2 px = t.pos * pixelDims;

    float4 fromEdge = d.cursor_trail_history_from[0];
    float4 toEdge = d.cursor_trail_history_to[0];
    float2 fromC = edge_center(fromEdge, pixelDims);
    float2 toC = edge_center(toEdge, pixelDims);
    float2 delta = toC - fromC;
    float jump = length(delta);
    float tailLen = saturate(TAIL_LENGTH) * jump;
    if (tailLen < 1.0) return color;

    float2 dir = delta / jump;
    float2 head = toC;
    float2 tip = toC - dir * tailLen;
    float cellH = edge_height(toEdge, pixelDims);
    float headR = cellH * 0.22;
    float tipR = max(1.0, cellH * 0.05);

    float sdf = tapered_capsule(px, tip, head, tipR, headR);
    float cover = 1.0 - smoothstep(0.0, 1.5, sdf);
    if (cover <= 0.0) return color;

    float2 ba = head - tip;
    float along = saturate(dot(px - tip, ba) / max(dot(ba, ba), 1e-6));
    float alpha = cover * fade * lerp(0.35, 1.0, along) * d.cursor_color.a;

    float insideCursor =
        step(toEdge.x, t.pos.x) * step(t.pos.x, toEdge.y) *
        step(toEdge.w, t.pos.y) * step(t.pos.y, toEdge.z);
    alpha *= 1.0 - insideCursor;

    float contrast = (max(luminance(d.cursor_color.rgb), luminance(d.background.rgb)) + 0.05)
                   / (min(luminance(d.cursor_color.rgb), luminance(d.background.rgb)) + 0.05);
    float3 tail = lerp(d.foreground.rgb, d.cursor_color.rgb, smoothstep(2.0, 3.0, contrast));
    return float4(lerp(color.rgb, tail, alpha), color.a);
}
