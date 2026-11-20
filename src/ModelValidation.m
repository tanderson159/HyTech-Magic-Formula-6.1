% === DATA LOADING ===

% Data file paths
latDataFile = 'data/B1965run16.mat'; % Data for pure lateral slip
longDataFile = 'data/B1654run36.mat'; % Data for pure longitudinal and combined slip
oldTirFile = 'models/HyTech_Hoosier_LC0_8in_8psi_MF52.tir'; % TIR file from MF52
newTirFile = 'models/HyTech_Hoosier_LC0_8in_8psi_MF61.tir'; % TIR file from MF61

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Load the TIR files from MF52 and MF61 for comparison
oldParameterSet = mfeval.readTIR(oldTirFile);
newParameterSet = mfeval.readTIR(newTirFile);

% % === SWEEP ISOLATION ===

% % --- Pure Lateral Slip ---
% % NOTE: This block might not be necessary

% % Extract parameters from raw tire data
% % Correct some units to conform to ISO-W convention
% t = LatTireData.ET; % sec
% fy = LatTireData.FY; % N
% fz = -LatTireData.FZ; % N (pos axis upward)
% sl = LatTireData.SL; % unitless
% sa = deg2rad(LatTireData.SA); % rad
% ia = deg2rad(LatTireData.IA); % rad
% phit = zeros(size(sa)); % 1/m
% v = LatTireData.V ./ 3.6; % m/s
% p = LatTireData.P .* 1000; % Pa
% n = LatTireData.N .* 2 .* pi ./ 60; % rad/s

% % Determine the differences in time between each sweep
% timeDiffs = diff(t(:));

% % Define a threshold for the time in between each sweep
% timeThreshold = 20;

% % Determine the start and end indexes
% gapIdx = find(timeDiffs >= timeThreshold);
% startIdx = [1; gapIdx + 1];
% endIdx = [gapIdx; height(LatTireData)];

% % Use start and end indexes to separate each sweep
% tSweeps = cell(numel(startIdx), 1);
% fySweeps = cell(numel(startIdx), 1);
% fzSweeps = cell(numel(startIdx), 1);
% slSweeps = cell(numel(startIdx), 1);
% saSweeps = cell(numel(startIdx), 1);
% iaSweeps = cell(numel(startIdx), 1);
% phitSweeps = cell(numel(startIdx), 1);
% vSweeps = cell(numel(startIdx), 1);
% pSweeps = cell(numel(startIdx), 1);
% nSweeps = cell(numel(startIdx), 1);

% for i = 1:numel(startIdx)
%     tSweeps{i} = t(startIdx(i):endIdx(i), :);
%     fySweeps{i} = fy(startIdx(i):endIdx(i), :);
%     fzSweeps{i} = fz(startIdx(i):endIdx(i), :);
%     slSweeps{i} = sl(startIdx(i):endIdx(i), :);
%     saSweeps{i} = sa(startIdx(i):endIdx(i), :);
%     iaSweeps{i} = ia(startIdx(i):endIdx(i), :);
%     phitSweeps{i} = phit(startIdx(i):endIdx(i), :);
%     vSweeps{i} = v(startIdx(i):endIdx(i), :);
%     pSweeps{i} = p(startIdx(i):endIdx(i), :);
%     nSweeps{i} = n(startIdx(i):endIdx(i), :);
% end

% === DATA CLEANING ===

% --- Pure Longitudinal and Combined Slip ---

% Extract slip angle from raw tire data
% Correct units to conform to ISO-W convention
sa = deg2rad(LongTireData.SA); % rad

% Initialize a new structure for combined slip data
CombTireData = LongTireData;

% Define a threshold for the slip angle
saThreshold = -deg2rad(1);

% Isolate ranges of run with ~0 SA for pure longitudinal slip
longIdx = find(sa >= saThreshold);
fieldNames = fieldnames(LongTireData);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    LongTireData.(field) = LongTireData.(field)(longIdx);
end

% Isolate ranges of run with nonzero SA for combined slip
combIdx = find(sa < saThreshold);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    CombTireData.(field) = CombTireData.(field)(combIdx);
end

% === PLOT RESULTS ===

% --- Pure Lateral Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
fy = LatTireData.FY; % N
fz = -LatTireData.FZ; % N (pos axis upward)
sl = LatTireData.SL; % unitless
sa = deg2rad(LatTireData.SA); % rad
ia = deg2rad(LatTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = LatTireData.V ./ 3.6; % m/s
p = LatTireData.P .* 1000; % Pa
n = LatTireData.N .* 2 .* pi ./ 60; % rad/s

% Create the inputs for MFeval
MFinput = [fz sl sa ia phit v p n];

% Call MFeval with both sets of parameters
MFout1 = mfeval(oldParameterSet, MFinput1, 211);
MFout2 = mfeval(newParameterSet, MFinput1, 211);

% Plot raw data vs. fitted models
figure;
hold on;
plot(sa, fy, 'o');
plot(MFout1(:, 8), MFout1(:, 2), '-', 'linewidth', 2);
plot(MFout2(:, 8), MFout2(:, 2), '-', 'linewidth', 2);
grid on;
xlabel('Slip Angle (rad)');
ylabel('Lateral Force (N)');
title('Pure Lateral Slip Fitting');
legend('Raw Data', 'Old Model', 'New Model');

% --- Pure Longitudinal Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
fx = LongTireData.FX; % N
fz = -LongTireData.FZ; % N (pos axis upward)
sl = LongTireData.SL; % unitless
sa = deg2rad(LongTireData.SA); % rad
ia = deg2rad(LongTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = LongTireData.V ./ 3.6; % m/s
p = LongTireData.P .* 1000; % Pa
n = LongTireData.N .* 2 .* pi ./ 60; % rad/s

% Create the inputs for MFeval
MFinput1 = [fz sl sa ia phit v p n];

% Call MFeval with both sets of parameters
MFout1 = mfeval(oldParameterSet, MFinput1, 211);
MFout2 = mfeval(newParameterSet, MFinput1, 211);

% Plot raw data vs. fitted models
figure;
hold on;
plot(sl, fx, 'o');
plot(MFout1(:, 7), MFout1(:, 1), '-', 'linewidth', 2);
plot(MFout2(:, 7), MFout2(:, 1), '-', 'linewidth', 2);
grid on;
xlabel('Slip Ratio');
ylabel('Longitudinal Force (N)');
title('Pure Longitudinal Slip Fitting');
legend('Raw Data', 'Old Model', 'New Model');

% --- Combined Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
fx = CombTireData.FX; % N
fy = CombTireData.FY; % N
fz = -CombTireData.FZ; % N (pos axis upward)
sl = CombTireData.SL; % unitless
sa = deg2rad(CombTireData.SA); % rad
ia = deg2rad(CombTireData.IA); % rad
phit = zeros(size(sa)); % 1/m
v = CombTireData.V ./ 3.6; % m/s
p = CombTireData.P .* 1000; % Pa
n = CombTireData.N .* 2 .* pi ./ 60; % rad/s

% Create the inputs for MFeval
MFinput1 = [fz sl sa ia phit v p n];

% Call MFeval with both sets of parameters
MFout1 = mfeval(oldParameterSet, MFinput1, 211);
MFout2 = mfeval(newParameterSet, MFinput1, 211);

% Plot raw data vs. fitted models
figure;
hold on;
plot(fx, fy, 'o');
plot(MFout1(:, 1), MFout1(:, 2), '-', 'linewidth', 2);
plot(MFout2(:, 1), MFout2(:, 2), '-', 'linewidth', 2);
grid on;
xlabel('Longitudinal Force (N)');
ylabel('Lateral Force (N)');
title('Combined Slip Fitting');
legend('Raw Data', 'Old Model', 'New Model');

% --- Other Useful Graphs ---
% TODO: Add other plots to check fitting quality