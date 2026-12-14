function info = loadProjection()
% Liefert die Projektionsangaben (NAD83, Survey Feet) für projinv.
% Sie stammen aus boston.tif, sind aber als kleine Datei data/projection.mat gespeichert,
% damit das große GeoTIFF nicht im Repository liegen muss.
% Fehlt projection.mat, wird sie einmalig aus data/boston.tif erzeugt.
if isfile('data/projection.mat')
    s = load('data/projection.mat', 'info');
    info = s.info;
else
    info = geotiffinfo('data/boston.tif');
    info.Filename = 'boston.tif';   % keinen lokalen Pfad mitspeichern
    save('data/projection.mat', 'info');
end
end
