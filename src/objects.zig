const std = @import("std");
const math = std.math;
const vec = @import("vec.zig");
const Ray = @import("ray.zig").Ray;
const vec3 = vec.vec3;
const color = vec.vec3;

//const SPHERE_ARR_LEN: usize = 125;
pub const SPHERE_ARR_LEN: usize = 3;

const FUZZ_RADIUS: f64 = 1.0;

// water = 1.0
// glass = 1.3-1.7
// diamond = 2.4
//const DEFAULT_REFRACTION_INDEX: f64 = 1.3;

pub const HitRecord = struct {
    p: vec3,
    normal: vec3,
    // x at the position of the hit
    t: f64,
    material: Material,
};

pub const Material = struct {
    type: MaterialType,
    albedo: vec3,
};

pub const MaterialType = enum {
    lambertian,
    metal,
    // using albedo as the refraction index since a refracted like sphere has no color of it's own
    dieletric,
};

pub const Sphere = struct {
    center: vec3,
    radius: f64,
    material: Material,

    pub fn hit(s: Sphere, r: Ray, t_min: f64, t_max: f64, rec: *HitRecord) bool {
        const oc = r.origin - s.center;
        const a = vec.dot(r.direction, r.direction);
        const b = vec.dot(oc, r.direction);
        const c = vec.dot(oc, oc) - s.radius * s.radius;
        const discriminant = b * b - a * c;
        const sqrt_discriminant = math.sqrt(discriminant);

        if (discriminant > 0) {
            const tmp_m = (-b - sqrt_discriminant) / a;
            if (tmp_m < t_max and tmp_m > t_min) {
                rec.*.t = tmp_m;
                rec.*.p = r.point_at_parameter(rec.t);
                rec.material = s.material;
                rec.*.normal = (rec.p - s.center) / vec.eq3(s.radius);
                return true;
            }
            const tmp_p = (-b + sqrt_discriminant) / a;
            if (tmp_p < t_max and tmp_p > t_min) {
                rec.*.t = tmp_p;
                rec.*.p = r.point_at_parameter(rec.t);
                rec.material = s.material;
                rec.*.normal = (rec.p - s.center) / vec.eq3(s.radius);
                return true;
            }
        }
        return false;
    }
};

pub const HitableList = struct {
    list: *const [SPHERE_ARR_LEN]Sphere,

    pub fn hit(s: HitableList, r: Ray, t_min: f64, t_max: f64, record: *HitRecord) bool {
        var tmp_rec: HitRecord = undefined;
        var hit_something = false;
        var closest_so_far = t_max;
        for (s.list) |sphere| {
            if (sphere.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        }
        return hit_something;
    }
};
pub fn scatter(r_in: Ray, rec: HitRecord, attenuation: *vec3, scattered: *Ray, rng: std.Random) bool {
    return switch (rec.material.type) {
        .lambertian => {
            scattered.* = Ray{
                .origin = rec.p,
                .direction = rec.normal + vec.random_in_unit_sphere(rng),
            };
            attenuation.* = rec.material.albedo;
            return true;
        },
        .metal => {
            //const reflected = vec.reflect(vec.unit_of(r_in.direction), rec.normal);
            // Adds randomness to the reflected vector
            const reflected = vec.reflect(vec.unit_of(r_in.direction), rec.normal) + vec.eq3(FUZZ_RADIUS) * vec.random_in_unit_sphere(rng);
            scattered.* = Ray{
                .origin = rec.p,
                .direction = reflected,
            };
            attenuation.* = rec.material.albedo;
            return vec.dot(scattered.direction, rec.normal) > 0;
        },
        .dieletric => {
            attenuation.* = vec3{ 1.0, 1.0, 1.0 };
            const ref_idx = rec.material.albedo[0];
            var refracted_vec: vec3 = undefined;

            const outward_normal, const ni_over_nt, const cosine = if (vec.dot(r_in.direction, rec.normal) > 0)
                .{
                    -rec.normal,
                    ref_idx,
                    ref_idx * vec.dot(r_in.direction, rec.normal) / vec.len(r_in.direction),
                }
            else
                .{
                    rec.normal,
                    1.0 / ref_idx,
                    -vec.dot(r_in.direction, rec.normal) / vec.len(r_in.direction),
                };

            const refract_prob = if (vec.refract(r_in.direction, outward_normal, ni_over_nt, &refracted_vec)) schlick(cosine, ref_idx) else 1.0;
            if (refract_prob == 1.0) {
                scattered.* = Ray{ .origin = rec.p, .direction = vec.reflect(r_in.direction, rec.normal) };
            }
            scattered.* = if (rng.float(f64) < refract_prob)
                Ray{ .origin = rec.p, .direction = vec.reflect(r_in.direction, rec.normal) }
            else
                Ray{ .origin = rec.p, .direction = refracted_vec };

            return true;
        },
    };
}

pub const VUP = vec3{ 0.0, 1.0, 0.0 };

pub const Camera = struct {
    origin: vec3 = vec3{ 0.0, 0.0, 0.0 },
    target: vec3 = vec3{ 0.0, 0.0, 0.0 },

    lower_left_deep_corner: vec3,
    horizontal: vec3,
    vertical: vec3,

    vfov: f64,
    aspect: f64,

    w: vec3 = vec3{ 0.0, 0.0, 0.0 },
    u: vec3 = vec3{ 0.0, 0.0, 0.0 },
    v: vec3 = vec3{ 0.0, 0.0, 0.0 },

    lens_radius: f64 = 1.0,

    pub fn init(
        lookfrom: vec3,
        lookat: vec3,
        vup: vec3,
        vfov: f64,
        aspect: f64,
        aperture: f64,
    ) Camera {
        // degree to radians conversion
        //const theta = vfov * math.pi / 180;
        const theta = vfov;
        const half_height = math.tan(theta / 2);
        const half_width = aspect * half_height;

        const focus_dist = vec.len(lookfrom - lookat);

        const w = vec.unit_of(lookfrom - lookat);
        const u = vec.unit_of(vec.cross(vup, w));
        const v = vec.cross(w, u);

        return Camera{
            .origin = lookfrom,
            .target = lookat,

            .vfov = vfov,
            .aspect = aspect,

            .lower_left_deep_corner = lookfrom - vec.eq3(half_width * focus_dist) * u - vec.eq3(half_height * focus_dist) * v - vec.eq3(focus_dist) * w,
            .horizontal = vec.eq3(2 * half_width * focus_dist) * u,
            .vertical = vec.eq3(2 * half_height * focus_dist) * v,

            .w = w,
            .u = u,
            .v = v,

            .lens_radius = aperture / 2.0,
        };
    }

    pub fn translate(s: *Camera, inc: vec3) void {
        s.origin[0] += inc[0];
        s.origin[1] += inc[1];
        s.origin[2] += inc[2];

        s.w = vec.unit_of(s.origin - s.target);
        s.u = vec.unit_of(vec.cross(VUP, s.w));
        s.v = vec.cross(s.w, s.u);

        const focus_dist = vec.len(s.origin - s.target);
        const half_height = math.tan(s.vfov / 2);
        const half_width = s.aspect * half_height;

        s.lower_left_deep_corner = s.origin - vec.eq3(half_width * focus_dist) * s.u - vec.eq3(half_height * focus_dist) * s.v - vec.eq3(focus_dist) * s.w;
        s.horizontal = vec.eq3(2 * half_width * focus_dist) * s.u;
        s.vertical = vec.eq3(2 * half_height * focus_dist) * s.v;
    }

    pub fn init_fixed(vfov: f64, aspect: f64) Camera {
        const theta = vfov * math.pi / 180;
        const half_height = math.tan(theta / 2);
        const half_width = aspect * half_height;

        return Camera{
            .lower_left_deep_corner = vec3{ -half_width, -half_height, -1.0 },
            .horizontal = vec3{ 2 * half_width, 0.0, 0.0 },
            .vertical = vec3{ 0.0, 2 * half_height, 0.0 },
            .origin = vec3{ 0.0, 0.0, 0.0 },
        };
    }

    pub fn get_ray(s: Camera, u: f64, v: f64, rng: std.Random) Ray {
        //const rd = vec.eq3(s.lens_radius) * vec.random_in_unit_sphere(rng);
        //const offset = s.u * vec.eq3(rd[0]) + s.v * vec.eq3(rd[1]);
        // return Ray{
        //     .origin = s.origin + offset,
        //     .direction = s.lower_left_deep_corner + vec.eq3(u) * s.horizontal + vec.eq3(v) * s.vertical - s.origin - offset,
        // };
        _ = rng;
        return Ray{
            .origin = s.origin,
            .direction = s.lower_left_deep_corner + vec.eq3(u) * s.horizontal + vec.eq3(v) * s.vertical - s.origin,
        };
    }
};

// TODO: random spheres scene
pub fn random_scene(rng: std.Random) [SPHERE_ARR_LEN]Sphere {
    var list: [SPHERE_ARR_LEN]Sphere = undefined;
    // ground
    list[0] = Sphere{ .center = vec3{ 0, -1000, 0 }, .radius = 1000, .material = Material{ .albedo = vec3{ 0.5, 0.5, 0.5 }, .type = .lambertian } };
    var i: usize = 1;

    for (0..11) |ai| {
        const a: f64 = @floatFromInt(@as(i32, @intCast(ai)) - 0);
        for (0..11) |bi| {
            const b: f64 = @floatFromInt(@as(i32, @intCast(bi)) - 0);
            const center = vec3{ a + 0.9 * rng.float(f64), 0.2, b + 0.9 * rng.float(f64) };
            if (vec.len(center - vec3{ 4, 0.2, 0 }) > 0.9) {
                const choose_mat = rng.float(f64);
                if (choose_mat < 0.8) {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .albedo = vec3{
                            rng.float(f64) * rng.float(f64),
                            rng.float(f64) * rng.float(f64),
                            rng.float(f64) * rng.float(f64),
                        },
                        .type = .lambertian,
                    } };
                } else if (choose_mat < 0.9) {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .albedo = vec3{
                            0.5 * (1 + rng.float(f64)),
                            0.5 * (1 + rng.float(f64)),
                            0.5 * (1 + rng.float(f64)),
                        },
                        .type = .metal,
                    } };
                } else {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .albedo = vec3{ 1.5, 0.0, 0.0 },
                        .type = .dieletric,
                    } };
                }
                i += 1;
            }
        }
    }

    list[i] = Sphere{ .center = vec3{ 0, 1, 0 }, .radius = 1.0, .material = Material{ .albedo = vec3{ 1.5, 0.0, 0.0 }, .type = .dieletric } };
    list[i + 1] = Sphere{ .center = vec3{ -1, 1, 0 }, .radius = 1.0, .material = Material{ .albedo = vec3{ 0.4, 0.2, 0.1 }, .type = .lambertian } };
    list[i + 2] = Sphere{ .center = vec3{ 1, 1, 0 }, .radius = 1.0, .material = Material{ .albedo = vec3{ 0.7, 0.6, 0.5 }, .type = .metal } };

    return list;
}

// "Now real glass has reflectivity that varies with angle look at a window at a steep angle
// and it becomes a mirror. There is a big ugly equation for that, but almost everybody uses a
// simple polynomial approximation by Christophe Schlick"
pub fn schlick(cos: f64, ref_idx: f64) f64 {
    const r0 = (1 - ref_idx) / (1 + ref_idx);
    const r = r0 * r0;
    return r + (1 - r) * math.pow(f64, 1 - cos, 5);
}
