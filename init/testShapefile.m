function testShapefile(roads, L, plottitle)

    figure;
    title(plottitle);

    mapshow(roads, 'color', 'b'); % alle Straßen blau zeichnen
    hold on;
    scatter(L(:,1), L(:,2), 10, 'Marker', 'x', 'MarkerEdgeColor', 'r'); % alle Kreuzungen als rote Kreuze
    grid on;
    hold off;

end


