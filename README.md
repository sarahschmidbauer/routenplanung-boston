# Route Planning Boston

![A* search with highway heuristic](docs/route.gif)

*A\* route with the highway heuristic: local roads to the nearest on-ramp (red), along
the highway (blue), then local roads from the off-ramp to the destination.*

## About

A route planner for the road network of Boston, written in MATLAB. It turns a road
shapefile into a graph, finds shortest routes with A*, plans sightseeing tours and
shows everything on a georeferenced map. A small app with buttons makes all functions
usable without touching the code.

The project was built in the 3rd semester of the B.Sc. Geodata Science at
Hochschule München.

## Features

- **Road network as a graph:** road segments from the shapefile become nodes
  (intersections) and weighted edges, grouped by road class (highways, local roads)
- **Shortest route with A\*:** click a start and an end point on the map; the route is
  computed and drawn step by step
- **Highway heuristic:** an alternative A* variant that routes via the nearest highway
  on-ramp and off-ramp
- **Map matching:** clicked points are snapped to the nearest road node with a KD-tree
- **Connectivity check:** the main connected component is found, and the Laplacian
  matrix (number of zero eigenvalues, Fiedler value) confirms that the graph is
  connected; blocked road segments can be tested as well
- **Sightseeing tour (TSP):** a round trip through up to 13 sights is optimised with an
  ant colony algorithm
- **Minimum spanning tree:** Kruskal's algorithm connects the sights along the roads
- **Georeferencing:** a world file is computed from control points so a map image lines
  up with the road data; coordinates are converted from NAD83 (projected) to
  latitude/longitude
- **Tiling:** the map is split into 2x2 tiles so only the needed part is loaded
- **Animation:** the A* search can be exported as a video

![Sightseeing tour](docs/tour.gif)

*Round trip through 13 sights, optimised with the ant colony algorithm. The numbers show
the order of the stops; the circle marks the start.*

## Highlights

- All core algorithms (A*, ant colony optimisation, Kruskal) are implemented by hand
  in `init/`, not taken from a toolbox
- Interactive app (`SimpleUI.m`) with buttons for routing, tours, MST, map view and
  colour coding
- [`docs/concepts.md`](docs/concepts.md) explains the methods used (A* vs. Dijkstra,
  world files, Laplacian matrix, KD-tree, shapefiles, map matching)

## Project structure

```
main.m          step-by-step script with all analyses and plots
ui_main.m       starts the app
SimpleUI.m      the app (buttons on the left, map on the right)
init/           algorithms and helper functions
data/           road and place-name shapefiles of Boston
docs/           concepts and the route animation
```

## Getting started

Requirements: MATLAB with the **Mapping Toolbox** and the **Statistics and Machine
Learning Toolbox** (for the KD-tree).

### Data

Everything needed to run the project is included:

- `data/boston_roads.*` and `data/boston_placenames.*`: roads and place names of Boston.
  Source: MassGIS, Commonwealth of Massachusetts (see `data/boston_roads.txt`).
- `data/projection.mat`: the map projection (NAD83, US survey feet) used to convert
  coordinates to latitude/longitude.
- `data/screenshot.pgw`: the world file that georeferences the map image.

The map image itself (`data/screenshot.png`, a Google Maps screenshot) is **not
included** for copyright reasons. Without it, the app shows the road map and all
routing, tour and MST functions work; only the satellite overlay view is unavailable.
To use the overlay, add your own map image of the same area as `data/screenshot.png`
and adjust the control points for the world file at the top of `main.m`.

On the first run, the derived data (road classes, adjacency matrices, KD-trees, tiles)
is computed and saved to `mat/`. Later runs load it from there.

### Run the app

1. Run `ui_main.m`.
2. Press **Initialisieren** first; it loads the data and shows the road map.
3. Choose an action:
   - **kürzeste Strecke A\***: click start and end on the map
   - **Highway Strecke**: same, with the highway heuristic
   - **Tourenplanung**: tour through the 13 predefined sights or up to 10 of your own
     points (left click to add, right click to finish)
   - **Minimaler Spannbaum**: MST instead of a tour
   - **Kartenansicht ändern** / **Farben**: switch between road and satellite view
     (needs the map image, see above), highlight highways
4. **Important:** after each action (A\*, highway route, tour or MST), press **Clear**
   before starting a new one. Clear resets the map; otherwise the new result is drawn on
   top of the old one.

### Run the script

Run `main.m` section by section. In the section *normales A\* Routing*, set
`useHighway = true` to use the highway heuristic instead of plain A*.
