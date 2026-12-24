function data = buildFitData(sweeps, flag, config)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long', 'comb'});

    % Concatenate input channels
    fz = vertcat(sweeps.fz);
    sl = vertcat(sweeps.sl);
    sa = vertcat(sweeps.sa);
    ia = vertcat(sweeps.ia);
    phit = vertcat(sweeps.phit);
    v = vertcat(sweeps.v);
    p = vertcat(sweeps.p);

    % Create MFeval input matrix
    data.inputs = [fz sl sa ia phit v p];

    % Include measured wheel speed where applicable
    if ~strcmp(flag, 'lat')
        data.inputs(:, 8) = vertcat(sweeps.n);
    end

    % Concatenate measured outputs
    data.fx = vertcat(sweeps.fx);
    data.fy = vertcat(sweeps.fy);
    data.mz = vertcat(sweeps.mz);

    % Determine whether regional weighting is applicable
    if config.region.enabled && ~strcmp(flag, 'comb')
        % Pre-allocate storage for individual sweep weights
        sweepWeights = cell(numel(sweeps), 1);

        for i = 1:numel(sweeps)
            % Classify experimental samples
            regions = classifyRegions(sweeps(i), flag, config);

            % Calculate individual sample weights
            sweepWeights{i} = calculateWeights(regions, config);
        end

        % Concatenate sample weights
        data.weights = vertcat(sweepWeights{:});
    else
        data.weights = ones(size(data.inputs, 1), 1);
    end

    % Verify weight dimensions
    assert(isequal(size(data.weights), [size(data.inputs, 1), 1]), ...
        'Sample weights must match the number of input rows.');

    % Verify weight normalization
    assert(abs(mean(data.weights) - 1) < 1e-10, ...
        'Mean sample weight must equal one.');
end