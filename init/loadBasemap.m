function [img, R] = loadBasemap()
% Lädt das Kartenbild (data/screenshot.png) und seine Georeferenz (data/screenshot.pgw).
% Das Bild ist ein Google-Maps-Screenshot und liegt aus Urheberrechtsgründen nicht im
% Repository. Fehlt es, ist img leer; R liefert trotzdem den Kartenausschnitt,
% sodass die Straßenansicht und alle Routen weiter funktionieren.
imgSize = [925 1839];   % Pixelgröße des Original-Screenshots, passend zu screenshot.pgw
img = [];
if isfile('data/screenshot.png')
    img = imread('data/screenshot.png');
    imgSize = size(img);
end
R = worldfileread('data/screenshot.pgw', 'planar', imgSize(1:2));
end
