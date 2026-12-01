# Prepara la bandera de la UA para Godot (ejecutar con el módulo bpy o desde Blender):
#   python3 tools/preparar_bandera.py
# - Separa la tela del mástil, la orienta a lo largo de +X (vista lateral del juego) y la subdivide
#   para que el shader de Godot pueda hacerla ondear.
# - Crea materiales (el .blend original no tenía ninguno asignado).
# - Crea la acción "Subir": la tela sube desde la base del mástil hasta arriba.
# - Exporta assets/modelos/bandera.glb y guarda assets/blender/bandera_juego.blend
import bpy, bmesh, math, os
from mathutils import Matrix, Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, "assets/blender/bandera_original.blend")
TEXTURA = os.path.join(RAIZ, "assets/modelos/bandera_ua.png")   # opcional: la imagen de la bandera

bpy.ops.wm.open_mainfile(filepath=ORIGEN)
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o)
for im in list(bpy.data.images):          # imágenes sobrantes de otros modelos
    bpy.data.images.remove(im)

obj = bpy.data.objects["object2"]
# Aplicar la transformación: el mástil mide 1.2 m y la base queda en z = 0
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
me = obj.data

bm = bmesh.new(); bm.from_mesh(me)
bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
tela_caras = [f for f in bm.faces if len(f.verts) == 4 and all(v.index >= 546 for v in f.verts)]
assert len(tela_caras) == 1, "no se encontró la tela"
cara = tela_caras[0]
pts = [v.co.copy() for v in cara.verts]
bmesh.ops.delete(bm, geom=[cara] + list(cara.verts), context="VERTS")
bm.to_mesh(me); bm.free()
obj.name = "Mastil"; me.name = "Mastil"

# Medidas de la tela original (cuadrada, pegada al mástil en diagonal)
zs = [p.z for p in pts]
z_arriba, z_abajo = max(zs), min(zs)
cerca = min(pts, key=lambda p: p.xy.length)
lejos = max(pts, key=lambda p: p.xy.length)
x0 = cerca.xy.length            # separación del eje del mástil
largo = lejos.xy.length - x0
alto = z_arriba - z_abajo
print("tela largo=%.3f alto=%.3f x0=%.3f z_arriba=%.3f" % (largo, alto, x0, z_arriba))

# Nueva tela: rejilla 16x10 en el plano XZ (y = 0) con el origen en la esquina superior junto al mástil
mt = bpy.data.meshes.new("Tela")
bm = bmesh.new()
NX, NZ = 16, 10
uv = bm.loops.layers.uv.new("UVMap")
vs = [[bm.verts.new((largo * i / NX, 0.0, -alto * j / NZ)) for i in range(NX + 1)] for j in range(NZ + 1)]
for j in range(NZ):
    for i in range(NX):
        f = bm.faces.new((vs[j][i], vs[j + 1][i], vs[j + 1][i + 1], vs[j][i + 1]))
        for loop in f.loops:
            co = loop.vert.co
            loop[uv].uv = (co.x / largo, 1.0 + co.z / alto)   # u: del mástil a la punta, v: abajo->arriba
bm.to_mesh(mt); bm.free()
tela = bpy.data.objects.new("Tela", mt)
bpy.context.scene.collection.objects.link(tela)
tela.location = (x0, 0.0, z_arriba)

# Materiales
def material(nombre, color, metal=0.0, rugosidad=0.5, imagen=None):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rugosidad
    if imagen:
        tex = m.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = imagen
        m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return m
mat_mastil = material("Mastil_metal", (0.75, 0.77, 0.8), metal=0.9, rugosidad=0.3)
mat_remate = material("Remate_dorado", (0.95, 0.7, 0.2), metal=1.0, rugosidad=0.25)
imagen = bpy.data.images.load(TEXTURA) if os.path.exists(TEXTURA) else None
mat_tela = material("Tela_UA", (1.0, 1.0, 1.0), rugosidad=0.8, imagen=imagen)
me.materials.append(mat_mastil); me.materials.append(mat_remate)
for p in me.polygons:   # la esfera del remate está por encima del final del cilindro
    p.material_index = 1 if p.center.z > z_arriba + 0.02 else 0
mt.materials.append(mat_tela)

# Animación "Subir": de la base del mástil hasta arriba en 2.5 s (24 fps)
escena = bpy.context.scene
escena.render.fps = 24
abajo = alto + 0.03
tela.location.z = abajo; tela.keyframe_insert("location", index=2, frame=1)
tela.location.z = z_arriba; tela.keyframe_insert("location", index=2, frame=60)
accion = tela.animation_data.action; accion.name = "Subir"
for fc in getattr(accion, "fcurves", []):
    for k in fc.keyframe_points: k.interpolation = "BEZIER"
escena.frame_start, escena.frame_end = 1, 60
tela.location.z = abajo
escena.frame_set(1)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RAIZ, "assets/blender/bandera_juego.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(RAIZ, "assets/modelos/bandera.glb"), export_format="GLB",
                          export_animations=True, export_animation_mode="ACTIONS", export_apply=True,
                          export_yup=True)
print("OK bandera exportada")
