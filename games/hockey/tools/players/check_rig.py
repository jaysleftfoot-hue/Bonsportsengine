"""Records the animations of the skater, goalie and official on a bare skeleton and checks them, without building the models.

    blender-launcher --background --factory-startup --python tools/players/check_rig.py -- [folder for the log]

Takes a few seconds, so run it after every change to a pose. The builds run the same check and export nothing if it fails.
"""
import os
import sys
import traceback

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import build_official
import rig as rigging

if __name__ == "__main__":
    folders = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if folders:
        sys.stdout = sys.stderr = open(os.path.join(folders[0], "check_rig_log.txt"), "w", buffering=1)
    failed = 0
    try:
        for kind in ("skater", "goalie", "official"):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bpy.context.scene.render.fps = rigging.FPS
            rigging.turns.clear()
            rigging.looping.clear()
            rigging.worst_aim.clear()
            rigging.worst_reach.clear()
            rig = rigging.make_armature()
            print(kind)
            if kind == "official":
                build_official.animate(rig)
            else:
                rigging.animate(rig, kind == "goalie")
            try:
                rigging.check()
            except SystemExit as stopped:
                print(" ", stopped)
                failed += 1
        print("DONE" if not failed else "FAILED")
    except Exception:
        traceback.print_exc()
        failed = 1
    raise SystemExit(1 if failed else 0)
