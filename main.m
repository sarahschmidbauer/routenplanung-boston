addpath("init/");

close all;
clear;
clc;


%% 1. Falls MAT-Dateien noch nicht existieren → initialisieren
if ~isfile('mat/roads_all.mat')
    disp('>> Initialisiere Shapefile-Daten ...');
    tStart = tic;
    [roads, roads_geo] = init_shapefile();
    tElapsed = toc(tStart);
    disp(['Shapefile Transformation: ' num2str(tElapsed) ' s']);

    disp('>> Erzeuge Straßenklassen und -gruppen ...')
    tStart = tic;
    save_roads_classes_and_groups(roads, roads_geo);
    tElapsed = toc(tStart);
    disp(['Speichern der Straßenklassen und -gruppen: ' num2str(tElapsed) ' s'])
end

%% 2. Falls Worldfile noch nicht existiert → erzeugen
if ~isfile('data/screenshot.pgw')
    disp('>> Erzeuge Worldfile für Screenshot ...');
    tStart = tic;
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

    % Aufruf der Hilfsfunktion
    [a11, a12, a21, a22, tx, ty] = calcWorldfile(pixelPoints, geoPoints);
    tElapsed = toc(tStart);
    disp(['Erzeugen des Worldfiles: ' num2str(tElapsed) ' s'])
end


%% 2. Straßengruppen laden (ungesplittet + gesplittet)


tmp = load('mat/roads_all.mat', 'roads_all_geo', 'A_all_split', 'L_all_split', 'Lap_all_split');
tmp = load('mat/roads_all.mat');
roads_all = tmp.roads_all;
roads_all_geo = tmp.roads_all_geo;
roads_all_split = tmp.roads_all_split;
A_all_split = tmp.A_all_split;
L_all_split = tmp.L_all_split;
Lap_all_split = tmp.Lap_all_split;
A_all = tmp.A_all;
L_all = tmp.L_all;
Lap_all = tmp.Lap_all;
clear tmp;
tmp = load('mat/roads_highway.mat');
roads_highway = tmp.roads_highway;
roads_highway_geo = tmp.roads_highway_geo;
roads_highway_split = tmp.roads_highway_split;
A_highway_split = tmp.A_highway_split;
L_highway_split = tmp.L_highway_split;
Lap_highway_split = tmp.Lap_highway_split;
A_highway = tmp.A_highway;
L_highway = tmp.L_highway;
Lap_highway = tmp.Lap_highway;
clear tmp;
tmp = load('mat/roads_local.mat');
roads_local = tmp.roads_local;
roads_local_geo = tmp.roads_local_geo;
roads_local_split = tmp.roads_local_split;
A_local_split = tmp.A_local_split;
L_local_split = tmp.L_local_split;
Lap_local_split = tmp.Lap_local_split;
A_local = tmp.A_local;
L_local = tmp.L_local;
Lap_local = tmp.Lap_local;
clear tmp;

% kd-Tree highway laden (global)
tmp = load('mat/kdtree_highway.mat','kd_highway'); kd_highway = tmp.kd_highway;
tmp = load('mat/tile_defs.mat','tile_defs'); tile_defs = tmp.tile_defs;
clear tmp;

%% 3. Gruppen anzeigen
figure('Name','Boston Roads – Gruppen','Renderer','opengl');

% Alle Straßen
subplot(1,3,1)
mapshow(roads_all_geo, 'DisplayType','line', 'Color',[0.3 0.3 0.3])
title('All')
xlabel('Longitude'); ylabel('Latitude'); grid on;

% Highway
subplot(1,3,2)
mapshow(roads_highway_geo, 'DisplayType','line', 'Color','r')
title('Highways')
xlabel('Longitude'); ylabel('Latitude'); grid on;

% Local
subplot(1,3,3)
mapshow(roads_local_geo, 'DisplayType','line', 'Color','g')
title('Local Roads')
xlabel('Longitude'); ylabel('Latitude'); grid on;


%% 4. Overlay mit allen Straßen anzeigen

figure('Name','Boston Roads – Overlay','Renderer','opengl');

% Bild laden
[img, R] = loadBasemap();

% Bild anzeigen 
if ~isempty(img), mapshow(img, R); end
axis xy equal tight;
xlabel('Longitude');
ylabel('Latitude');
hold on;

% Kartenausschnitt mit roads_all überlagern
mapshow(roads_all_geo);
hold off;

%% 5. Overlay mit allen unterschiedlichen Straßenklassen darstellen

roadspec = create_roadspec();

figure('Name','Boston Roads – Overlay mit unterschiedlichen Farben','Renderer','opengl');

% Bild anzeigen 
if ~isempty(img), mapshow(img, R); end
axis xy equal tight;
xlabel('Longitude');
ylabel('Latitude');
hold on;

% Kartenausschnitt mit roads_all in unterschiedlichen Farben überlagern
mapshow(roads_all_geo, 'SymbolSpec', roadspec);
hold off;

%% 6. Visualisierung der Adjazenzmatrix, mit Kreuzungen und Straßensegmenten

% Adjazenz der Original-Segmenten zur Darstellung "echter" Kreuzungen

testShapefile(roads_all_split, L_all_split, 'Alle Straßen und Kreuzungen');
testShapefile(roads_highway_split, L_highway_split, 'Highway und Kreuzungen');
testShapefile(roads_local_split, L_local_split, 'Local Roads und Kreuzungen');

%% 7. Point2Point Matching + A* mit Wegmitte-Heuristik (On/Off-Ramp)

% Geo-Info laden 
info = loadProjection();     % Projektion (Feet)
feetPerMeter = unitsratio('survey foot','meter');
meterPerFoot = 1 / feetPerMeter;

%% Start / Ziel interaktiv wählen 

figure('Name','Start und Ziel wählen');
hold on; axis equal; grid on;
mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
title('Klicke START, dann ZIEL');
xlabel('Longitude'); ylabel('Latitude');

pts = ginput(2);
lonStart = pts(1,1); latStart = pts(1,2);
lonEnd   = pts(2,1); latEnd   = pts(2,2);

% Markiere die gewählten Punkte als rote Kreise
plot(lonStart, latStart, 'o', 'MarkerSize', 10, 'LineWidth', 2);
plot(lonEnd,   latEnd,   'o', 'MarkerSize', 10, 'LineWidth', 2);

%% Umwandlung der Koordinaten

% Umwandlung von geographisch in projizierte Koordinaten (survey feet)
[xStartFeet, yStartFeet] = projfwd(info, latStart, lonStart);
[xEndFeet,   yEndFeet]   = projfwd(info, latEnd,   lonEnd);

% Umwanldung von Survey Feet in Meter
xStart = xStartFeet * meterPerFoot;
yStart = yStartFeet * meterPerFoot;
xEnd   = xEndFeet   * meterPerFoot;
yEnd   = yEndFeet   * meterPerFoot;

%% Punkt-zu-Knoten-Zuordnung 

% Kachel für Start/Ziel bestimmen
findTile = @(x,y) find(arrayfun(@(t) x>=t.bounds.xmin && x<=t.bounds.xmax && y>=t.bounds.ymin && y<=t.bounds.ymax, tile_defs), 1);
tidStart = findTile(xStart, yStart);
tidEnd   = findTile(xEnd,   yEnd);

if isempty(tidStart) || isempty(tidEnd)
    error('Auswahl liegt außerhalb des abgedeckten Kachelgebiets. Bitte innerhalb der Tiles klicken.');
end

if tidStart == tidEnd
    % Nur eine Kachel nötig → speichersparend laden
    load(tile_defs(tidStart).file, 'L_tile', 'A_tile');
    L_search = L_tile; A_search = A_tile; clear L_tile A_tile;
else
    % Start und Ziel in unterschiedlichen Kacheln oder Highway → vollständigen Graph laden
    % vollständiger Graph ist schon geladen (Abschnitt 2)
    L_search = L_all_split;
    A_search = A_all_split;
end

% KD-Tree für alle Knoten (X/Y-Koordinaten) – für schnelle Nachbarschaftssuche
kd_all = KDTreeSearcher(L_search(:,1:2));

% Knotengrad berechnen: Für jeden Knoten zählen, wie viele Verbindungen (Kanten) er hat
degAll = sum(A_search > 0, 2);

% Nur Knoten mit mindestens einer Verbindung (also keine isolierten Punkte) auswählen
idxDeg = find(degAll > 0);

% KD-Tree nur für die verbundenen Knoten (damit Start/Ziel immer erreichbar sind)
kd_deg = KDTreeSearcher(L_search(idxDeg,1:2));

% Den gewählten Startpunkt auf den nächstgelegenen verbundenen Knoten "snappen"
startNode = idxDeg(knnsearch(kd_deg, [xStart, yStart], 'Distance', 'euclidean'));

% Dasselbe für den Zielpunkt
endNode   = idxDeg(knnsearch(kd_deg, [xEnd,  yEnd],   'Distance', 'euclidean'));

% Ausgabe der gefundenen Knoten-IDs für Start und Ziel
fprintf('Startknoten: %d | Zielknoten: %d\n', startNode, endNode);

%% Connected Graph (Erreichbarkeit + Hauptgraph)

figure; hold on; axis equal; grid on;
mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
xlabel('Longitude'); ylabel('Latitude');

ax = gca;
viz = struct( ...
    'ax', ax, ...
    'geo', true, ...
    'geoInfo', info, ...
    'feetPerMeter', feetPerMeter);

[A_marked, reachable] = A_star_connectedGraph( ...
    L_search, A_search, startNode, [], viz);
if ~ismember(endNode, reachable) || numel(reachable) < 2
    % Ziel nicht erreichbar oder weniger als zwei Knoten erreichbar→ beide auf größte Komponente 
    G = graph(A_search);
    comp = conncomp(G);
    [~, largestComp] = max(histcounts(comp, 1:(max(comp)+1)));
    idxLargest = find(comp == largestComp);
    kd_largest = KDTreeSearcher(L_search(idxLargest,1:2));

    startNode = idxLargest(knnsearch(kd_largest, [xStart, yStart], 'Distance', 'euclidean'));
    endNode   = idxLargest(knnsearch(kd_largest, [xEnd,  yEnd],   'Distance', 'euclidean'));
    warning('Start/Ziel lagen in isolierter Komponente – auf größte Komponente geschnappt.');

    [A_marked, reachable] = A_star_connectedGraph( ...
        L_search, A_search, startNode, [], viz);
end

% Hauptkomponente auf erreichbare Knoten zuschneiden 
idxMap = zeros(size(L_search,1),1);          % Map Originalindex -> Subgraphindex
idxMap(reachable) = 1:numel(reachable);
Adj_main = A_search(reachable, reachable);
L_main   = L_search(reachable, :);
startIdx = idxMap(startNode);
endIdx   = idxMap(endNode);

% Anteil der größten Komponente berechnen und ausgeben
G_all = graph(A_search);
comp_all = conncomp(G_all);
counts = histcounts(comp_all, 1:(max(comp_all)+1));
maxCompSize = max(counts);
percent = (maxCompSize / numel(comp_all)) * 100;
fprintf('Größte Komponente: %.2f%% der Knoten (Anzahl: %d von %d)\n', percent, maxCompSize, numel(comp_all));


%% normales A* Routing (auf dem Hauptgraphen)
% Highway-Heuristik aktivieren/deaktivieren
useHighway = false;

if ~useHighway
    figure; hold on; axis equal; grid on;
    mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
    xlabel('Longitude'); ylabel('Latitude');
    ax = gca;

    viz = struct('ax', ax, 'geo', true, 'geoInfo', info, 'feetPerMeter', feetPerMeter, 'doViz', true);
    shortestPath = A_star(L_main, Adj_main, startIdx, endIdx, viz);
end
%% Highway-Heuristik

onHighwayH  = knnsearch(kd_highway, [xStart, yStart]); % nächstgelegener Knoten auf Highway vom Start
offHighwayH = knnsearch(kd_highway, [xEnd,   yEnd]); % nächstgelegener Knoten auf Highway vom Ziel

% Abbildung auf Gesamtgraph
% sucht nächsten Knoten zu Highway-Knoten auf Gesamtgraphen
onHighwayAll  = knnsearch(kd_all, L_highway_split(onHighwayH,1:2)); 
offHighwayAll = knnsearch(kd_all, L_highway_split(offHighwayH,1:2));

%% Weg-Mitte-Heuristik A* 
% Highway-Knoten auf erreichbaren Teilgraph einschnappen, damit die Heuristik läuft
if useHighway
    idxReach = reachable(:);
    kd_reach = KDTreeSearcher(L_search(idxReach,1:2));

    % Prüfen on der Off-Highway-Knoten im erreichbaren Teilgraphen liegt
    if ~ismember(offHighwayAll, idxReach)
        % wenn nicht -> nächstgelegener erreichbare Knoten
        offHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(offHighwayH,1:2), 'Distance', 'euclidean'));
        warning('Off-Ramp lag außerhalb der erreichbaren Komponente – auf erreichbaren Knoten geschnappt.');
    end

    % Auf Subgraph-Indizes abbilden
    onHighwaySub  = idxMap(onHighwayAll);
    offHighwaySub = idxMap(offHighwayAll);

    % Falls Mapping fehlschlägt -> neu auf erreichbare Knoten schnappen
    if onHighwaySub == 0
        onHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(onHighwayH,1:2), 'Distance', 'euclidean'));
        onHighwaySub = idxMap(onHighwayAll);
    end
    if offHighwaySub == 0
        offHighwayAll = idxReach(knnsearch(kd_reach, L_highway_split(offHighwayH,1:2), 'Distance', 'euclidean'));
        offHighwaySub = idxMap(offHighwayAll);
    end
end

if useHighway
    % Visualisierung für Highway-Teilrouten deaktivieren
    vizNoViz = viz;
    vizNoViz.doViz = false;

    % 1️⃣ Start → nächste Autobahnauffahrt (Hauptgraph)
    path_start_to_onHighway = A_star(L_main, Adj_main, startIdx, onHighwaySub, vizNoViz);

    % 2️⃣ Autobahn → Autobahn (Highway-Graph, gleiche Geo-Konvertierung möglich)
    path_onHighway = A_star(L_highway_split, A_highway_split, onHighwayH, offHighwayH, vizNoViz);

    % 3️⃣ Ausfahrt → Ziel (Hauptgraph)
    path_offHighway_to_end = A_star(L_main, Adj_main, offHighwaySub, endIdx, vizNoViz);
end


%% Movie-Visualisierung 
if useHighway
    videoFile = 'A_star_route.avi';
    v = VideoWriter(videoFile);
    v.FrameRate = 1;   % 1 Frame = 1 Sekunde
    open(v);

    % Pfade zusammenführen (Gesamtgraph + Highway)
    coords1 = to_geo(L_main(path_start_to_onHighway,1:2), info, feetPerMeter);
    coords2 = to_geo(L_highway_split(path_onHighway,1:2),      info, feetPerMeter);
    coords3 = to_geo(L_main(path_offHighway_to_end,1:2),  info, feetPerMeter);
    coords  = [coords1; coords2; coords3];

    % Figure vorbereiten
    fig = figure;
    hold on; axis equal; grid on;
    mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
    title('A* mit Wegmitte-Heuristik');
    xlabel('Longitude'); ylabel('Latitude');

    hPath = plot(nan, nan, 'r-', 'LineWidth', 2.5);
    plot(coords(1,1), coords(1,2), 'g*', 'MarkerSize', 10);      % Start
    plot(coords(end,1), coords(end,2), 'r*', 'MarkerSize', 10);  % Ziel

    % Schrittweise zeichnen + speichern
    for i = 1:size(coords,1)
        set(hPath, 'XData', coords(1:i,1), 'YData', coords(1:i,2));
        drawnow;
        writeVideo(v, getframe(fig));
    end

    close(v);
    implay(videoFile);
end

%% Laplace-Matrix: Zusammenhangskomponenten prüfen

classes_main = {'Alle Straßen', 'Highway', 'Local'};
Laps_main = {Lap_all_split, Lap_highway_split, Lap_local_split};
for k = 1:3
    [isConn, nComp] = checkConnectivity(Laps_main{k});
    if isConn
        disp([classes_main{k}, ': zusammenhängend (1 Komponente).']);
    else
        disp([classes_main{k}, ': ', num2str(nComp), ' Komponenten.']);
    end
end


%% Anzahl Auf- und Abfahrten (split, größte Komponente, toleranter Grad)

deg_hw = sum(A_highway_split > 0, 2); % Knotengrad im Highway-Graph (Anzahl Kanten pro Knoten)
deg_all = sum(A_all_split > 0, 2);    % Knotengrad im Gesamtgraph

fprintf('HW(split) Knoten: %d | Grad<=2: %d | min/max Grad: %d/%d\n', ...
    numel(deg_hw), sum(deg_hw<=2), min(deg_hw), max(deg_hw)); % Übersicht: wie viele Knoten, wie viele Rampen-Kandidaten

kd_all = KDTreeSearcher(L_all_split(:,1:2)); % KD-Tree für alle Knoten im Gesamtgraph
map_hw_to_all = knnsearch(kd_all, L_highway_split(:,1:2), 'Distance', 'euclidean'); % Mapping: Highway-Knoten auf nächsten Knoten im Gesamtgraph

% Rampen sind Highway-Knoten mit Grad <= 2 (also Enden oder Abzweigungen)
rampNodes = find(deg_hw <= 2 & deg_all(map_hw_to_all) > deg_hw);
fprintf('Rampen (split, Grad<=2-Heuristik): %d\n', numel(rampNodes)); % Anzahl gefundener Rampen ausgeben
%% Sperrung von Straßensegmenten + Prüfen des Zusammenhangs

seg = 13;

if seg <= size(A_highway_split,1)
    % Finde alle Nachbarn des gewählten Segments (alle direkt verbundenen Knoten)
    neighbors = find(A_highway_split(seg,:) > 0);
    % Kopiere die Adjazenzmatrix, um Änderungen lokal vorzunehmen
    A_blocked = A_highway_split;
    % Entferne die Verbindung zwischen dem Segment und allen Nachbarn (beidseitig)
    for n = neighbors
        A_blocked(seg,n) = 0;
        A_blocked(n,seg) = 0;
    end

    % Erzeuge die Laplace-Matrix des modifizierten (gesperrten) Highway-Graphen
    Lap_blocked = createLaplace(A_blocked);
    % Prüfe, ob der Highway nach der Sperrung noch zusammenhängend ist
    [isConn, nComp] = checkConnectivity(Lap_blocked);
    if isConn
        disp('Highway bleibt zusammenhängend.');
    else
        disp(['Highway zerfällt in ', num2str(nComp), ' Komponenten.']);
    end
end

%% Tourenplanung

%% Punkte auswählen und Visualisieren

% Sightsseing Places laden
S = shaperead('data/boston_placenames.shp');
coords = [[S.X]' [S.Y]'];   % projizierte X/Y aus dem Shapefile
idx = [1 2 3 4 5 6 7 8 9 10 11 12 13]; % oder [1 3 6 8 11 13];   % gewählte Indizes
selectedCoords = coords(idx, :);          % gewählte Punkte

% GeoTIFF-Info laden für Umrechnung
info = loadProjection();
feetPerMeter = unitsratio('survey foot','meter');

% Sightseeing-Punkte in Geo-Koordinaten umrechnen
selectedCoords_geo = to_geo(selectedCoords, info, feetPerMeter);
coords_geo = to_geo(coords, info, feetPerMeter);

figure; hold on; axis equal; grid on;
mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
xlabel('Longitude'); ylabel('Latitude');
scatter(coords_geo(:,1), coords_geo(:,2), 12, 'k.');
% Sightseeing-Punkte als blaue Kreuze
scatter(selectedCoords_geo(:,1), selectedCoords_geo(:,2), 80, 'b', 'x', 'LineWidth', 2);
text(selectedCoords_geo(:,1), selectedCoords_geo(:,2), string(idx), ...
    'VerticalAlignment','bottom','HorizontalAlignment','right');
title('Auswahl räumlich verteilter Sightseeing-Punkte (Geo)');
legend('Alle Sightseeing-Orte','Ausgewählte Punkte');

%% Routen zwischen den ausgwählten Punkten berechnen und visualiseren

numPoints = size(selectedCoords,1);
routes = cell(numPoints, numPoints);
routeLengths = zeros(numPoints, numPoints);

% KD-Tree für alle Knoten (X/Y-Koordinaten) – für schnelle Zuordnung
kd_all = KDTreeSearcher(L_all_split(:,1:2));

% für alle Paare werden die kürzesten Straßenrouten berechnet und gespeichert
for i = 1:numPoints
    for j = 1:numPoints
        if i == j
            continue;
        end
        % Start- und Zielpunkt auf nächstgelegene Knoten im Straßennetz abbilden
        startNode = knnsearch(kd_all, selectedCoords(i,:), 'Distance', 'euclidean');
        endNode   = knnsearch(kd_all, selectedCoords(j,:), 'Distance', 'euclidean');
        % Kürzeste Route berechnen (z.B. mit A*)
        path = A_star(L_all_split, A_all_split, startNode, endNode);
        routes{i,j} = path;
        % Länge berechnen (Summe der Segmentlängen)
        if ~isempty(path)
            routeLengths(i,j) = sum(sqrt(sum(diff(L_all_split(path,1:2)).^2,2)));
        else
            routeLengths(i,j) = Inf;
        end
    end
end

save('mat/routes_sightseeing.mat', 'routes', 'routeLengths', 'selectedCoords');

% Routen visualisieren auf Geo-Karte 
figure; hold on; axis equal; grid on;
mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
xlabel('Longitude'); ylabel('Latitude');
% Sightseeing-Punkte als blaue Kreuze
scatter(selectedCoords_geo(:,1), selectedCoords_geo(:,2), 80, 'b', 'x', 'LineWidth', 2);
for i = 1:numPoints
    for j = i+1:numPoints
        path = routes{i,j};
        if ~isempty(path)
            route_geo = to_geo(L_all_split(path,1:2), info, feetPerMeter);
            plot(route_geo(:,1), route_geo(:,2), 'Color', [1 0 0], 'LineWidth', 1.5);
        end
    end
end
title('Alle Routen zwischen Sightseeing-Punkten (Geo)');
legend('Sightseeing-Punkte','Distanzen');

%% Datenstrukturen für Ameisenalgorithmus (TSP)

% 1. Wegstreckenheuristik (Inverse der Routenlänge, 0 auf Diagonale)
% Distanzmatrix speichert für jedes Paar von Sightseeing-Punkten die Distanz
% -> je kürzer die Route, desto attraktiver für die Ameisen
heuristic = zeros(numPoints, numPoints);
for i = 1:numPoints
    for j = 1:numPoints
        if i ~= j && routeLengths(i,j) < Inf
            heuristic(i,j) = 1 / routeLengths(i,j);
        end
    end
end

% 2. Pheromonmatrix (Initialwert z.B. 1 auf allen Kanten, 0 auf Diagonale)
% MAtrix mit überall 1 außer Diagonal nur 0 -> überall gleich attraktiv am Anfang
pheromones = ones(numPoints, numPoints) - eye(numPoints); 

% 3. Ameisenstruktur (Beispiel für 10 Ameisen)
numAnts = 10;
ants = struct('tour', cell(1,numAnts), ...
              'visited', cell(1,numAnts), ...
              'length', num2cell(zeros(1,numAnts)));

% Initialisierung für jede Ameise (leere Tour, keine besuchten Knoten)
for k = 1:numAnts
    ants(k).tour = [];
    ants(k).visited = false(1,numPoints);
    ants(k).length = 0;
end

%% Ameisenalgorithmus: Durchlauf über t Generationen (mit Funktionsaufruf) 

% Parameter für ACO
tMax = 100;           % Anzahl Generationen (Abbruchkriterium)
rho = 0.5;            % Pheromon-Verdunstungsrate
alpha = 1;            % Einfluss Pheromon
beta = 2;             % Einfluss Heuristik
delta = 1;            % Pheromon-Zuwachs (kann angepasst werden)

% Distanzmatrix für das TSP
A = zeros(numPoints, numPoints);
for i = 1:numPoints
    for j = 1:numPoints
        if i ~= j
            A(i,j) = routeLengths(i,j);
        end
    end
end

% ACO-Funktion aufrufen 
[bestTour, bestLength, pheromones] = mainACO(A, beta, alpha, rho, delta, tMax);

disp('Beste gefundene Tour:');
disp(bestTour);
disp(['Länge: ', num2str(bestLength/1000), ' km']);


% Visualisierung der besten TSP-Tour mit Straßenverlauf

% Tour zyklisch machen (Rundreise)
if bestTour(end) ~= bestTour(1)
    bestTour = [bestTour bestTour(1)];
end

% Bild laden und georeferenzieren
[img, R] = loadBasemap();

figure; hold on; axis equal; grid on;
if ~isempty(img), mapshow(img, R); end
xlabel('Longitude'); ylabel('Latitude');

% Sightseeing-Punkte als blaue Kreuze plotten (besucht)
visitedIdx = unique(bestTour(1:end-1));
hVisited = scatter(selectedCoords_geo(visitedIdx,1), selectedCoords_geo(visitedIdx,2), 80, 'b', 'x', 'LineWidth', 2, 'DisplayName', 'besucht (x blau)');

% Startpunkt als blauer Kreis um das Kreuz
startIdx = bestTour(1);
hStart = plot(selectedCoords_geo(startIdx,1), selectedCoords_geo(startIdx,2), 'bo', 'MarkerSize', 18, 'LineWidth', 2, 'DisplayName', 'Start (Kreis)');

% Die beste Tour als Sequenz von Straßenrouten zusammensetzen
fullTourGeo = [];
for s = 1:numPoints
    i = bestTour(s);
    j = bestTour(s+1);
    path = routes{i,j};
    if ~isempty(path)
        route_geo = to_geo(L_all_split(path,1:2), info, feetPerMeter);
        if isempty(fullTourGeo)
            fullTourGeo = route_geo;
        else
            % Anhängen, aber Doppelung am Segmentanfang vermeiden
            if all(fullTourGeo(end,:) == route_geo(1,:))
                fullTourGeo = [fullTourGeo; route_geo(2:end,:)];
            else
                fullTourGeo = [fullTourGeo; route_geo];
            end
        end
    end
end

% Gesamte Tour als dicke rote Linie plotten
hRoute = plot(fullTourGeo(:,1), fullTourGeo(:,2), 'Color', [1 0 0], 'LineWidth', 2, 'DisplayName', 'gefundene Route');

title('Beste TSP-Tour (echtes Straßenbild)');

% Legende anpassen
legend([hStart hVisited hRoute], {'Start', 'visited', 'gefundene Route'});


%% Minimaler Spannbaum (MST) für Sightseeing-Spots
% Adjazenzmatrix mit echten Straßenlängen verwenden
A_MST = routeLengths;
A_MST(A_MST==Inf) = 0; % Unverbundene Paare auf 0 setzen
MST = MST_Kruskal(A_MST);

% Visualisierung des MST auf der Karte
figure; hold on; axis equal; grid on;
mapshow(roads_all_geo, 'Color', [0.85 0.85 0.85]);
xlabel('Longitude'); ylabel('Latitude');
scatter(selectedCoords_geo(:,1), selectedCoords_geo(:,2), 80, 'b', 'x', 'LineWidth', 2);
for i = 1:size(MST,1)
    for j = i+1:size(MST,2)
        if MST(i,j) > 0
            % Visualisiere den Straßenverlauf der MST-Kante
            path = routes{i,j};
            if ~isempty(path)
                route_geo = to_geo(L_all_split(path,1:2), info, feetPerMeter);
                plot(route_geo(:,1), route_geo(:,2), 'r-', 'LineWidth', 2);
            end
        end
    end
end
title('Minimaler Spannbaum (MST) für Sightseeing-Spots – Straßenverlauf');
legend('Sightseeing-Spots','MST-Kanten');

mst_length = sum(MST(:))/2; % Division durch 2, weil der MST symmetrisch ist
disp(['Gesamtlänge des MST: ', num2str(mst_length/1000), ' km']);