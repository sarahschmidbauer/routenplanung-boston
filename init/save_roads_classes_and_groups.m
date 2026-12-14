function save_roads_classes_and_groups(roads, roads_geo)



    %% 1. Sicherstellen, dass der Ordner existiert
    if ~exist('mat', 'dir')
        mkdir('mat');
    end

    %% 2. Straßenklassen extrahieren und speichern
    all_classes = [roads.CLASS];
    unique_classes = unique(all_classes);

    % Zellen-Array zum Speichern der Klassendaten für Gruppierung
    roads_classes = cell(1, numel(unique_classes));
    roads_classes_geo = cell(1, numel(unique_classes));

    for k = 1:numel(unique_classes)
        class_val = unique_classes(k);

        % Straßen dieser Klasse
        roads_class = roads(all_classes == class_val);
        roads_classes{k} = roads_class;

        % geo-Kopie für Visualisierung
        roads_class_geo = roads_geo(all_classes == class_val);
        roads_classes_geo{k} = roads_class_geo;

        % Straßen jeder Klasse in separate .mat-Dateien speichern
        filename = fullfile('mat', sprintf('roads_class_%d.mat', class_val));
        save(filename, 'roads_class', 'roads_class_geo');
    end

    %% 3. Gruppen bilden 
    % Highway: class 1,2,3
    roads_highway = vertcat(roads_classes{1:3});  
    roads_highway_geo = vertcat(roads_classes_geo{1:3});  

    % Local: class 4,5,6,7
    roads_local = vertcat(roads_classes{4:7});  
    roads_local_geo = vertcat(roads_classes_geo{4:7}); 

    % All: alle Straßen
    roads_all = roads;
    roads_all_geo = roads_geo;

    %% 4. Adjazenzmatrix und Knotenliste für jede Gruppe erzeugen

    % Adjazenz basierend auf Original-Segment-Endpunkten
    [A_highway, L_highway] = shapefileToAdjMatrix(roads_highway);
    [A_local,   L_local]   = shapefileToAdjMatrix(roads_local);
    [A_all,     L_all]     = shapefileToAdjMatrix(roads_all);

    % Geometrie in einzelne Teilstücke zerlegen
    roads_highway_split = splitRoadsIntoSegments(roads_highway);
    roads_local_split   = splitRoadsIntoSegments(roads_local);
    roads_all_split     = splitRoadsIntoSegments(roads_all);

    % Adjazenz basierend auf gesplitteten Stützpunkten (feinere Knoten)
    [A_highway_split, L_highway_split] = shapefileToAdjMatrix(roads_highway_split);
    [A_local_split,   L_local_split]   = shapefileToAdjMatrix(roads_local_split);
    [A_all_split,     L_all_split]     = shapefileToAdjMatrix(roads_all_split);


    %% Laplace-Matrizen erzeugen (ungesplittet und gesplittet)

    Lap_highway      = createLaplace(A_highway);
    Lap_local        = createLaplace(A_local);
    Lap_all          = createLaplace(A_all);

    Lap_highway_split = createLaplace(A_highway_split);
    Lap_local_split   = createLaplace(A_local_split);
    Lap_all_split     = createLaplace(A_all_split);

    %% 5. kd-Trees erzeugen (gesplittete Knotenlisten)
    % speichert die X/Y-Koordinaten aller Knoten in einer Baumstruktur
    % kd tree für alle Knoten des Gesamtnetzes (für schnelle NAchbarsuche)
    kd_all = KDTreeSearcher(L_all_split(:,1:2));
    % kd tree für highway (wichitg für highway heuristik)
    kd_highway = KDTreeSearcher(L_highway_split(:,1:2));

    %% 6. 2x2 Kacheln erzeugen (Bounding Boxes) für Gesamtnetz und Highway
    xmin = min(L_all_split(:,1)); xmax = max(L_all_split(:,1));
    ymin = min(L_all_split(:,2)); ymax = max(L_all_split(:,2));
    xmid = (xmin + xmax) / 2; ymid = (ymin + ymax) / 2;

    tiles = cell(4,1);

    % Knoten in vier Kacheln aufteilen
    tiles{1} = find(L_all_split(:,1) <= xmid & L_all_split(:,2) <= ymid);
    tiles{2} = find(L_all_split(:,1) >  xmid & L_all_split(:,2) <= ymid);
    tiles{3} = find(L_all_split(:,1) <= xmid & L_all_split(:,2) >  ymid);
    tiles{4} = find(L_all_split(:,1) >  xmid & L_all_split(:,2) >  ymid);

    tile_defs = struct('name', {}, 'bounds', {}, 'file', {});

    for t = 1:4
        idx = tiles{t};

        % für jede Kachel werden Knoten und die zugehörige Adjazenzmatrix extrahiert
        L_tile = L_all_split(idx, :);
        A_tile = A_all_split(idx, idx);
        % kd tree für jede Kachel erzeugt
        kd_tile = KDTreeSearcher(L_tile(:,1:2));
        % Grenzen der Kachel werden als Struktur gespeichert
        bounds = struct( ...
            'xmin', min(L_tile(:,1)), 'xmax', max(L_tile(:,1)), ...
            'ymin', min(L_tile(:,2)), 'ymax', max(L_tile(:,2)));

        fileName = fullfile('mat', sprintf('tile_%d.mat', t));
        save(fileName, 'L_tile', 'A_tile', 'kd_tile', 'idx', 'bounds', '-v7.3');

        tile_defs(end+1) = struct('name', sprintf('tile_%d', t), 'bounds', bounds, 'file', fileName); %#ok<AGROW>
    end

    save('mat/tile_defs.mat', 'tile_defs');

    %% 7. Gruppen + Adjazenzmatrix + kd-Trees speichern

    save('mat/roads_highway.mat', 'roads_highway', 'roads_highway_geo', 'roads_highway_split', 'A_highway_split', 'L_highway_split', 'Lap_highway_split', 'A_highway', 'L_highway', 'Lap_highway');
    save('mat/roads_local.mat',   'roads_local',   'roads_local_geo',   'roads_local_split',    'A_local_split',   'L_local_split',   'Lap_local_split',   'A_local',   'L_local',   'Lap_local');
    save('mat/roads_all.mat',     'roads_all',     'roads_all_geo',     'roads_all_split',      'A_all_split',     'L_all_split',     'Lap_all_split',     'A_all',     'L_all',     'Lap_all');

    % kd-Trees separat speichern (v7.3 für größere Objekte sicher)
    save('mat/kdtree_all.mat', 'kd_all', '-v7.3');
    save('mat/kdtree_highway.mat', 'kd_highway', '-v7.3');


end

