#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 resolution;
    float time;
    float progress;
    float transcribing;
    vec4 colorPeak;
    vec4 colorMid;
    vec4 colorDim;
    vec4 colorShadow;
};

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float CELL = 3.0;
const float MAX_REACH = 42.0;
const float PERIM_R = 46.0;
const float CORNER_R = 12.0;

// Signed distance to a centered rounded rectangle (negative inside).
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Deterministic hash for subtle dot-matrix phosphor shimmer.
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Vertical envelope: invisible on the top half of the screen, tapering smoothly down the lower
// sides and reaching full prominence along the bottom edge.
float verticalWeight(float yNorm) {
    return pow(smoothstep(0.48, 0.97, clamp(yNorm, 0.0, 1.0)), 1.65);
}

// Seamless C1-continuous perimeter arc-length u in [0, 1) around a rounded screen frame.
// PERIM_R > MAX_REACH guarantees every evaluated pixel maps cleanly with zero corner seam.
vec2 perimeterCoord(vec2 p, vec2 halfSize) {
    float r = min(PERIM_R, min(halfSize.x, halfSize.y) * 0.45);
    float bx = max(halfSize.x - r, 0.0);
    float by = max(halfSize.y - r, 0.0);
    float arc = 0.5 * PI * r;
    float totalP = max(4.0 * bx + 4.0 * by + 4.0 * arc, 1.0);

    float s = 0.0;
    if (p.y < -by && abs(p.x) <= bx) {
        // Top straight
        s = p.x + bx;
    } else if (p.x > bx && p.y < -by) {
        // Top-right arc
        vec2 c = p - vec2(bx, -by);
        s = 2.0 * bx + atan(c.x, -c.y) * r;
    } else if (p.x > bx && abs(p.y) <= by) {
        // Right straight
        s = 2.0 * bx + arc + (p.y + by);
    } else if (p.x > bx && p.y > by) {
        // Bottom-right arc
        vec2 c = p - vec2(bx, by);
        s = 2.0 * bx + arc + 2.0 * by + atan(c.y, c.x) * r;
    } else if (p.y > by && abs(p.x) <= bx) {
        // Bottom straight
        s = 2.0 * bx + 2.0 * arc + 2.0 * by + (bx - p.x);
    } else if (p.x < -bx && p.y > by) {
        // Bottom-left arc
        vec2 c = p - vec2(-bx, by);
        s = 4.0 * bx + 2.0 * arc + 2.0 * by + atan(-c.x, c.y) * r;
    } else if (p.x < -bx && abs(p.y) <= by) {
        // Left straight
        s = 4.0 * bx + 3.0 * arc + 2.0 * by + (by - p.y);
    } else {
        // Top-left arc
        vec2 c = p - vec2(-bx, -by);
        s = 4.0 * bx + 3.0 * arc + 4.0 * by + atan(-c.y, -c.x) * r;
    }

    return vec2(fract(s / totalP), totalP);
}

// Multi-harmonic AI waveform height (in pixels) + normalized crest energy [0, 1].
// All spatial frequencies are integers over u in [0, 1) so the wave wraps with zero seam.
vec2 evalWaveform(float u, float totalP, float t, float trans) {
    float base = max(8.0, floor(totalP / 340.0 + 0.5));
    float fEnv = max(2.0, floor(base * 0.16 + 0.5));
    float f1 = base;
    float f2 = floor(base * 1.65 + 0.5);
    float f3 = floor(base * 3.15 + 0.5);

    // Slow organic envelope sweeping around the perimeter
    float envA = 0.5 + 0.5 * sin(TAU * fEnv * u - t * 1.15);
    float envB = 0.5 + 0.5 * sin(TAU * (fEnv + 1.0) * u + t * 0.78 + 1.7);
    float envelope = mix(0.42, 1.0, envA * 0.65 + envB * 0.35);

    // Counter-propagating AI waveform harmonics
    float w1 = 0.5 + 0.5 * sin(TAU * f1 * u - t * 2.9);
    float w2 = 0.5 + 0.5 * sin(TAU * f2 * u + t * 2.25 + 0.9);
    float w3 = 0.5 + 0.5 * sin(TAU * f3 * u - t * 4.6 + 2.1);

    float waveMix = w1 * 0.46 + w2 * 0.34 + w3 * 0.20;
    float listenEnergy = clamp(pow(waveMix, 1.25) * envelope, 0.0, 1.0);
    float listenHeight = mix(5.5, 22.0, listenEnergy);

    // Transcribing state: tighter twin scanning comet pulses gliding smoothly around the edges
    float scanA = pow(0.5 + 0.5 * cos(TAU * 2.0 * u - t * 2.4), 5.0);
    float scanB = 0.5 + 0.5 * sin(TAU * (base * 1.2) * u - t * 3.6);
    float transEnergy = clamp(0.22 + 0.68 * scanA + 0.10 * scanB, 0.0, 1.0);
    float transHeight = mix(4.5, 13.0, transEnergy);

    float energy = mix(listenEnergy, transEnergy, trans);
    float height = mix(listenHeight, transHeight, trans);
    return vec2(height, energy);
}

void main() {
    if (progress <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 res = max(resolution, vec2(1.0));
    vec2 px = qt_TexCoord0 * res;

    // Fast early-out for the entire top half and the screen interior
    if (px.y < res.y * 0.46) {
        fragColor = vec4(0.0);
        return;
    }

    float edgeMin = min(min(px.x, res.x - px.x), res.y - px.y);
    if (edgeMin > MAX_REACH) {
        fragColor = vec4(0.0);
        return;
    }

    float vSmooth = verticalWeight(px.y / res.y);
    if (vSmooth <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 halfSize = 0.5 * res;
    vec2 pSmooth = px - halfSize;

    // Smooth inward distance from rounded display boundary
    float dSmooth = max(-sdRoundBox(pSmooth, halfSize, CORNER_R), 0.0);

    // Fine 3x3 quantized dot-matrix cell geometry (Hex Dot Scope aesthetic)
    vec2 cellId = floor(px / CELL);
    vec2 cellCenter = (cellId + 0.5) * CELL;
    vec2 local = fract(px / CELL) - 0.5;
    vec2 pCell = cellCenter - halfSize;
    float dCell = max(-sdRoundBox(pCell, halfSize, CORNER_R), 0.0);
    float vCell = verticalWeight(cellCenter.y / res.y);

    // Evaluate perimeter waveform at both quantized cell and smooth pixel
    vec2 perimCell = perimeterCoord(pCell, halfSize);
    vec2 waveCell = evalWaveform(perimCell.x, perimCell.y, time, transcribing);

    vec2 perimSmooth = perimeterCoord(pSmooth, halfSize);
    vec2 waveSmooth = evalWaveform(perimSmooth.x, perimSmooth.y, time, transcribing);

    // Reveal scaling + vertical taper (most pronounced along the bottom edge, vanishing at mid-height)
    float reveal = smoothstep(0.0, 1.0, progress);
    float reachScale = mix(0.28, 1.0, reveal);
    float hCell = waveCell.x * reachScale * mix(0.22, 1.0, vCell);
    float hSmooth = waveSmooth.x * reachScale * mix(0.22, 1.0, vSmooth);
    float energySmooth = waveSmooth.y;

    // Normalized depth along this cell's waveform column (0 = outer edge, 1 = wave crest)
    float depthFrac = dCell / max(hCell, 1.0);
    float rowDelta = (hCell - dCell) / CELL;

    // Crisp quantized step mask + subtle phosphor tail past the crest
    float inWave = smoothstep(-0.15, 0.25, rowDelta);
    float crestBand = exp(-pow((rowDelta - 0.45) / 0.65, 2.0)) * smoothstep(-0.6, 0.1, rowDelta);
    float tailDots = smoothstep(-2.0, 0.0, rowDelta) * (1.0 - inWave) * 0.20;

    // Subtle per-cell micro-shimmer (keeps the dot matrix feeling alive)
    float cellSeed = hash21(cellId);
    float twinkle = 0.90 + 0.10 * sin(time * 5.2 + cellSeed * TAU);

    // Crisp rounded-square pixel dot inside each 3x3 cell
    float dotHalf = mix(0.22, 0.32, clamp(inWave * (1.0 - 0.30 * depthFrac) + crestBand * 0.24, 0.0, 1.0));
    float dotCorner = 0.06;
    float dotSdf = sdRoundBox(local, vec2(dotHalf), dotCorner);
    float aa = 1.0 / CELL;
    float dotShape = 1.0 - smoothstep(-aa * 0.45, aa * 0.55, dotSdf);

    // Monochrome dot intensity & tonal grading (Hex high-contrast white -> silver -> dim)
    float coreStrength = inWave * mix(1.0, 0.46, clamp(depthFrac, 0.0, 1.0));
    float dotIntensity = (coreStrength + crestBand * 0.38 + tailDots) * twinkle;
    float dotMask = dotShape * clamp(dotIntensity, 0.0, 1.0) * vCell;

    vec3 dotColor = mix(colorDim.rgb, colorMid.rgb, smoothstep(0.15, 0.65, dotIntensity));
    dotColor = mix(dotColor, colorPeak.rgb, smoothstep(0.55, 1.0, dotIntensity + crestBand * 0.35));

    // Continuous phosphor bloom hugging the wave (tighter spread for compact footprint)
    float bloomSpread = max(hSmooth * 0.62, 5.0);
    float edgeBloom = exp(-dSmooth / bloomSpread) * mix(0.22, 0.44, energySmooth) * vSmooth;

    // Crisp outer hairline rim right at the bezel
    float rim = (1.0 - smoothstep(0.4, 1.6, dSmooth)) * mix(0.42, 0.85, energySmooth) * vSmooth;

    // Subtle dark obsidian backing halo so monochrome white dots stay sharp over bright windows
    float shadowSpread = max(hSmooth * 0.90 + 4.0, 7.0);
    float shadowA = exp(-pow(dSmooth / shadowSpread, 1.6)) * 0.32 * reveal * vSmooth;
    vec4 outCol = vec4(colorShadow.rgb * shadowA, shadowA);

    // Layer 1: Continuous monochrome phosphor bloom (premultiplied Porter-Duff over)
    float bloomA = clamp(edgeBloom * 0.66 * reveal, 0.0, 1.0);
    vec3 bloomCol = mix(colorMid.rgb, colorPeak.rgb, 0.35);
    outCol = vec4(bloomCol * bloomA, bloomA) + outCol * (1.0 - bloomA);

    // Layer 2: Crisp quantized dot-matrix waveform
    float dotA = clamp(dotMask * 0.96 * reveal, 0.0, 1.0);
    outCol = vec4(dotColor * dotA, dotA) + outCol * (1.0 - dotA);

    // Layer 3: Crisp outer bezel hairline rim
    float rimA = clamp(rim * 0.86 * reveal, 0.0, 1.0);
    outCol = vec4(colorPeak.rgb * rimA, rimA) + outCol * (1.0 - rimA);

    fragColor = outCol * qt_Opacity;
}
