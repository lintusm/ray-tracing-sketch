const std = @import("std");
const vec = @import("vec.zig");
const vec3 = vec.vec3;
const ray = @import("ray.zig");
const obj = @import("objects.zig");

const float = f64;

pub fn color(r: ray.Ray, world: *obj.HitableList, rng: std.Random, depth: i32) vec3 {
    var rec: obj.HitRecord = undefined;
    if (world.hit(r, 0.001, std.math.floatMax(f64), &rec)) {
        var scattered: ray.Ray = undefined;
        var attenuation: vec3 = undefined;
        if (depth < 20 and obj.scatter(r, rec, &attenuation, &scattered, rng))
            return attenuation * color(scattered, world, rng, depth + 1)
        else
            return vec3{ 0, 0, 0 };
    } else {
        // lerp
        // const unit = vec.unit_of(r.direction);
        // const t = 0.5 * (unit[1] + 1.0);
        // return vec.eq3(1.0 - t) * vec3{ 1, 1, 1 } + vec.eq3(t) * vec3{ 0.5, 0.7, 1.0 };
        return vec.eq3(0.8);
    }
}

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var out_text = try std.ArrayList(u8).initCapacity(arena.allocator(), 1024);
    defer out_text.deinit();

    const nx = 400;
    const ny = 200;
    const ns = 20;

    var prng = std.Random.DefaultPrng.init(seed: {
        var seed: u64 = undefined;
        try std.posix.getrandom(std.mem.asBytes(&seed));
        break :seed seed;
    });

    const rng = prng.random();

    try out_text.appendSlice(try std.fmt.allocPrint(arena.allocator(), "P3\n{d} {d}\n255\n", .{ nx, ny }));

    const hitable_spheres = [_]obj.Sphere{
        obj.Sphere{ .center = vec3{ 0, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0.1, 0.2, 0.5 } } },
        obj.Sphere{ .center = vec3{ 0, -100.5, -1 }, .radius = 100, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0.8, 0.8, 0.0 } } },
        obj.Sphere{ .center = vec3{ 1, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.metal, .albedo = vec3{ 0.8, 0.6, 0.2 } } },
        obj.Sphere{ .center = vec3{ -1, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.dieletric, .albedo = vec3{ 1.5, 0, 0 } } },
        // An interesting and easy trick with dielectric spheres is to note that if you use a negative
        // radius, the geometry is unaffected but the surface normal points inward, so it can be used
        // as a bubble to make a hollow glass sphere:
        obj.Sphere{ .center = vec3{ -1, 0, -1 }, .radius = -0.48, .material = obj.Material{ .type = obj.MaterialType.dieletric, .albedo = vec3{ 1.5, 0, 0 } } },
    };

    //const R = std.math.cos(std.math.pi / 4.0);
    // const hitable_spheres = [_]obj.Sphere{
    //     obj.Sphere{ .center = vec3{ -R, 0, -1 }, .radius = R, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0, 0, 1 } } },
    //     obj.Sphere{ .center = vec3{ R, 0, -1 }, .radius = R, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 1, 0, 0 } } },
    // };

    //var world = obj.HitableList{ .list = &hitable_spheres };
    //const hitable_spheres = obj.random_scene(rng);
    var world = obj.HitableList{ .list = &hitable_spheres };

    const lookfrom = vec3{ 2, 2, 2 };
    const lookat = vec3{ 0, 0, -1 };
    const aspect: f64 = @as(f64, @floatFromInt(nx)) / @as(f64, @floatFromInt(ny));
    var cam = obj.Camera.init(
        lookfrom,
        lookat,
        vec3{ 0, 1, 0 },
        std.math.pi / 6.0,
        aspect,
        1.0,
        vec.len(lookfrom - lookat),
    );

    //const cam = obj.Camera.init_fixed(90, aspect);

    // var cam = obj.Camera{
    //     .origin = vec3{ 0, 0, 0 },
    //     .lower_left_deep_corner = vec3{ -2.0, -1.0, -1.0 },
    //     .horizontal = vec3{ 4.0, 0.0, 0.0 },
    //     .vertical = vec3{ 0.0, 2.0, 0.0 },
    // };

    for (1..ny + 1) |prej| {
        for (0..nx) |i| {
            const j = ny - prej;

            var col = vec.zero();
            for (0..ns) |_| {
                const u = (@as(f64, @floatFromInt(i)) + rng.float(f64)) / @as(f64, @floatFromInt(nx));
                const v = (@as(f64, @floatFromInt(j)) + rng.float(f64)) / @as(f64, @floatFromInt(ny));
                const r = cam.get_ray(u, v, rng);
                col += color(r, &world, rng, 0);
            }

            col /= vec.eq3(@as(f64, @floatFromInt(ns)));
            col = vec3{
                std.math.sqrt(col[0]),
                std.math.sqrt(col[1]),
                std.math.sqrt(col[2]),
            };

            const ir: i32 = @intFromFloat(255.99 * col[0]);
            const ig: i32 = @intFromFloat(255.99 * col[1]);
            const ib: i32 = @intFromFloat(255.99 * col[2]);

            try out_text.appendSlice(try std.fmt.allocPrint(arena.allocator(), "{d} {d} {d}\n", .{ ir, ig, ib }));
        }
    }
    var file = try std.fs.cwd().createFile("img.ppm", .{});
    defer file.close();
    try file.writeAll(out_text.items);
}

test "cross_product_simple" {
    const v1 = vec3{ 1, 2, 3 };
    const v2 = vec3{ 1, 5, 7 };

    const a = vec.cross(v1, v2);
    const r = vec3{ -1, -4, 3 };
    try std.testing.expectEqual(r, a);
}
