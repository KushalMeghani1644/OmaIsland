#version 440

// Modern Apple-style Liquid Glass shader, modeled on the optics of
// liquidglass.onemorethink.dev (bilalgursen/liquid-glass):
//   - Curved-lens bezel refraction pulling real screen pixels inward
//   - Wavelength chromatic dispersion along the refraction vector (real prism
//     color fringing of the background, never a fake painted rainbow ring)
//   - Crisp refractive edges with a subtly frosted, high-vibrancy center
//   - Adaptive dark-glass tone curve so white ink stays legible over any page
//   - Razor-thin cursor-reactive specular rim + echo bounce + press glow
//   - Zero Vista Aero glossy blobs, zero murky grey vignette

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
    float uForeground;
    float uSheen;
    float uChroma;
    float uRectX;
    float uRectY;
    float uRectW;
    float uRectH;
    float uHasBackdrop;
    float uPointerX;
    float uPointerY;
    float uPointerActive;
    float uGlowX;
    float uGlowY;
    float uGlowAmount;
    float uFlex;
    float uExpanded;
};

layout(binding = 1) uniform sampler2D uBackdrop;

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

// Slight superellipse blending softens the circle-to-straight transition the
// way Apple continuous capsule/card corners do.
float sdGlassShape(vec2 p, vec2 b, float r) {
    float rr = min(r, min(b.x, b.y));
    float dCircle = sdRoundRect(p, b, rr);
    vec2 q = max(abs(p) - b + vec2(rr), 0.0);
    float dSuper = pow(pow(q.x, 2.35) + pow(q.y, 2.35), 1.0 / 2.35) - rr;
    vec2 s = abs(p) - b + vec2(rr);
    float inside = min(max(s.x, s.y), 0.0);
    float dBlend = inside + max(0.0, dSuper + rr) - rr;
    return mix(dCircle, dBlend, 0.45);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float lumaOf(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Sample the live desktop backdrop using pill-local logical pixels.
vec3 sampleBackdrop(vec2 localPx, vec2 size, float lod) {
    vec2 uv = vec2(uRectX, uRectY) + (localPx / size) * vec2(uRectW, uRectH);
    uv = clamp(uv, vec2(0.0015), vec2(0.9985));
    return textureLod(uBackdrop, uv, lod).rgb;
}

// Soft 12-tap Vogel-disk frost in pixel space: gentle, clean optical
// diffusion in the center while keeping the refractive rim crystal clear.
vec3 frostBackdrop(vec2 localPx, vec2 size, float sigmaPx) {
    float lod = max(log2(max(sigmaPx * 0.78, 1.0)) - 0.48, 0.0);
    vec3 sum = vec3(0.0);
    float total = 0.0;
    for (int i = 0; i < 12; i++) {
        float f = float(i) + 0.5;
        float r = sqrt(f / 12.0) * 1.65 * sigmaPx;
        float a = f * 2.39996323;
        float w = exp(-0.5 * (r * r) / max(sigmaPx * sigmaPx, 1e-3));
        sum += sampleBackdrop(localPx + r * vec2(cos(a), sin(a)), size, lod) * w;
        total += w;
    }
    return sum / max(total, 1e-4);
}

// Thin anti-aliased line lying inside the edge at distance d (0 at rim, >0 inside).
float rimLineProfile(float edgeDist, float lineW) {
    return exp(-pow(max(edgeDist - lineW * 0.42, 0.0) / max(lineW * 0.78, 0.35), 2.0));
}

void main() {
    vec2 size = max(vec2(uW, uH), vec2(1.0));
    vec2 px = qt_TexCoord0 * size;
    vec2 c = px - size * 0.5;

    float rr = clamp(uRadius, 0.0, min(size.x, size.y) * 0.5);
    vec2 halfBox = max(size * 0.5 - vec2(0.5), vec2(0.0));
    float sdfR = max(rr - 0.5, 0.0);

    float d = sdGlassShape(c, halfBox, sdfR);
    float mask = smoothstep(0.8, -0.8, d);
    if (mask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float eps = 0.75;
    vec2 grad = vec2(
        sdGlassShape(c + vec2(eps, 0.0), halfBox, sdfR) - sdGlassShape(c - vec2(eps, 0.0), halfBox, sdfR),
        sdGlassShape(c + vec2(0.0, eps), halfBox, sdfR) - sdGlassShape(c - vec2(0.0, eps), halfBox, sdfR)
    );
    vec2 n = normalize(grad + vec2(1e-5));
    float edge = max(-d, 0.0);
    vec2 uv = clamp(px / size, 0.0, 1.0);

    // Light vector: subtle top overhead default, gently leaning toward the
    // pointer when hovering or sliding across the glass (matches HYBRID light).
    vec2 defaultLight = normalize(vec2(-0.34, -0.94));
    vec2 ptrVec = vec2(uPointerX, uPointerY) * size - px;
    float ptrLen = length(ptrVec);
    vec2 ptrDir = ptrLen > 1.0 ? ptrVec / ptrLen : defaultLight;
    float aim = clamp(uPointerActive, 0.0, 1.0);
    vec2 lightDir = normalize(mix(defaultLight, ptrDir, aim * 0.62) + vec2(1e-4, 0.0));
    float facing = dot(n, lightDir);
    float litMain = clamp(facing, 0.0, 1.0);
    float litEcho = clamp(-facing, 0.0, 1.0);

    // Subtle pointer specular pocket along the rim nearest the cursor.
    float ptrNear = exp(-pow(ptrLen / max(min(size.x, size.y) * 0.95, 42.0), 2.0)) * aim;

    // Interactive press glow (engine.ts GLOW): luminance-preserving lift.
    vec2 gd = (px - vec2(uGlowX, uGlowY) * size) / max(min(size.x, size.y) * 0.9, 32.0);
    float glowHere = clamp(uGlowAmount, 0.0, 2.0) * exp(-dot(gd, gd) * 1.4);

    if (uForeground > 0.5) {
        // =====================================================================
        // Pass 2 (above content): razor-thin Apple specular rim, subtle echo
        // bounce, delicate outer hairline, and interactive press glow.
        // NO oval glossy blobs, NO thick milky bevels, NO rainbow ring.
        // =====================================================================
        float sheen = clamp(uSheen, 0.0, 1.5);

        // Tight 1.1px crystal edge line following the curved meniscus.
        float fineRim = rimLineProfile(edge, 1.12);
        // Very subtle secondary inner catch-light hugging only 3px inside.
        float innerCatch = exp(-edge / 3.2) * (1.0 - smoothstep(0.0, 9.0, edge));

        // Directional Apple curve: bright along the lit arc, quieter flanks,
        // soft echo on the opposite edge for real thickness.
        float shineMain = pow(litMain, 2.35);
        float shineEcho = pow(litEcho, 2.8) * 0.42;
        float topBias = clamp(-n.y, 0.0, 1.0);
        float flank = 1.0 - abs(n.y);

        // Subtle rim sparkle boosted right where the cursor approaches the edge.
        float rimPower = (0.10 + 0.72 * shineMain + 0.24 * shineEcho + 0.26 * ptrNear * (0.4 + 0.6 * litMain) + 0.08 * topBias);
        float rimA = fineRim * rimPower * 0.62 * sheen;

        // Ultra-subtle inner glass edge sheen (never cloudy).
        float innerA = innerCatch * (0.015 + 0.045 * shineMain + 0.025 * ptrNear + 0.018 * topBias) * sheen;

        // Whisper-thin dark micro-hairline at the outermost pixel gives crisp
        // edge definition against light websites and bright video frames.
        float outerLine = smoothstep(1.2, 0.15, edge) * (0.10 + 0.12 * flank);

        // Slight cool-white tint on the specular edge, warm neutral echo.
        vec3 specCol = mix(vec3(0.95, 0.97, 1.0), vec3(1.0), 0.55 + 0.45 * shineMain);

        // Faint dispersion glint only on the sharpest lit arc.
        float chroma = clamp(uChroma, 0.0, 0.6);
        float dispBias = smoothstep(0.35, 0.95, litMain + litEcho * 0.6) * fineRim * chroma * 0.14;
        vec3 dispCol = mix(vec3(0.72, 0.86, 1.0), vec3(1.0, 0.82, 0.88), smoothstep(-0.3, 0.6, n.x));

        // Add subtle press flash along the whole interior edge.
        float glowA = glowHere * 0.11;

        vec3 rgb = specCol * rimA + vec3(1.0) * innerA + dispCol * dispBias + vec3(1.0) * glowA;
        float alpha = clamp(rimA + innerA + dispBias + glowA, 0.0, 0.86);

        // Blend dark outer micro-hairline beneath bright specular edge.
        vec3 outRGB = rgb;
        float outA = alpha + outerLine * (1.0 - alpha);

        fragColor = vec4(outRGB, outA) * qt_Opacity * mask;
        return;
    }

    // =========================================================================
    // Pass 1 (under content): REAL live curved-lens refraction + dispersion +
    // subtle adaptive dark-glass tone (modeled on engine.ts CLEAR + HYBRID.dark).
    // =========================================================================
    float minDim = min(size.x, size.y);
    float bevel = mix(minDim * 0.42, min(22.0, minDim * 0.24), clamp(uExpanded, 0.0, 1.0));
    float fieldR = max(sdfR, bevel * 0.72);
    float fd = sdGlassShape(c, halfBox, fieldR);
    vec2 fGrad = vec2(
        sdGlassShape(c + vec2(eps, 0.0), halfBox, fieldR) - sdGlassShape(c - vec2(eps, 0.0), halfBox, fieldR),
        sdGlassShape(c + vec2(0.0, eps), halfBox, fieldR) - sdGlassShape(c - vec2(0.0, eps), halfBox, fieldR)
    );
    vec2 way = normalize(fGrad + vec2(1e-5));

    // Strictly monotonic convex-lens bend: approaches 0 smoothly in the flat
    // center and gently curves the actual underlying pixels toward the rim
    // (+way * pull). Because d(refrPx)/d(px) stays strictly > 0 everywhere,
    // lines never fold backward, mirror, or double up at the pill edges.
    float x = clamp(-d / max(bevel, 1.0), 0.0, 1.0);
    float lensCurve = pow(1.0 - x, 2.2);

    float flexBoost = 1.0 + clamp(uFlex, 0.0, 1.0) * 0.22;
    float maxPull = mix(minDim * 0.20, 9.0, clamp(uExpanded, 0.0, 1.0)) * flexBoost;
    float pull = maxPull * lensCurve;

    // Gentle lens magnification across the pill (subtle liquid fullness).
    float mag = mix(1.025, 1.012, clamp(uExpanded, 0.0, 1.0)) + uFlex * 0.010;
    vec2 refrPx = size * 0.5 + (px - size * 0.5) / mag + way * pull;

    vec3 tint = vec3(uTintR, uTintG, uTintB);
    float grain = (hash21(px + vec2(17.1, 9.7)) - 0.5) * 0.008;

    if (uHasBackdrop > 0.5) {
        // Subtle real chromatic dispersion: 7-tap wavelength spread along the
        // outward bend vector (only right inside the curved glass bezel).
        float splitAmt = clamp(uChroma, 0.0, 1.0) * 0.24;
        vec2 spread = way * pull * splitAmt;
        float spreadLen = length(spread);

        // Keep the curved rim crystal clear and glossy; apply a refined optical
        // frost in the center so pill text reads cleanly over sharp text behind it.
        float centerMask = smoothstep(0.08, 0.76, x);
        float centerSigma = mix(1.9, 3.6, clamp(uExpanded, 0.0, 1.0)) * centerMask;
        float rimLod = max(log2(max(spreadLen * 0.28, 1.0)), 0.0);

        vec3 seen;
        if (spreadLen > 0.18 && x < 0.88) {
            // Sharp chromatic lens band around the curved glass perimeter.
            vec3 sA = sampleBackdrop(refrPx + spread, size, rimLod);
            vec3 sB = sampleBackdrop(refrPx + spread * 0.6667, size, rimLod);
            vec3 sC = sampleBackdrop(refrPx + spread * 0.3333, size, rimLod);
            vec3 sD = sampleBackdrop(refrPx, size, rimLod);
            vec3 sF = sampleBackdrop(refrPx - spread * 0.3333, size, rimLod);
            vec3 sG = sampleBackdrop(refrPx - spread * 0.6667, size, rimLod);
            vec3 sK = sampleBackdrop(refrPx - spread, size, rimLod);
            vec3 crisp = vec3(
                (sA.r + sB.r * 0.6667 + sC.r * 0.3333) * 0.5,
                (sB.g * 0.3333 + sC.g * 0.6667 + sD.g + sF.g * 0.6667 + sG.g * 0.3333) / 3.0,
                (sF.b * 0.3333 + sG.b * 0.6667 + sK.b) * 0.5
            );
            if (centerSigma > 0.35) {
                vec3 soft = frostBackdrop(refrPx, size, centerSigma);
                seen = mix(crisp, soft, centerMask * 0.82);
            } else {
                seen = crisp;
            }
        } else {
            seen = centerSigma > 0.35
                ? frostBackdrop(refrPx, size, centerSigma)
                : sampleBackdrop(refrPx, size, 0.0);
        }

        // Adaptive dark-glass tone curve (modeled on FROSTED.dark + HYBRID.dark
        // in glass-surface.tsx): keeps saturated colors glowing while keeping
        // bright white pages dark enough for crisp white pill text.
        float lum = lumaOf(seen);
        float maxC = max(max(seen.r, seen.g), seen.b);
        float chromaC = maxC - min(min(seen.r, seen.g), seen.b);
        float sat = 1.30 * (1.0 - 0.32 * smoothstep(0.14, 0.72, chromaC));
        float tonedL = 0.05 + lum * (0.56 - 0.28 * lum);
        vec3 body = clamp(vec3(tonedL) + (seen - lum) * sat, 0.0, 1.0);

        // Very light cool-neutral tint keeps the glass cohesive on pure black.
        body = mix(body, tint, clamp(uTintA, 0.0, 0.5) * 0.20);

        // Delicate rim curvature shading (subtle 3D thickness, NOT Vista murk).
        float bumpShade = 1.0 - 0.045 * (1.0 - smoothstep(0.0, bevel * 0.65, edge)) * (0.35 + 0.65 * clamp(-n.y, 0.0, 1.0));
        body *= bumpShade;

        // Subtle luminous rim caustic bounce along the lit glass meniscus.
        body += vec3(0.95, 0.97, 1.0) * (lensCurve * 0.065 * (0.35 + 0.65 * litMain));

        // Luminance-preserving press glow inside the glass body.
        if (glowHere > 0.002) {
            float gL = max(lumaOf(body), 1e-4);
            float targetL = pow(gL, 1.0 / (1.0 + glowHere * 0.85));
            body = clamp(body * (targetL / gL), 0.0, 1.0);
        }

        body = clamp(body + vec3(grain), 0.0, 1.0);
        fragColor = vec4(body, 1.0) * qt_Opacity * mask;
        return;
    }

    // Fallback when backdrop texture has no content yet: clean dark translucent
    // glass over Hyprland's compositor blur (still zero Vista blobs!).
    float fbAlpha = clamp(uTintA * 0.88 + 0.14, 0.26, 0.54);
    vec3 fbBody = tint * 0.92 + vec3(grain);
    fragColor = vec4(fbBody * fbAlpha, fbAlpha) * qt_Opacity * mask;
}
