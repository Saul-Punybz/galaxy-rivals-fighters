# Versión liviana de los modelos para el navegador:
#   blender -b --factory-startup --python herramientas/modelos_web.py -- models salida [claves...]
# Cose, reduce y achica texturas. Si la reducción destroza la malla (el área cambia mucho), prueba con más caras.
import bpy, bmesh, sys, os, glob
a = sys.argv[sys.argv.index("--") + 1:]
src, out = a[0], a[1]
os.makedirs(out, exist_ok=True)
GRANDES = {"heraldo", "catedral", "carronero", "osario", "semilla", "tronco", "titan_imperio", "titan_marchitos", "titan_brotes",
           "custodios_corona", "cristal_singularidad", "cristal_ciudadela_anillo", "custodios_piramide_invertida", "sepulturero", "enredadera", "despojo"}
claves = a[2:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(src + "/*.glb"))
area = lambda obs: sum(p.area for o in obs for p in o.data.polygons)
for c in claves:
    metas = [30000, 50000, 90000] if c in GRANDES else [18000, 36000, 70000]
    for meta in metas:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{src}/{c}.glb")
        obs = [o for o in bpy.data.objects if o.type == "MESH"]
        total, a0 = sum(len(o.data.polygons) for o in obs), area(obs)
        for o in obs:
            lado = max(o.dimensions) or 1
            bm = bmesh.new(); bm.from_mesh(o.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=lado * 0.0006 / max(o.scale))
            bm.to_mesh(o.data); bm.free()
            n = len(o.data.polygons)
            r = meta * n / total / max(n, 1)
            if r < 1:
                m = o.modifiers.new("d", "DECIMATE"); m.ratio = r; m.use_collapse_triangulate = True
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.modifier_apply(modifier="d")
        f, ra = sum(len(o.data.polygons) for o in obs), area(obs) / a0
        bien = ra > 0.80 and f < meta * 1.4
        if bien: break
    tex = 1024 if c in GRANDES else 512
    for im in bpy.data.images:
        if im.size[0] > tex: im.scale(tex, tex)
    bpy.ops.export_scene.gltf(filepath=f"{out}/{c}.glb", export_format="GLB", export_image_format="JPEG", export_image_quality=82, export_animations=False)
    print("WEB", c, total, "->", f, "area %.2f" % ra, "" if bien else "REVISAR", os.path.getsize(f"{out}/{c}.glb") // 1000, "KB", flush=True)
