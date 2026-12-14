# Offline asset build

Opening the Godot project uses the prebuilt city bundle, material maps and audio. No video files, web server or online API are needed to play.

## Characters

The editable character source is [Models/Travellers.blend](../Models/Travellers.blend) for Blender 4.3.2. Use Material Preview to inspect the packed texture and vertex colours. The Action Editor contains the 24 shared studies. Alex is the only player. Role IDs in `Godot/scripts/wardrobe.gd` drive the distribution of NPC outfits in the world.

The offline reference build uses Blender, FFmpeg, NumPy and Pillow. Keep the reference videos and work folder outside version control. The original private clips are deliberately omitted. The 15 clip names and motion assignments are in [actors.py](actors.py). A new clip with an unknown name is sampled and reported as unmatched. It needs an artist to assign its role, garment cuts and motion before it can enter the roster. This process uses fitted profiles and authored animation curves. It does not recover precise 3D anatomy or motion capture from arbitrary footage.

From the repository root, with Node, npm, Python 3, Playwright and Chromium installed, run these commands to regenerate the city data and then the characters. Substitute paths for your own private folders.

```sh
cd Game
npm ci
node build.mjs --model --native
python tools/extract.py /tmp/mithi/raw
cd ..
python Pipeline/actors.py /tmp/mithi/raw /tmp/mithi/PrivateClips /tmp/mithi/work
```

1. The city extractor builds the mesh stream, atlas and map locally. The geometry generator also supplies the tourist's base boots, hands, trousers and bag.
2. The actor importer samples frames, or reads existing local frame studies. It creates a front and profile motion MP4 with a timed joint track. The in-session build used five samples per source clip plus one larger frontal frame.
3. Blender reads the studies and the MP4 joint track, builds armatures, fabric sections, bone weights, materials and actions. `surface.py` assigns UV coordinates and bakes a garment and face atlas. Check the generated `Travellers.blend` before replacing the model library. The original video inputs stay external.
4. `pack.py` combines Blender geometry, weights, UVs, joint curves and city streams into `Godot/art/city.pak`. Godot builds native meshes and skeletons at startup. Edit the Python profiles for repeatable changes. A manual sculpt in the .blend alone does not update the game bundle.
5. Run `godot --headless --editor --import` and then `godot --headless -- --test` from Godot. The "Windows Desktop" export preset needs the matching official release template.

## Credits

City materials use Poly Haven CC0 1K maps. [materials.py](materials.py) lists the original asset names and checks file hashes. [audio.py](audio.py) builds the procedural sound effects and music. Noto Sans HK is distributed with its OFL notice. The Windows package contains Godot's license and third-party notices.
