function roads_split = splitRoadsIntoSegments(roads) 

% Zerlegt jedes Straßensegment in lauter gerade Teilstücke 

roads_split = struct('Geometry', {}, 'X', {}, 'Y', {}); % Leere Struktur für die gesplitteten Segmente
counter = 0; % Zähler für neue Segmente

for r = 1:numel(roads) % Schleife über alle Straßen 
    X = roads(r).X(:); % Hole alle X-Koordinaten des aktuellen Segments als Spaltenvektor
    Y = roads(r).Y(:); % Hole alle Y-Koordinaten des aktuellen Segments als Spaltenvektor
    valid = ~(isnan(X) | isnan(Y)); % Prüfe, welche Werte gültig sind (kein NaN)
    X = X(valid); % Entferne ungültige X-Werte
    Y = Y(valid); % Entferne ungültige Y-Werte

    % Für jedes benachbarte Punktpaar ein neues Segment erzeugen
    for k = 1:(numel(X) - 1) % Schleife über alle benachbarten Punktpaare
        counter = counter + 1; % Erhöhe den Zähler für das neue Segment
        roads_split(counter).Geometry = 'Line'; % Setze den Geometrietyp auf 'Line'
        roads_split(counter).X = [X(k), X(k+1)]; % Speichere Start- und Endpunkt X
        roads_split(counter).Y = [Y(k), Y(k+1)]; % Speichere Start- und Endpunkt Y

        % Zusätzliche Attribute (z.B. Straßentyp) übernehmen
        fieldsToCopy = setdiff(fieldnames(roads(r)), {'Geometry', 'X', 'Y'}); % Finde alle weiteren Felder
        for f = 1:numel(fieldsToCopy) % Schleife über alle zusätzlichen Felder
            fieldName = fieldsToCopy{f}; % Name des aktuellen Feldes
            roads_split(counter).(fieldName) = roads(r).(fieldName); % Übernehme den Wert in das neue Segment
        end
    end
end