"""Poly Haven .blend packs -> compact .glb (textures at 1K) for the asset
library. Run with the `bpy` module: python3 convert_polyhaven.py <zip>... <out_dir>
Each zip holds one .blend and its texture files."""
import sys, os, zipfile, tempfile, shutil
import bpy

MAX = 1024
TRI_BUDGET = 200000

def convert(zpath, out_dir):
    name = os.path.basename(zpath).replace('.blend.zip', '')
    tmp = tempfile.mkdtemp()
    try:
        zipfile.ZipFile(zpath).extractall(tmp)
        blend = None
        for root, _, files in os.walk(tmp):
            for f in files:
                if f.endswith('.blend'):
                    blend = os.path.join(root, f)
        bpy.ops.wm.open_mainfile(filepath=blend)
        bpy.ops.file.find_missing_files(directory=tmp)
        for img in bpy.data.images:
            if img.size[0] > MAX or img.size[1] > MAX:
                w, h = img.size
                k = MAX / max(w, h)
                img.scale(max(1, int(w * k)), max(1, int(h * k)))
        # Geometry-node scatter demos realize into huge meshes: leave them out
        # (the pieces they scatter are exported on their own).
        for o in list(bpy.data.objects):
            if any(m.type == 'NODES' for m in o.modifiers):
                bpy.data.objects.remove(o, do_unlink=True)
        # Very dense scans (some plants are millions of triangles): decimate
        # to about TRI_BUDGET in total.
        meshes = [o for o in bpy.data.objects if o.type == 'MESH']
        tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
        if tris > TRI_BUDGET:
            ratio = TRI_BUDGET / tris
            for o in meshes:
                m = o.modifiers.new('lib_decimate', 'DECIMATE')
                m.ratio = ratio
            print('  decimated', tris, '->', int(tris * ratio))
        out = os.path.join(out_dir, name + '.glb')
        bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_image_format='WEBP',
                                  export_jpeg_quality=85, export_apply=True, export_yup=True)
        print('OK', name, os.path.getsize(out) // 1024, 'KB')
    except Exception as e:
        print('FAIL', name, e)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

if __name__ == '__main__':
    *zips, out_dir = sys.argv[1:]
    os.makedirs(out_dir, exist_ok=True)
    for z in zips:
        convert(z, out_dir)
