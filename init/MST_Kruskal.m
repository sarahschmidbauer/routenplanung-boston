function MST = MST_Kruskal(A)
% Alle möglichen Verbindungen (Kanten) zwischen den Spots werden nach ihrer Länge (Gewicht) sortiert
% kürzesten Verbindungen werden nacheinander ausgewählt, solange sie keinen Kreis erzeugen
% -> entsteht ein Netzwerk, das alle Spots mit möglichst wenig Gesamtlänge verbindet 

n = size(A,1); % Anzahl der Knoten

% Extrahiere alle Kanten (nur obere Dreiecksmatrix, da ungerichtet)
[i,j,w] = find(triu(A,1));
L = [i, j, w]; % Jede Zeile: [Knoten1, Knoten2, Gewicht]
L = sortrows(L, 3); % Kanten nach Gewicht (aufsteigend) sortieren

ID = -1*ones(n,1); % Komponenten-IDs für jeden Knoten (-1 = noch keiner Komponente zugeordnet)
MST = zeros(n);    % Adjazenzmatrix für den MST (am Anfang leer)
cnt = 1;           % Zähler für neue Komponenten

% Gehe alle Kanten (von leicht nach schwer) durch
for k = 1:size(L,1)
    a = L(k,1); b = L(k,2); weight = L(k,3);
    if ID(a)==-1 && ID(b)==-1
        % Beide Knoten sind noch keiner Komponente zugeordnet:
        % -> Neue Komponente anlegen und Kante hinzufügen
        ID(a) = cnt; ID(b) = cnt; cnt = cnt+1;
        MST(a,b) = weight; MST(b,a) = weight;
    elseif ID(a) ~= -1 && ID(b) ~= -1 && ID(a) ~= ID(b)
        % Beide Knoten sind in unterschiedlichen Komponenten:
        % -> Kante hinzufügen und Komponenten zusammenführen
        MST(a,b) = weight; MST(b,a) = weight;
        oldID = ID(b);
        ID(ID==oldID) = ID(a); % Alle Knoten der Komponente von b bekommen die ID von a
    elseif (ID(a) ~= -1 && ID(b) == -1) || (ID(a) == -1 && ID(b) ~= -1)
        % Einer der Knoten ist schon zugeordnet, der andere nicht:
        % -> Kante hinzufügen und Knoten der Komponente zuordnen
        newID = max(ID(a), ID(b));
        ID(a) = newID; ID(b) = newID;
        MST(a,b) = weight; MST(b,a) = weight;
    end
    % Sonst: Beide Knoten sind schon in derselben Komponente -> Kreis würde entstehen, daher nichts tun
end

end