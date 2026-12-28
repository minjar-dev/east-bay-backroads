# East Bay Backroads

A touge driving game built from real map data: 3D reconstructions of favorite
back roads around the Bay Area, generated from OpenStreetMap road geometry and
real elevation data, then raced point-to-point (hill climb / downhill) or as loops.

## Vision

Pick a real road — Redwood Road, Grizzly Peak, Mines Road, Calaveras, Palomares —
and drive it in 3D with its actual corners, crests, and camber approximated from
real-world data. Arcade-leaning handling, sim-respecting roads.

## How it works (planned pipeline)

1. **Fetch** — pull a road's geometry from OpenStreetMap (Overpass API) by name/way IDs.
2. **Elevate** — sample elevation along the centerline (SRTM / USGS DEM), smooth it.
3. **Build** — generate a road ribbon mesh (width, shoulders, guardrails where tagged),
   terrain from the DEM, scatter trees/props by land-use tags.
4. **Drive** — Godot 4 vehicle physics, chase cam, checkpoints, ghost/timer for touge runs.

## Status

Scaffold only. First milestone: one road end-to-end (fetch → mesh → drive it).

## Stack

- Godot 4 (game)
- Python (data pipeline: OSM + elevation → mesh data)
- OpenStreetMap data © OpenStreetMap contributors, ODbL

## Roads wishlist

- [ ] Carquinez Scenic Drive + McEwen Road (Crockett → Port Costa → Franklin Canyon) ← M1
- [ ] Redwood Road (Oakland/Castro Valley)
- [ ] Grizzly Peak Blvd (Berkeley/Oakland hills)
- [ ] Mines Road (Livermore → Mt. Hamilton)
- [ ] Calaveras Road (Milpitas/Sunol)
- [ ] Palomares Road (Castro Valley/Sunol)
- [ ] Skyline Blvd (Oakland)
- [ ] Norris Canyon / Crow Canyon (San Ramon/Castro Valley)
