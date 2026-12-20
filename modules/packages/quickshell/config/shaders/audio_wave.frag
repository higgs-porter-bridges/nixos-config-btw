#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 resolution;
    float time;
    float progress;
    float energy;
    vec4 bands0;
    vec4 bands1;
    vec4 bands2;
    vec4 bands3;
    vec4 colorPeak;
    vec4 colorMid;
    vec4 colorDim;
    vec4 colorAccent;
};

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float CELL = 3.0;

float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float bandAt(int idx) {
    int i = clamp(idx, 0, 15);
    if (i < 4) {
        return i == 0 ? bands0.x : (i == 1 ? bands0.y : (i == 2 ? bands0.z : bands0.w));
    }
    if (i < 8) {
        int j = i - 4;
        return j == 0 ? bands1.x : (j == 1 ? bands1.y : (j == 2 ? bands1.z : bands1.w));
    }
    if (i < 12) {
        int j = i - 8;
        return j == 0 ? bands2.x : (j == 1 ? bands2.y : (j == 2 ? bands2.z : bands2.w));
    }
    int j = i - 12;
    return j == 0 ? bands3.x : (j == 1 ? bands3.y : (j == 2 ? bands3.z : bands3.w));
}

// Smooth cosine-interpolated sample across the 16 FFT bands.
float sampleSpectrum(float u) {
    float pos = clamp(u, 0.0, 1.0) * 14.5;
    int i0 = int(floor(pos));
    int i1 = min(i0 + 1, 15);
    float f = fract(pos);
    float smoothF = f * f * (3.0 - 2.0 * f);
    float b = mix(bandAt(i0), bandAt(i1), smoothF);
    // Gentle 3-tap neighborhood blend for liquid vertical continuity
    float bPrev = bandAt(max(i0 - 1, 0));
    float bNext = bandAt(min(i1 + 1, 15));
    return clamp(b * 0.72 + (bPrev + bNext) * 0.14, 0.0, 1.0);
}

// Evaluate wave half-width (in px) and normalized local crest energy [0, 1] at yNorm.
vec2 evalWave(float yNorm, float maxReach, float reveal) {
    // Graceful top/bottom taper so the ribbon dissolves cleanly into the bar glass
    float vEnv = pow(max(sin(PI * clamp(yNorm, 0.0, 1.0)), 0.0), 0.68);

    // Center-symmetric frequency mapping: bass swells the core, mids/treble shimmer toward the tips
    float freqCoord = pow(abs(yNorm - 0.5) * 2.0, 0.88);
    float spec = sampleSpectrum(freqCoord);

    // Subtle counter-propagating harmonic life so sustained chords still breathe like dictation_edge
    float harmonic = 0.5 + 0.5 * sin(TAU * 3.0 * yNorm - time * 2.8)
                   * (0.65 + 0.35 * cos(TAU * 5.0 * yNorm + time * 1.9));
    float amp = clamp(pow(spec, 0.86) * 0.92 + harmonic * 0.08 * energy, 0.0, 1.0);

    float baseSpine = mix(1.4, 2.2, energy);
    float halfWidth = (baseSpine + amp * (maxReach - baseSpine)) * vEnv * reveal;
    return vec2(halfWidth, clamp(amp * vEnv, 0.0, 1.0));
}

void main() {
    if (progress <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 res = max(resolution, vec2(1.0));
    vec2 px = qt_TexCoord0 * res;

    float halfW = res.x * 0.5;
    float maxReach = max(halfW - 2.5, 4.0);
    float reveal = smoothstep(0.0, 1.0, progress);

    // Quantized 3x3 dot-matrix cell geometry (matching dictation_edge.frag)
    vec2 cellId = floor(px / CELL);
    vec2 cellCenter = (cellId + 0.5) * CELL;
    vec2 local = fract(px / CELL) - 0.5;

    float dCell = abs(cellCenter.x - halfW);
    float dSmooth = abs(px.x - halfW);

    float yCell = clamp(cellCenter.y / res.y, 0.0, 1.0);
    float ySmooth = clamp(px.y / res.y, 0.0, 1.0);

    vec2 waveCell = evalWave(yCell, maxReach, reveal);
    vec2 waveSmooth = evalWave(ySmooth, maxReach, reveal);

    float hCell = waveCell.x;
    float hSmooth = waveSmooth.x;
    float eCell = waveCell.y;
    float eSmooth = waveSmooth.y;

    float depthFrac = dCell / max(hCell, 1.0);
    float rowDelta = (hCell - dCell) / CELL;

    // Crisp quantized step mask + bright crest band + faint phosphor afterglow dots
    float inWave = smoothstep(-0.15, 0.25, rowDelta);
    float crestBand = exp(-pow((rowDelta - 0.42) / 0.65, 2.0)) * smoothstep(-0.55, 0.12, rowDelta);
    float tailDots = smoothstep(-1.8, 0.0, rowDelta) * (1.0 - inWave) * 0.18;

    // Subtle per-cell phosphor twinkle
    float cellSeed = hash21(cellId);
    float twinkle = 0.90 + 0.10 * sin(time * 5.0 + cellSeed * TAU);

    // Rounded-square dot SDF inside each 3x3 cell
    float dotHalf = mix(0.20, 0.31, clamp(inWave * (1.0 - 0.25 * depthFrac) + crestBand * 0.24, 0.0, 1.0));
    float dotSdf = sdRoundBox(local, vec2(dotHalf), 0.06);
    float aa = 1.0 / CELL;
    float dotShape = 1.0 - smoothstep(-aa * 0.45, aa * 0.55, dotSdf);

    float vCell = pow(max(sin(PI * yCell), 0.0), 0.55);
    float vSmooth = pow(max(sin(PI * ySmooth), 0.0), 0.55);

    float coreStrength = inWave * mix(0.95, 0.48, clamp(depthFrac, 0.0, 1.0));
    float dotIntensity = (coreStrength + crestBand * 0.36 + tailDots) * twinkle;
    float dotMask = dotShape * clamp(dotIntensity, 0.0, 1.0) * vCell;

    // Monochrome Hex phosphor palette with Carbonfox accent glow on energetic peaks
    vec3 dotColor = mix(colorDim.rgb, colorMid.rgb, smoothstep(0.14, 0.62, dotIntensity));
    dotColor = mix(dotColor, colorPeak.rgb, smoothstep(0.54, 0.96, dotIntensity + crestBand * 0.32));
    dotColor = mix(dotColor, colorAccent.rgb, smoothstep(0.32, 0.88, eCell) * 0.48);

    // Soft continuous phosphor bloom hugging the wave
    float bloomSpread = max(hSmooth * 0.76, 4.5);
    float bloom = exp(-dSmooth / bloomSpread) * mix(0.16, 0.40, eSmooth) * vSmooth;

    // Delicate luminous center spine filament
    float spine = (1.0 - smoothstep(0.3, 1.35, dSmooth)) * mix(0.24, 0.58, eSmooth) * vSmooth;

    // Premultiplied Porter-Duff compositing
    float bloomA = clamp(bloom * 0.62 * reveal, 0.0, 1.0);
    vec3 bloomCol = mix(colorMid.rgb, colorAccent.rgb, 0.44);
    vec4 outCol = vec4(bloomCol * bloomA, bloomA);

    float dotA = clamp(dotMask * 0.94 * reveal, 0.0, 1.0);
    outCol = vec4(dotColor * dotA, dotA) + outCol * (1.0 - dotA);

    float spineA = clamp(spine * 0.50 * reveal, 0.0, 1.0);
    vec3 spineCol = mix(colorPeak.rgb, colorAccent.rgb, 0.48);
    outCol = vec4(spineCol * spineA, spineA) + outCol * (1.0 - spineA);

    fragColor = outCol * qt_Opacity;
}
