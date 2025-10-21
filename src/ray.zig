const math = @import("std").math;
const vec = @import("vec.zig");
const vec3 = vec.vec3;
const color = vec.vec3;

pub const Ray = struct {
    origin: vec3,
    direction: vec3,
    time: f64 = 0.0,

    pub fn point_at_parameter(s: Ray, t: f64) vec3 {
        const scalar: vec3 = @splat(t);
        return s.origin + s.direction * scalar;
    }
};
pub fn gradient_color(r: Ray) vec3 {
    const unit = vec.unit_of(r.direction);
    const t = 0.5 * (unit[1] + 1.0);
    // lerp
    return vec.eq3(1.0 - t) * color{ 1.0, 1.0, 1.0 } + vec.eq3(t) * color{ 0.5, 0.7, 1.0 };
}

pub const aabb = struct {
    min: vec3,
    max: vec3,

    pub fn hit(s: aabb, r: Ray, tmin: *f64, tmax: *f64) bool {
        for (0..3) |i| {
            const invD = 1.0 / r.direction[i];
            const A = (s.min[i] - r.origin[i]) * invD;
            const B = (s.max[i] - r.origin[i]) * invD;

            var t0: f64 = if (A < B) A else B;
            var t1: f64 = if (A > B) A else B;

            if (invD < 0.0) {
                const tmp = t0;
                t0 = t1;
                t1 = tmp;
            }

            tmin.* = if (t0 > tmin.*) t0 else tmin.*;
            tmax.* = if (t1 < tmax.*) t1 else tmax.*;
            if (tmax <= tmin) return false;
        }
        return true;
    }
};

// pub fn sphere_color(r: Ray) vec3 {
//     const t = hit_sphere(vec3{ 0, 0, -2.0 }, 0.5, r);
//     if (t > 0.0) {
//         const N = vec.unit_of(r.point_at_parameter(t)) - vec3{ 0, 0, -1 };
//         return vec.eq3(0.5) * vec3{ N[0] + 1, N[1] + 1, N[2] + 1 };
//         //return vec3{ 1, 0, 0 };
//     }
//     return gradient_color(r);
// }
// pub fn hit_sphere(center: vec3, radius: f64, r: Ray) f64 {
//     const oc: vec3 = r.origin - center;
//     const a: f64 = vec.dot(r.direction, r.direction);
//     const b: f64 = 2.0 * vec.dot(oc, r.direction);
//     const c: f64 = vec.dot(oc, oc) - radius * radius;
//     const discriminant = b * b - 4.0 * a * c;
//     if (discriminant < 0) {
//         return -1.0;
//     } else {
//         return (-b - math.sqrt(discriminant)) / (2.0 * a);
//     }
// }
// fn hit_sphere(center: vec3, radius: f64, r: Ray) bool {
//     const oc: vec3 = r.origin - center;
//     const a: f64 = vec.dot(r.direction, r.direction);
//     const b: f64 = 2.0 * vec.dot(oc, r.direction);
//     const c: f64 = vec.dot(oc, oc) - radius * radius;
//     const discriminant = b * b - 4 * a * c;
//     return (discriminant > 0);
// }
