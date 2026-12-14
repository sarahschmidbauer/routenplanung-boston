function [a11, a12, a21, a22, tx, ty] = calcWorldfile(pixelPoints, geoPoints)

    % Prüfen, ob gleich viele Punkte angegeben sind
    if size(pixelPoints,1) ~= size(geoPoints,1)
        error('pixelPoints und geoPoints müssen gleich viele Zeilen haben.');
    end

    % Pixelkoordinaten (u, v) -> geographische Koordinaten (lon, lat)

    % Spalten extrahieren
    u = pixelPoints(:,1);
    v = pixelPoints(:,2);
    lat = geoPoints(:,1);
    lon = geoPoints(:,2);

    % Matrix für das Gleichungssystem aufstellen
    M = [u, v, ones(size(u))];

    % [u  v  1] * [a11, a12, ..] = [lon1, lon2, ..., lon n] 
    % M * paramsLon = lon
        % -> analog für latitude

    % Least-Squares-Lösung 
    paramsLat = M \ lat;  % [a21; a22; ty]
    paramsLon = M \ lon;  % [a11; a12; tx]

    % Parameter auslesen
    a11 = paramsLon(1);
    a12 = paramsLon(2);
    tx  = paramsLon(3);

    a21 = paramsLat(1);
    a22 = paramsLat(2);
    ty  = paramsLat(3);


    % Worldfile schreiben (für screenshot.png → screenshot.pgw)
    fid = fopen('data/screenshot.pgw','w');
    fprintf(fid, '%.10f\n', a11);
    fprintf(fid, '%.10f\n', a21);
    fprintf(fid, '%.10f\n', a12);
    fprintf(fid, '%.10f\n', a22);
    fprintf(fid, '%.10f\n', tx);
    fprintf(fid, '%.10f\n', ty);
    fclose(fid);

end

