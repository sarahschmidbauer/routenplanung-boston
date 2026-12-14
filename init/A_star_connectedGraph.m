function [AdjMarked, reachable] = A_star_connectedGraph(L, Adj, startNode, endNode, viz)
% Prüft, welche Knoten vom Start aus erreichbar sind und eliminiert kleine Inseln 
% Wird ein Endknoten angegeben, bricht die Suche ab, sobald dieser erreicht ist (wie bei einer normalen Wegsuche)
% Ohne Endknoten sucht die Funktion weiter, bis alle erreichbaren Knoten gefunden sind (Connected Graph, im gesamten Straßennetz).
% Die Liste 'reachable' enthält am Ende alle Knoten, die vom Start aus erreicht wurden
% Nicht erreichbare Knoten fehlen in 'reachable' und werden in der Matrix 'AdjMarked' mit -1 markiert

% Wenn kein Endknoten angegeben, wird nicht vorzeitig abgebrochen
if nargin < 4 || isempty(endNode)
    endNode = -1;
end

% Prüfe, ob Visualisierung aktiviert werden soll -> wenn viz übergeben dann ja
doViz = (nargin >= 5) && ~isempty(viz);

% Initialisierung
numNodes = size(Adj,1); % Anzahl der Knoten
g = inf(numNodes,1);    % Kosten vom Start zu jedem Knoten (anfangs unendlich)
g(startNode) = 0;       % Startknoten: Kosten 0

close = false(numNodes,1); % Knoten, die abgeschlossen sind
open = [startNode, 0];     % Open-Liste: [Knoten, Kosten]


while true
    if isempty(open)
        break; % Abbruch, wenn open liste leer
    end

    [~, idx] = min(open(:,2)); % Wähle Knoten mit kleinsten Kosten
    cn = open(idx,1);          % Aktueller Knoten
    open(idx,:) = [];          % Entferne aus Open-Liste

    if close(cn), continue; end % Überspringe, falls schon abgeschlossen
    close(cn) = true;           % Markiere als abgeschlossen

    if cn == endNode
        break; % Abbruch, wenn Endknoten erreicht
    end

    neighbors = find(Adj(:,cn) > 0); % Finde alle Nachbarn
    for i = neighbors'
        newG = g(cn) + Adj(i,cn); % Kosten zum Nachbarn
        if newG < g(i)
            g(i) = newG;           % Aktualisiere, falls besserer Weg
            open = [open; i, g(i)];% Nachbarn zur Open-Liste hinzufügen
        end
    end
end


reachable = find(close); % Liste aller erreichbaren Knoten

AdjMarked = Adj; % Kopie der Adjazenzmatrix
if numel(reachable) < numNodes
    unreachable = setdiff(1:numNodes, reachable); % Nicht erreichbare Knoten
    AdjMarked(:, unreachable) = -1; % Markiere unerreichbare Knoten
    AdjMarked(unreachable, :) = -1;
end



if doViz
    % Visualisierung der erreichbaren und unerreichbaren Kanten
    if isstruct(viz) && isfield(viz,'ax') && ~isempty(viz.ax)
        ax = viz.ax;
    else
        ax = gca;
    end
    axes(ax); hold(ax,'on'); axis(ax,'equal'); grid(ax,'on');

    coords = L(:,1:2); % Knotenkoordinaten
    if isstruct(viz) && isfield(viz,'geo') && viz.geo
        coords = to_geo(coords, viz.geoInfo, viz.feetPerMeter);
    end
    if ~isstruct(viz) || ~isfield(viz,'roads'), viz.roads = []; end
    if ~isempty(viz.roads)
        mapshow(ax, viz.roads, 'Color', [0.9 0.9 0.9]);
    end

    % Alle Kanten grau, erreichbare Kanten blau
    [iIdx, jIdx] = find(triu(Adj > 0));
    edgeX = [coords(iIdx,1) coords(jIdx,1)]';
    edgeY = [coords(iIdx,2) coords(jIdx,2)]';
    line(ax, edgeX, edgeY, 'Color', [0.8 0.8 0.8], 'LineWidth', 1); % alle Kanten grau

    reachableMask = false(size(Adj,1),1);
    reachableMask(reachable) = true;
    keep = reachableMask(iIdx) & reachableMask(jIdx);
    if any(keep)
        line(ax, edgeX(:,keep), edgeY(:,keep), 'Color', [0 0 1], 'LineWidth', 1.6); % erreichbare Kanten blau
    end

    title(ax,'Hauptgraph (Connected Graph)');
end

end
