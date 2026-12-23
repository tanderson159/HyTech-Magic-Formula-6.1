function weights = calculateWeights(regions, config)
    % Extract target regional weights
    targetWeights = config.region.weights(:);

    % Determine number of regions and samples
    numRegions = numel(targetWeights);
    numSamples = numel(regions);

    % Initialize sample weights
    weights = zeros(size(regions));

    % Return uniform weights if regional weighting is disabled
    if ~config.region.enabled
        weights = ones(size(regions));
        return;
    end

    % Count samples belonging to each region
    sampleCount = accumarray(regions(:), 1, [numRegions, 1]);

    % Identify populated regions
    populated = sampleCount > 0;

    % Remove weights assigned to empty regions
    targetWeights(~populated) = 0;

    % Normalize remaining regional weights
    targetWeights = targetWeights / sum(targetWeights);

    % Calculate sample weights for each region
    for r = 1:numRegions
        % Skip empty regions
        if ~populated(r)
            continue;
        end

        % Identify samples in the current region
        idx = regions == r;

        % Distribute regional weight across samples
        weights(idx) = numSamples * targetWeights(r) / sampleCount(r);
    end

    % Verify that all weights are valid
    assert(all(isfinite(weights)) && all(weights > 0), ...
        'Invalid sample weights detected.');

    % Verify normalization
    assert(abs(mean(weights) - 1) < 1e-10, ...
        'Mean sample weight must equal one.');
end