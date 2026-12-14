function [roads, roads_geo] = init_shapefile()

    % Umrechnung von roads_geo in geographische Koordinaten (Lat/Lon)
    % roads bleibt in kartesischen Koordinaten (Metern)

    % Shapefile ist in Metern und Geotiff in Survey Feet

    % Shapefile laden 
    roads = shaperead('data/boston_roads.shp');

    % GeoTIFF laden und Projektionsparameter extrahieren
    % info enthält die Projektion -> wichtig für projinv
    info = loadProjection();
    
    % Skalierung der Shapefile-Koordinaten von Meter -> US Survey Feet
    surveyFeetPerMeter = unitsratio('survey foot', 'meter');

    roads_geo = roads;

    % Umrechnung anwenden
    for k = 1:numel(roads_geo)
        roads_geo(k).X = surveyFeetPerMeter * roads_geo(k).X;
        roads_geo(k).Y = surveyFeetPerMeter * roads_geo(k).Y;
    end
    

    % Transformation der projizierten Koordinaten (X/Y) -> geografisch (Lat/Lon)
    for k = 1:numel(roads_geo)
        [roads_geo(k).Y, roads_geo(k).X] = projinv(info, roads_geo(k).X, roads_geo(k).Y);
    end

    %   roads_geo(k).X = Longitude (Grad)
    %   roads_geo(k).Y = Latitude  (Grad)



end



