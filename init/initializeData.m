function data = initializeData()
% Initialisiert und lädt alle benötigten Datenstrukturen
% Gibt eine Struct 'data' mit allen geladenen Variablen zurück

%% 1. Falls MAT-Dateien noch nicht existieren → initialisieren
if ~isfile('mat/roads_all.mat')
    % Initialisieren der Shapefile-Daten 
    [roads, roads_geo] = init_shapefile();

    % Erzeugen der Straßenklassen und -gruppen
    save_roads_classes_and_groups(roads, roads_geo);
end

%% 2. Falls Worldfile noch nicht existiert → erzeugen
if ~isfile('data/screenshot.pgw')
    % bekannte Punkte:
    pixelPoints = [
        959 132;
        585 637;
        1350 626;
        1008 634
    ];
    geoPoints = [
        42.368912  -71.073110;
        42.352106  -71.089976;
        42.352581  -71.054957;
        42.352106  -71.070664
    ];
    [a11, a12, a21, a22, tx, ty] = calcWorldfile(pixelPoints, geoPoints);
end

%% 3. Straßengruppen und weitere Daten laden
% roads_all
matAll = load('mat/roads_all.mat');
data.roads_all = matAll.roads_all;
data.roads_all_geo = matAll.roads_all_geo;
data.roads_all_split = matAll.roads_all_split;
data.A_all_split = matAll.A_all_split;
data.L_all_split = matAll.L_all_split;
data.Lap_all_split = matAll.Lap_all_split;
data.A_all = matAll.A_all;
data.L_all = matAll.L_all;
data.Lap_all = matAll.Lap_all;

% roads_highway
matHighway = load('mat/roads_highway.mat');
data.roads_highway = matHighway.roads_highway;
data.roads_highway_geo = matHighway.roads_highway_geo;
data.roads_highway_split = matHighway.roads_highway_split;
data.A_highway_split = matHighway.A_highway_split;
data.L_highway_split = matHighway.L_highway_split;
data.Lap_highway_split = matHighway.Lap_highway_split;
data.A_highway = matHighway.A_highway;
data.L_highway = matHighway.L_highway;
data.Lap_highway = matHighway.Lap_highway;

% roads_local
matLocal = load('mat/roads_local.mat');
data.roads_local = matLocal.roads_local;
data.roads_local_geo = matLocal.roads_local_geo;
data.roads_local_split = matLocal.roads_local_split;
data.A_local_split = matLocal.A_local_split;
data.L_local_split = matLocal.L_local_split;
data.Lap_local_split = matLocal.Lap_local_split;
data.A_local = matLocal.A_local;
data.L_local = matLocal.L_local;
data.Lap_local = matLocal.Lap_local;

% KD-Tree highway
tmp = load('mat/kdtree_highway.mat','kd_highway');
data.kd_highway = tmp.kd_highway;
tmp = load('mat/tile_defs.mat','tile_defs');
data.tile_defs = tmp.tile_defs;

end
