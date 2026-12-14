function [BestTour, BestLength, P] = mainACO(A, beta, alpha, rho, delta, maxIter)
% In jeder Generation (maxIter = 100) probieren mehrere Ameisen (Anzahl = n = 10) verschiedene Touren aus
% Die Wahl des nächsten Spots hängt von Pheromonspuren (Lernerfahrung) und Heuristik (1/Distanz) ab
% Nach jeder Generation wird die beste gefundene Tour ausgewählt und die Pheromonmatrix angepasst:
%     - Pheromon verdunstet auf allen Kanten
%     - Auf den Kanten der besten Tour wird neues Pheromon abgelagert
% Nach allen Durchläufen wird die beste gefundene Tour zurückgegeben


n = size(A, 1); % Anzahl der Sightseeing-Spots

% Initialisiere Pheromonmatrix: Anfangswert 0.5 auf allen Kanten
P = 0.5 * ones(n, n);

% Initialisiere beste Tour und deren Länge
BestTour = zeros(1, n);
BestLength = inf;

% Hauptschleife: Durchlauf über maxIter Generationen
for iter = 1:maxIter
    % Jede Ameise konstruiert eine Tour (Startpunkt = i)
    antTours = zeros(n, n); % Jede Zeile: eine Tour
    for i = 1:n
        % Konstruiere Tour für Ameise i mit aktueller Pheromonmatrix und Heuristik
        antTours(i, :) = calcAntTour(i, P, A, beta, alpha);
    end

    % Finde die beste Tour dieser Generation (kürzeste Gesamtlänge)
    [tmpTour, tmpLength] = findBestTour(antTours, A);

    % Falls diese Tour besser ist als die bisher beste, speichere sie
    if tmpLength < BestLength
        BestLength = tmpLength;
        BestTour = tmpTour;
    end

    % Aktualisiere die Pheromonmatrix:
    % - Pheromon verdunstet (rho)
    % - Auf den Kanten der besten Tour wird Pheromon hinzugefügt (delta)
    P = updatePheromones(P, BestTour, delta, rho);
end

end
