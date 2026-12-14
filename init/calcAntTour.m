function antTour = calcAntTour(startCity, P, A, beta, alpha)


n = size(P, 1); % Anzahl der Städte
antTour = zeros(1, n); % Tour der Ameise (Reihenfolge der Städte)
antTour(1) = startCity; % Startpunkt setzen
visited = false(1, n); % Merker für besuchte Städte
visited(startCity) = true;
currentCity = startCity;

% Konstruiere die Tour Schritt für Schritt
for step = 2:n
    p_niv = zeros(1, n); % Wahrscheinlichkeiten für nächste Stadt
    sumP = 0;
    % Berechne für alle noch nicht besuchten Nachbarn die Auswahlwahrscheinlichkeit
    for j = 1:n
        if A(currentCity, j) > 0 && ~visited(j)
            % Wahrscheinlichkeit: Pheromon^alpha * Heuristik^beta
            p_niv(j) = P(currentCity, j)^alpha * (1/A(currentCity, j))^beta;
            sumP = sumP + p_niv(j);
        end
    end
    if sumP == 0
        % Dead end: keine erreichbaren Städte mehr (sollte beim TSP nicht vorkommen)
        break;
    end
    % Normiere die Wahrscheinlichkeiten auf 1
    p_niv = p_niv / sumP;
    % Roulette-Rad-Auswahl: wähle nächste Stadt proportional zur Wahrscheinlichkeit
    cumProb = cumsum(p_niv);
    r = rand();
    nextCity = find(cumProb >= r, 1, 'first');
    % Füge die gewählte Stadt zur Tour hinzu
    antTour(step) = nextCity;
    visited(nextCity) = true;
    currentCity = nextCity;
end

end
