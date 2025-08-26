const std = @import("std");
pub const vec3 = @Vector(3, f64);

pub fn refract(v: vec3, n: vec3, ni_over_nt: f64, refracted: *vec3) bool {
    const uv: vec3 = unit_of(v);
    const dt: f64 = dot(uv, n);
    const discriminant: f64 = 1.0 - ni_over_nt * ni_over_nt * (1 - dt * dt);
    if (discriminant > 0) {
        refracted.* = eq3(ni_over_nt) * (uv - n * eq3(dt)) - n * eq3(std.math.sqrt(discriminant));
        return true;
    }
    return false;
}

pub fn reflect(v: vec3, n: vec3) vec3 {
    const b: vec3 = @splat(2 * dot(v, n));
    return v - b * n;
}

pub fn random_in_unit_sphere(rng: std.Random) vec3 {
    var p = eq3(2.0) * random(rng) - eq3(1.0);
    while (dot(p, p) >= 1.0) p = eq3(2.0) * random(rng) - eq3(1.0);
    return p;
}

pub inline fn random(rng: std.Random) vec3 {
    return vec3{ rng.float(f64), rng.float(f64), rng.float(f64) };
}

pub inline fn zero() vec3 {
    return @as(vec3, @splat(0));
}

pub inline fn eq3(n: f64) vec3 {
    return @as(vec3, @splat(n));
}
pub inline fn inv(v: vec3) void {
    v * @as(vec3, @splat(-1));
}
pub inline fn unit_of(v: vec3) vec3 {
    return v / @as(vec3, @splat(len(v)));
}

pub inline fn unit(v: vec3) void {
    v = v / @as(vec3, @splat(len(v)));
}

pub inline fn dot(v1: vec3, v2: vec3) f64 {
    return v1[0] * v2[0] + v1[1] * v2[1] + v1[2] * v2[2];
}

pub inline fn cross(v1: vec3, v2: vec3) vec3 {
    return vec3{
        v1[1] * v2[2] - v1[2] * v2[1],
        (v1[0] * v2[2] - v1[2] * v2[0]) * -1,
        v1[0] * v2[1] - v1[1] * v2[0],
    };
}

pub inline fn len(v: vec3) f64 {
    return std.math.sqrt(len_squared(v));
}

pub inline fn len_squared(v: vec3) f64 {
    return v[0] * v[0] + v[1] * v[1] + v[2] * v[2];
}
