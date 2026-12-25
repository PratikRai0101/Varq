#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// How far a point lies outside a sheet that starts at zero.
static float distanceOutside(float2 point, float2 size) {
    return length(max(max(-point, point - size), 0.0));
}

/// 1 inside the sheet and 0 outside, with a soft pixel in between.
static float coverage(float2 point, float2 size) {
    float2 inside = min(point, size - point);
    return saturate(min(inside.x, inside.y) + 0.5);
}

/// Rolls a sheet of paper around a cylinder that moves across it. What the sheet has left is clear, apart from
/// the shadow it throws there.
///
/// `faces` holds the page being turned. A sheet with print on its back has that page right underneath, one `height`
/// further down. Distances are worked out in the sheet's own space: the bound edge is at 0 and the free one at `sheet.z`.
[[ stitchable ]] half4 pageCurl(
    float2 position, SwiftUI::Layer faces, float height, float4 sheet, float isMirrored, float hasPrintedBack,
    float progress, float lean, float radius, half4 paper, half4 shadow
) {
    if (position.y > height) { return half4(0); }

    float2 size = sheet.zw;
    float side = isMirrored > 0.5 ? -1 : 1;
    float boundEdge = isMirrored > 0.5 ? sheet.x + size.x : sheet.x;
    float2 point = float2((position.x - boundEdge) * side, position.y - sheet.y);
    #define ONSCREEN(p) float2(boundEdge + side * (p).x, sheet.y + (p).y)

    // The cylinder leans at first, so a corner comes up before the rest, and straightens on the way.
    float left = 1 - progress;
    float angle = lean * left;
    float2 across = float2(cos(angle), sin(angle));
    float farthest = across.x * size.x + max(across.y, 0.0) * size.y;
    float nearest = min(across.y, 0.0) * size.y;
    // A bound sheet has to lie flat again on the other side.
    float roll = hasPrintedBack > 0.5 ? max(radius * smoothstep(0.0, 0.45, left), 0.5) : radius;
    float reach = roll * 1.3;
    float fold = mix(farthest, hasPrintedBack > 0.5 ? 0.0 : nearest - roll - reach, progress);
    float along = dot(point, across) - fold;
    float lift = roll / radius;

    // The other half of the spread stays where it is until the sheet lands on it.
    half4 color = half4(0);
    if (hasPrintedBack > 0.5 && point.x < 0) { color = faces.sample(position); }

    // The lower layer: flat up to the fold, then curving up.
    float bend = along <= 0 ? 0 : asin(min(along / roll, 1.0));
    float2 lower = point + across * (roll * bend - max(along, 0.0));
    float lowerCoverage = along < roll ? coverage(lower, size) : 0;
    if (lowerCoverage > 0) {
        half4 print = faces.sample(ONSCREEN(lower));
        print.rgb *= half(mix(0.72, 1.0, cos(bend)));
        color = mix(color, print, half(lowerCoverage));
    }

    // The upper layer: curving over, then flat and upside down.
    float turned = M_PI_F - bend;
    float2 upper = point + across * (along <= 0 ? M_PI_F * roll - 2 * along : roll * turned - along);
    float upperCoverage = along < roll ? coverage(upper, size) : 0;

    // The shadow falls beside the upper layer, on whatever lies there.
    float gap = along < roll ? distanceOutside(upper, size) : 0;
    if (along >= roll) {
        float2 rim = point + across * (roll * M_PI_2_F - along);
        gap = length(float2(along - roll, distanceOutside(rim, size)));
    }
    float fade = saturate(1 - gap / reach);
    half depth = half(fade * fade * lift) * shadow.a * half(1 - upperCoverage);
    half3 shade = shadow.rgb / max(shadow.a, 0.001h);
    color = half4(color.rgb * (1 - depth) + shade * depth, color.a + depth * (1 - color.a));

    if (upperCoverage > 0) {
        half4 print = hasPrintedBack > 0.5
            ? faces.sample(ONSCREEN(float2(-upper.x, upper.y)) + float2(0, height))
            // Thin paper lets a little of the print through.
            : mix(paper, faces.sample(ONSCREEN(upper)), 0.07);
        // Dark at the rim, where it turns away from the light, with a sheen just over the top.
        float facing = -cos(turned);
        float sheen = exp(-pow((turned - 0.74 * M_PI_F) / 0.32, 2)) * 0.06 * lift;
        float light = mix(1.0, mix(0.66, 1.0, pow(facing, 0.55)), lift) + (along > 0 ? sheen : sheen * exp(along / roll));
        print.rgb = min(print.rgb * half(light), print.a);
        color = mix(color, print, half(upperCoverage));
    }
    return color;
}
