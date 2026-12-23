function config = getFitConfig()
    % === MODEL SETTINGS ===

    config.nomPres = 55160; % Pa
    config.useMode = 211;

    % === OPTIMIZATION SETTINGS ===

    config.options = optimoptions('lsqnonlin', ...
        'FunctionTolerance', 1e-08, ...
        'MaxIterations', 1000, ...
        'MaxFunctionEvaluations', 10000, ...
        'Display', 'off');

    % === ACTIVE COEFFICIENTS ===

    % Stage 1: Pure lateral slip
    config.active.fy = {'PDY1', 'PDY2', ...
                        'PKY1', 'PKY2', 'PKY3', ...
                        'PHY1', 'PVY1', ...
                        'PPY1', 'PPY3'};

    % Stage 2: Pure longitudinal slip
    config.active.fx = {'PCX1', 'PDX1', 'PDX2', ...
                        'PEX1', 'PKX1', ...
                        'PHX1', 'PVX1', ...
                        'PPX1', 'PPX3'};

    % Stage 3: Pure aligning moment
    config.active.mz = {'QBZ1', 'QBZ2', 'QCZ1', ...
                        'QDZ1', 'QDZ2', ...
                        'QDZ6', 'QDZ8', ...
                        'QHZ1', 'PPZ1'};

    % Stage 4: Combined forces
    config.active.comb = {'RBX1', 'RBX2', ...
                          'RBY1', ...
                          'RHY1', ...
                          'RVY1', 'RVY2', 'RVY3'};

    % Stage 5: Combined aligning moment
    config.active.combMz = {'SSZ1', 'SSZ2', ...
                            'SSZ3', 'SSZ4'};

    % === REGIONAL WEIGHTING ===

    % Enable regional weighting
    config.region.enabled = true;

    % Linear region thresholds
    config.region.saThreshold = deg2rad(1);
    config.region.slThreshold = 0.01;

    % Peak region threshold
    config.region.peakThreshold = 0.95;

    % Slip interval widths for peak detection
    config.region.saBinWidth = deg2rad(0.25);
    config.region.slBinWidth = 0.005;

    % Minimum number of samples per bin
    config.region.minSamples = 3;

    % Moving median window size
    config.region.smoothWindow = 3;

    % Regional weights (linear, transitional, peak, post-peak)
    config.region.weights = [0.30, 0.25, 0.30, 0.15];
end