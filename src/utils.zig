const std = @import("std");
const vec = @import("vec.zig");
const vec3 = @Vector(3, f64);

const PERLIN_RANGE: usize = 256;

pub const Perlin = struct {
    randvec: [PERLIN_RANGE]vec3,
    x_perm: [PERLIN_RANGE]usize,
    y_perm: [PERLIN_RANGE]usize,
    z_perm: [PERLIN_RANGE]usize,

    pub fn noise(s: Perlin, p: vec3) f64 {
        const floor = std.math.floor;
        const fx = floor(p[0]);
        const fy = floor(p[1]);
        const fz = floor(p[2]);

        const u = p[0] - fx;
        const v = p[1] - fy;
        const w = p[2] - fz;

        const i: usize = @intFromFloat(fx);
        const j: usize = @intFromFloat(fy);
        const k: usize = @intFromFloat(fz);

        var c: [2][2][2]vec3 = undefined;
        for (0..2) |di| for (0..2) |dj| for (0..2) |dk| {
            c[di][dj][dk] = s.randvec[s.x_perm[(i + di) & 255] ^ s.y_perm[(j + dj) & 255] ^ s.z_perm[(k + dk) & 255]];
        };
        return perlin_interp(c, u, v, w);

        //return s.ran_f[s.x_perm[@as(usize, @intFromFloat(4 * p[0])) & 255] ^ s.x_perm[@as(usize, @intFromFloat(4 * p[1])) & 255] ^ s.x_perm[@as(usize, @intFromFloat(4 * p[2])) & 255]];
    }

    inline fn perlin_interp(c: [2][2][2]vec3, u: f64, v: f64, w: f64) f64 {
        const uu = u * u * (3 - 2 * u);
        const vv = v * v * (3 - 2 * v);
        const ww = w * w * (3 - 2 * w);
        var acc: f64 = 0;
        for (0..2) |ui| for (0..2) |uj| for (0..2) |uk| {
            const i: f64 = @floatFromInt(ui);
            const j: f64 = @floatFromInt(uj);
            const k: f64 = @floatFromInt(uk);
            const weight = vec3{ u - i, v - j, w - k };
            acc +=
                (i * uu + (1 - i) * (1 - uu)) *
                (j * vv + (1 - j) * (1 - vv)) *
                (k * ww + (1 - k) * (1 - ww)) * vec.dot(c[ui][uj][uk], weight);
        };
        return acc;
    }

    fn trilinear_interp(c: [2][2][2]f64, u: f64, v: f64, w: f64) f64 {
        var acc: f64 = 0;
        for (0..2) |ui| for (0..2) |uj| for (0..2) |uk| {
            const i: f64 = @floatFromInt(ui);
            const j: f64 = @floatFromInt(uj);
            const k: f64 = @floatFromInt(uk);
            acc +=
                (i * u + (1 - i) * (1 - u)) *
                (j * v + (1 - j) * (1 - v)) *
                (k * w + (1 - k) * (1 - w)) *
                c[ui][uj][uk];
        };
        return acc;
    }

    fn perm_gen(rng: std.Random) [PERLIN_RANGE]usize {
        var p: [PERLIN_RANGE]usize = undefined;
        for (0..PERLIN_RANGE) |i| p[i] = i;

        var i = PERLIN_RANGE - 1;
        while (i > 0) : (i -= 1) {
            const r = rng.float(f64);
            const n: f64 = @floatFromInt(i + 1);
            const t: usize = @intFromFloat(r * n);
            const tmp = p[i];
            p[i] = p[t];
            p[t] = tmp;
        }
        return p;
    }

    pub fn turb(s: Perlin, p: vec3, depth: usize) f64 {
        var acc: f64 = 0;
        var tp = p;
        var weight: f64 = 1.0;
        for (0..depth) |_| {
            acc += weight * noise(s, tp);
            weight *= 0.5;
            tp *= vec.eq3(2);
        }

        return @abs(acc);
    }

    pub fn init(rng: std.Random) Perlin {
        //var ran_f: [PERLIN_RANGE]f64 = undefined;
        //for (0..PERLIN_RANGE) |i| ran_f[i] = rng.float(f64);

        var randvec: [PERLIN_RANGE]vec3 = undefined;
        for (0..PERLIN_RANGE) |i| randvec[i] = vec.unit_of(vec3{
            -1 + 2 * rng.float(f64),
            -1 + 2 * rng.float(f64),
            -1 * 2 * rng.float(f64),
        });

        const x = perm_gen(rng);
        const y = perm_gen(rng);
        const z = perm_gen(rng);
        return Perlin{
            .randvec = randvec,
            .x_perm = x,
            .y_perm = y,
            .z_perm = z,
        };
    }
};

// TODO: https://en.wikipedia.org/wiki/JPEG_File_Interchange_Format
pub const JFIF = struct {
    pub fn init(data: *const [:0]u8) !JFIF {
        const eql = std.mem.eql;
        try !eql(u8, data[0..4], "FFd8");
        //var p = 2;
    }
};

pub const ImageData = struct {
    nx: u32,
    ny: u32,
    pixels: std.ArrayList(u8),
};
