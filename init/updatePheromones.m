function P = updatePheromones(P, BestTour, delta, rho)
% Aktualisiert die Pheromonmatrix P anhand der besten Tour
n = length(BestTour);
P = (1 - rho) * P;
for i = 1:n-1
    P(BestTour(i), BestTour(i+1)) = P(BestTour(i), BestTour(i+1)) + delta;
end
P(BestTour(n), BestTour(1)) = P(BestTour(n), BestTour(1)) + delta;
end
