# CSP Traffic from Content

Extends the [CSP Traffic Tool](https://github.com/ac-custom-shaders-patch/acc-lua-internal) to automatically discover and spawn any car installed under `content/cars/traffic_*` as a traffic vehicle, without requiring manually authored JSON definitions.

## What's changed

Three files from the traffic tool's `src/simulation/` directory are replaced:

| File | Change |
|---|---|
| `CarsList.lua` | Adds `rescanTrafficCarDirs()` which scans `content/cars/traffic_*` at load time and registers each car automatically |
| `TrafficCar.lua` | Applies a `heightOffset` to the distant LOD mesh so converted AC car models sit at the correct height |
| `TrafficCarFullLOD.lua` | Uses `fullLod` field for close-up rendering and applies the same `heightOffset` |

## Requirements

- Assetto Corsa with Custom Shaders Patch (CSP)
- The CSP Traffic Tool (`extension/lua/tools/csp-traffic-tool/`)
- Traffic car packs installed under `content/cars/` with folder names starting `traffic_`

## Installation

1. Navigate to your traffic tool's simulation directory:
   ```
   assettocorsa/extension/lua/tools/csp-traffic-tool/src/simulation/
   ```

2. **Back up the original files** before replacing anything — rename each original with a `_backup` suffix so you can revert if needed:
   ```
   CarsList.lua          →  CarsList_backup.lua
   TrafficCar.lua        →  TrafficCar_backup.lua
   TrafficCarFullLOD.lua →  TrafficCarFullLOD_backup.lua
   ```

3. Copy the three files from `src/` in this repo into that directory, replacing the originals.

4. Launch Assetto Corsa. Cars found in `content/cars/traffic_*` will be available in the traffic planner automatically.

## Reverting

Delete the three replaced files and rename the `_backup` files back to their original names.

## Notes

- Cars with only `_lod_d` (no `_lod_c`) are treated as large vehicles and spawn less frequently (`chance = 0.3`).
- Lights (headlights, brake lights, rear lights) are not wired up for auto-discovered cars since mesh names vary per model. To add lights for a specific car, create a JSON file for it in `csp-traffic-tool/data/` following the existing `bmw_1m.json` format.
- All auto-discovered cars use default dimensions. Per-car overrides can be provided via JSON files in `data/` which take priority.

## License

See [LICENSE](LICENSE).
