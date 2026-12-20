# The Midnight Express

A silent, real-time 3D journey through a magical winter wilderness, from inside a celestial, late-Victorian dining carriage. Built entirely from original procedural geometry and shaders in Godot. No downloaded assets, textures, models, HDRIs, music or audio.

## Run

1. Install Godot 4.4 or later (standard edition, not .NET).
2. Clone or download this repository.
3. Import `project.godot` in Godot and press **F6** on the main scene or **F5** to play.
4. The initial view is a looping cinematic tour. The project uses Forward+ by default and is intended for a desktop GPU. For older hardware, launch with `godot --path . --rendering-method gl_compatibility`; quality is reduced.

### Controls

| Input | Action |
| --- | --- |
| F | Toggle cinematic tour / first-person |
| WASD | Walk (first person) |
| Mouse | Look around |
| Shift | Walk faster |
| V | Sit at a window; press again to cycle the seats |
| Space | Freeze or resume travelling scenery |
| N | Next cinematic shot (during tour) |
| H | Show/hide help |
| Esc | Release mouse |
| F11 | Fullscreen |

## Construction

- `midnight.gd`: environment, lighting, camera choreography, controls and dust.
- `carriage.gd`: architecture, decorated tables, velvet upholstery, fixtures, cloth, lights and motion.
- `geometry.gd`: reusable beveled boxes, superellipsoids, rotational profiles, rods and rings.
- `materials.gd`: procedural wood, fabric, velvet, brass, carpet and atmospheric sky shaders.
- `wilderness.gd`: streaming terrain sections, instanced conifers, faceted mountain ridges, lakes, cabins, bridge sections and snowfall.

All generation is seeded, and the landscape recycles in separate near and distant layers. Repeated static trim and forest geometry are batched using MultiMesh. No downloads or import tools are required.

## Validation and rendering targets

The initial source build has been exercised with Godot's headless runtime:
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . -- --smoke-test
```
The smoke test checks that the scene constructs, the camera exists, and the landscape initializes. It does **not** assess the rendered image or GPU performance. A graphical Forward+ session is still required for visual review, shader/lighting tuning, performance profiling and refinement. The current material, glass, mist and indirect-light techniques are artistic approximations, not offline ray tracing.

To capture the six intended cinematic viewpoints on a machine with a working display:
```sh
godot --path . -- --capture
```
This saves PNG files to the project's `render/` directory and exits.

For inspection of the table settings and both curtains in every dining bay, run `godot --path . -- --capture-details`. It captures all ten bays to the same directory with depth of field disabled.

