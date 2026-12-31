function metrics = calculateValidationMetrics(results)
    % Extract measured and predicted outputs
    measured = results.yMeasured(:);

    predicted = [results.predInitial(:), ...
                 results.predOptimized(:)];

    % Verify numerical validity
    assert(all(isfinite(measured)) && ...
        all(isfinite(predicted), 'all'), ...
        'Nonfinite validation data detected.');

    % Calculate prediction errors
    errors = predicted - measured;

    % Calculate performance metrics
    rmse = sqrt(mean(errors.^2, 1));
    mae = mean(abs(errors), 1);
    bias = mean(errors, 1);

    % Calculate normalized RMSE
    reference = sqrt(mean(measured.^2));

    if reference > 0
        nrmse = 100 * rmse / reference;
    else
        nrmse = [NaN, NaN];
    end

    % Define metric names
    unit = string(results.unit);

    names = [ ...
        "RMSE (" + unit + ")";
        "NRMSE (%)";
        "MAE (" + unit + ")";
        "Bias (" + unit + ")"];

    % Combine results
    values = [rmse; nrmse; mae; bias];

    % Construct results table
    metrics = table( ...
        names, values(:, 1), values(:, 2), ...
        'VariableNames', {'Metric', 'Initial', 'Optimized'});
end