function [BestTour, BestLength] = findBestTour(antTours, A)


nAnts = size(antTours, 1); % Anzahl der Ameisen
BestLength = inf;         % Startwert: unendlich
BestTour = [];

% Gehe alle Touren durch und berechne deren Länge
for k = 1:nAnts
    tour = antTours(k, :); % Tour der k-ten Ameise
    len = 0;
    % Summiere die Distanzen zwischen aufeinanderfolgenden Städten
    for i = 1:length(tour)-1
        len = len + A(tour(i), tour(i+1));
    end
    % Rückweg zum Startpunkt hinzufügen (Rundreise)
    len = len + A(tour(end), tour(1));
    % Prüfe, ob diese Tour die bisher kürzeste ist
    if len < BestLength
        BestLength = len;
        BestTour = tour;
    end
end

end
