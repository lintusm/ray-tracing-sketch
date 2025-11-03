default:
	zig build --release=fast run && nsxiv img.ppm
perf:
	perf zig build --release=fast run && nsxiv img.ppm

