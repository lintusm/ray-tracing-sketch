const std = @import("std");
const ray = @import("ray.zig");
const obj = @import("objects.zig");
const vec3 = @Vector(3, f64);

// TODO: refactor
pub const y_rotation_box = struct {
    cos: f64,
    sin: f64,

    pub fn init(angle: f64) y_rotation_box {
        return y_rotation_box{
            .cos = std.math.cos(angle),
            .sin = std.math.sin(angle),
        };
    }

    pub fn hit(s: y_rotation_box, r: ray.Ray, t_min: f64, t_max: f64, rec: *obj.HitRecord, box: obj.AxisAlignBox) bool {
        const origin = vec3{
            s.cos * r.origin[0] - s.sin * r.origin[2],
            r.origin[1],
            s.sin * r.origin[0] + s.cos * r.origin[2],
        };

        const direction = vec3{
            s.cos * r.direction[0] - s.sin * r.origin[2],
            r.direction[1],
            s.sin * r.direction[0] + s.cos * r.origin[2],
        };

        const rotated_r = ray.Ray{
            .origin = origin,
            .direction = direction,
            .time = r.time,
        };
        var hit_face = false;
        if (!hit_face) for (box.xy_rect) |face| if (face.hit(rotated_r, t_min, t_max, rec)) {
            hit_face = true;
        };
        if (!hit_face) for (box.yz_rect) |face| if (face.hit(rotated_r, t_min, t_max, rec)) {
            hit_face = true;
        };
        if (!hit_face) for (box.xz_rect) |face| if (face.hit(rotated_r, t_min, t_max, rec)) {
            hit_face = true;
        };

        if (hit_face) {
            rec.*.p = vec3{
                s.cos * rec.p[0] - s.sin * rec.p[2],
                rec.p[1],
                s.cos * rec.p[0] + s.sin * rec.p[2],
            };
            rec.*.normal = vec3{
                s.cos * rec.normal[0] - s.sin * rec.normal[2],
                rec.normal[1],
                s.cos * rec.normal[0] + s.sin * rec.normal[2],
            };
            return true;
        }
        return false;
    }
};
