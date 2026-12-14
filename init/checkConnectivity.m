function [isConnected, numComponents] = checkConnectivity(Lap)
    ev = eig(Lap);
    tol = 1e-10;
    numComponents = sum(abs(ev) < tol);
    isConnected = (numComponents == 1);
end
