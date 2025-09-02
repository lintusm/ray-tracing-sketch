const std = @import("std");
const vec = @import("vec.zig");
const vec3 = vec.vec3;
const ray = @import("ray.zig");
const obj = @import("objects.zig");
const Sphere = obj.Sphere;
const HitableList = obj.HitableList;
const HitRecord = obj.HitRecord;
const Camera = obj.Camera;

const float = f64;

pub fn color(r: ray.Ray, world: *obj.HitableList, rng: std.Random, depth: i32) vec3 {
    var rec: HitRecord = undefined;
    if (world.hit(r, 0.001, std.math.floatMax(f64), &rec)) {
        var scattered: ray.Ray = undefined;
        var attenuation: vec3 = undefined;
        if (depth < 10 and obj.scatter(r, rec, &attenuation, &scattered, rng))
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

const WIN_X: u32 = 1024;
const WIN_Y: u32 = 720;
const ALIAS: u8 = 4;

pub fn main() !void {
    var prng = std.Random.DefaultPrng.init(seed: {
        var seed: u64 = undefined;
        try std.posix.getrandom(std.mem.asBytes(&seed));
        break :seed seed;
    });
    const rng = prng.random();

    const hitable_spheres = [obj.SPHERE_ARR_LEN]Sphere{
        Sphere{ .center = vec3{ 0, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0.1, 0.2, 0.5 } } },
        Sphere{ .center = vec3{ 0, -100.5, -1 }, .radius = 100, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0.8, 0.8, 0.0 } } },
        Sphere{ .center = vec3{ 1, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.metal, .albedo = vec3{ 0.8, 0.6, 0.2 } } },
        //Sphere{ .center = vec3{ -1, 0, -1 }, .radius = 0.5, .material = obj.Material{ .type = obj.MaterialType.dieletric, .albedo = vec3{ 1.5, 0, 0 } } },
        // An interesting and easy trick with dielectric spheres is to note that if you use a negative
        // radius, the geometry is unaffected but the surface normal points inward, so it can be used
        // as a bubble to make a hollow glass sphere:
        //Sphere{ .center = vec3{ -1, 0, -1 }, .radius = -0.48, .material = obj.Material{ .type = obj.MaterialType.dieletric, .albedo = vec3{ 1.5, 0, 0 } } },
    };
    //const R = std.math.cos(std.math.pi / 4.0);
    // const hitable_spheres = [_]obj.Sphere{
    //     obj.Sphere{ .center = vec3{ -R, 0, -1 }, .radius = R, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 0, 0, 1 } } },
    //     obj.Sphere{ .center = vec3{ R, 0, -1 }, .radius = R, .material = obj.Material{ .type = obj.MaterialType.lambertian, .albedo = vec3{ 1, 0, 0 } } },
    // };
    //const hitable_spheres = obj.random_scene(rng);

    var world = HitableList{ .list = &hitable_spheres };

    const lookfrom = vec3{ 0, 0, 4 };
    const lookat = vec3{ 0, 0, -1 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    var cam = Camera.init(
        lookfrom,
        lookat,
        obj.VUP,
        std.math.pi * 0.20,
        aspect,
        1.0,
    );
    //const cam = Camera.init_fixed(90, aspect);

    // var cam = Camera{
    //     .origin = vec3{ 0, 0, 0 },
    //     .lower_left_deep_corner = vec3{ -2.0, -1.0, -1.0 },
    //     .horizontal = vec3{ 4.0, 0.0, 0.0 },
    //     .vertical = vec3{ 0.0, 2.0, 0.0 },
    // };

    try win_out(&cam, &world, rng);
}

const CAM_INC: f64 = 4.0;

inline fn win_out(cam: *Camera, world: *HitableList, rng: std.Random) !void {
    const rl = @import("raylib");
    rl.initWindow(WIN_X, WIN_Y, "raytracing-in-zig");
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    rl.setExitKey(.q);
    var redraw = true;
    while (!rl.windowShouldClose()) {
        if (!redraw) {
            if (rl.isKeyDown(.h)) {
                cam.translate(vec3{ -CAM_INC, 0.0, 0.0 });
                redraw = true;
            }
            if (rl.isKeyDown(.l)) {
                cam.translate(vec3{ CAM_INC, 0.0, 0.0 });
                redraw = true;
            }
            if (rl.isKeyDown(.j)) {
                cam.translate(vec3{ 0.0, -CAM_INC, 0.0 });
                redraw = true;
            }
            if (rl.isKeyDown(.k)) {
                cam.translate(vec3{ 0.0, CAM_INC, 0.0 });
                redraw = true;
            }
            if (rl.isKeyDown(.u)) {
                cam.translate(vec3{ 0.0, 0.0, CAM_INC });
                redraw = true;
            }
            if (rl.isKeyDown(.i)) {
                cam.translate(vec3{ 0.0, 0.0, -CAM_INC });
                redraw = true;
            }
        }

        rl.beginDrawing();
        defer rl.endDrawing();

        if (!redraw) continue;
        std.debug.print("> redraw_begin\n", .{});

        for (1..WIN_Y + 1) |prej| {
            const j = WIN_Y - prej;
            for (0..WIN_X) |i| {
                var col = vec.zero();
                for (0..ALIAS) |_| {
                    const u = (@as(f64, @floatFromInt(i)) + rng.float(f64)) / @as(f64, @floatFromInt(WIN_X));
                    const v = (@as(f64, @floatFromInt(j)) + rng.float(f64)) / @as(f64, @floatFromInt(WIN_Y));
                    const r = cam.get_ray(u, v, rng);
                    col += color(r, world, rng, 0);
                }

                col /= vec.eq3(@as(f64, @floatFromInt(ALIAS)));
                col = vec3{
                    std.math.sqrt(col[0]),
                    std.math.sqrt(col[1]),
                    std.math.sqrt(col[2]),
                };

                const ir: u8 = @intFromFloat(255.99 * col[0]);
                const ig: u8 = @intFromFloat(255.99 * col[1]);
                const ib: u8 = @intFromFloat(255.99 * col[2]);

                const posX: i32 = @intCast(i);
                const posY: i32 = @intCast(prej);
                const pixel_color = rl.Color.init(ir, ig, ib, 255);
                rl.drawPixel(posX, posY, pixel_color);
            }
        }
        std.debug.print("> redraw_done\n", .{});
        redraw = false;
    }

    std.debug.print("{any}\n", .{cam});
}

fn ppm_out(cam: *Camera, world: *HitableList, rng: std.Random) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var out_text = try std.ArrayList(u8).initCapacity(arena.allocator(), 1024);
    defer out_text.deinit();

    try out_text.appendSlice(try std.fmt.allocPrint(arena.allocator(), "P3\n{d} {d}\n255\n", .{ WIN_X, WIN_Y }));

    for (1..WIN_Y + 1) |prej| {
        const j = WIN_Y - prej;
        for (0..WIN_X) |i| {
            var col = vec.zero();
            for (0..ALIAS) |_| {
                const u = (@as(f64, @floatFromInt(i)) + rng.float(f64)) / @as(f64, @floatFromInt(WIN_X));
                const v = (@as(f64, @floatFromInt(j)) + rng.float(f64)) / @as(f64, @floatFromInt(WIN_Y));
                const r = cam.*.get_ray(u, v, rng);
                col += color(r, world, rng, 0);
            }

            col /= vec.eq3(@as(f64, @floatFromInt(ALIAS)));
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
