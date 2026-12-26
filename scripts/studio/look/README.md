Tools for looking at Studio and the road view. Run from this folder. PY = `$LOCALAPPDATA/Programs/Python/Python313/python.exe`,
UV = `uv run --no-project --python 3.12 --with pillow python`. Coordinates in metres. Outputs `_*`, `v__*`, `*.png` are git-ignored; write pictures to a temp folder.

- `$PY mcp.py studios` (studio id; after a Studio restart replace `studio_id` in all json files), `$PY mcp.py tools`
- `$PY mcp.py call execute_luau x.json` / `start_stop_play play_on.json|play_off.json` / `save_place save.json`
- `$UV shots.py . out.png name:cx,cy,cz:lx,ly,lz …` pictures in Edit mode; `pshots.py` the same in the running game
- `$UV side2.py out.png 36.549777 128.731262 <pano>:<bearing> …` road view left, Studio right (Edit mode, game stopped)
- `$UV real.py out.png <pano>:<bearing> …` road view only; `crop.py out.png <pano>:<bearing>:x0,y0,x1,y1 …` enlarged (face 0..1024 px)
- `$PY walk.py x0,x1,z0,z1 <pano>` panoramas in an area; `$PY shp.py ../../../src/shared/Data/RoadviewShops.luau "강남7길 5"` facts of a building
- json: `fps` speed, `idle2` is somebody playing, `doors2` door walk (edit the names), `ck_day|dusk|night` clock in play, `lm` landmarks and parts,
  `fr` template for a probe (replace `code`), `spin` wheels, `sj` street parts, `dp` building frame

Measuring: one road view face is 90 degrees; the horizon is half the picture height, camera 2.5 m high;
sideways metres = (px - centre) / half width x distance; distance = 2.5 / ((ground px - horizon px) / half width).
