const std = @import("std");
const vec = @import("vec.zig");
const obj = @import("objects.zig");
const ut = @import("utils.zig");
const tf = @import("transformations.zig");

const Camera = obj.Camera;
const Box = obj.Box;
const Rect = obj.Rect;
const Sphere = obj.Sphere;
const XYRect = obj.XYRectangle;
const LMS = obj.LinearMovingSphere;
const Triangle = obj.Triangle;

const Material = obj.Material;
const MaterialType = obj.MaterialType;
const Texture = obj.Texture;

const vec3 = @Vector(3, f64);
const Scene = obj.HitableList;

pub const WIN_X: u32 = 800;
pub const WIN_Y: u32 = 400;
pub const ALIAS: u32 = 80;

pub inline fn shading_trig(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 0, 2, 8 };
    const lookat = vec3{ 0, 2, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, vec3{ 0, 1, 0 }, std.math.pi / 8.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(1);
    world.triangle_list = &[_]Triangle{
        Triangle{
            .vertexes = [3]vec3{
                vec3{ 3, 1, 0 },
                vec3{ 2, 3, 0 },
                vec3{ 1, 1, 0 },
            },
            .material = Material{
                .texture = Texture{
                    .type = .Shading,
                    .alter_colors = [3]vec3{
                        vec3{ 0, 0, 1 },
                        vec3{ 1, 0, 0 },
                        vec3{ 0, 1, 0 },
                    },
                },
            },
        },
        Triangle{
            .vertexes = [3]vec3{
                vec3{ -1, 1, 0 },
                vec3{ -2, 3, 0 },
                vec3{ -3, 1, 0 },
            },
            .material = Material{
                .texture = Texture{
                    .type = .Shading,
                    .alter_colors = [3]vec3{
                        vec3{ 1, 0, 0 },
                        vec3{ 0, 1, 0 },
                        vec3{ 0, 0, 1 },
                    },
                },
            },
        },
    };
}
pub inline fn axis_lines(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 2, 0, 4 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, vec3{ 0, 1, 0 }, std.math.pi / 8.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(1);
    world.lines = &[_]obj.Line{
        .{
            .p = vec3{ 10, 0, 0 },
            .b = vec3{ -10, 0, 0 },
        },
        .{
            .p = vec3{ 0, 10, 0 },
            .b = vec3{ 0, -10, 0 },
        },
        .{
            .p = vec3{ 0, 0, 10 },
            .b = vec3{ 0, 0, -10 },
        },
    };
}
pub inline fn double_disk(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 4, 2, 8 };
    const lookat = vec3{ 0, 2, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, vec3{ 0, 1, 0 }, std.math.pi / 8.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(0.8);
    world.circles = &[_]obj.Circle{
        .{
            .center = vec3{ 0, 2, 1 },
            .normal = vec3{ 0, 0, -1 },
            .radius = 1,
            .mat = Material{
                .texture = Texture{
                    .color = .{ 1, 0, 0 },
                },
                .type = .lambertian,
            },
        },
        .{
            .center = vec3{ 0, 2, 0 },
            .normal = vec3{ 0, 0, -1 },
            .radius = 2,
            .mat = Material{
                .texture = Texture{
                    .color = .{ 0, 0, 1 },
                },
                .type = .lambertian,
            },
        },
    };

    world.lines = &[_]obj.Line{
        obj.Line{
            .p = vec3{ 0, 0, 10 },
            .b = vec3{ 0, 0, -10 },
        },
    };
}
pub inline fn two_checker_spheres(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 13, 2, 3 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, vec3{ 0, 1, 0 }, std.math.pi / 8.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(1);

    const mat = Material{ .texture = .{ .color = vec3{ 0.2, 0.3, 0.1 }, .alter_color = vec3{ 0.9, 0.9, 0.9 }, .type = .Checkers } };

    world.*.sphere_list = &[_]Sphere{
        Sphere{ .center = vec3{ 0, -10, 0 }, .radius = 10, .material = mat },
        Sphere{ .center = vec3{ 0, 10, 0 }, .radius = 10, .material = mat },
    };
}

pub inline fn random_spheres(world: *Scene, cam: *Camera, rng: std.Random) void {
    const n: usize = 500;
    var list: [n]Sphere = undefined;
    // ground
    list[0] = Sphere{ .center = vec3{ 0, -1000, 0 }, .radius = 1000, .material = Material{ .texture = Texture{ .color = vec3{ 0.5, 0.5, 0.5 } }, .type = .lambertian } };
    var i: usize = 1;

    for (0..21) |ai| {
        const a: f64 = @floatFromInt(@as(i32, @intCast(ai)) - 10);
        for (0..21) |bi| {
            const b: f64 = @floatFromInt(@as(i32, @intCast(bi)) - 10);
            const center = vec3{ a + 0.9 * rng.float(f64), 0.2, b + 0.9 * rng.float(f64) };
            if (vec.len(center - vec3{ 4, 0.2, 0 }) > 0.9) {
                const choose_mat = rng.float(f64);
                if (choose_mat < 0.8) {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .texture = .{
                            .color = vec3{
                                rng.float(f64) * rng.float(f64),
                                rng.float(f64) * rng.float(f64),
                                rng.float(f64) * rng.float(f64),
                            },
                        },
                        .type = .lambertian,
                    } };
                } else if (choose_mat < 0.9) {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .texture = .{
                            .color = vec3{
                                0.5 * (1 + rng.float(f64)),
                                0.5 * (1 + rng.float(f64)),
                                0.5 * (1 + rng.float(f64)),
                            },
                        },
                        .type = .metal,
                    } };
                } else {
                    list[i] = Sphere{ .center = center, .radius = 0.2, .material = Material{
                        .texture = .{
                            .color = vec3{ 1.5, 0.0, 0.0 },
                        },
                        .type = .dieletric,
                    } };
                }
                i += 1;
            }
        }
    }

    list[i] = Sphere{ .center = vec3{ 0, 1, 0 }, .radius = 1.0, .material = Material{ .texture = .{ .color = vec3{ 1.5, 0.0, 0.0 } }, .type = .dieletric } };
    list[i + 1] = Sphere{ .center = vec3{ -1, 1, 0 }, .radius = 1.0, .material = Material{ .texture = .{ .color = vec3{ 0.4, 0.2, 0.1 } }, .type = .lambertian } };
    list[i + 2] = Sphere{ .center = vec3{ 1, 1, 0 }, .radius = 1.0, .material = Material{ .texture = .{ .color = vec3{ 0.7, 0.6, 0.5 } }, .type = .metal } };

    const lookfrom = vec3{ 4, 1, 4 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(1);

    world.*.sphere_list = &list;
}

/// all spheres up to dieletric
pub inline fn vanilla_spheres(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 0, 0, 2 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = vec.eq3(1);

    world.*.sphere_list = &[_]Sphere{
        Sphere{ .center = vec3{ 0, -100.5, 0 }, .radius = 100, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.8, 0.8, 0.0 }, .type = .Simple } } },
        Sphere{ .center = vec3{ 0, 0, 0 }, .radius = 0.5, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.1, 0.3, 0.5 } } } },
        Sphere{ .center = vec3{ 1, 0, 0 }, .radius = 0.5, .material = Material{ .type = .metal, .texture = Texture{ .color = vec3{ 0.8, 0.6, 0.2 } } } },
        Sphere{ .center = vec3{ -1, 0, 0 }, .radius = 0.5, .material = Material{ .type = .dieletric, .texture = Texture{ .color = vec3{ 1.5, 0, 0 } } } },
        // An interesting and easy trick with dielectric spheres is to note that if you use a negative
        // radius, the geometry is unaffected but the surface normal points inward, so it can be used
        // as a bubble to make a hollow glass sphere:
        Sphere{ .center = vec3{ -1, 0, 0 }, .radius = -0.48, .material = Material{ .type = .dieletric, .texture = Texture{ .color = vec3{ 1.5, 0, 0 } } } },
    };
}

pub inline fn simple_perlin(world: *Scene, cam: *Camera, rng: std.Random) void {
    const perlin = ut.Perlin.init(rng);
    const lookfrom = vec3{ 2, 8, 10 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);
    world.options.background = vec.eq3(0.5);
    world.*.sphere_list = &[_]Sphere{
        Sphere{ .center = vec3{ 0, -1000, 0 }, .radius = 1000, .material = Material{ .type = .lambertian, .texture = Texture{
            .color = vec3{ 0.4, 0.4, 0.1 },
            .type = .Perlin,
            .perlin = perlin,
        } } },
        Sphere{ .center = vec3{ 0, 2, -1 }, .radius = 1, .material = Material{ .type = .lambertian, .texture = Texture{
            .type = .Perlin,
            .perlin = perlin,
        } } },
    };
}

pub inline fn four_ball(world: *Scene, cam: *Camera, rng: std.Random) void {
    const perlin = ut.Perlin.init(rng);
    const lookfrom = vec3{ 0, 2, 8 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);
    world.options.background = @splat(0.5);
    world.*.sphere_list = &[_]Sphere{
        Sphere{ .center = vec3{ 0, -100, 0 }, .radius = 100, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.4, 0.4, 0.1 }, .type = .Checkers } } },
        Sphere{ .center = vec3{ 0, 2, -1 }, .radius = 1, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.1, 0.3, 0.5 } } } },
        Sphere{ .center = vec3{ 2, 2, -1 }, .radius = 1, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.1, 0.3, 0.5 }, .type = .Perlin, .perlin = perlin } } },
        Sphere{ .center = vec3{ -2, 2, -1 }, .radius = 1, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.1, 0.1, 0.1 } } } },
        Sphere{ .center = vec3{ 1, 1, 0.5 }, .radius = 0.7, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 1, 0, 0 } } } },
        Sphere{ .center = vec3{ -1, 1, 0.5 }, .radius = 0.7, .material = Material{ .type = .lambertian, .texture = Texture{ .color = vec3{ 0.1, 0.1, 0.1 }, .type = .Perlin, .perlin = perlin } } },
    };
}

pub inline fn cornell_box_walls(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 278, 278, -800 };
    const lookat = vec3{ 278, 278, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);
    const red = Material{
        .type = .lambertian,
        .texture = Texture{ .color = vec3{ 0.65, 0.05, 0.05 } },
    };
    const white = Material{
        .type = .lambertian,
        .texture = Texture{ .color = vec3{ 0.73, 0.73, 0.73 } },
    };
    const green = Material{
        .type = .lambertian,
        .texture = Texture{ .color = vec3{ 0.12, 0.45, 0.15 } },
    };
    const light = Material{
        .type = .diffuse_light,
        .texture = Texture{ .color = vec3{ 1, 1, 1 } },
    };

    world.*.yz_rect = &[_]obj.YZRectangle{
        .{ .y0 = 0, .y1 = 555, .z0 = 0, .z1 = 555, .k = 555, .mat = green, .reverse_normal = true },
        .{ .y0 = 0, .y1 = 555, .z0 = 0, .z1 = 555, .k = 0, .mat = red },
    };
    world.*.xz_rect = &[_]obj.XZRectangle{
        .{ .x0 = 213, .x1 = 343, .z0 = 227, .z1 = 332, .k = 554, .mat = light },
        .{ .x0 = 0, .x1 = 555, .z0 = 0, .z1 = 555, .k = 555, .mat = white, .reverse_normal = true },
        .{ .x0 = 0, .x1 = 555, .z0 = 0, .z1 = 555, .k = 0, .mat = white },
    };
    world.*.xy_rect = &[_]obj.XYRectangle{
        .{ .x0 = 0, .x1 = 555, .y0 = 0, .y1 = 555, .k = 555, .mat = white, .reverse_normal = true },
    };
}

pub inline fn simple_rotation(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    const lookfrom = vec3{ 278, 278, -800 };
    const lookat = vec3{ 278, 278, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.options.background = 1;
    const dark = Material{
        .type = .lambertian,
        .texture = Texture{ .color = vec3{ 0.2, 0, 0 } },
    };

    const t0 = -std.math.pi / 9.0; // -20 degrees
    const rotation = tf.y_rotation_box{
        .sin = std.math.sin(t0),
        .cos = std.math.cos(t0),
    };
    _ = rotation;
    // const t1 = -std.math.pi / 12.0; // 15 degrees
    world.*.AABox = &[_]obj.AxisAlignBox{
        obj.AxisAlignBox.init(
            vec3{ 130, 0, 65 },
            vec3{ 295, 165, 230 },
            dark,
        ),
        //obj.AxisAlignBox.init(vec3{ 265, 0, 295 }, vec3{ 430, 330, 460 }, dark),
    };
}

pub fn rect(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    world.options.background = vec.eq3(0.4);
    const lookfrom = vec3{ 0, 0, 10 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.*.rects = &[_]Rect{
        Rect.init(
            vec3{ -2, 4, 0 },
            vec3{ -4, 4, 0 },
            vec3{ -2, 3, 0 },
            vec3{ -4, 3, 0 },
            Material{ .texture = Texture{ .color = vec3{ 1, 0, 1 } } },
        ),
        Rect.init(
            vec3{ 2, 4, 0 },
            vec3{ 4, 4, 0 },
            vec3{ 2, 3, 0 },
            vec3{ 4, 3, 0 },
            Material{ .texture = Texture{ .color = vec3{ 1, 1, 0 } } },
        ),
        Rect.init(
            vec3{ 0, 2, 1 },
            vec3{ 2, 2, 1 },
            vec3{ 0, -2, -4 },
            vec3{ 2, -2, -4 },
            Material{ .texture = Texture{ .color = vec3{ 0, 1, 0 } } },
        ),
        Rect.init(
            vec3{ 0, 2, 1 },
            vec3{ -2, 2, 1 },
            vec3{ 0, -2, -4 },
            vec3{ -2, -2, -4 },
            Material{ .texture = Texture{ .color = vec3{ 0, 1, 1 } } },
        ),
    };
    //for (world.rects.?) |r| for (r.triangles) |e| std.debug.print("{any}\n", .{e});
}

pub fn cube(world: *Scene, cam: *Camera, rng: std.Random) void {
    _ = rng;
    world.options.background = vec.eq3(0.4);
    const lookfrom = vec3{ 2, 4, 10 };
    const lookat = vec3{ 0, 0, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    world.*.boxes = &[_]Box{
        Box.dbox(0, 2, 1, 2, 2, 2),
        //Box.dbox(-2, 2, 0, 2, 2, 2),
    };
}
pub fn triangles(world: *Scene, cam: *Camera, rng: std.Random) void {
    // TODO: implement triangle shading
    _ = rng;
    world.options.background = vec.eq3(0.4);

    const lookfrom = vec3{ 0, 4, 10 };
    const lookat = vec3{ 0, 4, 0 };
    const aspect: f64 = @as(f64, @floatFromInt(WIN_X)) / @as(f64, @floatFromInt(WIN_Y));
    cam.* = Camera.init(lookfrom, lookat, obj.VUP, std.math.pi / 4.0, aspect, 0.0, 10.0, 0.0, 1.0);

    const center = vec3{ 0, 4, 0 };

    const pm = Material{ .texture = Texture{ .color = vec3{ 0, 0.4, 0.4 } } };
    const bm = Material{ .texture = Texture{ .color = vec3{ 0.5, 0.2, 0.5 } } };
    world.*.triangle_list = &[_]Triangle{
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ 2, 0, 0 },
                vec3{ -2, 0, 0 },
            },
            .material = pm,
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ 4, 2, 0 },
                vec3{ 4, 6, 0 },
            },
            .material = bm,
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ 2, 8, 0 },
                vec3{ -2, 8, 0 },
            },
            .material = pm,
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ -4, 6, 0 },
                vec3{ -4, 2, 0 },
            },
            .material = bm,
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ 2, 0, 0 },
                vec3{ 4, 2, 0 },
            },
            .material = Material{
                .type = .lambertian,
                .texture = .{ .color = vec3{ 0.1, 0.1, 0.1 } },
            },
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ -2, 0, 0 },
                vec3{ -4, 2, 0 },
            },
            .material = Material{
                .type = .lambertian,
                .texture = .{ .color = vec3{ 0.1, 0.1, 0.1 } },
            },
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ 2, 8, 0 },
                vec3{ 4, 6, 0 },
            },
            .material = Material{
                .type = .lambertian,
                .texture = .{ .color = vec3{ 0.1, 0.1, 0.1 } },
            },
        },
        Triangle{
            .vertexes = [3]vec3{
                center,
                vec3{ -2, 8, 0 },
                vec3{ -4, 6, 0 },
            },
            .material = Material{
                .type = .lambertian,
                .texture = .{ .color = vec3{ 0.1, 0.1, 0.1 } },
            },
        },
    };
    world.*.sphere_list = &[_]Sphere{
        Sphere{ .center = vec3{ 0, -52, 0 }, .radius = 50, .material = Material{ .type = MaterialType.lambertian, .texture = Texture{ .color = vec3{ 0.2, 0.8, 0.2 } } } },
    };
}

pub inline fn cornell_box(world: *Scene, cam: *Camera, rng: std.Random) void {
    cornell_box_walls(world, cam, rng);
    const white = Material{
        .type = .lambertian,
        .texture = Texture{ .color = vec3{ 0.73, 0.73, 0.73 } },
    };
    world.*.AABox = &[_]obj.AxisAlignBox{
        obj.AxisAlignBox.init(vec3{ 130, 0, 65 }, vec3{ 295, 165, 230 }, white),
        obj.AxisAlignBox.init(vec3{ 265, 0, 295 }, vec3{ 430, 330, 460 }, white),
    };
}
