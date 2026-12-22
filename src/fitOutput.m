function fitOutput(results, stageName)
    fprintf('=== %s ===\n', stageName);

    % Display optimization diagnostics
    fprintf('Exit flag: %d\n', results.exitflag);
    fprintf('%s\n', results.message);
    fprintf('First-order optimality: %.3e\n', results.firstorderopt);
    fprintf('Iterations: %d\n', results.iterations);
    fprintf('Function evaluations: %d\n', results.funcCount);

    % Display fitting performance
    if isscalar(results.rmseAfter)

        fprintf('RMSE: %.3f -> %.3f\n\n', ...
                results.rmseBefore, results.rmseAfter);

    else

        fprintf('RMSE (Fx): %.3f -> %.3f\n', ...
                results.rmseBefore(1), results.rmseAfter(1));

        fprintf('RMSE (Fy): %.3f -> %.3f\n\n', ...
                results.rmseBefore(2), results.rmseAfter(2));

    end
end