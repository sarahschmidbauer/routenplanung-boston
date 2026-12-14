function L_geo = to_geo(L_proj, info, feetPerMeter)
% Konvertiert projizierte Meter-Koordinaten in [Lon, Lat] via geotiffinfo
if nargin < 3
	feetPerMeter = unitsratio('survey foot','meter');
end
xFeet = L_proj(:, 1) * feetPerMeter;
yFeet = L_proj(:, 2) * feetPerMeter;
[lat, lon] = projinv(info, xFeet, yFeet);
L_geo = [lon, lat]; % Spaltenreihenfolge: X=Lon, Y=Lat
end
