function L = createLaplace(A)
D = diag(sum(A,2));
L = D - A;
end




