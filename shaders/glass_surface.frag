#version 440

// Modern Apple-style micro-glass surface for chips, buttons, rows, inputs,
// and grabbed slider/toggle lenses inside the Liquid Glass pill.
// Clean translucent body, delicate internal edge catch, razor-thin 1px
// specular rim with opposite echo bounce. No cloudy Vista bevels.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float uW;
    float uH;
    float uRadius;
    float uTintR;
    float uTintG;
    float uTintB;
    float uTintA;
    float uSheen;
    float uRim;
    float uHover;
    float uDepth;
    float uChroma;
};

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float rimLineProfile(float edgeDist, float lineW) {
    return exp(-pow(max(edgeDist - lineW * 0.4, 0.0) / max(lineW * 0.72, 0.3), 2.0));
}

void main() {
    vec2 size = max(vec2(uW, uH), vec2(1.0));
    vec2 px = qt_TexCoord0 * size;
    vec2 c = px - size * 0.5;

    float rr = clamp(uRadius, 0.0, min(size.x, size.y) * 0.5);
    vec2 halfBox = max(size * 0.5 - vec2(0.5), vec2(0.0));
    float sdfR = max(rr - 0.5, 0.0);

    float d = sdRoundRect(c, halfBox, sdfR);
    float mask = smoothstep(0.75, -0.75, d);
    if (mask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float eps = 0.75;
    vec2 grad = vec2(
        sdRoundRect(c + vec2(eps, 0.0), halfBox, sdfR) - sdRoundRect(c - vec2(eps, 0.0), halfBox, sdfR),
        sdRoundRect(c + vec2(0.0, eps), halfBox, sdfR) - sdRoundRect(c - vec2(0.0, eps), halfBox, sdfR)
    );
    vec2 n = normalize(grad + vec2(1e-5));
    float edge = max(-d, 0.0);

    vec2 uv = clamp(px / size, 0.0, 1.0);
    float ny = uv.y;

    // Subtle overhead-left studio light with quiet lower-right echo bounce.
    vec2 lightDir = normalize(vec2(-0.36, -0.93));
    float facing = dot(n, lightDir);
    float litMain = clamp(facing, 0.0, 1.0);
    float litEcho = clamp(-facing, 0.0, 1.0);

    // Clean translucent glass core with tiny vertical breathing.
    vec3 tint = vec3(uTintR, uTintG, uTintB);
    vec3 bodyCol = tint * mix(0.96, 1.06, 1.0 - ny);
    float bodyA = clamp(uTintA + 0.025 * uHover, 0.0, 1.0);

    // Subtle curvature shadow near the lower rim for real lens thickness.
    float innerEdge = 1.0 - smoothstep(0.0, max(2.2, min(size.x, size.y) * 0.22), edge);
    bodyCol *= 1.0 - innerEdge * 0.06 * uDepth * (0.3 + 0.7 * litEcho);

    // Very restrained top inner sheen (no broad white Vista smudge).
    float topSheen = exp(-edge / 2.8) * pow(litMain, 2.0) * 0.09 * uSheen;
    float hoverLift = uHover * 0.035;

    // Razor-thin 1px specular rim with subtle echo opposite.
    float line = rimLineProfile(edge, 1.02);
    float shine = (0.08 + 0.76 * pow(litMain, 2.1) + 0.30 * pow(litEcho, 2.5));
    float rimA = clamp(line * shine * 0.56 * uRim, 0.0, 0.78);

    // Optional whisper of spectral edge dispersion (only for grabbed glass lenses).
    float chroma = clamp(uChroma, 0.0, 0.6);
    vec3 specCol = mix(
        vec3(0.95, 0.97, 1.0),
        mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.85, 0.90), smoothstep(-0.4, 0.6, n.x)),
        chroma * 0.45 * pow(litMain + litEcho * 0.6, 1.4)
    );

    // Premultiplied source-over composition.
    vec3 premul = bodyCol * bodyA;
    float alpha = bodyA;

    float liftA = clamp(topSheen + hoverLift, 0.0, 0.24);
    premul = premul * (1.0 - liftA) + vec3(1.0) * liftA;
    alpha = alpha * (1.0 - liftA) + liftA;

    premul = premul * (1.0 - rimA) + specCol * rimA;
    alpha = alpha * (1.0 - rimA) + rimA;

    fragColor = vec4(premul, alpha) * qt_Opacity * mask;
}
