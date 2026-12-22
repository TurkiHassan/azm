"""The room the films are shot in: clay athlete, gym3d equipment, light and camera."""
import json
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

import muscles

# Linear colours. One clay for everything, one warm red for the working muscle.
PAPER = (.80, .82, .79)
CLAY = (.33, .36, .382)
IRON = (.150, .168, .182)
DARK = (.120, .135, .148)
HOT = (.80, .055, .035)


def material(name, colour, roughness=.6, metallic=0.):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (*colour, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return mat, shader


def skin_material():
    """Clay with fine fibres; the red comes from the `heat` attribute, scaled by the effort of the moment."""
    mat, shader = material("Athlete", CLAY, .58)
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new

    def attribute(name):
        n = nodes.new("ShaderNodeAttribute")
        n.attribute_name = name
        return n.outputs["Fac"]

    def calc(operation, *inputs):
        n = nodes.new("ShaderNodeMath")
        n.operation = operation
        for socket, value in zip(n.inputs, inputs):
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                link(value, socket)
        return n.outputs[0]

    def mix(factor, a, b):
        n = nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        sockets = {s.identifier: s for s in n.inputs}
        link(factor, sockets["Factor_Float"])
        for key, value in (("A_Color", a), ("B_Color", b)):
            if isinstance(value, tuple):
                sockets[key].default_value = (*value, 1)
            else:
                link(value, sockets[key])
        return next(s for s in n.outputs if s.identifier == "Result_Color")

    effort = nodes.new("ShaderNodeValue")
    effort.name = "Effort"
    effort.outputs[0].default_value = 1
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 14
    wave = calc("SINE", calc("ADD", calc("MULTIPLY", attribute("across"), 1500), calc("MULTIPLY", noise.outputs[0], 16)))
    fibre = calc("MULTIPLY", wave, attribute("fibre"))
    heat = calc("MULTIPLY", attribute("heat"), effort.outputs[0])
    red = mix(calc("MULTIPLY", calc("ADD", calc("MULTIPLY", fibre, .5), .5), .22), HOT, (.92, .30, .24))
    clay = mix(calc("MULTIPLY", attribute("groove"), .42), CLAY, DARK)
    link(mix(heat, clay, red), shader.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .0007
    bump.inputs["Strength"].default_value = .22
    link(fibre, bump.inputs["Height"])
    link(bump.outputs["Normal"], shader.inputs["Normal"])
    return mat


def mesh_from(name, points, loops, count):
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(len(points))
    mesh.vertices.foreach_set("co", np.asarray(points, np.float32).ravel())
    mesh.loops.add(len(loops))
    mesh.loops.foreach_set("vertex_index", np.asarray(loops, np.int32))
    mesh.polygons.add(len(count))
    mesh.polygons.foreach_set("loop_start", np.concatenate(([0], np.cumsum(count)[:-1])).astype(np.int32))
    mesh.update(calc_edges=True)
    mesh.shade_smooth()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


class Figure:
    """The athlete's mesh. `move` takes one 4×4 matrix per bone, from the resting pose to the posed one."""

    def __init__(self, file):
        d = np.load(file)
        self.data = {k: d[k] for k in d.files}
        self.bones = [str(b) for b in d["bones"]]
        self.index = {b: i for i, b in enumerate(self.bones)}
        self.parents = [self.index.get(str(p), -1) for p in d["parents"]]
        self.heads = {b: Vector(h) for b, h in zip(self.bones, d["heads"])}
        self.tails = {b: Vector(t) for b, t in zip(self.bones, d["tails"])}
        self.points = d["points"].astype(np.float64)
        self.bone, self.weight = d["bone"], d["weight"].astype(np.float64)
        self.object = mesh_from("Athlete", self.points, d["loops"], d["count"])
        self.object.data.materials.append(skin_material())

    def light(self, heat):
        """Lights muscles up: {muscle: 0…1}."""
        d = self.data
        level = np.zeros(len(d["order"]))
        order = [str(m) for m in d["order"]]
        for muscle, amount in heat.items():
            for name in muscles.names(muscle):
                level[order.index(name)] = amount
        # Where two muscles meet the red fades across the groove instead of stopping dead.
        lean = np.clip((d["q2"] - d["q"]) / .5, 0, 1) * .5 + .5
        glow = (level[d["muscle"]] * lean + level[d["second"]] * (1 - lean) * (d["q2"] < 1.4)) * d["inside"]
        tendon = muscles.smooth((np.abs(2 * d["along"] - 1) - .80) / .2)
        glow = glow * (1 - .45 * tendon) * (1 - .18 * d["groove"])
        for name, values in (("heat", glow), ("across", d["across"]), ("groove", d["groove"]),
                             ("fibre", d["inside"] * (1 - .8 * d["groove"]) * (.35 + .65 * tendon))):
            self.object.data.attributes.new(name, "FLOAT", "POINT").data.foreach_set("value", values.astype(np.float32))

    def effort(self, value):
        self.object.data.materials[0].node_tree.nodes["Effort"].outputs[0].default_value = value

    def move(self, matrices):
        """Dual-quaternion skinning, so twisted wrists and deep elbows keep their volume."""
        real = np.empty((len(matrices), 4))
        dual = np.empty_like(real)
        for i, m in enumerate(matrices):
            r = m.to_quaternion()
            t = m.to_translation()
            real[i] = r
            dual[i] = .5 * (np.array(__import__("mathutils").Quaternion((0, *t)) @ r))
        r, d = real[self.bone], dual[self.bone]
        sign = np.sign(np.einsum("ijk,ik->ij", r, r[:, 0]))
        w = (self.weight * np.where(sign == 0, 1, sign))[:, :, None]
        r, d = (r * w).sum(1), (d * w).sum(1)
        n = np.linalg.norm(r, axis=1, keepdims=True)
        r, d = r / n, d / n
        rv, rw, p = r[:, 1:], r[:, :1], self.points
        moved = p + 2 * np.cross(rv, np.cross(rv, p) + rw * p)
        moved += 2 * (rw * d[:, 1:] - d[:, :1] * rv + np.cross(rv, d[:, 1:]))
        mesh = self.object.data
        mesh.vertices.foreach_set("co", moved.astype(np.float32).ravel())
        mesh.update()
        return moved


FINISH = None


def finishes():
    global FINISH
    if FINISH is None:
        FINISH = {
            "frame": material("Frame", (.215, .238, .255), .5, .1)[0], "steel": material("Steel", (.42, .45, .47), .3, .55)[0],
            "dark": material("Rubber", IRON, .66)[0], "pad": material("Pad", IRON, .72)[0], "plate": material("Plate", IRON, .5)[0],
            "letters": material("Letters", (.62, .65, .66), .5)[0],
        }
    return FINISH


SLOTS = {"frame": "frame", "upholstery": "pad", "rubber": "dark", "plastic": "dark", "grip": "dark", "accent": "dark",
         "metal": "steel", "hardware": "steel", "shaft": "steel", "sleeve": "steel"}


def rod(name, a, b, radius, finish="steel"):
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=radius, depth=(b - a).length, location=(a + b) / 2)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return soften(obj, min(.004, radius * .3), finish)


def box(name, centre, size, finish="frame", edge=.006):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centre)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return soften(obj, edge, finish)


def soften(obj, edge, finish):
    bevel = obj.modifiers.new("Edge", "BEVEL")
    bevel.width, bevel.segments = edge, 4
    obj.data.shade_smooth()
    obj.modifiers.new("Normals", "WEIGHTED_NORMAL")
    obj.data.materials.append(finishes()[finish])
    return obj


class Gear:
    """One gym3d piece. Metres, Z up, its front toward -Y like the athlete. `sweep(t)` runs its mechanism."""

    def __init__(self, folder, name, skip=(), finish=None):
        self.name = name
        info = json.loads((Path(folder) / f"{name}.json").read_text())
        raw = np.memmap(Path(folder) / f"{name}.bin", np.uint8, "r")
        self.root = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(self.root)
        self.moving, self.parts = [], []
        for part in info["parts"]:
            if any(s in part["name"].lower() for s in skip) or not part["triangles"]:
                continue
            size = part["vertices"] * 12
            steps = [np.frombuffer(raw[at:at + size], np.float32).reshape(-1, 3) for at in part["steps"]]
            # three.js is Y up with its front at +Z.
            steps = [np.stack((s[:, 0], -s[:, 2], s[:, 1]), 1) for s in steps]
            index = np.frombuffer(raw[part["index"]:part["index"] + part["triangles"] * 12], np.uint32)
            obj = mesh_from(part["name"], steps[0], index, np.full(part["triangles"], 3))
            obj.data.set_sharp_from_angle(angle=.6)
            slot = next((v for k, v in SLOTS.items() if k in part["slot"].lower()), "dark")
            obj.data.materials.append(finishes()[finish or slot])
            obj.parent = self.root
            self.parts.append(obj)
            if len(steps) > 1:
                self.moving.append((obj, steps))

    def sweep(self, t):
        for obj, steps in self.moving:
            x = min(max(t, 0), 1) * (len(steps) - 1)
            i = min(int(x), len(steps) - 2)
            points = steps[i] * (1 - x + i) + steps[i + 1] * (x - i)
            obj.data.vertices.foreach_set("co", points.astype(np.float32).ravel())
            obj.data.update()

    def points(self, part, t=0.):
        """World-rest points of a moving part, for finding where hands and feet go."""
        for obj, steps in self.moving:
            if part in obj.name.lower():
                return steps[round(t * (len(steps) - 1))]
        for obj in self.parts:
            if part in obj.name.lower():
                out = np.empty(len(obj.data.vertices) * 3, np.float32)
                obj.data.vertices.foreach_get("co", out)
                return out.reshape(-1, 3)
        raise KeyError(part)

    def place(self, matrix):
        self.root.matrix_world = matrix


def sun(name, way, energy, angle, tint=(1, 1, 1)):
    """Suns light the whole floor evenly, so the paper stays one flat colour. `way` points at the light."""
    data = bpy.data.lights.new(name, "SUN")
    data.energy, data.angle, data.color = energy, np.radians(angle), tint
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.rotation_euler = Vector(way).to_track_quat("Z", "Y").to_euler()
    return obj


def scene(width=1280, height=720, samples=48):
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = width, height, 100
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGB"
    s.render.image_settings.color_depth = "8"
    s.view_settings.view_transform = "Standard"
    s.eevee.taa_render_samples = samples
    s.eevee.use_raytracing = True
    s.eevee.use_shadows = True
    s.world = bpy.data.worlds.new("Room")
    s.world.use_nodes = True
    nodes, link = s.world.node_tree.nodes, s.world.node_tree.links.new
    sky = next(n for n in nodes if n.type == "BACKGROUND")
    sky.inputs[0].default_value = (.90, .95, 1, 1)
    sky.inputs[1].default_value = .42
    paper = nodes.new("ShaderNodeBackground")
    paper.inputs[0].default_value = (*PAPER, 1)
    seen, choose = nodes.new("ShaderNodeLightPath"), nodes.new("ShaderNodeMixShader")
    link(seen.outputs["Is Camera Ray"], choose.inputs[0])
    link(sky.outputs[0], choose.inputs[1])
    link(paper.outputs[0], choose.inputs[2])
    link(choose.outputs[0], next(n for n in nodes if n.type == "OUTPUT_WORLD").inputs[0])
    return s


def camera(target, azimuth, elevation, width, lens=70):
    """`azimuth` 0 looks at the athlete's front, 90 at his left side. `width` is what the frame shows at the target."""
    data = bpy.data.cameras.new("Camera")
    data.lens, data.sensor_width = lens, 36
    obj = bpy.data.objects.new("Camera", data)
    bpy.context.collection.objects.link(obj)
    a, e = np.radians(azimuth), np.radians(elevation)
    way = Vector((np.sin(a) * np.cos(e), -np.cos(a) * np.cos(e), np.sin(e)))
    target = Vector(target)
    obj.location = target + way * (width * lens / 36)
    obj.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = obj
    # The key light follows the camera, high on its left; the rim comes from behind.
    side = Vector((np.cos(a), np.sin(a), 0))
    flat = Vector((way.x, way.y, 0)).normalized()
    sun("Key", flat * .7 - side * .8 + Vector((0, 0, 1.6)), 3.9, 20, (1, .985, .96))
    sun("Fill", flat * .8 + side * 1.0 + Vector((0, 0, .5)), .8, 40, (.93, .97, 1))
    rim = sun("Rim", -flat * 1.0 + side * .7 + Vector((0, 0, .9)), 2.2, 14)
    # The rim is for edges only: it leaves the paper alone, so there is one shadow, not two.
    rim["leaves_floor"] = True
    return obj


def floor(folder, name="floor"):
    """An endless sheet the colour of the background that only shows shadows. Call it before anything stands on it."""
    bpy.ops.mesh.primitive_plane_add(size=400)
    obj = bpy.context.object
    mat = bpy.data.materials.new("Floor")
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    nodes.clear()
    diffuse, lit = nodes.new("ShaderNodeBsdfDiffuse"), nodes.new("ShaderNodeShaderToRGB")
    grey, share, level = nodes.new("ShaderNodeRGBToBW"), nodes.new("ShaderNodeMath"), nodes.new("ShaderNodeMapRange")
    tint, glow, end = nodes.new("ShaderNodeMix"), nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeOutputMaterial")
    diffuse.inputs[0].default_value = (.5, .5, .5, 1)
    share.operation = "DIVIDE"
    share.inputs[1].default_value = 1
    link(diffuse.outputs[0], lit.inputs[0])
    link(lit.outputs[0], grey.inputs[0])
    link(grey.outputs[0], share.inputs[0])
    link(share.outputs[0], glow.inputs[0])
    link(glow.outputs[0], end.inputs[0])
    obj.data.materials.append(mat)
    for lamp in [o for o in bpy.context.scene.objects if o.get("leaves_floor")]:
        lit_by = bpy.data.collections.new("Not the rim")
        lit_by.objects.link(obj)
        lit_by.collection_objects[0].light_linking.link_state = "EXCLUDE"
        lamp.light_linking.receiver_collection = lit_by
    # Measure the bare floor once, then show only how much darker than that it gets.
    render = bpy.context.scene.render
    size, path, form, view = (render.resolution_x, render.resolution_y), render.filepath, render.image_settings.file_format, bpy.context.scene.view_settings.view_transform
    render.resolution_x, render.resolution_y, render.filepath = 32, 18, str(Path(folder) / f"{name}.exr")
    render.image_settings.file_format = "OPEN_EXR"
    hidden = [o for o in bpy.context.scene.objects if o.type == "MESH" and o is not obj and not o.hide_render]
    for o in hidden:
        o.hide_render = True
    bpy.ops.render.render(write_still=True)
    for o in hidden:
        o.hide_render = False
    image = bpy.data.images.load(render.filepath, check_existing=False)
    bare = float(np.median(np.array(image.pixels).reshape(-1, image.channels)[: 32 * 4, 0]))
    (render.resolution_x, render.resolution_y), render.filepath, render.image_settings.file_format = size, path, form
    share.inputs[1].default_value = bare
    tint.data_type = "RGBA"
    sockets = {s.identifier: s for s in tint.inputs}
    sockets["A_Color"].default_value = (.36, .39, .41, 1)
    sockets["B_Color"].default_value = (*PAPER, 1)
    level.inputs["From Min"].default_value, level.inputs["From Max"].default_value = .12, .985
    link(share.outputs[0], level.inputs["Value"])
    link(level.outputs[0], sockets["Factor_Float"])
    link(next(s for s in tint.outputs if s.identifier == "Result_Color"), glow.inputs[0])
    return obj
