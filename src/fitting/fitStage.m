function [OptimParameterSet, results] = fitStage(InitialParameterSet, inputs, measured, outputCols, ...
                                                active, config, weights)
    options = config.options;
    USE_MODE = config.useMode;
    bounds = config.bounds;

    % Apply uniform weights if none are provided
    if nargin < 7
        weights = ones(size(inputs, 1), 1);
    end

    % Verify weight dimensions
    assert(isequal(size(weights), [size(inputs, 1), 1]), ...
        'Weights must be an N-by-1 column vector.');

    % Verify numerical validity of weights
    assert(all(isfinite(weights)) && all(weights > 0), ...
        'Weights must be finite and positive.');
    
    % Verify input dimensions
    assert(size(inputs, 1) == size(measured, 1), ...
        'Input and measured data must have equal row counts.');

    assert(size(measured, 2) == numel(outputCols), ...
        'Measured channels must match selected output columns.');

    % Verify active coefficients
    assert(all(isfield(InitialParameterSet, active)), ...
        'One or more active coefficients are missing.');

    assert(numel(unique(active)) == numel(active), ...
        'Duplicate active coefficients detected.');

    % Verify numerical data
    assert(all(isfinite(inputs), 'all') && ...
        all(isfinite(measured), 'all'), ...
        'Nonfinite values detected in fitting data.');

    % Extract initial coefficients
    seed = zeros(1, numel(active));

    for i = 1:numel(active)
        seed(i) = InitialParameterSet.(active{i});
    end

    % Scale optimization variables
    scale = max(abs(seed), 0.1);

    lb = -inf(size(seed));
    ub = inf(size(seed));

    for i = 1:numel(active)
        name = active{i};

        if isfield(bounds, name)
            limits = bounds.(name);

            lb(i) = (limits(1) - seed(i)) / scale(i);
            ub(i) = (limits(2) - seed(i)) / scale(i);
        end
    end

    % Initialize normalized coefficients
    z0 = zeros(size(seed));

    % Convert optimization variables into a parameter structure
    buildModel = @(z) updateParameters(InitialParameterSet, active, seed, scale, z);

    % Evaluate unweighted model residuals
    rawResidual = @(z) modelResidual(buildModel(z), inputs, measured, outputCols, USE_MODE);

    % Calculate square root of sample weights
    sqrtWeights = sqrt(weights);

    % Construct weighted optimization objective
    fun = @(z) sqrtWeights .* rawResidual(z);

    % Evaluate original unweighted residuals
    rBefore = rawResidual(z0);

    % Optimize active coefficients
    [zFit, ~, ~, exitflag, output] = lsqnonlin(fun, z0, lb, ub, options);

    % Update optimized parameter structure
    OptimParameterSet = buildModel(zFit);

    % Evaluate optimized unweighted residuals
    rAfter = rawResidual(zFit);

    % Store optimization diagnostics
    results.exitflag = exitflag;
    results.message = output.message;
    results.firstorderopt = output.firstorderopt;
    results.iterations = output.iterations;
    results.funcCount = output.funcCount;

    % Store fitting performance
    results.rmseBefore = sqrt(mean(rBefore.^2, 1));
    results.rmseAfter = sqrt(mean(rAfter.^2, 1));

    % Store weighted fitting performance
    results.weightedRMSEBefore = sqrt(sum(weights .* rBefore.^2, 1) / sum(weights));
    results.weightedRMSEAfter = sqrt(sum(weights .* rAfter.^2, 1) / sum(weights));

    % Store coefficient information
    results.active = active;
    results.initial = seed;
    results.optimized = seed + scale .* zFit;

    results.scale = scale;
    results.zFit = zFit;
end

function ParameterSet = updateParameters( ...
    ParameterSet, active, seed, scale, z)

    values = seed + scale .* z;

    for i = 1:numel(active)
        ParameterSet.(active{i}) = values(i);
    end
end