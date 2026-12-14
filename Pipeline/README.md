# Offline asset build

Opening the Godot project uses the prebuilt city bundle, material maps and audio. No video files, web server or online API are needed to play.

## v0.11 additions

The runtime does not need private footage or online downloads. The imported Poly Haven 1k glTF sources use one folder per [credited prop](../Docs/Credits-0.11.txt), with the asset slug as the directory name. Keep the relative texture and bin paths intact. The project contains the packed Market.blend and exported GLBs. The CC0 [motion source](https://github.com/J-Ponzo/gltf-universal-animation-library/tree/e24c23cf2a1323488a3faa226ea7ea21f644b73e) uses the Standard Godot rig. From the repository root, optionally rebuild the props and reference samples before the cast pass.

```sh
blender -b --python-exit-code 1 -P Pipeline/street_props.py -- /path/to/polyhaven
blender -b --python-exit-code 1 -P Pipeline/reference_motion.py -- /path/to/glTF/AnimationLibrary_Godot_Standard.gltf Pipeline/data/ual.json
```

The cast pass calls locomotion.py after fitting the existing camera tracks. It uses 13 source actions from 22 reference tracks. The 58 packed clips include alternate takes for specific roles. See the [walking audit](../Docs/Walk-0.11/README.md) for the scoped measurements.

## Blender source

[Travellers.blend](../Models/Travellers.blend) contains the unnamed tourist, 27 NPCs and 58 packed clips including shared and role-specific actions. [Mobility.blend](../Models/Mobility.blend) contains the new transport models, vehicle pivots, eight entrance assemblies, three apartment balconies and the instanced street kit. The existing prebuilt Godot assets are sufficient to play.

Regenerating the assets needs the private videos, Blender 4.3.2, Node, npm, Playwright, Chromium, FFmpeg, Python, NumPy, Pillow and MediaPipe 0.10.21. Set POSE_TASK to the local path of Google's [Pose Landmarker Full](https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task) model. Set POSE_LIBS to the target directory if you installed Python dependencies there.

```sh
cd Game
npm ci
node build.mjs --model --native
python tools/extract.py /tmp/mithi/raw
cd ..
python Pipeline/actors.py /tmp/mithi/raw /tmp/mithi/PrivateClips /tmp/mithi/work
```

1. Export the original street layout, sign atlas and raw base geometry. The legacy web scripts are offline inputs.
2. The actors entry point imports the private originals into Blender. The sequencer generates five frame studies per clip. The source reel, frames and marker tracks stay in the private work directory.
3. Blender launches the CPU landmark worker in capture.py. The worker follows the MovieClip paths. retarget.py smooths and rotates the tracks, selects action windows and fits the joint rotations to the Blender skeleton using visibility-weighted animation curves. Unseen surfaces and depth from one camera remain estimates. The input swin.mp4 maps to swim. The two-person clip supplies movement only.
4. cast.py and anatomy.py fit the heads, build the skinned characters and bake the motion arrays. The Blender width correction and exported root transform use the same values. Actor identity 0 stays the sole player.
5. district.py processes the retained city meshes through Blender, opening river access. workshop.py builds new vehicle and architectural meshes in Blender, reads the evaluated vertices and normals, and exports the articulated parts. pack.py assembles the Godot archive. Use the full actors.py workflow for a rebuild.
6. The native project needs the matching Windows templates. Run `godot --headless --editor --import` and `godot --headless --export-release "Windows Desktop" /path/to/IndiaTravelSimulator.exe` from Godot.

## 0.10.0 production notes

The Blender build order is cast, district, workshop, pack. Keep the approved tourist and the local capture studies. The export includes two hand joints on each side, outside the shared action order. The procedural grip overlays the body performance in Godot. The NPCs use the CC0 hm08 body and head loops. See [outfitter.py](outfitter.py) for A-pose fitting, clothes and skin weights.

[Fixed street addresses](addresses.py) use indices in the original ordered plan. Keep that order when rebuilding the old street network. A changed plan requires remapping the 14 tower outlines and nine shop addresses. The district pass raises road vertices on eight river crossings. The corresponding span coordinates and local collision rectangles ship inside the bundle. Keep the deck profile in assets.gd aligned with district.py.

## 0.9.0 production notes

The offline Blender stage reads the 38 MakeHuman CC0 [targets](data/sculpts) from [this upstream revision](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets). Their attribution remains in each file. `portraits.py` drives the individual NPC cuts on the shared base. The original protagonist uses the existing head. `retarget.plant` bakes support weights for Godot's two-link limb solver.

Run the district pass after the cast pass. The district pass locates the merged workshop meshes by footprint and derives roof levels from the remaining triangles. The workshop pass executes `streets.py` inside Blender and writes the new workroom wall footprints, material groups, cab sockets and relative vehicle damage shapes. The combined output in `Models/Mobility.blend` is a modelling library. World transforms in the packed catalog position its pieces in Godot. The full source clips, frame studies and landmark files stay private.

## Credits

City materials use Poly Haven CC0 1K maps. [materials.py](materials.py) lists the original asset names and checks file hashes. [audio.py](audio.py) builds the procedural sound effects and music. Noto Sans HK is distributed with its OFL notice. The Windows package contains Godot's license and third-party notices.

The [MakeHuman community mesh](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj) was released under CC0 in September 2020. The original attribution is retained in data/human.obj. Only the head and neck of the base are used. MediaPipe and its pose model are offline build dependencies and are excluded from the game.

## Release archive names

Include the release tag in each ZIP filename. Use `India-Travel-Simulator-v<version>-Windows-x64.zip` for the native Windows build, with the version from `Godot/project.godot`. Use the same filename in the release notes, checksums and download links.
