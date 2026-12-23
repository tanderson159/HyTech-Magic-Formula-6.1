function regions = classifyRegions(sweep, flag, config)
    % Verify slip type
    mustBeMember(flag, {'lat', 'long'});

    % Extract relevant channels
    if strcmp(flag, 'lat')
        slip = sweep.sa;
        force = sweep.fy;
        linearThreshold = config.region.saThreshold;
        binWidth = config.region.saBinWidth;
    else
        slip = sweep.sl;
        force = sweep.fx;
        linearThreshold = config.region.slThreshold;
        binWidth = config.region.slBinWidth;
    end

    % Extract peak threshold
    peakThreshold = config.region.peakThreshold;

    % Initialize region assignments
    regions = zeros(size(slip));

    % Identify linear region
    linearIdx = abs(slip) <= linearThreshold;

    % Assign linear region
    regions(linearIdx) = 1;

    % Process each slip direction independently
    for direction = [-1, 1]
        % Identify samples outside the linear region
        idx = find(direction .* slip > linearThreshold);

        % Skip empty slip directions
        if isempty(idx)
            continue;
        end

        % Extract slip and force magnitudes
        slipMag = abs(slip(idx));
        forceMag = abs(force(idx));

        % Assign samples to discrete slip bins
        binID = floor(slipMag ./ binWidth);

        % Identify unique slip bins
        [uniqueBins, ~, groupIdx] = unique(binID);

        % Calculate median force within each bin
        medianForce = accumarray(groupIdx, forceMag, [], @median);

        % Calculate number of samples within each bin
        sampleCount = accumarray(groupIdx, 1);

        % Identify sufficiently populated bins
        validBins = sampleCount >= config.region.minSamples;

        % Retain valid bins for peak detection
        uniqueBins = uniqueBins(validBins);
        medianForce = medianForce(validBins);

        % Verify sufficient data for peak detection
        assert(numel(uniqueBins) >= 5, ...
            'Insufficient populated bins for peak detection.');
        
        % Smooth representative force curve
        smoothForce = movmedian(medianForce, config.region.smoothWindow);

        % Identify maximum representative force
        [peakForce, peakIdx] = max(smoothForce);

        % Determine minimum force for peak classification
        peakLimit = peakThreshold * peakForce;

        % Search backwards from the peak
        startIdx = peakIdx;

        while startIdx > 1 && smoothForce(startIdx - 1) >= peakLimit
            startIdx = startIdx - 1;
        end

        % Identify the last bin above the peak threshold
        endIdx = find(smoothForce >= peakLimit, 1, 'last');

        % Require a sustained reduction in force
        if numel(smoothForce) - endIdx < 2
            endIdx = numel(smoothForce);
        end

        % Determine slip magnitude at peak region onset
        peakStart = uniqueBins(startIdx) * binWidth;

        % Determine slip magnitude at post-peak onset
        if endIdx < numel(uniqueBins)
            postPeakStart = uniqueBins(endIdx + 1) * binWidth;
        else
            postPeakStart = Inf;
        end

        % Identify transitional samples
        transitionIdx = slipMag < peakStart;

        % Identify peak samples
        peakRegionIdx = slipMag >= peakStart & slipMag < postPeakStart;

        % Identify post-peak samples
        postPeakIdx = slipMag >= postPeakStart;

        % Assign regions to original experimental samples
        regions(idx(transitionIdx)) = 2;
        regions(idx(peakRegionIdx)) = 3;
        regions(idx(postPeakIdx)) = 4;
    end

    % Verify that all samples have been classified
    assert(all(regions >= 1 & regions <= 4), ...
        'One or more experimental samples remain unclassified.');
end