#include <metal_stdlib>
using namespace metal;

kernel void normalizeDepth(
	device const float* depth [[buffer(0)]],
	device uchar* mask [[buffer(1)]],
	constant float& minDepth [[buffer(2)]],
	constant float& maxDepth [[buffer(3)]],
	uint id [[thread_position_in_grid]]
) {
	float d = depth[id];
	float t = (d - minDepth) / max(maxDepth - minDepth, 0.001f);
	bool valid = isfinite(d) && d >= minDepth && d <= maxDepth;
	mask[id] = valid ? (uchar)clamp(t * 255.0f, 0.0f, 255.0f) : 0;
}

kernel void sobelGradient(
	texture2d<float, access::read> depthTex [[texture(0)]],
	texture2d<float, access::write> outTex [[texture(1)]],
	uint2 gid [[thread_position_in_grid]]
) {
	if (gid.x == 0 || gid.y == 0) return;
	float tl = depthTex.read(gid + uint2(-1,-1)).r;
	float  t = depthTex.read(gid + uint2(0,-1)).r;
	float tr = depthTex.read(gid + uint2(1,-1)).r;
	float  l = depthTex.read(gid + uint2(-1,0)).r;
	float  r = depthTex.read(gid + uint2(1,0)).r;
	float bl = depthTex.read(gid + uint2(-1,1)).r;
	float  b = depthTex.read(gid + uint2(0,1)).r;
	float br = depthTex.read(gid + uint2(1,1)).r;
	float gx = -tl - 2*l - bl + tr + 2*r + br;
	float gy = -tl - 2*t - tr + bl + 2*b + br;
	float mag = sqrt(gx*gx + gy*gy);
	outTex.write(float4(mag, mag, mag, 1.0), gid);
}
