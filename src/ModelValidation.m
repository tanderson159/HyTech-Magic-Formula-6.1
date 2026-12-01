% === DATA LOADING ===

% Data file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');
modelsDir = fullfile(projectDir, 'models');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); % Data for pure lateral slip
longDataFile = fullfile(dataDir, 'B1654run36.mat'); % Data for pure longitudinal and combined slip
oldTirFile = fullfile(dataDir, 'HyTech_Hoosier_LC0_8in_8psi_MF52.tir'); % TIR file from MF52
newTirFile = fullfile(modelsDir, 'HyTech_Hoosier_LC0_8in_8psi_MF61.tir'); % TIR file from MF61

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Load the TIR files from MF52 and MF61 for comparison
oldParameterSet = mfeval.readTIR(oldTirFile);
newParameterSet = mfeval.readTIR(newTirFile);

% === DATA FILTERING ===

% --- Pure Longitudinal and Combined Slip ---

% Extract slip angle from raw tire data
% Correct units to conform to ISO-W convention
sa = -deg2rad(LongTireData.SA); % rad

% Initialize a new structure for combined slip data
CombTireData = LongTireData;

% Define a threshold for the slip angle
saThreshold = deg2rad(1);

% Isolate ranges of run with ~0 SA for pure longitudinal slip
longIdx = find(sa < saThreshold);
fieldNames = fieldnames(LongTireData);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    LongTireData.(field) = LongTireData.(field)(longIdx);
end

% Isolate ranges of run with nonzero SA for combined slip
combIdx = find(sa >= saThreshold);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    CombTireData.(field) = CombTireData.(field)(combIdx);
end

% === SWEEP ISOLATION ===

latSweeps = sweepIsolation(LatTireData, 20, 'lat');
longSweeps = sweepIsolation(LongTireData, 5, 'long');
combSweeps = sweepIsolation(CombTireData, 5, 'comb');

% === PLOT RESULTS ===

NUM_POINTS = 300; % Number of points used for each plot
USE_MODE = 211; % Use mode for mfeval

% --- Pure Lateral Slip ---

% Select sweeps across multiple operating conditions
sweepIDs = [9, 25; 8, 24; 10, 26];

% Determine the number of rows and columns
[rows, cols] = size(sweepIDs);

figure;
t = tiledlayout(3, 2);
title(t, 'Pure Lateral Slip', 'FontWeight', 'Bold');
for r = 1:rows
    for c = 1:cols
        % Select the sweep to be plotted
        sweepID = sweepIDs(r, c);
        s = latSweeps(sweepID);

        % Create the inputs for MFeval
        MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

        % Replicate the operating conditions of the selected sweep
        reference = median(MFinput(:, 1:7), 1, 'omitnan');
        curveInput = repmat(reference, NUM_POINTS, 1);

        % Vary only slip angle
        sa = MFinput(:, 3);
        curveInput(:, 3) = linspace(min(sa), max(sa), NUM_POINTS)';

        % Call MFeval with both sets of parameters
        oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
        newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

        % Plot raw data vs. fitted models
        nexttile;
        hold on;
        plot(s.sa, s.fy, 'o');
        plot(curveInput(:, 3), oldCurve(:, 2), '-', 'linewidth', 2);
        plot(curveInput(:, 3), newCurve(:, 2), '-', 'linewidth', 2);
        grid on;
        xlabel('Slip Angle (rad)');
        ylabel('Lateral Force (N)');
        title(sprintf('Sweep %d: Fz = %.0f N, P = %.1f kPa, IA = %.2f rad', ...
                sweepID, reference(1), reference(7) / 1000, reference(4)));
        legend('Raw Data', 'Old Model', 'New Model');
    end
end

% --- Pure Longitudinal Slip ---

% Select sweeps across multiple operating conditions
sweepIDs = [10, 22; 8, 20; 9, 21];

% Determine the number of rows and columns
[rows, cols] = size(sweepIDs);

figure;
t = tiledlayout(3, 2);
title(t, 'Pure Longitudinal Slip', 'FontWeight', 'Bold');
for r = 1:rows
    for c = 1:cols
        % Select the sweep to be plotted
        sweepID = sweepIDs(r, c);
        s = longSweeps(sweepID);

        % Create the inputs for MFeval
        MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

        % Replicate the operating conditions of the selected sweep
        reference = median(MFinput(:, 1:7), 1, 'omitnan');
        curveInput = repmat(reference, NUM_POINTS, 1);

        % Vary only slip ratio
        sl = MFinput(:, 2);
        curveInput(:, 2) = linspace(min(sl), max(sl), NUM_POINTS)';

        % Call MFeval with both sets of parameters
        oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
        newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

        % Plot raw data vs. fitted models
        nexttile;
        hold on;
        plot(s.sl, s.fx, 'o');
        plot(curveInput(:, 2), oldCurve(:, 1), '-', 'linewidth', 2);
        plot(curveInput(:, 2), newCurve(:, 1), '-', 'linewidth', 2);
        grid on;
        xlabel('Slip Ratio');
        ylabel('Longitudinal Force (N)');
        title(sprintf('Sweep %d: Fz = %.0f N, P = %.1f kPa, IA = %.2f rad', ...
                sweepID, reference(1), reference(7) / 1000, reference(4)));
        legend('Raw Data', 'Old Model', 'New Model');
    end
end

% --- Combined Slip ---

% Select a sweep to be fitted to
s = combSweeps(20);

% Create the inputs for MFeval
MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

% Replicate the operating conditions of the selected sweep
reference = median(MFinput(:, 1:7), 1, 'omitnan');
curveInput = repmat(reference, NUM_POINTS, 1);

% Vary only slip ratio
sl = MFinput(:, 2);
curveInput(:, 2) = linspace(min(sl), max(sl), NUM_POINTS)';

% Call MFeval with both sets of parameters
oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

% Plot raw data vs. fitted models
figure;
hold on;
plot(s.fx, s.fy, 'o');
plot(oldCurve(:, 1), oldCurve(:, 2), '-', 'linewidth', 2);
plot(newCurve(:, 1), newCurve(:, 2), '-', 'linewidth', 2);
grid on;
xlabel('Longitudinal Force (N)');
ylabel('Lateral Force (N)');
title(sprintf('Combined Slip (Fz = %.0f N, P = %.1f kPa)', ...
        reference(1), reference(7) / 1000));
legend('Raw Data', 'Old Model', 'New Model');

% --- Other Useful Graphs ---
% TODO: Add other plots to check fitting quality

% === HELPER FUNCTIONS ===

function sweeps = sweepIsolation(TireData, timeThreshold, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long', 'comb'});

    % Extract parameters from raw tire data
    % Correct some units to conform to ISO-W convention
    t = TireData.ET; % sec
    fx = TireData.FX; % N
    fy = -TireData.FY; % N
    fz = -TireData.FZ; % N (pos axis upward)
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
    samples = table(t(:), fx(:), fy(:), fz(:), sl(:), sa(:), ia(:), phit(:), v(:), p(:), n(:), ...
            'VariableNames', {'t', 'fx', 'fy', 'fz', 'sl', 'sa', 'ia', 'phit', 'v', 'p', 'n'});

    % Each struct element contains the channels for one sweep
    sweeps = struct('t', {}, 'fx', {}, 'fy', {}, 'fz', {}, 'sl', {}, ...
                    'sa', {}, 'ia', {}, 'phit', {}, 'v', {}, 'p', {}, 'n', {});

    for i = 1:numel(startIdx)
        rows = startIdx(i):endIdx(i);
        sweeps(i) = table2struct(samples(rows, :), 'ToScalar', true);
    end
end