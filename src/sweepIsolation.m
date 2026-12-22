function sweeps = sweepIsolation(TireData, timeThreshold, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long', 'comb'});

    % Extract parameters from raw tire data
    % Correct some units to conform to ISO-W convention
    t = TireData.ET; % sec
    fx = TireData.FX; % N
    fy = -TireData.FY; % N
    fz = -TireData.FZ; % N (pos axis upward)
    mz = -TireData.MZ; % N-m
    sl = TireData.SL; % unitless
    sa = -deg2rad(TireData.SA); % rad
    ia = deg2rad(TireData.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = TireData.V ./ 3.6; % m/s
    p = TireData.P .* 1000; % Pa
    n = TireData.N .* 2 .* pi ./ 60; % rad/s

    % Change some values based on the flag
    if strcmp(flag, 'lat')
        sl = zeros(size(t));
    elseif strcmp(flag, 'long')
        sa = zeros(size(t));
    end

    % Determine the differences in time between each sweep
    timeDiffs = diff(t(:));

    % Determine the start and end indexes
    gapIdx = find(timeDiffs >= timeThreshold);
    startIdx = [1; gapIdx + 1];
    endIdx = [gapIdx; numel(t)];

    % Store each channel as a column with one row per sample
    samples = table(t(:), fx(:), fy(:), fz(:), mz(:), ...
                    sl(:), sa(:), ia(:), phit(:), v(:), p(:), n(:), ...
                    'VariableNames', {'t', 'fx', 'fy', 'fz', 'mz', ...
                                    'sl', 'sa', 'ia', 'phit', ...
                                    'v', 'p', 'n'});

    % Each struct element contains the channels for one sweep
    sweeps = struct('t', {}, 'fx', {}, 'fy', {}, 'fz', {}, 'mz', {}, ... 
                    'sl', {}, 'sa', {}, 'ia', {}, 'phit', {}, ...
                    'v', {}, 'p', {}, 'n', {});

    for i = 1:numel(startIdx)
        rows = startIdx(i):endIdx(i);
        sweeps(i) = table2struct(samples(rows, :), 'ToScalar', true);
    end
end