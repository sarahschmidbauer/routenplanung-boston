function result = routeBetweenPoints(data, lonStart, latStart, lonEnd, latEnd, useHighway)
%ROUTEBETWEENPOINTS Berechnet eine Route zwischen zwei Punkten (A* oder Highway-Heuristik)
%   data: struct mit geladenen Daten (aus initializeData)
%   lonStart, latStart: Startpunkt (Geo-Koordinaten)
%   lonEnd, latEnd: Zielpunkt (Geo-Koordinaten)
%   useHighway: true/false für Highway-Heuristik
%   result: struct mit Routing-Ergebnis

% GeoTIFF-Info laden
info = loadProjection();
feetPerMeter = unitsratio('survey foot','meter');
meterPerFoot = 1 / feetPerMeter;

% Geo → projiziert (Feet) → Meter
[xStartFeet, yStartFeet] = projfwd(info, latStart, lonStart);
[xEndFeet, yEndFeet] = projfwd(info, latEnd, lonEnd);
xStart = xStartFeet * meterPerFoot;
yStart = yStartFeet * meterPerFoot;
xEnd = xEndFeet * meterPerFoot;
yEnd = yEndFeet * meterPerFoot;

tile_defs = data.tile_defs;
findTile = @(x,y) find(arrayfun(@(t) x>=t.bounds.xmin && x<=t.bounds.xmax && y>=t.bounds.ymin && y<=t.bounds.ymax, tile_defs), 1);
tidStart = findTile(xStart, yStart);
tidEnd   = findTile(xEnd,   yEnd);

if isempty(tidStart) || isempty(tidEnd)
    error('Auswahl liegt außerhalb des abgedeckten Kachelgebiets. Bitte innerhalb der Tiles klicken.');
end

if tidStart == tidEnd
    % Nur eine Kachel nötig → speichersparend laden
    load(tile_defs(tidStart).file, 'L_tile', 'A_tile');
    L_all_split = L_tile; A_all_split = A_tile; clear L_tile A_tile;
else
    % Start und Ziel in unterschiedlichen Kacheln oder Highway → vollständigen Graph laden
    tmpFull = load('mat/roads_all.mat','L_all_split','A_all_split');
    L_all_split = tmpFull.L_all_split;
    A_all_split = tmpFull.A_all_split;
    clear tmpFull;
end

% KD-Tree für alle Knoten (X/Y-Koordinaten)
kd_all = KDTreeSearcher(L_all_split(:,1:2));
degAll = sum(A_all_split > 0, 2);
idxDeg = find(degAll > 0);
kd_deg = KDTreeSearcher(L_all_split(idxDeg,1:2));

% Start/Ziel auf nächste Knoten snappen
startNode = idxDeg(knnsearch(kd_deg, [xStart, yStart], 'Distance', 'euclidean'));
endNode   = idxDeg(knnsearch(kd_deg, [xEnd,  yEnd],   'Distance', 'euclidean'));

% Hauptkomponente bestimmen
G = graph(A_all_split);
comp = conncomp(G);
[~, largestComp] = max(histcounts(comp, 1:(max(comp)+1)));
idxLargest = find(comp == largestComp);
kd_largest = KDTreeSearcher(L_all_split(idxLargest,1:2));

if ~ismember(startNode, idxLargest) || ~ismember(endNode, idxLargest)
    startNode = idxLargest(knnsearch(kd_largest, [xStart, yStart], 'Distance', 'euclidean'));
    endNode   = idxLargest(knnsearch(kd_largest, [xEnd,  yEnd],   'Distance', 'euclidean'));
end

idxMap = zeros(size(L_all_split,1),1);
idxMap(idxLargest) = 1:numel(idxLargest);
Adj_main = A_all_split(idxLargest, idxLargest);
L_main   = L_all_split(idxLargest, :);
startIdx = idxMap(startNode);
endIdx   = idxMap(endNode);

viz = struct('ax', [], 'geo', true, 'geoInfo', info, 'feetPerMeter', feetPerMeter, 'doViz', false);

if ~useHighway
    % Normales A*
    path = A_star(L_main, Adj_main, startIdx, endIdx, viz);
    result.path = path;
    result.L_main = L_main;
    result.info = info;
    result.feetPerMeter = feetPerMeter;
    result.type = 'A*';
else
    % Highway-Heuristik
    kd_highway = data.kd_highway;
    L_highway_split = data.L_highway_split;
    A_highway_split = data.A_highway_split;
    % 1. Nächste Auffahrten
    onHighwayH  = knnsearch(kd_highway, [xStart, yStart], 'Distance', 'euclidean');
    offHighwayH = knnsearch(kd_highway, [xEnd,   yEnd],   'Distance', 'euclidean');
    onHighwayAll  = knnsearch(kd_all, L_highway_split(onHighwayH,1:2),  'Distance', 'euclidean');
    offHighwayAll = knnsearch(kd_all, L_highway_split(offHighwayH,1:2), 'Distance', 'euclidean');
    idxReach = idxLargest(:);
    kd_reach = KDTreeSearcher(L_all_split(idxReach,1:2));
    if ~ismember(offHighwayAll, idxReach)
        offHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(offHighwayH,1:2), 'Distance', 'euclidean'));
    end
    onHighwaySub  = idxMap(onHighwayAll);
    offHighwaySub = idxMap(offHighwayAll);
    if onHighwaySub == 0
        onHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(onHighwayH,1:2), 'Distance', 'euclidean'));
        onHighwaySub = idxMap(onHighwayAll);
    end
    if offHighwaySub == 0
        offHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(offHighwayH,1:2), 'Distance', 'euclidean'));
        offHighwaySub = idxMap(offHighwayAll);
    end
    % 1️⃣ Start → nächste Autobahnauffahrt (Hauptgraph)
    path_start_to_onHighway = A_star(L_main, Adj_main, startIdx, onHighwaySub, viz);
    % 2️⃣ Autobahn → Autobahn (Highway-Graph)
    path_onHighway = A_star(L_highway_split, A_highway_split, onHighwayH, offHighwayH, viz);
    % 3️⃣ Ausfahrt → Ziel (Hauptgraph)
    path_offHighway_to_end = A_star(L_main, Adj_main, offHighwaySub, endIdx, viz);
    result.path_start_to_onHighway = path_start_to_onHighway;
    result.path_onHighway = path_onHighway;
    result.path_offHighway_to_end = path_offHighway_to_end;
    result.L_main = L_main;
    result.L_highway_split = L_highway_split;
    result.info = info;
    result.feetPerMeter = feetPerMeter;
    result.type = 'Highway';
end
end
