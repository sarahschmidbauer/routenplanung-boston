function idx = point2point_Matching(x, y, K)

% sucht aus einer Liste von Knotenkoordinaten K denjenigen Knoten,
% der dem gegebenen Punkt (x, y) am nächsten liegt (Nearest Neighbor)
% Es wird für jeden Knoten die euklidische Distanz zum Punkt berechnet und das Minimum bestimmt
% Rückgabe: Index des nächstgelegenen Knotens.


d_min = inf; % aktuelles Minimum
idx   = 1;   % Index des aktuell naechsten Knotens
for i = 1:size(K,1)
	% Berechne die Differenz in x-Richtung zwischen Knoten und Punkt
	dx = K(i,1) - x;
	% Berechne die Differenz in y-Richtung zwischen Knoten und Punkt
	dy = K(i,2) - y;
	% Berechne die euklidische Distanz zwischen Knoten und Punkt
	d  = sqrt(dx*dx + dy*dy);
	% Falls diese Distanz kleiner ist als das bisherige Minimum,
	% aktualisiere das Minimum und merke den Index
	if d < d_min
		d_min = d;
		idx   = i;
	end
end
end
