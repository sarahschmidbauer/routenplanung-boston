function tspResult = sightseeingTSP(data, selectedIdx)
%SIGHTSEEINGTSP Berechnet TSP-Tour für ausgewählte Sightseeing-Punkte
%   data: struct mit geladenen Daten (aus initializeData)
%   selectedIdx: Vektor mit Indizes der gewählten Sightseeing-Punkte
%   tspResult: struct mit allen relevanten Ergebnissen

% Sightseeing-Orte laden
S = shaperead('data/boston_placenames.shp');
coords = [[S.X]' [S.Y]'];
selectedCoords = coords(selectedIdx, :);

% GeoTIFF-Info laden
info = loadProjection();
feetPerMeter = unitsratio('survey foot','meter');

% Sightseeing-Punkte in Geo-Koordinaten umrechnen
selectedCoords_geo = to_geo(selectedCoords, info, feetPerMeter);
coords_geo = to_geo(coords, info, feetPerMeter);

L_all_split = data.L_all_split;
A_all_split = data.A_all_split;

numPoints = size(selectedCoords,1);
routes = cell(numPoints, numPoints);
routeLengths = zeros(numPoints, numPoints);

kd_all = KDTreeSearcher(L_all_split(:,1:2));
for i = 1:numPoints
    for j = 1:numPoints
        if i == j
            continue;
        end
        startNode = knnsearch(kd_all, selectedCoords(i,:), 'Distance', 'euclidean');
        endNode   = knnsearch(kd_all, selectedCoords(j,:), 'Distance', 'euclidean');
        path = A_star(L_all_split, A_all_split, startNode, endNode);
        routes{i,j} = path;
        if ~isempty(path)
            routeLengths(i,j) = sum(sqrt(sum(diff(L_all_split(path,1:2)).^2,2)));
        else
            routeLengths(i,j) = Inf;
        end
    end
end

% --- Datenstrukturen für Ameisenalgorithmus (TSP) ---
A = zeros(numPoints, numPoints);
for i = 1:numPoints
    for j = 1:numPoints
        if i ~= j
            A(i,j) = routeLengths(i,j);
        end
    end
end

% Parameter für ACO
beta = 2; alpha = 1; rho = 0.5; delta = 1; tMax = 100;
[bestTour, bestLength, pheromones] = mainACO(A, beta, alpha, rho, delta, tMax);

% Tour zyklisch machen
if bestTour(end) ~= bestTour(1)
    bestTour = [bestTour bestTour(1)];
end

% Beste Tour als Straßenverlauf zusammensetzen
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
            if all(fullTourGeo(end,:) == route_geo(1,:))
                fullTourGeo = [fullTourGeo; route_geo(2:end,:)];
            else
                fullTourGeo = [fullTourGeo; route_geo];
            end
        end
    end
end

% Minimaler Spannbaum (MST)
A_MST = routeLengths;
A_MST(A_MST==Inf) = 0;
MST = MST_Kruskal(A_MST);
mst_length = sum(MST(:))/2;

tspResult.routes = routes;
tspResult.routeLengths = routeLengths;
tspResult.selectedCoords = selectedCoords;
tspResult.selectedCoords_geo = selectedCoords_geo;
tspResult.coords_geo = coords_geo;
tspResult.bestTour = bestTour;
tspResult.bestLength = bestLength;
tspResult.fullTourGeo = fullTourGeo;
tspResult.MST = MST;
tspResult.mst_length = mst_length;
tspResult.info = info;
tspResult.feetPerMeter = feetPerMeter;
end
