#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float uProgress;     // 0.0 -> 1.0 over the full slide+disintegrate animation
    float uCardW;        // original card width in px
    float uCardH;        // original card height in px
    float uTotalW;       // shader quad width in px (card + slide/dust runoff)
    float uTotalH;       // shader quad height in px (card + vertical dust margin)
    float uPadLeft;      // left padding in px
    float uPadTop;       // top padding in px
    float uSeed;         // per-card random seed
    // Clip bounds in dissolve-item local pixels (visible viewport + pill edges).
    float uClipL;
    float uClipT;
    float uClipR;
    float uClipB;
    vec4 uAccent;        // theme accent for subtle disintegration edge tint
};

layout(binding = 1) uniform sampler2D uSource;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Returns the normalized time [0..1] at which a card pixel starts disintegrating
float detachTime(vec2 cardPx) {
    float nx = clamp(cardPx.x / max(1.0, uCardW), 0.0, 1.0);
    float ny = clamp(cardPx.y / max(1.0, uCardH), 0.0, 1.0);
    vec2 cell = floor(cardPx / 2.2);
    float fineNoise = hash21(cell + uSeed * 13.7);
    float coarseNoise = hash21(floor(cardPx / 18.0) + uSeed * 5.3);
    // Ragged organic sand-like front sweeping left-to-right across the card
    return nx * 0.48 + (fineNoise - 0.5) * 0.20 + (coarseNoise - 0.5) * 0.14 + abs(ny - 0.5) * 0.04;
}

vec4 sampleCardPx(vec2 cardPx) {
    if (cardPx.x < 0.0 || cardPx.x > uCardW || cardPx.y < 0.0 || cardPx.y > uCardH) {
        return vec4(0.0);
    }
    vec2 uv = cardPx / max(vec2(1.0), vec2(uCardW, uCardH));
    return texture(uSource, uv);
}

void main() {
    vec2 fragPx = qt_TexCoord0 * vec2(uTotalW, uTotalH);
    vec2 relPx = fragPx - vec2(uPadLeft, uPadTop);

    // Hard discard outside the visible card viewport / pill bounds.
    if (fragPx.x <= uClipL || fragPx.x >= uClipR || fragPx.y <= uClipT || fragPx.y >= uClipB) {
        fragColor = vec4(0.0);
        return;
    }

    // Soft fade near the clip bounds so dust and the sliding body dissolve into
    // the viewport edges instead of being cut off abruptly.
    float bodyEdge = smoothstep(uClipL, uClipL + 10.0, fragPx.x) * (1.0 - smoothstep(uClipR - 10.0, uClipR, fragPx.x))
                   * smoothstep(uClipT, uClipT + 10.0, fragPx.y) * (1.0 - smoothstep(uClipB - 10.0, uClipB, fragPx.y));
    float dustEdge = smoothstep(uClipL, uClipL + 20.0, fragPx.x) * (1.0 - smoothstep(uClipR - 20.0, uClipR, fragPx.x))
                   * smoothstep(uClipT, uClipT + 20.0, fragPx.y) * (1.0 - smoothstep(uClipB - 20.0, uClipB, fragPx.y));

    // Smooth rightward slide of the intact card body as it peels apart
    float easeP = 1.0 - pow(1.0 - clamp(uProgress, 0.0, 1.0), 2.4);
    float bodySlideX = easeP * uCardW * 0.22;
    vec2 bodyCardPx = relPx - vec2(bodySlideX, 0.0);

    vec4 accum = vec4(0.0);

    // 1. Intact sliding portion of the card (before each pixel's detach time)
    if (bodyCardPx.x >= 0.0 && bodyCardPx.x <= uCardW && bodyCardPx.y >= 0.0 && bodyCardPx.y <= uCardH) {
        float dt = detachTime(bodyCardPx);
        if (uProgress < dt) {
            vec4 c = sampleCardPx(bodyCardPx);
            // Slight luminous edge highlight right before a micro-dot detaches
            float edge = smoothstep(0.055, 0.0, dt - uProgress);
            c.rgb = mix(c.rgb, max(c.rgb, uAccent.rgb * c.a), edge * 0.35);
            accum = c * bodyEdge;
        }
    }

    // 2. High-density micro-dot dust stream (10 velocity cohorts over a 2px cell grid => thousands of crisp dots)
    const float cellSize = 2.2;
    const float numLayers = 10.0;
    vec4 dust = vec4(0.0);

    for (int i = 0; i < 10; i++) {
        float fi = float(i);
        // Layer-specific drift speed (px over full animation) & gentle vertical breeze
        float speedX = mix(42.0, 210.0, fract(fi * 0.37 + uSeed * 0.19));
        float waveY = sin(fi * 2.13 + uSeed * 4.0) * mix(6.0, 26.0, fract(fi * 0.61));
        float lagScale = mix(0.55, 1.25, fract(fi * 0.73 + 0.13));

        // Estimate age of particles from this layer at this screen position
        // Solve approximately using fixed-point iteration for ultra-clean curved sweep
        float pEst = clamp(uProgress, 0.0, 1.0);
        vec2 originPx = relPx - vec2(bodySlideX, 0.0);

        for (int it = 0; it < 2; it++) {
            float dtEst = clamp(detachTime(clamp(originPx, vec2(0.0), vec2(uCardW, uCardH))), 0.0, 0.85);
            float age = max(0.0, pEst - dtEst);
            float easeAge = age / max(0.001, 1.0 - dtEst);
            float slideAtDetach = (1.0 - pow(1.0 - dtEst, 2.4)) * uCardW * 0.22;
            vec2 disp = vec2(
                speedX * pow(easeAge, 0.82) * lagScale,
                waveY * sin(easeAge * 3.14159 * 0.85) + (fract(fi * 0.43) - 0.5) * 30.0 * easeAge
            );
            originPx = relPx - vec2(slideAtDetach, 0.0) - disp;
        }

        if (originPx.x < 0.0 || originPx.x > uCardW || originPx.y < 0.0 || originPx.y > uCardH) {
            continue;
        }

        vec2 cell = floor(originPx / cellSize);
        float layerId = floor(hash21(cell + vec2(3.7, 9.1) + uSeed * 11.3) * numLayers);
        if (abs(layerId - fi) > 0.1) {
            continue;
        }

        float dt = detachTime(originPx);
        float age = uProgress - dt;
        if (age <= 0.0) {
            continue;
        }

        float life = mix(0.28, 0.52, hash21(cell + vec2(17.3, 4.1)));
        float lifeNorm = age / life;
        if (lifeNorm >= 1.0) {
            continue;
        }

        // Crisp circular micro-dot inside its 2.2px cell, shrinking as it drifts away
        vec2 inCell = fract(originPx / cellSize) - 0.5;
        float r0 = mix(0.32, 0.56, hash21(cell + vec2(2.3, 5.7)));
        float radius = r0 * (1.0 - lifeNorm * 0.72);
        float dist = length(inCell);
        float dotMask = smoothstep(radius + 0.12, max(0.0, radius - 0.10), dist);
        if (dotMask <= 0.005) {
            continue;
        }

        // Keep density richer right along the peeling seam, slightly thinner far out
        vec4 src = sampleCardPx(originPx);
        float fade = pow(1.0 - lifeNorm, 1.35) * (1.0 - smoothstep(0.72, 1.0, uProgress)) * dustEdge;
        float alpha = src.a * dotMask * fade;
        if (alpha <= 0.004) {
            continue;
        }

        // Slightly brighten detached text/accent dots so the card turns into crisp glowing dust
        float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
        vec3 dustRgb = mix(src.rgb * 1.25, uAccent.rgb * src.a, step(0.84, hash21(cell + 1.9)) * 0.55);
        dustRgb = mix(dustRgb, vec3(src.a), smoothstep(0.45, 0.9, luma) * 0.35);

        // Premultiplied-alpha front-to-back blend across cohorts
        float w = alpha * (1.0 - dust.a);
        dust.rgb += dustRgb * w / max(0.001, src.a);
        dust.a += w;
    }

    // Composite dust over the intact sliding body (premultiplied alpha)
    vec3 outRgb = dust.rgb + accum.rgb * (1.0 - dust.a);
    float outA = dust.a + accum.a * (1.0 - dust.a);
    fragColor = vec4(outRgb, outA) * qt_Opacity;
}
