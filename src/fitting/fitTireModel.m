function fit = fitTireModel(config, paths, onStage)
    arguments
        config (1,1) struct
        paths (1,1) struct = getProjectPaths()
        onStage (1,1) function_handle = @(~,~) []
    end

    % === PARAMETER INITIALIZATION ===

    initial = initializeParameters(paths, config);

    % === DATA PREPARATION ===

    [latSweeps, longSweeps, combSweeps] = prepareTireData( ...
        load(paths.latData), load(paths.longData));

    lat = buildFitData(latSweeps, 'lat', config);
    long = buildFitData(longSweeps, 'long', config);
    comb = buildFitData(combSweeps, 'comb', config);

    % === PARAMETER OPTIMIZATION ===

    model = initial;
    results = struct();
    stageNumber = 0;

    runStage('fy', 'PURE LATERAL SLIP', ...
        lat.inputs, lat.fy, 2, lat.weights);

    runStage('fx', 'PURE LONGITUDINAL SLIP', ...
        long.inputs, long.fx, 1, long.weights);
    
    runStage('mz', 'ALIGNING MOMENT', ...
        lat.inputs, lat.mz, 6);

    runStage('comb', 'COMBINED SLIP (FX/FY)', ...
        comb.inputs, [comb.fx, comb.fy], [1 2]);

    runStage('combMz', 'COMBINED SLIP (MZ)', ...
        comb.inputs, comb.mz, 6);
    
    % === FITTING OUTPUT ===

    fit.InitialParameterSet = initial;
    fit.OptimParameterSet = model;
    fit.config = config;
    fit.results = results;

    % Store experimental sweeps for validation
    fit.sweeps.lat = latSweeps;
    fit.sweeps.long = longSweeps;
    fit.sweeps.comb = combSweeps;

    function runStage(key, label, inputs, measured, columns, varargin)
       % Optimize stage coefficients
       [model, stage] = fitStage(...
            model, inputs, measured, columns, ...
            config.active.(key), config, varargin{:});
            
        % Store key results
        results.(key) = stage;

        % Update progess
        stageNumber = stageNumber + 1;

        onStage(stage, sprintf('STAGE %d: %s', stageNumber, label));
    end
end