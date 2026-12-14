classdef SimpleUI < matlab.apps.AppBase
    properties (Access = public)
        UIFigure matlab.ui.Figure
        LeftPanel matlab.ui.container.Panel
        RightPanel matlab.ui.container.Panel
        ClearButton matlab.ui.control.Button
        InitButton matlab.ui.control.Button
        ASternButton matlab.ui.control.Button
        HighwayButton matlab.ui.control.Button
        MapButton matlab.ui.control.Button
        ColorsButton matlab.ui.control.Button
        TourButton matlab.ui.control.Button
        MSTButton matlab.ui.control.Button
        UIAxes matlab.ui.control.UIAxes
        data
        info
        feetPerMeter
        meterPerFoot
        mapMode
        selecting
        points
        colorsOn
        tourPoints
    end
    methods (Access = private)
        function ClearButtonPushed(app, event)
            app.colorsOn = false;
            cla(app.UIAxes, 'reset');
            legend(app.UIAxes, 'off');
            hold(app.UIAxes, 'on');
            grid(app.UIAxes, 'on');
            [img, R] = loadBasemap();
            if strcmp(app.mapMode, 'overlay')
                [img, R] = loadBasemap();
                img = flipud(img);
                image('CData', img, 'XData', R.XWorldLimits, 'YData', R.YWorldLimits, 'Parent', app.UIAxes);
                axis(app.UIAxes, 'ij');
                axis(app.UIAxes, 'xy');
                axis(app.UIAxes, 'equal');
                % Plot roads in geo coordinates
                for i = 1:length(app.data.roads_all_geo)
                    plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'HandleVisibility', 'off');
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Overlay Ansicht');
            else
                % Plot roads in geo coordinates
                for i = 1:length(app.data.roads_all_geo)
                    plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'k', 'LineWidth', 1, 'HandleVisibility', 'off');
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'equal');
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Straßen Ansicht');
            end
        end
        function InitButtonPushed(app, event)
            addpath("init/");
            % Initialize as in main.m

            if ~isfile('mat/roads_all.mat')
                disp('>> Initialisiere Shapefile-Daten ...');
                tStart = tic;
                [roads, roads_geo] = init_shapefile();
                tElapsed = toc(tStart);
                disp(['Shapefile Transformation: ' num2str(tElapsed) ' s']);
                disp('>> Erzeuge Straßenklassen und -gruppen ...');
                tStart = tic;
                save_roads_classes_and_groups(roads, roads_geo);
                tElapsed = toc(tStart);
                disp(['Speichern der Straßenklassen und -gruppen: ' num2str(tElapsed) ' s']);
            end
            if ~isfile('data/screenshot.pgw')
                disp('>> Erzeuge Worldfile für Screenshot ...');
                tStart = tic;
                pixelPoints = [959 132; 585 637; 1350 626; 1008 634];
                geoPoints = [42.368912 -71.073110; 42.352106 -71.089976; 42.352581 -71.054957; 42.352106 -71.070664];
                [a11, a12, a21, a22, tx, ty] = calcWorldfile(pixelPoints, geoPoints);
                tElapsed = toc(tStart);
                disp(['Erzeugen des Worldfiles: ' num2str(tElapsed) ' s']);
            end
            % Load data
            tmp = load('mat/roads_all.mat');
            app.data.roads_all = tmp.roads_all;
            app.data.roads_all_geo = tmp.roads_all_geo;
            app.data.roads_all_split = tmp.roads_all_split;
            app.data.A_all_split = tmp.A_all_split;
            app.data.L_all_split = tmp.L_all_split;
            app.data.Lap_all_split = tmp.Lap_all_split;
            app.data.A_all = tmp.A_all;
            app.data.L_all = tmp.L_all;
            app.data.Lap_all = tmp.Lap_all;
            clear tmp;
            tmp = load('mat/roads_highway.mat');
            app.data.roads_highway = tmp.roads_highway;
            app.data.roads_highway_geo = tmp.roads_highway_geo;
            app.data.roads_highway_split = tmp.roads_highway_split;
            app.data.A_highway_split = tmp.A_highway_split;
            app.data.L_highway_split = tmp.L_highway_split;
            app.data.Lap_highway_split = tmp.Lap_highway_split;
            app.data.A_highway = tmp.A_highway;
            app.data.L_highway = tmp.L_highway;
            app.data.Lap_highway = tmp.Lap_highway;
            clear tmp;
            tmp = load('mat/roads_local.mat');
            app.data.roads_local = tmp.roads_local;
            app.data.roads_local_geo = tmp.roads_local_geo;
            app.data.roads_local_split = tmp.roads_local_split;
            app.data.A_local_split = tmp.A_local_split;
            app.data.L_local_split = tmp.L_local_split;
            app.data.Lap_local_split = tmp.Lap_local_split;
            app.data.A_local = tmp.A_local;
            app.data.L_local = tmp.L_local;
            app.data.Lap_local = tmp.Lap_local;
            clear tmp;
            tmp = load('mat/kdtree_highway.mat','kd_highway');
            app.data.kd_highway = tmp.kd_highway;
            tmp = load('mat/tile_defs.mat','tile_defs');
            app.data.tile_defs = tmp.tile_defs;
            clear tmp;
            app.info = loadProjection();
            app.feetPerMeter = unitsratio('survey foot','meter');
            app.meterPerFoot = 1 / app.feetPerMeter;
            app.mapMode = 'roads';
            app.colorsOn = false;
            % Show roads_all_geo
            cla(app.UIAxes);
            hold(app.UIAxes, 'on');
            grid(app.UIAxes, 'on');
            [img, R] = loadBasemap();
            % Plot roads in geo coordinates
            for i = 1:length(app.data.roads_all_geo)
                plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'k');
            end
            xlim(app.UIAxes, R.XWorldLimits);
            ylim(app.UIAxes, R.YWorldLimits);
            axis(app.UIAxes, 'equal');
            axis(app.UIAxes, 'manual');
            title(app.UIAxes, 'Karte initialisiert');
            xlabel(app.UIAxes, 'Longitude');
            ylabel(app.UIAxes, 'Latitude');
        end
        function ASternButtonPushed(app, event)
            app.selecting = true;
            app.points = [];
            app.UIFigure.WindowButtonDownFcn = createCallbackFcn(app, @pointSelected, true);
        end
        function HighwayButtonPushed(app, event)
            app.selecting = true;
            app.points = [];
            app.UIFigure.WindowButtonDownFcn = createCallbackFcn(app, @pointSelectedHighway, true);
        end
        function MapButtonPushed(app, event)
            [img, R] = loadBasemap();
            if strcmp(app.mapMode, 'roads')
                if isempty(img)
                    uialert(app.UIFigure, 'Kein Kartenbild (data/screenshot.png) vorhanden, siehe README.', 'Overlay Ansicht');
                    return;
                end
                [img, R] = loadBasemap();
                img = flipud(img);
                cla(app.UIAxes);
                hold(app.UIAxes, 'on');
                grid(app.UIAxes, 'on');
                image('CData', img, 'XData', R.XWorldLimits, 'YData', R.YWorldLimits, 'Parent', app.UIAxes);
                axis(app.UIAxes, 'ij');
                axis(app.UIAxes, 'xy');
                axis(app.UIAxes, 'equal');
                % Plot roads in geo coordinates
                for i = 1:length(app.data.roads_all_geo)
                    plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'HandleVisibility', 'off');
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Overlay Ansicht');
                app.mapMode = 'overlay';
            else
                cla(app.UIAxes);
                hold(app.UIAxes, 'on');
                grid(app.UIAxes, 'on');
                % Plot roads in geo coordinates
                for i = 1:length(app.data.roads_all_geo)
                    plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'k', 'HandleVisibility', 'off');
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'equal');
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Straßen Ansicht');
                app.mapMode = 'roads';
            end
        end
        function ColorsButtonPushed(app, event)
            app.colorsOn = ~app.colorsOn;
            cla(app.UIAxes, 'reset');
            legend(app.UIAxes, 'off');
            hold(app.UIAxes, 'on');
            grid(app.UIAxes, 'on');
            [img, R] = loadBasemap();
            if strcmp(app.mapMode, 'overlay')
                [img, R] = loadBasemap();
                img = flipud(img);
                image('CData', img, 'XData', R.XWorldLimits, 'YData', R.YWorldLimits, 'Parent', app.UIAxes);
                axis(app.UIAxes, 'ij');
                axis(app.UIAxes, 'xy');
                axis(app.UIAxes, 'equal');
                % Plot roads in geo coordinates
                if app.colorsOn
                    for i = 1:length(app.data.roads_local_geo)
                        plot(app.UIAxes, app.data.roads_local_geo(i).X, app.data.roads_local_geo(i).Y, 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                    for i = 1:length(app.data.roads_highway_geo)
                        plot(app.UIAxes, app.data.roads_highway_geo(i).X, app.data.roads_highway_geo(i).Y, 'b', 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                else
                    for i = 1:length(app.data.roads_all_geo)
                        plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Overlay Ansicht');
            else
                % Plot roads in geo coordinates
                if app.colorsOn
                    for i = 1:length(app.data.roads_local_geo)
                        plot(app.UIAxes, app.data.roads_local_geo(i).X, app.data.roads_local_geo(i).Y, 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                    for i = 1:length(app.data.roads_highway_geo)
                        plot(app.UIAxes, app.data.roads_highway_geo(i).X, app.data.roads_highway_geo(i).Y, 'b', 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                else
                    for i = 1:length(app.data.roads_all_geo)
                        plot(app.UIAxes, app.data.roads_all_geo(i).X, app.data.roads_all_geo(i).Y, 'k', 'LineWidth', 1, 'HandleVisibility', 'off');
                    end
                end
                xlim(app.UIAxes, R.XWorldLimits);
                ylim(app.UIAxes, R.YWorldLimits);
                axis(app.UIAxes, 'equal');
                axis(app.UIAxes, 'manual');
                xlabel(app.UIAxes, 'Longitude');
                ylabel(app.UIAxes, 'Latitude');
                title(app.UIAxes, 'Straßen Ansicht');
            end
        end
        function pointSelected(app, src, event)
            if app.selecting
                pt = get(app.UIAxes, 'CurrentPoint');
                pt = pt(1,1:2);
                app.points = [app.points; pt];
                if size(app.points,1) == 1
                    plot(app.UIAxes, pt(1), pt(2), 'o', 'MarkerSize', 10, 'LineWidth', 2, 'Color', 'r', 'HandleVisibility', 'off');
                elseif size(app.points,1) == 2
                    app.selecting = false;
                    plot(app.UIAxes, pt(1), pt(2), 'o', 'MarkerSize', 10, 'LineWidth', 2, 'Color', 'r', 'HandleVisibility', 'off');
                    % Calculate A*
                    lonStart = app.points(1,1); latStart = app.points(1,2);
                    lonEnd = app.points(2,1); latEnd = app.points(2,2);
                    [xStartFeet, yStartFeet] = projfwd(app.info, latStart, lonStart);
                    [xEndFeet, yEndFeet] = projfwd(app.info, latEnd, lonEnd);
                    xStart = xStartFeet * app.meterPerFoot;
                    yStart = yStartFeet * app.meterPerFoot;
                    xEnd = xEndFeet * app.meterPerFoot;
                    yEnd = yEndFeet * app.meterPerFoot;
                    findTile = @(x,y) find(arrayfun(@(t) x>=t.bounds.xmin && x<=t.bounds.xmax && y>=t.bounds.ymin && y<=t.bounds.ymax, app.data.tile_defs), 1);
                    tidStart = findTile(xStart, yStart);
                    tidEnd = findTile(xEnd, yEnd);
                    if isempty(tidStart) || isempty(tidEnd)
                        uialert(app.UIFigure, 'Auswahl außerhalb Tiles.', 'Fehler');
                        return;
                    end
                    if tidStart == tidEnd
                        load(app.data.tile_defs(tidStart).file, 'L_tile', 'A_tile');
                        L_all_split = L_tile; A_all_split = A_tile;
                    else
                        L_all_split = app.data.L_all_split;
                        A_all_split = app.data.A_all_split;
                    end
                    kd_all = KDTreeSearcher(L_all_split(:,1:2));
                    degAll = sum(A_all_split > 0, 2);
                    idxDeg = find(degAll > 0);
                    kd_deg = KDTreeSearcher(L_all_split(idxDeg,1:2));
                    startNode = idxDeg(knnsearch(kd_deg, [xStart, yStart], 'Distance', 'euclidean'));
                    endNode = idxDeg(knnsearch(kd_deg, [xEnd, yEnd], 'Distance', 'euclidean'));
                    Adj_main = A_all_split;
                    L_main = L_all_split;
                    startIdx = startNode;
                    endIdx = endNode;
                    viz = struct('ax', app.UIAxes, 'doViz', true, 'geo', true, 'geoInfo', app.info, 'feetPerMeter', app.feetPerMeter);
                    shortestPath = A_star(L_main, Adj_main, startIdx, endIdx, viz);
                    % Calculate length
                    if ~isempty(shortestPath)
                        routeLength = sum(sqrt(sum(diff(L_main(shortestPath,1:2)).^2,2)));
                        uialert(app.UIFigure, sprintf('Länge der A*-Route: %.2f km', routeLength/1000), 'Route Länge');
                    end
                end
            end
        end
        function pointSelectedHighway(app, src, event)
            if app.selecting
                pt = get(app.UIAxes, 'CurrentPoint');
                pt = pt(1,1:2);
                app.points = [app.points; pt];
                if size(app.points,1) == 1
                    plot(app.UIAxes, pt(1), pt(2), 'o', 'MarkerSize', 10, 'LineWidth', 2, 'Color', 'r', 'HandleVisibility', 'off');
                elseif size(app.points,1) == 2
                    app.selecting = false;
                    plot(app.UIAxes, pt(1), pt(2), 'o', 'MarkerSize', 10, 'LineWidth', 2, 'Color', 'r', 'HandleVisibility', 'off');
                    % Calculate highway
                    lonStart = app.points(1,1); latStart = app.points(1,2);
                    lonEnd = app.points(2,1); latEnd = app.points(2,2);
                    [xStartFeet, yStartFeet] = projfwd(app.info, latStart, lonStart);
                    [xEndFeet, yEndFeet] = projfwd(app.info, latEnd, lonEnd);
                    xStart = xStartFeet * app.meterPerFoot;
                    yStart = yStartFeet * app.meterPerFoot;
                    xEnd = xEndFeet * app.meterPerFoot;
                    yEnd = yEndFeet * app.meterPerFoot;
                    findTile = @(x,y) find(arrayfun(@(t) x>=t.bounds.xmin && x<=t.bounds.xmax && y>=t.bounds.ymin && y<=t.bounds.ymax, app.data.tile_defs), 1);
                    tidStart = findTile(xStart, yStart);
                    tidEnd = findTile(xEnd, yEnd);
                    if isempty(tidStart) || isempty(tidEnd)
                        uialert(app.UIFigure, 'Auswahl außerhalb Tiles.', 'Fehler');
                        return;
                    end
                    if tidStart == tidEnd
                        load(app.data.tile_defs(tidStart).file, 'L_tile', 'A_tile');
                        L_all_split = L_tile; A_all_split = A_tile;
                    else
                        L_all_split = app.data.L_all_split;
                        A_all_split = app.data.A_all_split;
                    end
                    kd_all = KDTreeSearcher(L_all_split(:,1:2));
                    degAll = sum(A_all_split > 0, 2);
                    idxDeg = find(degAll > 0);
                    kd_deg = KDTreeSearcher(L_all_split(idxDeg,1:2));
                    startNode = idxDeg(knnsearch(kd_deg, [xStart, yStart], 'Distance', 'euclidean'));
                    endNode = idxDeg(knnsearch(kd_deg, [xEnd, yEnd], 'Distance', 'euclidean'));
                    onHighwayH = knnsearch(app.data.kd_highway, [xStart, yStart]);
                    offHighwayH = knnsearch(app.data.kd_highway, [xEnd, yEnd]);
                    onHighwayAll = knnsearch(kd_all, app.data.L_highway_split(onHighwayH,1:2));
                    offHighwayAll = knnsearch(kd_all, app.data.L_highway_split(offHighwayH,1:2));
                    vizNoViz = struct('doViz', false);
                    path_start_to_on = A_star(L_all_split, A_all_split, startNode, onHighwayAll, vizNoViz);
                    path_on = A_star(app.data.L_highway_split, app.data.A_highway_split, onHighwayH, offHighwayH, vizNoViz);
                    path_off_to_end = A_star(L_all_split, A_all_split, offHighwayAll, endNode, vizNoViz);
                    coords1 = to_geo(L_all_split(path_start_to_on,1:2), app.info, app.feetPerMeter);
                    coords2 = to_geo(app.data.L_highway_split(path_on,1:2), app.info, app.feetPerMeter);
                    coords3 = to_geo(L_all_split(path_off_to_end,1:2), app.info, app.feetPerMeter);
                    fullCoords = [coords1; coords2; coords3];
                    plot(app.UIAxes, fullCoords(:,1), fullCoords(:,2), 'r-', 'LineWidth', 2.5, 'HandleVisibility', 'off', 'HandleVisibility', 'off');
                    % Calculate length in meters
                    len1 = sum(sqrt(sum(diff(L_all_split(path_start_to_on,1:2)).^2,2)));
                    len2 = sum(sqrt(sum(diff(app.data.L_highway_split(path_on,1:2)).^2,2)));
                    len3 = sum(sqrt(sum(diff(L_all_split(path_off_to_end,1:2)).^2,2)));
                    routeLength = len1 + len2 + len3;
                    uialert(app.UIFigure, sprintf('Länge der Highway-Route: %.2f km', routeLength/1000), 'Route Länge');
                end
            end
        end
        function TourButtonPushed(app, event)
            selection = uiconfirm(app.UIFigure, 'Wählen Sie eine Option für die Tourenplanung:', 'Tourenplanung', ...
                'Options', {'Feste Sightseeing-Punkte', 'Eigene Auswahl'}, 'DefaultOption', 1);
            if strcmp(selection, 'Feste Sightseeing-Punkte')
                app.computeFixedTour();
            elseif strcmp(selection, 'Eigene Auswahl')
                app.selecting = true;
                app.tourPoints = [];
                app.UIFigure.WindowButtonDownFcn = createCallbackFcn(app, @selectTourPoints, true);
                uialert(app.UIFigure, 'Klicken Sie bis zu 10 Punkte auf der Karte. Rechtsklick zum Beenden.', 'Eigene Auswahl');
            end
        end
        function MSTButtonPushed(app, event)
            selection = uiconfirm(app.UIFigure, 'Wählen Sie eine Option für den Minimalen Spannbaum:', 'Minimaler Spannbaum', ...
                'Options', {'Feste Sightseeing-Punkte', 'Eigene Auswahl'}, 'DefaultOption', 1);
            if strcmp(selection, 'Feste Sightseeing-Punkte')
                app.computeFixedMST();
            elseif strcmp(selection, 'Eigene Auswahl')
                app.selecting = true;
                app.tourPoints = [];
                app.UIFigure.WindowButtonDownFcn = createCallbackFcn(app, @selectMSTPoints, true);
                uialert(app.UIFigure, 'Klicken Sie bis zu 10 Punkte auf der Karte. Rechtsklick zum Beenden.', 'Eigene Auswahl');
            end
        end
        function selectTourPoints(app, src, event)
            if app.selecting
                if strcmp(get(app.UIFigure, 'SelectionType'), 'normal') % Left click
                    pt = get(app.UIAxes, 'CurrentPoint');
                    pt = pt(1,1:2);
                    if size(app.tourPoints, 1) < 10
                        app.tourPoints = [app.tourPoints; pt];
                        plot(app.UIAxes, pt(1), pt(2), 'gx', 'MarkerSize', 10, 'LineWidth', 2, 'HandleVisibility', 'off');
                    else
                        uialert(app.UIFigure, 'Maximal 10 Punkte erlaubt.', 'Limit erreicht');
                    end
                elseif strcmp(get(app.UIFigure, 'SelectionType'), 'alt') % Right click
                    if size(app.tourPoints, 1) >= 2
                        app.selecting = false;
                        app.computeCustomTour();
                    else
                        uialert(app.UIFigure, 'Mindestens 2 Punkte erforderlich.', 'Zu wenige Punkte');
                    end
                end
            end
        end
        function selectMSTPoints(app, src, event)
            if app.selecting
                if strcmp(get(app.UIFigure, 'SelectionType'), 'normal') % Left click
                    pt = get(app.UIAxes, 'CurrentPoint');
                    pt = pt(1,1:2);
                    if size(app.tourPoints, 1) < 10
                        app.tourPoints = [app.tourPoints; pt];
                        plot(app.UIAxes, pt(1), pt(2), 'gx', 'MarkerSize', 10, 'LineWidth', 2, 'HandleVisibility', 'off');
                    else
                        uialert(app.UIFigure, 'Maximal 10 Punkte erlaubt.', 'Limit erreicht');
                    end
                elseif strcmp(get(app.UIFigure, 'SelectionType'), 'alt') % Right click
                    if size(app.tourPoints, 1) >= 2
                        app.selecting = false;
                        app.computeCustomMST();
                    else
                        uialert(app.UIFigure, 'Mindestens 2 Punkte erforderlich.', 'Zu wenige Punkte');
                    end
                end
            end
        end
        function computeFixedTour(app)
            % Load fixed sightseeing points
            S = shaperead('data/boston_placenames.shp');
            coords = [[S.X]' [S.Y]'];
            idx = [1 2 3 4 5 6 7 8 9 10 11 12 13];
            selectedCoords = coords(idx, :);
            selectedCoords_geo = to_geo(selectedCoords, app.info, app.feetPerMeter);
            % Compute routes and TSP
            tspResult = sightseeingTSP(app.data, idx);
            % Visualize on current view
            hold(app.UIAxes, 'on');
            % Plot points
            scatter(app.UIAxes, selectedCoords_geo(:,1), selectedCoords_geo(:,2), 80, 'b', 'x', 'LineWidth', 2, 'HandleVisibility', 'off');
            % Plot tour
            plot(app.UIAxes, tspResult.fullTourGeo(:,1), tspResult.fullTourGeo(:,2), 'r-', 'LineWidth', 4, 'HandleVisibility', 'off');
            title(app.UIAxes, 'Beste TSP-Tour (feste Punkte)');
            % Display length
            uialert(app.UIFigure, sprintf('Länge: %.2f km', tspResult.bestLength/1000), 'TSP Länge');
        end
        function computeCustomTour(app)
            % Convert points to planar
            numPoints = size(app.tourPoints, 1);
            selectedCoords = zeros(numPoints, 2);
            for i = 1:numPoints
                [xFeet, yFeet] = projfwd(app.info, app.tourPoints(i,2), app.tourPoints(i,1));
                selectedCoords(i,1) = xFeet * app.meterPerFoot;
                selectedCoords(i,2) = yFeet * app.meterPerFoot;
            end
            % Compute routes
            routes = cell(numPoints, numPoints);
            routeLengths = zeros(numPoints, numPoints);
            kd_all = KDTreeSearcher(app.data.L_all_split(:,1:2));
            for i = 1:numPoints
                for j = 1:numPoints
                    if i == j
                        continue;
                    end
                    startNode = knnsearch(kd_all, selectedCoords(i,:), 'Distance', 'euclidean');
                    endNode = knnsearch(kd_all, selectedCoords(j,:), 'Distance', 'euclidean');
                    path = A_star(app.data.L_all_split, app.data.A_all_split, startNode, endNode);
                    routes{i,j} = path;
                    if ~isempty(path)
                        routeLengths(i,j) = sum(sqrt(sum(diff(app.data.L_all_split(path,1:2)).^2,2)));
                    else
                        routeLengths(i,j) = Inf;
                    end
                end
            end
            % ACO
            A = routeLengths;
            A(isinf(A)) = 0;
            beta = 2; alpha = 1; rho = 0.5; delta = 1; tMax = 100;
            [bestTour, bestLength, pheromones] = mainACO(A, beta, alpha, rho, delta, tMax);
            if bestTour(end) ~= bestTour(1)
                bestTour = [bestTour bestTour(1)];
            end
            % Assemble full tour
            fullTourGeo = [];
            for s = 1:numPoints
                i = bestTour(s);
                j = bestTour(s+1);
                path = routes{i,j};
                if ~isempty(path)
                    route_geo = to_geo(app.data.L_all_split(path,1:2), app.info, app.feetPerMeter);
                    if isempty(fullTourGeo)
                        fullTourGeo = route_geo;
                    else
                        if all(fullTourGeo(end,:) == route_geo(1,:))
                            fullTourGeo = [fullTourGeo; route_geo(2:end,:)];
                        else
                            fullTourGeo = [fullTourGeo; route_geo];
                        end
                    end
                end
            end
            % Visualize on current view
            hold(app.UIAxes, 'on');
            % Plot points
            scatter(app.UIAxes, app.tourPoints(:,1), app.tourPoints(:,2), 80, 'b', 'x', 'LineWidth', 2, 'HandleVisibility', 'off');
            % Plot tour
            plot(app.UIAxes, fullTourGeo(:,1), fullTourGeo(:,2), 'r-', 'LineWidth', 4, 'HandleVisibility', 'off');
            title(app.UIAxes, 'Beste TSP-Tour (eigene Punkte)');
            % Display length
            uialert(app.UIFigure, sprintf('Länge: %.2f km', bestLength/1000), 'TSP Länge');
        end
        function computeFixedMST(app)
            % Load fixed sightseeing points
            S = shaperead('data/boston_placenames.shp');
            coords = [[S.X]' [S.Y]'];
            idx = [1 2 3 4 5 6 7 8 9 10 11 12 13];
            selectedCoords = coords(idx, :);
            selectedCoords_geo = to_geo(selectedCoords, app.info, app.feetPerMeter);
            % Compute routes
            numPoints = size(selectedCoords, 1);
            routes = cell(numPoints, numPoints);
            routeLengths = zeros(numPoints, numPoints);
            kd_all = KDTreeSearcher(app.data.L_all_split(:,1:2));
            for i = 1:numPoints
                for j = 1:numPoints
                    if i == j
                        continue;
                    end
                    startNode = knnsearch(kd_all, selectedCoords(i,:), 'Distance', 'euclidean');
                    endNode = knnsearch(kd_all, selectedCoords(j,:), 'Distance', 'euclidean');
                    path = A_star(app.data.L_all_split, app.data.A_all_split, startNode, endNode);
                    routes{i,j} = path;
                    if ~isempty(path)
                        routeLengths(i,j) = sum(sqrt(sum(diff(app.data.L_all_split(path,1:2)).^2,2)));
                    else
                        routeLengths(i,j) = Inf;
                    end
                end
            end
            % MST
            A_MST = routeLengths;
            A_MST(A_MST==Inf) = 0;
            MST = MST_Kruskal(A_MST);
            mst_length = sum(MST(:))/2;
            % Visualize on current view
            hold(app.UIAxes, 'on');
            % Plot points
            scatter(app.UIAxes, selectedCoords_geo(:,1), selectedCoords_geo(:,2), 80, 'b', 'x', 'LineWidth', 2, 'HandleVisibility', 'off');
            % Plot MST edges
            for i = 1:size(MST,1)
                for j = i+1:size(MST,2)
                    if MST(i,j) > 0
                        path = routes{i,j};
                        if ~isempty(path)
                            route_geo = to_geo(app.data.L_all_split(path,1:2), app.info, app.feetPerMeter);
                            plot(app.UIAxes, route_geo(:,1), route_geo(:,2), 'r-', 'LineWidth', 4, 'HandleVisibility', 'off');
                        end
                    end
                end
            end
            title(app.UIAxes, 'Minimaler Spannbaum (feste Punkte)');
            % Display length
            uialert(app.UIFigure, sprintf('Gesamtlänge des MST: %.2f km', mst_length/1000), 'MST Länge');
        end
        function computeCustomMST(app)
            % Convert points to planar
            numPoints = size(app.tourPoints, 1);
            selectedCoords = zeros(numPoints, 2);
            for i = 1:numPoints
                [xFeet, yFeet] = projfwd(app.info, app.tourPoints(i,2), app.tourPoints(i,1));
                selectedCoords(i,1) = xFeet * app.meterPerFoot;
                selectedCoords(i,2) = yFeet * app.meterPerFoot;
            end
            % Compute routes
            routes = cell(numPoints, numPoints);
            routeLengths = zeros(numPoints, numPoints);
            kd_all = KDTreeSearcher(app.data.L_all_split(:,1:2));
            for i = 1:numPoints
                for j = 1:numPoints
                    if i == j
                        continue;
                    end
                    startNode = knnsearch(kd_all, selectedCoords(i,:), 'Distance', 'euclidean');
                    endNode = knnsearch(kd_all, selectedCoords(j,:), 'Distance', 'euclidean');
                    path = A_star(app.data.L_all_split, app.data.A_all_split, startNode, endNode);
                    routes{i,j} = path;
                    if ~isempty(path)
                        routeLengths(i,j) = sum(sqrt(sum(diff(app.data.L_all_split(path,1:2)).^2,2)));
                    else
                        routeLengths(i,j) = Inf;
                    end
                end
            end
            % MST
            A_MST = routeLengths;
            A_MST(A_MST==Inf) = 0;
            MST = MST_Kruskal(A_MST);
            mst_length = sum(MST(:))/2;
            % Visualize on current view
            hold(app.UIAxes, 'on');
            % Plot points
            scatter(app.UIAxes, app.tourPoints(:,1), app.tourPoints(:,2), 80, 'b', 'x', 'LineWidth', 2, 'HandleVisibility', 'off');
            % Plot MST edges
            for i = 1:size(MST,1)
                for j = i+1:size(MST,2)
                    if MST(i,j) > 0
                        path = routes{i,j};
                        if ~isempty(path)
                            route_geo = to_geo(app.data.L_all_split(path,1:2), app.info, app.feetPerMeter);
                            plot(app.UIAxes, route_geo(:,1), route_geo(:,2), 'r-', 'LineWidth', 4, 'HandleVisibility', 'off');
                        end
                    end
                end
            end
            title(app.UIAxes, 'Minimaler Spannbaum (eigene Punkte)');
            % Display length
            uialert(app.UIFigure, sprintf('Gesamtlänge des MST: %.2f km', mst_length/1000), 'MST Länge');
        end
    end
    methods (Access = private)
        function createComponents(app)
            screenSize = get(0, 'ScreenSize');
            app.UIFigure = uifigure('Name', 'Simple UI', 'Position', screenSize);

            % Left panel for controls
            app.LeftPanel = uipanel(app.UIFigure, 'Position', [0 0 screenSize(3)*0.25 screenSize(4)], 'Title', 'Controls');
            btnW = 180; btnH = 40; pad = 20; y0 = screenSize(4) - btnH - pad;
            app.ClearButton = uibutton(app.LeftPanel, 'push', 'Text', 'Clear', 'Position', [pad y0 btnW btnH]);
            app.ClearButton.ButtonPushedFcn = createCallbackFcn(app, @ClearButtonPushed, true);
            app.InitButton = uibutton(app.LeftPanel, 'push', 'Text', 'Initialisieren', 'Position', [pad y0-pad-btnH btnW btnH]);
            app.InitButton.ButtonPushedFcn = createCallbackFcn(app, @InitButtonPushed, true);
            app.ASternButton = uibutton(app.LeftPanel, 'push', 'Text', 'kürzeste Strecke A*', 'Position', [pad y0-2*(pad+btnH) btnW btnH]);
            app.ASternButton.ButtonPushedFcn = createCallbackFcn(app, @ASternButtonPushed, true);
            app.HighwayButton = uibutton(app.LeftPanel, 'push', 'Text', 'Highway Strecke', 'Position', [pad y0-3*(pad+btnH) btnW btnH]);
            app.HighwayButton.ButtonPushedFcn = createCallbackFcn(app, @HighwayButtonPushed, true);
            app.MapButton = uibutton(app.LeftPanel, 'push', 'Text', 'Kartenansicht ändern', 'Position', [pad y0-4*(pad+btnH) btnW btnH]);
            app.MapButton.ButtonPushedFcn = createCallbackFcn(app, @MapButtonPushed, true);
            app.ColorsButton = uibutton(app.LeftPanel, 'push', 'Text', 'Farben', 'Position', [pad y0-5*(pad+btnH) btnW btnH]);
            app.ColorsButton.ButtonPushedFcn = createCallbackFcn(app, @ColorsButtonPushed, true);
            app.TourButton = uibutton(app.LeftPanel, 'push', 'Text', 'Tourenplanung', 'Position', [pad y0-6*(pad+btnH) btnW btnH]);
            app.TourButton.ButtonPushedFcn = createCallbackFcn(app, @TourButtonPushed, true);
            app.MSTButton = uibutton(app.LeftPanel, 'push', 'Text', 'Minimaler Spannbaum', 'Position', [pad y0-7*(pad+btnH) btnW btnH]);
            app.MSTButton.ButtonPushedFcn = createCallbackFcn(app, @MSTButtonPushed, true);

            % Right panel for plot
            app.RightPanel = uipanel(app.UIFigure, 'Position', [screenSize(3)*0.25 0 screenSize(3)*0.75 screenSize(4)], 'Title', 'Plot');
            app.UIAxes = uiaxes(app.RightPanel, 'Position', [40 40 screenSize(3)*0.75-80 screenSize(4)-80]);
            title(app.UIAxes, 'Plot-Bereich');
        end
    end
    methods (Access = public)
        function app = SimpleUI
            createComponents(app);
            registerApp(app, app.UIFigure);
            if nargout == 0
                clear app
            end
        end
        function delete(app)
            delete(app.UIFigure);
        end
    end
end
