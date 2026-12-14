function shortestPath = A_star(L, Adj, startNodeIndex, endNodeIndex, visualization)

% Der A*-Algorithmus sucht den kürzesten Weg von einem Start- zu einem Zielknoten in einem Graphen.
% Er merkt sich für jeden Knoten die bisherige Strecke und schätzt die Reststrecke zum Ziel (Heuristik).
% Immer der Knoten mit den geringsten Gesamtkosten (bisher + Schätzung) wird als nächstes betrachtet (Open-Liste).
% Ist ein Knoten endgültig bearbeitet, kommt er in die Close-Liste. So wird gezielt und effizient der optimale Pfad gefunden.
% Am Ende wird der Pfad vom Ziel zum Start über die gespeicherten Elternknoten zurückverfolgt.

%% 1. Visualisierung konfigurieren
% Prüfe, ob Visualisierung aktiviert werden soll
doViz = false; % Visualiserung standardmäßig aus
% wenn ein fünfter Parameter übergeben wird -> Visualiserung an
if nargin >= 5 && ~isempty(visualization)
    if isstruct(visualization) && isfield(visualization, 'doViz')
        doViz = visualization.doViz;
    else
        doViz = true;
    end
end

%% 2. Initialisieren
numNodes = size(L, 1); % Anzahl der Knoten

% Heuristik h: berechnet euklidische Distanz jedes Knotens zum Ziel
for n = 1:numNodes
    L(n, 3) = norm(L(n, 1:2) - L(endNodeIndex, 1:2));
end

L(:, 5) = Inf;                      % f = g + h (Gesamtkosten), Geamtkosten auf Unendlich
close = false(1, numNodes);         % Knoten, die schon abgeschlossen sind
openVisited = false(1, numNodes);   % Knoten, die jemals offen waren
open  = [];                         % Liste der offenen Knoten

cn = startNodeIndex;                % aktueller Knoten
L(cn, 4) = 0;                       % g(start): Kosten vom Start
L(cn, 5) = L(cn, 4) + L(cn, 3);     % f(start): Gesamtkosten
L(cn, 6) = -1000;                   % Parent-Markierung (für Pfadrekonstruktion)
open = [open; cn, L(cn, 5)];        % Startknoten zur Open-Liste hinzufügen
openVisited(cn) = true;             % Startknoten als besucht markieren

%% 3. Hauptschleife A*
% Suche den kürzesten Pfad
while true
    if cn == endNodeIndex || isempty(open)
        break; % Abbruch, wenn Ziel erreicht oder keine offenen Knoten mehr
    end

    % Für alle Nachbarn des aktuellen Knotens
    for i = 1:length(Adj)
        if Adj(i, cn) > 0 && ~close(i) % Wenn Kante existiert und Nachbar nicht abgeschlossen
            gi = L(cn, 4); % Bisherige Kosten zum aktuellen Knoten
            hi = L(i, 3); % Heuristik zum Ziel
            dist_icn = Adj(i, cn); % Distanz zum Nachbarn
            f_new = gi + dist_icn + hi; % Neue Gesamtkosten

            if f_new < L(i, 5) % Wenn neuer Weg besser ist
                L(i, 4) = gi + dist_icn; % Aktualisiere g
                L(i, 5) = f_new;         % Aktualisiere f
                L(i, 6) = cn;            % Setze Parent für Pfadrekonstruktion
                open = [open; i, f_new]; % Füge Nachbarn zur Open-Liste hinzu
                openVisited(i) = true;   % Markiere als besucht
            end
        end
    end

    close(cn) = true; % Aktuellen Knoten abschließen
    open(open(:,1) == cn, :) = []; % Aus der Open-Liste entfernen

    if ~isempty(open)
        [~, idx] = min(open(:,2)); % Wähle Knoten mit kleinsten f
        cn = open(idx,1);          % Setze als neuen aktuellen Knoten
    end
end

%% 4. Pfad zurückverfolgen
% Rekonstruiere den gefundenen Pfad vom Ziel zurück zum Start
N = 1;
knots = zeros(1, numNodes);
knots(N) = cn;

while true
    parent = L(knots(N), 6); % Finde Vorgänger des aktuellen Knotens
    if parent == -1000
        break; % Startknoten erreicht
    else
        N = N + 1;
        knots(N) = parent; % Füge Vorgänger zum Pfad hinzu
    end
end

shortestPath = fliplr(knots(1:N)); % Pfad umdrehen (Start → Ziel)

%% 5. Einfache Visualisierung 
% Zeige den Pfad und die Knoten, falls Visualisierung aktiviert ist
if doViz
    % Nutze bereitgestellte Achse, sonst aktuelle
    if isstruct(visualization) && isfield(visualization, 'ax') && ~isempty(visualization.ax)
        ax = visualization.ax;
    else
        ax = gca;
    end
    axes(ax); hold(ax, 'on'); grid(ax, 'on');

    % Bei geo==true in Lat/LOn umrechnen
    coords = L(:,1:2);
    if isstruct(visualization) && isfield(visualization,'geo') && visualization.geo
        coords = to_geo(coords, visualization.geoInfo, visualization.feetPerMeter);
    end

    idxOpen = find(openVisited); % Knoten, die jemals offen waren
    idxClose = find(close);      % Knoten, die abgeschlossen wurden
    plot(ax, coords(idxOpen,1),  coords(idxOpen,2),  'bs', 'MarkerFaceColor','b', 'HandleVisibility','off'); % offene Knoten
    plot(ax, coords(idxClose,1), coords(idxClose,2), 'go', 'LineWidth', 1.5, 'HandleVisibility','off');      % abgeschlossene Knoten
    plot(ax, coords(startNodeIndex,1), coords(startNodeIndex,2), 'r*', 'MarkerSize',10, 'HandleVisibility','off'); % Start
    plot(ax, coords(endNodeIndex,1),   coords(endNodeIndex,2),   'r*', 'MarkerSize',10, 'HandleVisibility','off'); % Ziel
    pathCoords = coords(shortestPath, :); % Koordinaten des Pfads
    plot(ax, pathCoords(:,1), pathCoords(:,2), 'r-', 'LineWidth', 2.5, 'HandleVisibility','off'); % Pfad zeichnen
    % legend(ax, 'open','close','Start/Ziel', 'Location', 'best'); % Legende
end

end


 







