# Offline asset build

Opening the Godot project uses the prebuilt city bundle, material maps and audio. No video files, web server or online API are needed to play.

## Characters

The editable character source is [Models/Travellers.blend](../Models/Travellers.blend) for Blender 4.3.2. Use Material Preview to inspect the packed texture and vertex colours. The Action Editor contains the 26 shared studies and each head carries Lids, Smile and Brows shape keys. Alex is the only player. Role IDs in `Godot/scripts/wardrobe.gd` drive the distribution of NPC outfits in the world.

The offline reference build uses Blender, FFmpeg, NumPy and Pillow. Keep the reference videos and work folder outside version control. The original private clips are deliberately omitted. The 23 distinct clip names and motion assignments are in [actors.py](actors.py). A new clip with an unknown name is sampled and reported as unmatched. It needs an artist to assign its role, garment cuts and motion before it can enter the roster. This process uses fitted profiles and authored animation curves. It does not recover precise 3D anatomy or motion capture from arbitrary footage.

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
2. `footage.py` first opens every MP4 as a Blender MovieClip and an editable strip. It uses Blender's sequencer to render five samples from each original. The working directory contains a private Camera.blend and ref/cuts.json with dimensions, duration and silhouette measurements. The 15 files in the second batch included 7 byte-identical copies of the first batch. The combined build includes all 23 unique sources. The original swim filename is accepted with its spelling `swin.mp4`.
3. Review the contact frames and role assignments. `eXpJz` is used solely for paired movement timing. The two existing NPCs at Kala keep their authored outfits and faces. `rehearsal.py` generates an editable keyframe study for the rig. The 26 shared clips include the timed counter and evade pair. The companion MP4 shows the skeletons.
4. Blender reads the studies and the MP4 joint track, builds armatures, fabric sections, bone weights, materials and actions. `surface.py` assigns UV coordinates and bakes a garment and face atlas. Check the generated `Travellers.blend` before replacing the model library. The original video inputs stay external.
5. `pack.py` combines Blender geometry, weights, UVs, joint curves and city streams into `Godot/art/city.pak`. Godot builds native meshes and skeletons at startup. Edit the Python profiles for repeatable changes. A manual sculpt in the .blend alone does not update the game bundle.
6. Run `godot --headless --editor --import` and then `godot --headless -- --test` from Godot. The "Windows Desktop" export preset needs the matching official release template.

## Credits

City materials use Poly Haven CC0 1K maps. [materials.py](materials.py) lists the original asset names and checks file hashes. [audio.py](audio.py) builds the procedural sound effects and music. Noto Sans HK is distributed with its OFL notice. The Windows package contains Godot's license and third-party notices.

## Checking the edit

The source-linked `Travellers-Sources.blend` is saved alongside the private input folder. Its Source scene holds the edit and markers. Use the scene selector to return to the rig scene. Keep this file and the associated media private. Copy the self-contained `work/Travellers.blend` to Models after review. These checks reopen the files and verify media links, rig counts, face controls and UV layers.

```sh
blender -b /tmp/mithi/Travellers-Sources.blend --python-exit-code 1 -P Pipeline/audit.py -- 23
blender -b Models/Travellers.blend --python-exit-code 1 -P Pipeline/audit.py -- 0
```

`performance.py` fits the eye and brow masks and the loose fabric weights. Godot reads these four channels through CUSTOM0. The first three are vertical offsets in metres. Positive fourth-channel weights drive a damped spring for the hem and loose shoulder panel. Negative weights give loose hair a smaller displacement. The effect is an approximation with no garment self-collision. The full game does not require Blender or the original MP4s.

For an optional local review copy, run `blender -b /tmp/mithi/work/Camera.blend -P Pipeline/review.py -- /tmp/mithi/Review.blend`. This opens on the sequence editor with labeled cuts. Keep the review file together with its original private footage. Use a fresh output filename for every review.

## Release archive names

Include the release tag in each ZIP filename. Use `India-Travel-Simulator-v<version>-Windows-x64.zip` for the native Windows build, with the version from `Godot/project.godot`. Use the same filename in the release notes, checksums and download links.
