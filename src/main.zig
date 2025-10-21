const std = @import("std");
const vec = @import("vec.zig");
const scene = @import("scenes.zig");
const ray = @import("ray.zig");
const obj = @import("objects.zig");

const HitableList = obj.HitableList;
const HitRecord = obj.HitRecord;
const Camera = obj.Camera;

const vec3 = vec.vec3;

pub fn main() !void {
    var prng = std.Random.DefaultPrng.init(seed: {
        var seed: u64 = undefined;
        try std.posix.getrandom(std.mem.asBytes(&seed));
        break :seed seed;
    });
    const rng = prng.random();
    var world = HitableList{};
    var cam: Camera = undefined;

    scene.two_checker_spheres(&world, &cam, rng);

    try win_out(&cam, &world, rng);
}

pub fn color(r: ray.Ray, world: *HitableList, rng: std.Random, depth: i32) vec3 {
    var rec: HitRecord = undefined;
    if (world.hit(r, 0.001, std.math.floatMax(f64), &rec)) {
        var scattered: ray.Ray = undefined;
        var attenuation: vec3 = undefined;
        const emmited = if (rec.material.type == .diffuse_light)
            rec.material.texture.calc_texture(rec.p)
        else
            world.options.default_emmited;
        if (depth < world.options.max_depth and obj.scatter(r, rec, &attenuation, &scattered, rng))
            return emmited + attenuation * color(scattered, world, rng, depth + 1)
        else
            return emmited;
    } else {
        // lerp
        // const unit = vec.unit_of(r.direction);
        // const t = 0.5 * (unit[1] + 1.0);
        // return vec.eq3(1.0 - t) * vec3{ 1, 1, 1 } + vec.eq3(t) * vec3{ 0.5, 0.7, 1.0 };
        return world.options.background;
    }
}

const CAM_INC: f64 = 4.0;

inline fn win_out(cam: *Camera, world: *HitableList, rng: std.Random) !void {
    const rl = @import("raylib");
    rl.initWindow(scene.WIN_X, scene.WIN_Y, "raytracing-in-zig");
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    //rl.toggleFullscreen();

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

        for (1..scene.WIN_Y + 1) |prej| {
            const j = scene.WIN_Y - prej;
            for (0..scene.WIN_X) |i| {
                var col = vec.zero();
                for (0..scene.ALIAS) |_| {
                    const u = (@as(f64, @floatFromInt(i)) + rng.float(f64)) / @as(f64, @floatFromInt(scene.WIN_X));
                    const v = (@as(f64, @floatFromInt(j)) + rng.float(f64)) / @as(f64, @floatFromInt(scene.WIN_Y));
                    const r = cam.get_ray(u, v, rng);
                    col += color(r, world, rng, 0);
                }

                col /= vec.eq3(@as(f64, @floatFromInt(scene.ALIAS)));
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
}

fn ppm_out(cam: *Camera, world: *HitableList, rng: std.Random) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    var out_text = try std.ArrayList(u8).initCapacity(arena.allocator(), 1024);
    defer out_text.deinit();

    try out_text.appendSlice(try std.fmt.allocPrint(arena.allocator(), "P3\n{d} {d}\n255\n", .{ scene.WIN_X, scene.WIN_Y }));

    for (1..scene.WIN_Y + 1) |prej| {
        const j = scene.WIN_Y - prej;
        for (0..scene.WIN_X) |i| {
            var col = vec.zero();
            for (0..scene.ALIAS) |_| {
                const u = (@as(f64, @floatFromInt(i)) + rng.float(f64)) / @as(f64, @floatFromInt(scene.WIN_X));
                const v = (@as(f64, @floatFromInt(j)) + rng.float(f64)) / @as(f64, @floatFromInt(scene.WIN_Y));
                const r = cam.*.get_ray(u, v, rng);
                col += color(r, world, rng, 0);
            }

            col /= vec.eq3(@as(f64, @floatFromInt(scene.ALIAS)));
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
