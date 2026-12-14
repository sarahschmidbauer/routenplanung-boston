function [A, L] = shapefileToAdjMatrix(roads)

% Erstellt aus Straßensegmenten eine Adjazenzmatrix, die das Straßennetz als Graph abbildet
% Nahe beieinanderliegende Punkte werden zu Knoten zusammengefasst, um Kreuzungen zu erkennen
% -> Dadurch werden z.B. alle Straßen, die an einer Kreuzung zusammentreffen, als gemeinsamer Knoten behandelt 
% Jeder Eintrag in der Matrix entspricht einer Verbindung (Kante) zwischen zwei Knoten und enthält die Distanz als Gewicht.

tol = 5; % Toleranzwert (in Metern, da roads in Metern vorliegt)

% 1. Alle Start- und Endpunkte sammeln

numSeg = numel(roads); % zählt wie viele Straßensegmente es gibt
allPoints = zeros(2*numSeg, 2); % leere Liste für Start- und Endpunkt
% speichert für jedes Segment Start- und Endpunkt in der Liste
for i = 1:numSeg
    X = roads(i).X(:); Y = roads(i).Y(:);
    allPoints(2*i-1, :) = [X(1), Y(1)];
    allPoints(2*i,   :) = [X(2), Y(2)];
end

% 2. gleiche/nahe Punkte zu einem Knoten zusammenfassen

L = []; % leere Knotenliste
mapIdx = zeros(size(allPoints,1),1);  % Liste für Knoten und Punkt Zuordnung

% for alle Start- und Endpunkte
for i = 1:size(allPoints,1)
    % aktueller Punkt
    p = allPoints(i,:);
    % wenn Knotenliste leer -> erster Punkt wird als erster Knoten gespeichert -> Nummer 1
    if isempty(L)
        L = p;
        mapIdx(i) = 1;
    else
        % Abstand von p zu allen bisherigen Knoten L
        dists = sqrt(sum((L - p).^2,2));
        idx = find(dists <= tol, 1);
        % Knoten näher als die Toleranz?
        if isempty(idx)
            % nein -> p wird als neuer Knoten zu L hinzugefügt
            L = [L; p];
            mapIdx(i) = size(L,1); 
        else
            % ja -> Punkte werden zu einem Knoten zusammengefasst
            mapIdx(i) = idx;
        end
    end
end

% 3. Adjazenzmatrix aufbauen
A = zeros(size(L,1)); % leere Matrix
% for alle Straßensegmente
for i = 1:numSeg
    % Finde die Knotennummern für Start- und Endpunkt des Segments
    idx1 = mapIdx(2*i-1);
    idx2 = mapIdx(2*i);
    % Nur wenn Start- und Endpunkt nicht derselbe Knoten sind
    if idx1 ~= idx2
        % Berechne die Entfernung zwischen den Knoten
        dist = norm(L(idx1,:) - L(idx2,:));
        % Trage die Entfernung in die Matrix ein (beide Richtungen)
        A(idx1, idx2) = dist;
        A(idx2, idx1) = dist;
    end
end

end



