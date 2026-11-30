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

% --- Pure Lateral Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
t = LatTireData.ET; % sec
fy = -LatTireData.FY; % N
fz = -LatTireData.FZ; % N (pos axis upward)
sl = zeros(size(fy)); % unitless
sa = -deg2rad(LatTireData.SA); % rad
ia = deg2rad(LatTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = LatTireData.V ./ 3.6; % m/s
p = LatTireData.P .* 1000; % Pa
n = LatTireData.N .* 2 .* pi ./ 60; % rad/s

% Determine the differences in time between each sweep
timeDiffs = diff(t(:));

% Define a threshold for the time in between each sweep
timeThreshold = 20;

% Determine the start and end indexes
gapIdx = find(timeDiffs >= timeThreshold);
startIdx = [1; gapIdx + 1];
endIdx = [gapIdx; numel(t)];

% Use start and end indexes to separate each sweep
lat_tSweeps = cell(numel(startIdx), 1);
lat_fySweeps = cell(numel(startIdx), 1);
lat_fzSweeps = cell(numel(startIdx), 1);
lat_slSweeps = cell(numel(startIdx), 1);
lat_saSweeps = cell(numel(startIdx), 1);
lat_iaSweeps = cell(numel(startIdx), 1);
lat_phitSweeps = cell(numel(startIdx), 1);
lat_vSweeps = cell(numel(startIdx), 1);
lat_pSweeps = cell(numel(startIdx), 1);
lat_nSweeps = cell(numel(startIdx), 1);

for i = 1:numel(startIdx)
    lat_tSweeps{i} = t(startIdx(i):endIdx(i), :);
    lat_fySweeps{i} = fy(startIdx(i):endIdx(i), :);
    lat_fzSweeps{i} = fz(startIdx(i):endIdx(i), :);
    lat_slSweeps{i} = sl(startIdx(i):endIdx(i), :);
    lat_saSweeps{i} = sa(startIdx(i):endIdx(i), :);
    lat_iaSweeps{i} = ia(startIdx(i):endIdx(i), :);
    lat_phitSweeps{i} = phit(startIdx(i):endIdx(i), :);
    lat_vSweeps{i} = v(startIdx(i):endIdx(i), :);
    lat_pSweeps{i} = p(startIdx(i):endIdx(i), :);
    lat_nSweeps{i} = n(startIdx(i):endIdx(i), :);
end

% --- Pure Longitudinal Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
t = LongTireData.ET; % sec
fx = LongTireData.FX; % N
fz = -LongTireData.FZ; % N (pos axis upward)
sl = LongTireData.SL; % unitless
sa = zeros(size(sl)); % rad
ia = deg2rad(LongTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = LongTireData.V ./ 3.6; % m/s
p = LongTireData.P .* 1000; % Pa
n = LongTireData.N .* 2 .* pi ./ 60; % rad/s

% Determine the differences in time between each sweep
timeDiffs = diff(t(:));

% Define a threshold for the time in between each sweep
timeThreshold = 5;

% Determine the start and end indexes
gapIdx = find(timeDiffs >= timeThreshold);
startIdx = [1; gapIdx + 1];
endIdx = [gapIdx; numel(t)];

% Use start and end indexes to separate each sweep
long_tSweeps = cell(numel(startIdx), 1);
long_fxSweeps = cell(numel(startIdx), 1);
long_fzSweeps = cell(numel(startIdx), 1);
long_slSweeps = cell(numel(startIdx), 1);
long_saSweeps = cell(numel(startIdx), 1);
long_iaSweeps = cell(numel(startIdx), 1);
long_phitSweeps = cell(numel(startIdx), 1);
long_vSweeps = cell(numel(startIdx), 1);
long_pSweeps = cell(numel(startIdx), 1);
long_nSweeps = cell(numel(startIdx), 1);

for i = 1:numel(startIdx)
    long_tSweeps{i} = t(startIdx(i):endIdx(i), :);
    long_fxSweeps{i} = fx(startIdx(i):endIdx(i), :);
    long_fzSweeps{i} = fz(startIdx(i):endIdx(i), :);
    long_slSweeps{i} = sl(startIdx(i):endIdx(i), :);
    long_saSweeps{i} = sa(startIdx(i):endIdx(i), :);
    long_iaSweeps{i} = ia(startIdx(i):endIdx(i), :);
    long_phitSweeps{i} = phit(startIdx(i):endIdx(i), :);
    long_vSweeps{i} = v(startIdx(i):endIdx(i), :);
    long_pSweeps{i} = p(startIdx(i):endIdx(i), :);
    long_nSweeps{i} = n(startIdx(i):endIdx(i), :);
end

% --- Combined Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
t = CombTireData.ET; % sec
fx = CombTireData.FX; % N
fy = -CombTireData.FY; % N
fz = -CombTireData.FZ; % N (pos axis upward)
sl = CombTireData.SL; % unitless
sa = -deg2rad(CombTireData.SA); % rad
ia = deg2rad(CombTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = CombTireData.V ./ 3.6; % m/s
p = CombTireData.P .* 1000; % Pa
n = CombTireData.N .* 2 .* pi ./ 60; % rad/s

% Determine the differences in time between each sweep
timeDiffs = diff(t(:));

% Define a threshold for the time in between each sweep
timeThreshold = 5;

% Determine the start and end indexes
gapIdx = find(timeDiffs >= timeThreshold);
startIdx = [1; gapIdx + 1];
endIdx = [gapIdx; numel(t)];

% Use start and end indexes to separate each sweep
comb_tSweeps = cell(numel(startIdx), 1);
comb_fxSweeps = cell(numel(startIdx), 1);
comb_fySweeps = cell(numel(startIdx), 1);
comb_fzSweeps = cell(numel(startIdx), 1);
comb_slSweeps = cell(numel(startIdx), 1);
comb_saSweeps = cell(numel(startIdx), 1);
comb_iaSweeps = cell(numel(startIdx), 1);
comb_phitSweeps = cell(numel(startIdx), 1);
comb_vSweeps = cell(numel(startIdx), 1);
comb_pSweeps = cell(numel(startIdx), 1);
comb_nSweeps = cell(numel(startIdx), 1);

for i = 1:numel(startIdx)
    comb_tSweeps{i} = t(startIdx(i):endIdx(i), :);
    comb_fxSweeps{i} = fx(startIdx(i):endIdx(i), :);
    comb_fySweeps{i} = fy(startIdx(i):endIdx(i), :);
    comb_fzSweeps{i} = fz(startIdx(i):endIdx(i), :);
    comb_slSweeps{i} = sl(startIdx(i):endIdx(i), :);
    comb_saSweeps{i} = sa(startIdx(i):endIdx(i), :);
    comb_iaSweeps{i} = ia(startIdx(i):endIdx(i), :);
    comb_phitSweeps{i} = phit(startIdx(i):endIdx(i), :);
    comb_vSweeps{i} = v(startIdx(i):endIdx(i), :);
    comb_pSweeps{i} = p(startIdx(i):endIdx(i), :);
    comb_nSweeps{i} = n(startIdx(i):endIdx(i), :);
end

% === PLOT RESULTS ===

NUM_POINTS = 300; % Number of points used for each plot
USE_MODE = 211; % Use mode for mfeval

% --- Pure Lateral Slip ---

% Select a sweep to be fitted to
sweepID = 41;

% Create the inputs for MFeval
MFinput = [lat_fzSweeps{sweepID} lat_slSweeps{sweepID} lat_saSweeps{sweepID} lat_iaSweeps{sweepID} ...
            lat_phitSweeps{sweepID} lat_vSweeps{sweepID} lat_pSweeps{sweepID} lat_nSweeps{sweepID}];

% Replicate the operating conditions of the selected sweep
reference = median(MFinput(:, 1:7), 1, 'omitnan');
curveInput = repmat(reference, NUM_POINTS, 1);

% Vary only slip angle
sa = MFinput(:, 3);
curveInput(:, 3) = linspace(min(sa), max(sa), nPoints)';

% Call MFeval with both sets of parameters
oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

% Plot raw data vs. fitted models
figure;
hold on;
plot(lat_saSweeps{sweepID}, lat_fySweeps{sweepID}, 'o');
plot(curveInput(:, 3), oldCurve(:, 2), '-', 'linewidth', 2);
plot(curveInput(:, 3), newCurve(:, 2), '-', 'linewidth', 2);
grid on;
xlabel('Slip Angle (rad)');
ylabel('Lateral Force (N)');
title(sprintf('Pure Lateral Slip (Fz = %.0f N, P = %.1f kPa)', ...
        reference(1), reference(7) / 1000));
legend('Raw Data', 'Old Model', 'New Model');

% --- Pure Longitudinal Slip ---

% Select a sweep to be fitted to
sweepID = 14;

% Create the inputs for MFeval
MFinput = [long_fzSweeps{sweepID} long_slSweeps{sweepID} long_saSweeps{sweepID} long_iaSweeps{sweepID} ...
            long_phitSweeps{sweepID} long_vSweeps{sweepID} long_pSweeps{sweepID} long_nSweeps{sweepID}];

% Replicate the operating condition of the selected sweep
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
plot(long_slSweeps{sweepID}, long_fxSweeps{sweepID}, 'o');
plot(curveInput(:, 2), oldCurve(:, 1), '-', 'linewidth', 2);
plot(curveInput(:, 2), newCurve(:, 1), '-', 'linewidth', 2);
grid on;
xlabel('Slip Ratio');
ylabel('Longitudinal Force (N)');
title(sprintf('Pure Longitudinal Slip (Fz = %.0f N, P = %.1f kPa)', ...
        reference(1), reference(7) / 1000));
legend('Raw Data', 'Old Model', 'New Model');

% --- Combined Slip ---

% Select a sweep to be fitted to
sweepID = 20;

% Create the inputs for MFeval
MFinput = [comb_fzSweeps{sweepID} comb_slSweeps{sweepID} comb_saSweeps{sweepID} comb_iaSweeps{sweepID} ...
            comb_phitSweeps{sweepID} comb_vSweeps{sweepID} comb_pSweeps{sweepID} comb_nSweeps{sweepID}];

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
plot(comb_fxSweeps{sweepID}, comb_fySweeps{sweepID}, 'o');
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