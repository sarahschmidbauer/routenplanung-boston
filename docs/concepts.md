# FAQ – Navigation und Graphen
## zu Kapitel 1.1 - Einführung


### Übersicht über Algorithmen und Methoden

- **A\* / Dijkstra**: Beide liefern kürzeste Wege. Dijkstra expandiert streng nach aktueller Pfadlänge und kann kurzzeitig vom Ziel weggehen; A\* bewertet mit g+h (Heuristik wie euklidische Distanz) und steuert die Suche in Zielrichtung. In `init/A_star.m` ist A\* umgesetzt
- **Zusammenhängender Graph**: Zwischen jedem Knotenpaar existiert ein Pfad
- **(ESRI) World File**: Kleine Textdatei mit Affinparametern (Pixelgröße, Rotation, Offset), um ein Bild georeferenziert über die Vektordaten zu legen. Wird in `calcWorldfile.m` erzeugt
- **Georeferenzieren**: Datensatz in ein Koordinaten-/Referenzsystem einpassen. Hier: projizierte X/Y aus dem Shapefile nach Survey Feet skalieren und via `projinv` nach Lat/Lon bringen (`init_shapefile.m`)
- **Laplace-Matrix, Satz von Fiedler**: L = D−A; die Anzahl der Null-Eigenwerte entspricht den Komponenten. Ein positiver Fiedler-Wert (zweiter Eigenwert) zeigt Zusammenhängigkeit an (`createLaplace.m`)
- **KD-Tree**: Raumdatenstruktur für schnelle Nachbarsuche. Genutzt, um Klickpunkte oder Highway-Punkte dem nächsten Graphknoten zuzuordnen (Map Matching)
- **Kachelung einer Karte**: Aufteilen in Tiles, damit nur Teilbereiche geladen werden und Speicher geschont wird (2x2-Kacheln in `save_roads_classes_and_groups.m`)
- **Ameisenalgorithmus**: Metaheuristik für Routen/TSP, arbeitet mit Pheromonen und Heuristik, liefert gute, aber nicht garantierte Optima
- **Adjazenzmatrix / Adjazenzliste**: Speicherformen für den Graphen. Matrix erlaubt direkten Zugriff, braucht O(n²) Speicher; Liste ist sparsamer (O(n+m)) und wird intern von `graph(A)` verwendet
- **Shapefile**: Quasi-Standard für Geodaten (Punkte/Linien/Polygone), mindestens `.shp` (Geometrie), `.dbf` (Attribute), `.shx` (Index). Im Projekt: `data/boston_roads.*`, `data/boston_placenames.*`
- **Map Matching**: Gemessene Punkte/Trajektorien an die Straßengeometrie anlegen, hier per KD-Tree der nächstliegende Knoten zum Klick- oder GPS-Punkt


### Mapping Toolbox 

- **unitsratio(u1, u2)**: Faktor, um Längen von Einheit `u2` nach `u1` umzurechnen (z.B. `unitsratio('survey foot','meter')` in `init/init_shapefile.m`)
- **geoshow(...)**: Stellt georeferenzierte Daten (Lat/Lon) in Geo-Achsen dar, geeignet für echte geographische Koordinaten
- **mapshow(...)**: Visualisiert projizierte Daten in planaren Achsen (keine Geo-Achse), nutze es für X/Y in Meter/Feet oder Bilder mit Worldfile
- **projinv(info, X, Y)**: Inverse Projektion projizierter Koordinaten (X,Y im System des GeoTIFF) nach Lat/Lon
- **geotiffinfo(filename)**: Liest Metadaten eines GeoTIFF (Projektion, Geotransform, EPSG/PCS)
- **shaperead('concord_roads.shp','Selector', {@(v1,v2) (v1>=4)&&(v2>=200), 'CLASS','LENGTH'})**: Filtert beim Einlesen: nur Features mit `CLASS` ≥ 4 und `LENGTH` ≥ 200 werden geladen
- **Shapefile boston_roads.shp**: Felder X/Y enthalten projizierte Linien-Stützpunkte in Meter (NAD83 projiziert). In `init_shapefile.m` werden sie auf Survey Feet skaliert und anschließend nach Lat/Lon transformiert


## zu Kapitel 1.2 – Shapefile und Kartenvisualisierung

- **Shapefile (Begriff & Aufbau)**: Format für vektorielle Geodaten (Punkte, Linien, Polygone), ursprünglich von ESRI. Enthält mindestens `.shp` (Geometrie, immer nur ein Typ pro Datei), `.dbf` (Attribute, z.B. Länge, Straßentyp) und `.shx` (Index zur Verknüpfung Geometrie/Attribute); optional kommen Projektionsdatei `.prj` und räumliche Indizes hinzu. Im Projekt genutzt: `data/boston_roads.*`, `data/boston_placenames.*`
- **NAD83 projiziert → geographisch (Lat/Lon)** (vgl. `init/init_shapefile.m`):
	- Shapefile laden (projiziert, Meter)
	- Bei Bedarf Einheiten skalieren (`unitsratio('survey foot','meter')`)
	- Mit `projinv(info, X, Y)` aus GeoTIFF-Info in Lat/Lon transformieren
- **(ESRI) World File**: Textdatei mit 6 Affinparametern (a11, a21, a12, a22, tx, ty) für Pixel→Karte, wird in `calcWorldfile.m` berechnet, um Screenshot und Vektordaten deckungsgleich abzulegen
- **Abbildung im World File**:
	- x_geo = a11*u + a12*v + tx
	- y_geo = a21*u + a22*v + ty
	(u,v sind Pixelkoordinaten)
- **Pseudocode (Matlab-ähnlich) zur Berechnung** (siehe `init/calcWorldfile.m`):
	- M = [u v 1]; paramsLon = M\lon; paramsLat = M\lat;
	- a11=paramsLon(1); a12=paramsLon(2); tx=paramsLon(3);
	- a21=paramsLat(1); a22=paramsLat(2); ty=paramsLat(3);
	- Werte zeilenweise ins Worldfile schreiben
- **Bild mit World File georeferenziert darstellen**:
	- `img = imread('data/screenshot.png'); R = worldfileread('data/screenshot.pgw','planar', size(img));`
	- `mapshow(img, R); hold on; mapshow(roads_all_geo);`
- **Bild (z.B. Bing/Google) in projizierten Koordinaten überlagern**:
	- Pixelraster via Affintransformation in projizierte X/Y umrechnen
	- `R = maprefcells([xmin xmax],[ymin ymax], size(img));`
	- `mapshow(img, R); hold on; mapshow(roads_all);` (projizierte Straßen). Für Geo-Koordinaten vorher projinv/projfwd anwenden


## zu Kapitel 1.3 – Grundlegende Algorithmen und Datenstrukturen

- **Graph (Begriff)**: Datenstruktur aus Knoten (hier: Kreuzungen) und Kanten (Verbindungen zwischen Kreuzungen = Straßensegmenten). Zusammenhängend, wenn jeder Knoten über eine Kantenfolge jeden anderen erreichen kann
- **Adjazenzmatrix/Liste (Begriff)**: Datenstrukturen zum Speichern eines (in diesem Fall gewichteten wegen Distanzen) Graphen
- **Adjazenzmatrix**: n×n-Matrix (n = |G|). Für eine Kante (i,j) mit Gewicht w(i,j) setze A(i,j)=w(i,j), sonst 0. Schneller Direktzugriff, hoher Speicherbedarf O(n²). Geeignet für MATLAB-Operationen; im Projekt als gewählte Struktur genutzt
- **Adjazenzliste**: Liste aller Knoten, zu jedem Knoten eine (verkettete) Nachbarliste mit Gewichten. Speicherarm O(n+m), Zugriff auf beliebige Paare langsamer; in MATLAB weniger bequem als Matrix, aber intern von `graph` genutzt
- **Vergleich**: Matrix → schneller Zugriff, mehr Speicher. Liste → weniger Speicher, langsamerer Direktzugriff
- **Graph aus Shapefile (Adjazenzmatrix wählen)**: Für dieses Projekt wird eine Matrix genutzt (Listen in MATLAB umständlicher)
- **Pseudocode Adjazenz aus Shapefile** (vgl. `init/shapefileToAdjMatrix.m`):
	- Input: `roads` (Strukturarray aus shaperead, Felder `X`,`Y` in projizierten Metern).
	- Sammle Start- und Endpunkt jedes Segments: `L_raw(2*segments,2)`.
	- Berechne Segmentlänge durch Aufsummieren der Stützpunkt-Distanzen (NaN trennt Teilgeometrien, ignorieren).
	- Optional: nahe Endpunkte clustern (Toleranz, KD-Tree) → Mapping alt→neu.
	- Initialisiere `A` als sparse(n,n).
	- Für jedes Segment: `a = map(start)`, `b = map(end)`, `A(a,b)=len; A(b,a)=len` (bei Mehrfachkanten ggf. Minimum behalten).
	- Rückgabe: `A` (Adjazenzmatrix), `L` (Knotenkoordinaten).


## zu Kapitel 1.4 – Routenplanung

- **Aufgabenstellung**: Route von A nach B unter Vorgaben wie Geometrie, Verkehr und Straßentyp. Kriterien sind typischerweise „schnellstmöglich“, „kostengünstig“, „kürzest“
- **Shortest-Path-Problem**: Gegeben ein gewichteter, gerichteter Graph; gesucht ist eine lückenlose Kantenfolge von Start zu Ziel mit minimaler Kostensumme
- **Breitensuche (BFS)**: Liefert kürzeste Wege nur bei ungewichteten/Einheitskanten, indem Ebenen vom Start aus exploriert und Elternzeiger gemerkt werden
- **Dijkstra (informell)**: Hält für jeden Knoten die aktuell kleinste bekannte Startdistanz, wählt wiederholt den offenen Knoten mit minimaler Distanz, fixiert ihn (closed) und relaxiert Nachbarn. Betrachtet die Zielentfernung nicht → kann verbessert werden
- **A\* Grundidee**: Erweiterung von Dijkstra mit Heuristik $h$ (Schätzung zum Ziel, z.B. euklidische Distanz). Kostenfunktion $f=g+h$. Mengen: unknown (nur h bekannt), open (g und h bekannt, Kandidaten), closed (bereits expandiert). A\* ist vollständig, optimal und effizient für zulässige/konsistente $h$
- **Unterschied A\* vs. Dijkstra**: Dijkstra entspricht A\* mit $h=0$ (nutzt nur $g$ → mehr Expansion). A\* steuert durch $h$ in Zielrichtung und spart Schritte bei korrekter Heuristik
- **Varianten von A\***: Heuristiken anpassen (euklidisch, haversine), Suche räumlich beschränken (Tiles/Bounding Box)
- **Pseudocode (kurz, Logik aus `init/A_star.m`)**:
	- Heuristik $h$ für jeden Knoten = euklidische Distanz zum Ziel
	- Initialisiere $g(start)=0$, $f=start:g+h$, parent=-1000, open = start, closed leer
	- Schleife, bis Ziel gefunden oder open leer:
		- Wähle Knoten mit kleinstem $f$ aus open → current; verschiebe nach closed
		- Für alle Nachbarn: falls nicht closed, berechne $g_{neu}=g(current)+w$, $f_{neu}=g_{neu}+h$. Wenn besser, aktualisiere $g,f,parent$ und füge zu open
	- Rekonstruiere Pfad über parent-Zeiger vom Ziel zurück zum Start; dann umdrehen


## zu Kapitel 1.5 – A* Modifikationen

- **Modifikationen A* Algorithmus**:
    - **Bidirektionaler A\***: Ein A\* startet am Start, einer am Ziel; Abbruch, sobald ein Knoten in beiden closed liegt. Reduziert Suchraum, besonders auf großen Netzen.
    - **Wegmitte-Heuristik**: Dreiteilig suchen, wenn Autobahn erzwungen werden soll: A\* Start → nächste Auffahrt; A\* Abfahrt → Ziel; A\* entlang Autobahn Auffahrt → Abfahrt
    - **A\* mit beschränkter Open-Liste**: Open hat Obergrenze; bei Bedarf wird das Element mit größtem $f$ verworfen. Spart Speicher und Sortieraufwand, kann aber Optimalität kosten
- **ConnectedGraph (modifizierter A\*)**: Idee: wie Dijkstra/A\* mit $h=0$, um erreichbare Knoten ausgehend von einem Start zu markieren und kleine Inseln zu eliminieren
	- Setze $g(start)=0$, open = [start,0], closed leer
	- Wiederhole, bis open leer oder optional Ziel erreicht: wähle Knoten mit kleinstem $g$ (hier $f=g$), markiere closed; relaxiere alle Nachbarn und füge sie mit neuem $g$ zu open, falls besser
	- Erreichbar = closed; optional setze Kanten zu unerreichbaren Knoten auf -1 oder entferne sie


## zu Kapitel 1.6 – MapMatching

- **MapMatching (Definition & Problemstellung)**: MapMatching bezeichnet das Anlegen von gemessenen Punkten (z.B. Klicks) an die tatsächliche Straßengeometrie. Ziel ist, die reale Position möglichst genau auf das digitale Straßennetz zu übertragen, um Routing und Visualisierung zu ermöglichen
- **Projekt-Kontext**: Im Projekt werden Klickpunkte oder GPS-Punkte per KD-Tree dem nächstliegenden Knoten des Graphen zugeordnet. Dies ist die Basis für Start-/Zielwahl und für die Zuordnung von Trajektorien zu Straßen
- **Pseudocode Point2Point Matching**:
    - Input: Punkt $p$ (z.B. [x,y]), Knotenliste $L$
    - Baue KD-Tree auf $L$
    - Finde $k^* = \arg\min_k \|p - L_k\|$
    - Rückgabe: Index $k^*$ (nächstliegender Knoten)
- **Schritte CurveToCurve Matching**: Eine Folge von Punkten wird einer Folge von Straßensegmenten zugeordnet. Hierfür werden die Punkte nacheinander dem jeweils nächsten Segment oder Knoten zugeordnet, ggf. mit zusätzlicher Logik für Richtung und Segmentfolge
- **Pseudocode CurveToCurve Matching**:
    - Input: Punktfolge $P = [p_1, p_2, ..., p_n]$, Segmentliste $S$
    - Für jeden $p_i$:
        - Finde das nächste Segment $s^* = \arg\min_s \text{Dist}(p_i, s)$
        - Optional: Berücksichtige Richtung, Segmentfolge, Toleranz
    - Rückgabe: Zuordnungsliste $[s^*_1, ..., s^*_n]$


## zu Kapitel 1.7 – Datenstrukturen für Geodaten und räumliche Indizierung

- **Grundproblematik:** Die effiziente Suche nach Geoobjekten (z.B. nächster Punkt, Nachbarschaft) ist mit klassischen, linearen Suchverfahren sehr langsam, da bei großen Datenmengen jeder Eintrag geprüft werden müsste. Bei Geodaten ist die Suche meist räumlich/topologisch (z.B. „nächster Nachbar“), nicht alphabetisch oder nach Attributen
- **Relationale Datenbanken:** Sie sind für klassische Attributabfragen (z.B. Name, ID) optimiert, aber nicht für räumliche Suchen. Für Anfragen wie „Finde alle Punkte im Umkreis“ oder „Nächstgelegener Nachbar“ sind sie ineffizient, da sie keine spezielle räumliche Struktur nutzen
- **Räumliche Indizierung:** Das ist die Organisation von Geoobjekten in speziellen Datenstrukturen, die schnelle Suchen nach räumlichen Kriterien (z.B. Bereichsanfragen, nächste Nachbarn) ermöglichen. Ziel ist, die Zahl der zu prüfenden Objekte drastisch zu reduzieren
- **Begriffe Baum, Knoten, Blatt, Wurzel:**
    - Ein Baum ist eine hierarchische Datenstruktur mit einer Wurzel (root), inneren Knoten (nodes), und Blättern (leaves). Jeder Knoten kann mehrere Kinder haben. Blätter enthalten die eigentlichen Geoobjekte
    - Ein binärer Baum hat pro Knoten maximal zwei Kinder. Ein balancierter Baum hat auf allen Pfaden von der Wurzel zu den Blättern ungefähr die gleiche Länge (Tiefe). Ein entarteter Baum ist unbalanciert (z.B. wie eine Liste)
- **Eigenschaft balancierter Baum:** Die Höhe ist minimal (log₂ n), daher sind Suchen besonders effizient (O(log n) statt O(n))
- **Quadtrees:** Zerlegen 2D-Raum rekursiv in vier Quadranten. Jeder innere Knoten hat vier Kinder. Gut für Flächenabfragen und Bilddaten
- **Octrees:** Wie Quadtree, aber für 3D-Raum (acht Teilräume pro Knoten)
- **R-Trees:** Speichern Rechtecke (Bounding Boxes) und sind für Bereichsanfragen und Überlappungen optimiert
- **kd-Tree:** Ein binärer, balancierter Baum für k-dimensionale Punkte. Jeder Knoten teilt die Punktmenge abwechselnd nach x- oder y-Koordinate. Suchen (z.B. nächster Nachbar) sind sehr effizient (O(log n))
- **Erstellung und Suche:**
    - Quad-/Octree: Rekursives Zerlegen des Raums, Einfügen der Objekte in passende Teilräume. Suche durch Traversieren der relevanten Teilbäume
    - R-Tree: Einfügen durch Suchen der kleinsten Bounding Box, ggf. Splitten. Suche durch Überlappungstests
    - kd-Tree: Punkte werden rekursiv nach x/y sortiert und eingefügt. Suche (z.B. knnsearch) verläuft entlang der Baumstruktur
- **Löschen im kd-Tree:** Beim Löschen vieler Elemente kann der Baum aus dem Gleichgewicht geraten (unbalanciert werden). Dann sollte der kd-Tree neu aufgebaut (rebuilt) werden, um die Effizienz zu erhalten
- **Anwendung im Projekt:**
    - Für das Point2Point Matching und die Zuordnung von Klickpunkten/GPS zu Knoten werden kd-Trees genutzt (siehe `main.m`, `save_roads_classes_and_groups.m`)
    - Auch für die Kachelung (Tiles) werden pro Tile eigene kd-Trees erzeugt, um die Suche lokal und schnell zu halten
    - Ohne kd-Tree wäre die Suche nach dem nächsten Knoten im Straßennetz bei jeder Abfrage sehr langsam


## zu Kapitel 1.8 – Die Laplace-Matrix und ihre Anwendungen

- **Anwendung:** Laplace-Matrix wird genutzt, um effizient zu prüfen, ob das Straßennetz (Graph) nach Änderungen wie Sperrungen oder Löschungen von Kanten noch zusammenhängend ist und wie viele Zusammenhangskomponenten existieren
- **Definition:** Laplace-Matrix $L$ eines Graphen ist definiert als $L = D - A$, wobei $D$ die Gradmatrix (Diagonalmatrix mit Knotengraden) und $A$ die Adjazenzmatrix ist. Formal:
- $L_{ii} = \deg(v_i)$ (Grad des Knotens $i$)
- $L_{ij} = -1$ falls Knoten $i$ und $j$ verbunden sind, sonst $0$
- **Eigenschaften:**
	- Sie ist symmetrisch 
	- Alle Eigenwerte sind $\geq 0$
	- Der Eigenvektor zum Eigenwert $0$ ist der Vektor aus lauter Einsen
	- Die Anzahl der Eigenwerte $0$ entspricht der Anzahl der Zusammenhangskomponenten
- **Satz von Fiedler I:** Für eine beliebige Partition $V = V_1 + V_2$ gilt:  
Die Anzahl der Kanten zwischen $V_1$ und $V_2$ ist proportional zu $x^T L x$, wobei $x$ ein Vektor ist, der $+1$ für Knoten in $V_1$ und $-1$ für Knoten in $V_2$ hat:  
$x^T L x = 4 \cdot \text{Anzahl der Kanten zwischen } V_1 \text{ und } V_2$
- **Wie lässt sich der Satz von Fiedler herleiten?** Die Herleitung erfolgt durch Einsetzen des Vektors $x$ in die Definition der Laplace-Matrix und Auswertung der Quadratform $x^T L x$, wobei die Summen über die Kanten die Verbindungen zwischen den Partitionen zählen
- **Wie lautet der Satz von Fiedler II? Wie das Korollar?**
	- Satz von Fiedler II: Die Anzahl der Zusammenhangskomponenten eines Graphen entspricht der Anzahl der Eigenwerte $0$ der Laplace-Matrix
	- Korollar: Ein Graph ist genau dann zusammenhängend, wenn der zweitkleinste Eigenwert (Fiedler-Wert) $\lambda_1 > 0$ ist


## zu Kapitel 1.9 – Tourenplanung: Der Ameisenalgorithmus (ACO) und das TSP

- **Traveling Salesman Problem (TSP):**
	- Gegeben: $n$ Städte und Distanzen zwischen allen Städten
	- Gesucht: Eine Rundreise (Tour), die jede Stadt genau einmal besucht, am Startpunkt endet und die Gesamtlänge minimiert
	- Das TSP ist NP-schwer: Die Anzahl möglicher Touren wächst exponentiell mit $n$ ($n!$ Möglichkeiten)
	- Exakte Lösung ist für große $n$ praktisch nicht berechenbar (zu viele Permutationen)
- **Ameisenalgorithmus (Ant Colony Optimization, ACO):**
	- Bio-inspirierte Metaheuristik, die das kollektive Verhalten von Ameisen beim Suchen und Markieren von Wegen nachbildet
	- Viele Agenten (Ameisen) bauen parallel Lösungen auf und beeinflussen sich indirekt über Pheromonspuren
- **Begriffe im Kontext ACO:**
	- **Pheromon:**
		- Kantenattribut, das die Attraktivität einer Strecke widerspiegelt (je mehr Pheromon, desto wahrscheinlicher wird die Kante gewählt)
		- Wird nach jeder Iteration aktualisiert (Evaporation & Intensification)
	- **Streckenheuristik ($\eta_{ij}$):**
		- Umgekehrte Kantenlänge: $\eta_{ij} = 1/d_{ij}$
		- Bevorzugt kürzere Strecken bei der Auswahl
	- **Pheromonenniveau (mit $\alpha$ und $\beta$):**
		- Die Wahrscheinlichkeit, eine Kante $(i,j)$ zu wählen, ist proportional zu $\text{Pheromon}_{ij}^\alpha \cdot \eta_{ij}^\beta$
		- $\alpha$: Gewichtung des Pheromons (Erfahrung), $\beta$: Gewichtung der Heuristik (Streckenkürze)
	- **Evaporation:**
		- Pheromonwerte werden nach jeder Iteration reduziert: $P = (1-\rho)P$
		- Verhindert, dass sich das System zu früh auf eine schlechte Lösung festlegt
	- **Intensification:**
		- Die beste gefundene Tour erhält zusätzliches Pheromon (Erhöhung um $\delta$ auf den Kanten der besten Tour)
		- Fördert gute Lösungen
- **Pseudocode für ACO-Lösung des TSP:**
	- **Schritt 0: Initialisierung**
		- Erzeuge $n$ Ameisen (z.B. $M=n$)
		- Initialisiere Pheromonmatrix $P$ (z.B. $P_{ij}=0.5$), Adjazenzmatrix $A$ (Distanzen), Heuristikmatrix $\eta$
	- **Schritt 1: Startverteilung**
		- Jede Ameise startet in einer anderen Stadt
	- **Schritt 2: Tourkonstruktion**
		- Für jede Ameise:
			- Erzeuge eine Tour, indem aus den noch nicht besuchten Städten iterativ die nächste gewählt wird
			- Die Auswahl erfolgt probabilistisch nach $\text{Pheromon}_{ij}^\alpha \cdot \eta_{ij}^\beta$
			- Der Vektor $V$ enthält die noch nicht besuchten Städte; $random$ sorgt für Diversität
	- **Schritt 3: Pheromon-Update**
		- Evaporation: $P = (1-\rho)P$
		- Intensification: Für die beste Tour werden die Pheromone auf den benutzten Kanten um $\delta$ erhöht
		- $\rho$ steuert die Verdunstung, $\delta$ die Verstärkung
	- **Schritt 4: Beste Tour bestimmen**
		- Wähle die kürzeste Tour aller Ameisen als aktuelle beste Tour
	- **Schritt 5: Abbruchkriterium**
		- Nach $t_{max}$ Iterationen oder falls sich die beste Tour nicht mehr verbessert


## zu Kapitel 1.10 – Minimal Spannende Bäume (MST)

- **Was ist ein Minimal Spanning Tree (MST)?**
	- Ein Baum ist ein zusammenhängender, kreisfreier Teilgraph
	- Ein Spanning Tree verbindet alle Knoten eines Graphen ohne Kreise
	- Ein Minimal Spanning Tree (MST) ist ein Spanning Tree mit minimaler Gesamtkantenlänge/-kosten
- **Welche Probleme der Routenplanung können damit gelöst werden?**
	- Minimale Infrastrukturkosten (z.B. für Stromleitungen, Glasfaser, Straßennetze)
	- Alle Orte werden mit minimalem Gesamtaufwand verbunden
	- MST liefert eine optimale, aber nicht notwendigerweise eindeutige Lösung für die Verbindung aller Knoten
	- In der Tourenplanung kann der MST als untere Schranke für das TSP dienen
- **Algorithmus von Kruskal (Pseudocode):**
	1. Initialisiere für jeden Knoten eine Baum-ID (anfangs -1)
	2. Sortiere alle Kanten nach aufsteigendem Gewicht
	3. Für jede Kante (i,j) in der sortierten Liste:
		- (a) Falls beide Knoten noch keiner Baum-ID zugeordnet sind: neue Baum-ID vergeben, Kante zum MST hinzufügen
		- (b) Falls Knoten zu verschiedenen Bäumen gehören: Bäume zusammenführen (IDs angleichen), Kante zum MST hinzufügen
		- (c) Falls beide Knoten zur gleichen Baum-ID gehören: Kante ignorieren (würde Kreis erzeugen)
		- (d) Falls nur einer der Knoten einer Baum-ID zugeordnet ist: den anderen Knoten dieser ID zuordnen, Kante zum MST hinzufügen
	4. Wiederhole, bis alle Knoten verbunden sind oder alle Kanten geprüft wurden

