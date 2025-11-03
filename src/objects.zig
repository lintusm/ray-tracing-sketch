const std = @import("std");
const ut = @import("utils.zig");
const math = std.math;

const aabb = @import("ray.zig").aabb;
const Ray = @import("ray.zig").Ray;
const transformation = @import("transformations.zig");
const vec = @import("vec.zig");
const vec3 = vec.vec3;
const color = vec.vec3;

pub const VUP = vec3{ 0.0, 1.0, 0.0 };
const FUZZ_RADIUS: f64 = 2.0;

// water = 1.0
// glass = 1.3-1.7
// diamond = 2.4
//const DEFAULT_REFRACTION_INDEX: f64 = 1.3;

pub const HitRecord = struct {
    p: vec3,
    normal: vec3,
    t: f64,
    u: f64,
    v: f64,
    material: Material,
};

pub const TextureType = enum {
    Simple,
    Checkers,
    Perlin,
    Image,
    Interpolate,
};
pub const Texture = struct {
    color: color = vec3{ 0, 0, 0 },
    alter_colors: ?[3]vec3 = null,
    perlin: ?ut.Perlin = null,
    type: TextureType = .Simple,

    pub fn calc_texture(s: Texture, p: vec3) vec3 {
        switch (s.type) {
            .Simple => {
                return s.color;
            },
            .Checkers => {
                const acolor = if (s.alter_colors) |c| c[0] else color{ 0, 0, 0 };
                const sines = std.math.sin(p[0] * 10) * std.math.sin(p[1] * 10) * std.math.sin(p[2] * 10);

                if (sines < 0) return s.color else return acolor;
            },
            .Perlin => {
                const perlin = s.perlin orelse {
                    std.debug.print("ERROR: perlin texture type requeres perlin config\n", .{});
                    std.process.exit(1);
                };

                //return vec.eq3(0.5) * vec.eq3(1 + perlin.turb(p * vec.eq3(2), 7));
                //return vec.eq3(1) * vec.eq3(perlin.turb(p * vec.eq3(2), 7));
                return vec.eq3(0.5) * vec.eq3(1 + std.math.sin(4 + p[2] + 10 * perlin.turb(p, 7)));
            },
            .Image => {
                return vec3{ 1, 1, 0 };
            },
            .Interpolate => {
                return vec3{ 1, 1, 0 };
            },
        }
    }
};

pub const MaterialType = enum {
    lambertian,
    metal,
    // using albedo as the refraction index since a refracted like sphere has no color of it's own
    dieletric,
    diffuse_light,
};

pub const Material = struct {
    type: MaterialType = .lambertian,
    texture: Texture = Texture{},

    pub inline fn l(r: f64, g: f64, b: f64) Material {
        return Material{
            .texture = Texture{ .color = vec3{ r, g, b } },
        };
    }
};

pub const Line = struct {
    p: vec3,
    b: vec3,
    mat: Material = Material{
        .texture = Texture{
            .color = vec3{ 0, 0, 0 },
        },
        .type = .lambertian,
    },

    pub fn hit(s: Line, r: Ray, tmin: f64, tmax: f64, rec: *HitRecord) bool {
        // FIX:
        const e0 = s.b - r.origin;
        const e1 = s.p - r.origin;
        const D = vec.cross(e0, r.direction);
        if (vec.dot(D, r.direction) != 0) return false;

        const ldot = vec.dot(e0, r.direction);
        const rdot = vec.dot(e1, r.direction);

        if ((ldot < 0 and rdot > 0) or (ldot > 0 and rdot < 0)) return false;

        const t = vec.dot(e1, r.direction);
        if (t < tmin or t > tmax) return false;

        rec.*.t = t;
        //rec.material = s.mat;

        return true;
    }
};

pub const Circle = struct {
    center: vec3,
    normal: vec3,
    radius: f64,
    mat: Material,

    pub fn hit(s: Circle, r: Ray, tmin: f64, tmax: f64, rec: *HitRecord) bool {
        if (@abs(vec.dot(r.direction, s.normal)) == 1) return false;

        const t = (vec.dot(s.normal, s.center - r.origin)) / vec.dot(s.normal, r.direction);
        if (t < tmin or t > tmax) return false;

        const P = r.point_at_parameter(t);

        if (vec.len_squared(P - s.center) > s.radius * s.radius) return false;

        rec.*.normal = s.normal;
        rec.*.t = t;
        rec.*.p = P;
        rec.*.material = s.mat;

        return true;
    }
};

pub const AxisAlignBox = struct {
    pmin: vec3,
    pmax: vec3,
    xy_rect: [2]XYRectangle,
    xz_rect: [2]XZRectangle,
    yz_rect: [2]YZRectangle,

    pub inline fn dbox(p0: vec3, p1: vec3) AxisAlignBox {
        const yzmat = Material{ .texture = Texture{ .color = vec3{ 1, 0, 0 } } };
        const xymat = Material{ .texture = Texture{ .color = vec3{ 0, 1, 0 } } };
        const xzmat = Material{ .texture = Texture{ .color = vec3{ 0, 0, 1 } } };
        return AxisAlignBox{
            .pmin = p0,
            .pmax = p1,
            .xy_rect = .{
                .{ .x0 = p0[0], .x1 = p1[0], .y0 = p0[1], .y1 = p1[1], .k = p1[2], .mat = xymat },
                .{ .x0 = p0[0], .x1 = p1[0], .y0 = p0[1], .y1 = p1[1], .k = p0[2], .mat = xymat, .reverse_normal = true },
            },
            .xz_rect = .{
                .{ .x0 = p0[0], .x1 = p1[0], .z0 = p0[2], .z1 = p1[2], .k = p1[1], .mat = xzmat },
                .{ .x0 = p0[0], .x1 = p1[0], .z0 = p0[2], .z1 = p1[2], .k = p0[1], .mat = xzmat, .reverse_normal = true },
            },
            .yz_rect = .{
                .{ .y0 = p0[1], .y1 = p1[1], .z0 = p0[2], .z1 = p1[2], .k = p1[0], .mat = yzmat, .reverse_normal = true },
                .{ .y0 = p0[1], .y1 = p1[1], .z0 = p0[2], .z1 = p1[2], .k = p0[0], .mat = yzmat, .reverse_normal = true },
            },
        };
    }

    pub inline fn init(p0: vec3, p1: vec3, mat: Material) AxisAlignBox {
        return AxisAlignBox{
            .pmin = p0,
            .pmax = p1,
            .xy_rect = .{
                .{ .x0 = p0[0], .x1 = p1[0], .y0 = p0[1], .y1 = p1[1], .k = p1[2], .mat = mat },
                .{ .x0 = p0[0], .x1 = p1[0], .y0 = p0[1], .y1 = p1[1], .k = p0[2], .mat = mat, .reverse_normal = true },
            },
            .xz_rect = .{
                .{ .x0 = p0[0], .x1 = p1[0], .z0 = p0[2], .z1 = p1[2], .k = p1[1], .mat = mat },
                .{ .x0 = p0[0], .x1 = p1[0], .z0 = p0[2], .z1 = p1[2], .k = p0[1], .mat = mat, .reverse_normal = true },
            },
            .yz_rect = .{
                .{ .y0 = p0[1], .y1 = p1[1], .z0 = p0[2], .z1 = p1[2], .k = p1[0], .mat = mat, .reverse_normal = true },
                .{ .y0 = p0[1], .y1 = p1[1], .z0 = p0[2], .z1 = p1[2], .k = p0[0], .mat = mat, .reverse_normal = true },
            },
        };
    }
};

pub const XYRectangle = struct {
    x0: f64,
    x1: f64,
    y0: f64,
    y1: f64,
    k: f64,
    mat: Material,
    reverse_normal: bool = false,

    pub fn hit(s: XYRectangle, r: Ray, t0: f64, t1: f64, rec: *HitRecord) bool {
        const t: f64 = (s.k - r.origin[2]) / r.direction[2];
        if (t < t0 or t > t1) return false;
        const x = r.origin[0] + t * r.direction[0];
        const y = r.origin[1] + t * r.direction[1];

        if (x < s.x0 or x > s.x1 or y < s.y0 or y > s.y1) return false;

        rec.*.u = (x - s.x0) / (s.x1 - s.x0);
        rec.*.v = (y - s.y0) / (s.y1 - s.y0);
        rec.*.t = t;
        rec.*.material = s.mat;
        rec.*.p = r.point_at_parameter(t);
        rec.*.normal = if (s.reverse_normal) vec3{ 0, 0, -1 } else vec3{ 0, 0, 1 };
        return true;
    }

    pub fn bounding_box(s: XYRectangle, t0: f64, t1: f64, box: *aabb) bool {
        _ = t0;
        _ = t1;
        box.* = aabb{
            .min = vec3{ s.x0, s.y0, s.k - 0.0001 },
            .max = vec3{ s.x1, s.y1, s.k + 0.0001 },
        };
        return true;
    }
};

pub const XZRectangle = struct {
    x0: f64,
    x1: f64,
    z0: f64,
    z1: f64,
    k: f64,
    mat: Material,
    reverse_normal: bool = false,

    pub fn hit(s: XZRectangle, r: Ray, t0: f64, t1: f64, rec: *HitRecord) bool {
        const t: f64 = (s.k - r.origin[1]) / r.direction[1];
        if (t < t0 or t > t1) return false;
        const x = r.origin[0] + t * r.direction[0];
        const z = r.origin[2] + t * r.direction[2];

        if (x < s.x0 or x > s.x1 or z < s.z0 or z > s.z1) return false;

        rec.*.u = (x - s.x0) / (s.x1 - s.x0);
        rec.*.v = (z - s.z0) / (s.z1 - s.z0);
        rec.*.t = t;
        rec.*.material = s.mat;
        rec.*.p = r.point_at_parameter(t);
        rec.*.normal = if (s.reverse_normal) vec3{ 0, -1, 0 } else vec3{ 0, 1, 0 };
        return true;
    }

    pub fn bounding_box(s: XYRectangle, t0: f64, t1: f64, box: *aabb) bool {
        _ = t0;
        _ = t1;
        box.* = aabb{
            .min = vec3{ s.x0, s.z0, s.k - 0.0001 },
            .max = vec3{ s.x1, s.z1, s.k + 0.0001 },
        };
        return true;
    }
};

pub const YZRectangle = struct {
    y0: f64,
    y1: f64,
    z0: f64,
    z1: f64,
    k: f64,
    mat: Material,
    reverse_normal: bool = false,

    pub fn hit(s: YZRectangle, r: Ray, t0: f64, t1: f64, rec: *HitRecord) bool {
        const t: f64 = (s.k - r.origin[0]) / r.direction[0];
        if (t < t0 or t > t1) return false;
        const y = r.origin[1] + t * r.direction[1];
        const z = r.origin[2] + t * r.direction[2];

        if (z < s.z0 or z > s.z1 or y < s.y0 or y > s.y1) return false;

        rec.*.u = (y - s.y0) / (s.y1 - s.y0);
        rec.*.v = (z - s.z0) / (s.z1 - s.z0);
        rec.*.t = t;
        rec.*.material = s.mat;
        rec.*.p = r.point_at_parameter(t);
        rec.*.normal = if (s.reverse_normal) vec3{ -1, 0, 0 } else vec3{ 1, 0, 0 };
        return true;
    }

    pub fn bounding_box(s: XYRectangle, t0: f64, t1: f64, box: *aabb) bool {
        _ = t0;
        _ = t1;
        box.* = aabb{
            .min = vec3{ s.x0, s.y0, s.k - 0.0001 },
            .max = vec3{ s.x1, s.y1, s.k + 0.0001 },
        };
        return true;
    }
};

// TODO:
pub const Polygon = struct {
    vertexes: []const vec3,
    face_index: []const usize,
    vertex_index: []const usize,
    num_faces: usize,
};
// NOTE: row oriented rotation matrix
pub inline fn transform_vertexes(vertex_arr: []const vec3, len: usize, tvec: vec3, rmat: [3]vec3) [len]vec3 {
    var res: [len]vec3 = undefined;
    for (vertex_arr, 0..) |v, i| {
        const t = vec3{
            tvec[0] + rmat[0][0] * v[0] + rmat[1][0] * v[1] + rmat[2][0] * v[2],
            tvec[1] + rmat[0][1] * v[0] + rmat[1][1] * v[1] + rmat[2][1] * v[2],
            tvec[2] + rmat[0][2] * v[0] + rmat[1][2] * v[1] + rmat[2][2] * v[2],
        };
        res[i] = t;
    }
    return res;
}

pub const TriangleMesh = struct {
    vertexes: []const vec3,
    vertex_index: []const [3]usize,
    num_faces: usize,

    pub inline fn points(s: TriangleMesh, col: vec3) []Sphere {
        var pts: [12]Sphere = undefined;
        for (s.vertexes, 0..) |vs, i| pts[i] = Sphere.Point(vs, col);
        return &pts;
    }
    // intended for debug purposes
    pub inline fn dfaces(s: TriangleMesh) []Triangle {
        var triangles: [12]Triangle = undefined;
        for (s.vertex_index, 0..) |tvs, i| {
            const mat = switch (i) {
                0, 1, 6, 7 => Material{ .texture = Texture{ .color = vec3{ 0, 0, 1 } } },
                2, 3, 8, 9 => Material{ .texture = Texture{ .color = vec3{ 1, 0, 0 } } },
                4, 5, 10, 11 => Material{ .texture = Texture{ .color = vec3{ 0, 1, 0 } } },
                else => unreachable,
            };
            triangles[i] = Triangle{
                .vertexes = [3]vec3{
                    s.vertexes[tvs[0]],
                    s.vertexes[tvs[1]],
                    s.vertexes[tvs[2]],
                },
                .material = mat,
            };
        }
        return &triangles;
    }
    pub inline fn faces(s: TriangleMesh, mat: Material) []Triangle {
        // TODO: Review num faces
        var triangles: [12]Triangle = undefined;
        for (s.vertex_index, 0..) |tvs, i| {
            triangles[i] = Triangle{
                .vertexes = [3]vec3{
                    s.vertexes[tvs[0]],
                    s.vertexes[tvs[1]],
                    s.vertexes[tvs[2]],
                },
                .material = mat,
            };
        }
        return &triangles;
    }
};

pub const Rect = struct {
    triangles: [2]Triangle,

    pub inline fn init(a: vec3, b: vec3, c: vec3, d: vec3, comptime mat: Material) Rect {
        return Rect{ .triangles = [2]Triangle{
            Triangle{ .material = mat, .vertexes = [3]vec3{ d, b, c } },
            Triangle{ .material = mat, .vertexes = [3]vec3{ b, c, a } },
        } };
    }
};

pub const Box = struct {
    triangles: [12]Triangle,
    pub inline fn dbox(x: f64, y: f64, z: f64, w: f64, h: f64, d: f64) Box {
        const xmat = Material{
            .type = .lambertian,
            .texture = Texture{
                .color = vec3{ 1, 0, 0 },
            },
        };
        const ymat = Material{
            .type = .lambertian,
            .texture = Texture{
                .color = vec3{ 0, 1, 0 },
            },
        };
        const zmat = Material{
            .type = .lambertian,
            .texture = Texture{
                .color = vec3{ 0, 0, 1 },
            },
        };
        return Box{
            .triangles = [12]Triangle{
                // front
                .{
                    .material = zmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z },
                        vec3{ x, y - h, z },
                        vec3{ x + w, y - h, z },
                    },
                },
                .{
                    .material = zmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z },
                        vec3{ x + w, y - h, z },
                        vec3{ x + w, y, z },
                    },
                },
                // right
                .{
                    .material = xmat,
                    .vertexes = [3]vec3{
                        vec3{ x + w, y, z },
                        vec3{ x + w, y - h, z },
                        vec3{ x + w, y, z - d },
                    },
                },
                .{
                    .material = xmat,
                    .vertexes = [3]vec3{
                        vec3{ x + w, y - h, z - d },
                        vec3{ x + w, y, z - d },
                        vec3{ x + w, y - h, z },
                    },
                },
                // top
                .{
                    .material = ymat,
                    .vertexes = [3]vec3{
                        vec3{ x + w, y, z - d },
                        vec3{ x, y, z },
                        vec3{ x + w, y, z },
                    },
                },
                .{
                    .material = ymat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z - d },
                        vec3{ x, y, z },
                        vec3{ x + w, y, z - d },
                    },
                },
                // back
                .{
                    .material = zmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z - d },
                        vec3{ x + w, y - h, z - d },
                        vec3{ x + w, y, z - d },
                    },
                },
                .{
                    .material = zmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z - d },
                        vec3{ x, y - h, z - d },
                        vec3{ x + w, y - h, z - d },
                    },
                },
                //  left
                .{
                    .material = xmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z },
                        vec3{ x, y, z - d },
                        vec3{ x, y - h, z },
                    },
                },
                .{
                    .material = xmat,
                    .vertexes = [3]vec3{
                        vec3{ x, y, z - d },
                        vec3{ x, y - h, z - d },
                        vec3{ x, y - h, z },
                    },
                },
                // bot
                .{
                    .material = ymat,
                    .vertexes = [3]vec3{
                        vec3{ x, y - h, z - d },
                        vec3{ x, y - h, z },
                        vec3{ x + w, y - h, z - d },
                    },
                },
                .{
                    .material = ymat,
                    .vertexes = [3]vec3{
                        vec3{ x + w, y - h, z - d },
                        vec3{ x, y - h, z },
                        vec3{ x + w, y - h, z },
                    },
                },
            },
        };
    }
    pub fn init(x: f64, y: f64, z: f64, w: f64, h: f64, d: f64, mat: Material) Box {
        var t: [12]Triangle = undefined;
        // front
        t[0] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z },
                vec3{ x + w, y - h, z },
                vec3{ x, y - h, z },
            },
        };
        t[1] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z },
                vec3{ x + w, y - h, z },
                vec3{ x + w, y, z },
            },
        };
        // right !!
        t[2] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x + w, y, z },
                vec3{ x + w, y, z - d },
                vec3{ x + w, y - h, z },
            },
        };
        t[3] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x + w, y, z - d },
                vec3{ x + w, y - h, z },
                vec3{ x + w, y - h, z - d },
            },
        };
        // top
        t[4] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z },
                vec3{ x + w, y, z - d },
                vec3{ x + w, y, z },
            },
        };
        t[5] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z - d },
                vec3{ x, y, z },
                vec3{ x + w, y, z - d },
            },
        };
        //  left
        t[6] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z },
                vec3{ x, y - h, z },
                vec3{ x, y, z - d },
            },
        };
        t[7] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z - d },
                vec3{ x, y - h, z },
                vec3{ x, y - h, z - d },
            },
        };
        // back
        t[8] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z - d },
                vec3{ x + w, y - h, z - d },
                vec3{ x + w, y, z - d },
            },
        };
        t[9] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y, z - d },
                vec3{ x, y - h, z - d },
                vec3{ x + w, y - h, z - d },
            },
        };
        // bot
        t[10] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x, y - h, z - d },
                vec3{ x, y - h, z },
                vec3{ x + w, y - h, z - d },
            },
        };
        t[11] = Triangle{
            .material = mat,
            .vertexes = [3]vec3{
                vec3{ x + w, y - h, z - d },
                vec3{ x, y - h, z },
                vec3{ x + w, y - h, z },
            },
        };
        return Box{ .triangles = t };
    }
};

pub const Triangle = struct {
    // TODO: shading
    // https://www.scratchapixel.com/lessons/3d-basic-rendering/ray-tracing-rendering-a-triangle/barycentric-coordinates.html
    vertexes: [3]vec3,
    material: Material,
    pub fn hit(s: Triangle, r: Ray, t_min: f64, t_max: f64, rec: *HitRecord) bool {
        // moller-trumbore algorithm
        // NOTE: would be better to c1ache the barycentric variables
        const v0v1 = s.vertexes[1] - s.vertexes[0];
        const v0v2 = s.vertexes[2] - s.vertexes[0];
        const pvec = vec.cross(r.direction, v0v2);
        const det: f64 = vec.dot(v0v1, pvec);

        if (@abs(det) < 0.001) return false;

        const idet = 1 / det;

        const tvec = r.origin - s.vertexes[0];
        const u = vec.dot(tvec, pvec) * idet;
        if (u < 0 or u > 1) return false;

        const qvec = vec.cross(tvec, v0v1);
        const v = vec.dot(r.direction, qvec) * idet;
        if (v < 0 or u + v > 1) return false;
        const t = vec.dot(v0v2, qvec) * idet;
        const P = s.vertexes[0] * vec.eq3(u) + s.vertexes[1] * vec.eq3(v) + s.vertexes[2] * vec.eq3(t);
        const x = vec.dot(P - r.origin, r.direction);
        if (x > t_max or x < t_min) return false;
        rec.*.t = x;
        rec.*.p = P;
        rec.*.u = u;
        rec.*.v = v;

        rec.*.normal = vec.eq3(0);
        if (s.material.texture.type == .Interpolate) {
            const sh = s.material.texture.alter_colors.?;
            rec.*.material = Material{ .type = .lambertian, .texture = Texture{ .color = vec.eq3(t) * sh[0] + vec.eq3(u) * sh[1] + vec.eq3(v) * sh[2] } };
        } else {
            rec.*.material = s.material;
        }
        return true;
    }
};

pub const LinearMovingSphere = struct {
    c0: vec3,
    c1: vec3,
    t0: f64,
    t1: f64,
    radius: f64,
    material: Material,

    pub fn center(s: LinearMovingSphere, t: f64) vec3 {
        return s.c0 + vec.eq3((t - s.t0) / (s.t1 - s.t0)) * (s.c1 - s.c0);
    }

    pub fn hit(s: LinearMovingSphere, r: Ray, t_min: f64, t_max: f64, rec: *HitRecord) bool {
        const oc = r.origin - s.center(r.time);
        const a = vec.dot(r.direction, r.direction);
        const b = vec.dot(oc, r.direction);
        const c = vec.dot(oc, oc) - s.radius * s.radius;
        const discriminant = b * b - a * c;

        if (discriminant > 0.0) {
            var temp = (-b - std.math.sqrt(discriminant)) / a;
            if (temp < t_max and temp > t_min) {
                rec.*.t = temp;
                rec.*.p = r.point_at_parameter(rec.t);
                rec.*.normal = (rec.p - s.center(r.time)) / vec.eq3(s.radius);
                rec.*.material = s.material;
                return true;
            }
            temp = (-b + std.math.sqrt(discriminant)) / a;
            if (temp < t_max and temp > t_min) {
                rec.*.t = temp;
                rec.*.p = r.point_at_parameter(rec.t);
                rec.*.normal = (rec.p - s.center(r.time)) / vec.eq3(s.radius);
                rec.*.material = s.material;
                return true;
            }
        }
        return false;
    }

    pub fn bounding_box(box0: aabb, box1: aabb) aabb {
        const small = vec3{
            if (box0.min.x < box1.min.x) box0.min.x else box1.min.x,
            if (box0.min.y < box1.min.y) box0.min.y else box1.min.y,
            if (box0.min.z < box1.min.z) box0.min.z else box1.min.z,
        };
        const big = vec3{
            if (box0.max.x > box1.max.x) box0.max.x else box1.max.x,
            if (box0.max.y > box1.max.y) box0.max.y else box1.max.y,
            if (box0.max.z > box1.max.z) box0.max.z else box1.max.z,
        };
        return aabb{ .min = small, .max = big };
    }
};

pub const Sphere = struct {
    center: vec3,
    radius: f64,
    material: Material,

    pub inline fn Point(pos: vec3, col: vec3) Sphere {
        return Sphere{
            .center = pos,
            .radius = 0.04,
            .material = Material{ .texture = Texture{ .color = col } },
        };
    }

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
    pub fn bounding_box(s: Sphere, box: *aabb) bool {
        box = aabb{
            .min = s.center - vec.eq3(s.radius),
            .max = s.center + vec.eq3(s.radius),
        };
        return true;
    }
};

pub const HitableList = struct {
    sphere_list: ?[]const Sphere = null,
    linear_sphere_list: ?[]const LinearMovingSphere = null,
    circles: ?[]const Circle = null,

    lines: ?[]const Line = null,

    triangle_list: ?[]const Triangle = null,
    //polygons: ?[]const Polygon = null,

    // NOTE: eventually substitute for polygons
    xy_rect: ?[]const XYRectangle = null,
    xz_rect: ?[]const XZRectangle = null,
    yz_rect: ?[]const YZRectangle = null,
    AABox: ?[]const AxisAlignBox = null,
    rects: ?[]const Rect = null,
    boxes: ?[]const Box = null,

    options: struct {
        background: vec3 = vec3{ 1, 1, 1 },
        default_emmited: vec3 = vec3{ 0, 0, 0 },
        max_depth: i32 = 20,
        // TODO: camera
    } = .{},

    pub fn hit(s: HitableList, r: Ray, t_min: f64, t_max: f64, record: *HitRecord) bool {
        var tmp_rec: HitRecord = undefined;
        var hit_something = false;
        var closest_so_far = t_max;

        if (s.triangle_list) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.lines) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.circles) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };

        if (s.sphere_list) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };

        if (s.rects) |list| for (list) |ob| {
            for (ob.triangles) |t|
                if (t.hit(r, t_min, closest_so_far, &tmp_rec)) {
                    hit_something = true;
                    closest_so_far = tmp_rec.t;
                    record.* = tmp_rec;
                };
        };
        if (s.boxes) |list| for (list) |ob| {
            for (ob.triangles) |t| {
                if (t.hit(r, t_min, closest_so_far, &tmp_rec)) {
                    hit_something = true;
                    closest_so_far = tmp_rec.t;
                    record.* = tmp_rec;
                }
            }
        };
        if (s.linear_sphere_list) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.triangle_list) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.xy_rect) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.xz_rect) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.yz_rect) |list| for (list) |ob| {
            if (ob.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            }
        };
        if (s.AABox) |list| for (list) |ob| {
            for (ob.xy_rect) |face| if (face.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            };
            for (ob.yz_rect) |face| if (face.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            };
            for (ob.xz_rect) |face| if (face.hit(r, t_min, closest_so_far, &tmp_rec)) {
                hit_something = true;
                closest_so_far = tmp_rec.t;
                record.* = tmp_rec;
            };
        };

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
            attenuation.* = rec.material.texture.calc_texture(rec.p);
            return true;
        },
        .metal => {
            const reflected = vec.reflect(vec.unit_of(r_in.direction), rec.normal);
            // Adds randomness to the reflected vector
            // BROKEN:
            //const reflected = vec.reflect(vec.unit_of(r_in.direction), rec.normal) + vec.eq3(FUZZ_RADIUS) * vec.random_in_unit_sphere(rng);
            scattered.* = Ray{
                .origin = rec.p,
                .direction = reflected,
            };
            attenuation.* = rec.material.texture.calc_texture(rec.p);
            return vec.dot(scattered.direction, rec.normal) > 0;
        },
        .dieletric => {
            attenuation.* = vec3{ 1.0, 1.0, 1.0 };
            const ref_idx = rec.material.texture.color[0];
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
        .diffuse_light => {
            return false;
        },
    };
}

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

    time0: f64,
    time1: f64,

    pub fn init(
        lookfrom: vec3,
        lookat: vec3,
        vup: vec3,
        vfov: f64,
        aspect: f64,
        aperture: f64,
        focus_dist: f64,
        time0: f64,
        time1: f64,
    ) Camera {
        // degree to radians conversion
        //const theta = vfov * math.pi / 180;
        const theta = vfov;
        const half_height = math.tan(theta / 2);
        const half_width = aspect * half_height;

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

            .time0 = time0,
            .time1 = time1,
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
        const rd = vec.eq3(s.lens_radius) * vec.random_in_unit_sphere(rng);
        const offset = s.u * vec.eq3(rd[0]) + s.v * vec.eq3(rd[1]);
        const time = s.time0 + rng.float(f64) * (s.time1 - s.time0);
        return Ray{
            .origin = s.origin + offset,
            .direction = s.lower_left_deep_corner + vec.eq3(u) * s.horizontal + vec.eq3(v) * s.vertical - s.origin - offset,
            .time = time,
        };
        // return Ray{
        //     .origin = s.origin,
        //     .direction = s.lower_left_deep_corner + vec.eq3(u) * s.horizontal + vec.eq3(v) * s.vertical - s.origin,
        // };
    }
};

pub const bvh_sphere_node = struct {
    box: aabb,
    left: *Sphere,
    right: *Sphere,

    pub fn hit(s: bvh_sphere_node, r: *Ray, t_min: f64, t_max: f64, rec: *HitRecord) bool {
        if (s.box.hit(r.*, t_min, t_max)) {
            var l_rec: HitRecord = undefined;
            var r_rec: HitRecord = undefined;

            const hit_left = s.left.hit(r, t_min, t_max, &l_rec);
            const hit_right = s.right.hit(r, t_min, t_max, &r_rec);

            if (hit_left and hit_right) {
                if (l_rec.t < r_rec.t) rec = l_rec else rec = r_rec;
                return true;
            } else if (hit_left) {
                rec = l_rec;
                return true;
            } else if (hit_right) {
                rec = r_rec;
                return true;
            } else return false;
        } else return false;
    }
    pub fn bounding_box(s: bvh_sphere_node, b: *aabb) bool {
        b.* = s.box;
        return true;
    }
};

// "Now real glass has reflectivity that varies with angle look at a window at a steep angle
// and it becomes a mirror. There is a big ugly equation for that, but almost everybody uses a
// simple polynomial approximation by Christophe Schlick"
pub fn schlick(cos: f64, ref_idx: f64) f64 {
    const r0 = (1 - ref_idx) / (1 + ref_idx);
    const r = r0 * r0;
    return r + (1 - r) * math.pow(f64, 1 - cos, 5);
}
