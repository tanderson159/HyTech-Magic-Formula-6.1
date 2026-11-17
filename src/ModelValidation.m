% === DATA LOADING ===

% Data file paths
latDataFile = 'data/B1965run16.mat'; % Data for pure lateral slip
longDataFile = 'data/B1654run36.mat'; % Data for pure longitudinal slip
tirFile = 'models/HyTech_Hoosier_LC0_8in_8psi_MF61.tir'; % TIR file from MF61

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Load a TIR file as a basis for the model validation
ParameterSet = mfeval.readTIR(tirFile);

% === SWEEP ISOLATION ===

% --- Pure Lateral Slip ---

% Extract parameters from raw tire data
% Correct some units to conform to ISO-W convention
t = LatTireData.ET; % sec
fy = LatTireData.FY; % N
fz = -LatTireData.FZ; % N (pos axis upward)
sl = LatTireData.SL; % unitless
sa = deg2rad(LatTireData.SA); % rad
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
gapIdx = find(timeDiffs > timeThreshold);
startIdx = [1; gapIdx + 1];
endIdx = [gapIdx; height(LatTireData)];

% Use start and end indexes to separate each sweep
tSweeps = cell(numel(startIdx), 1);
fySweeps = cell(numel(startIdx), 1);
fzSweeps = cell(numel(startIdx), 1);
slSweeps = cell(numel(startIdx), 1);
saSweeps = cell(numel(startIdx), 1);
iaSweeps = cell(numel(startIdx), 1);
phitSweeps = cell(numel(startIdx), 1);
vSweeps = cell(numel(startIdx), 1);
pSweeps = cell(numel(startIdx), 1);
nSweeps = cell(numel(startIdx), 1);

for i = 1:numel(startIdx)
    tSweeps{i} = t(startIdx(i):endIdx(i), :);
    fySweeps{i} = fy(startIdx(i):endIdx(i), :);
    fzSweeps{i} = fz(startIdx(i):endIdx(i), :);
    slSweeps{i} = sl(startIdx(i):endIdx(i), :);
    saSweeps{i} = sa(startIdx(i):endIdx(i), :);
    iaSweeps{i} = ia(startIdx(i):endIdx(i), :);
    phitSweeps{i} = phit(startIdx(i):endIdx(i), :);
    vSweeps{i} = v(startIdx(i):endIdx(i), :);
    pSweeps{i} = p(startIdx(i):endIdx(i), :);
    nSweeps{i} = n(startIdx(i):endIdx(i), :);
end

% --- Pure Longitudinal Slip ---
% TODO: Fix sweep isolation logic for pure longitudinal slip

% % Extract parameters from raw tire data
% % Correct some units to conform to ISO-W convention
% t = LongTireData.ET; % sec
% fy = LongTireData.FY; % N
% fz = -LongTireData.FZ; % N (pos axis upward)
% sl = LongTireData.SL; % unitless
% sa = deg2rad(LongTireData.SA); % rad
% ia = deg2rad(LongTireData.IA); % rad
% phit = zeros(size(sa)); % 1/m
% v = LongTireData.V ./ 3.6; % m/s
% p = LongTireData.P .* 1000; % Pa
% n = LongTireData.N .* 2 .* pi ./ 60; % rad/s

% % Determine the differences in time between each sweep
% timeDiffs = diff(t(:));

% % Define a threshold for the time in between each sweep
% timeThreshold = 20;

% % Determine the start and end indexes
% gapIdx = find(timeDiffs > timeThreshold);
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

% === PLOT RESULTS ===

% --- Pure Lateral Slip ---

% Select a sweep to check the fitting quality
sweepID = 41;

% Create the inputs for MFeval
MFinput = [fzSweeps{sweepID} slSweeps{sweepID} saSweeps{sweepID} iaSweeps{sweepID} ...
            phitSweeps{sweepID} vSweeps{sweepID} pSweeps{sweepID} nSweeps{sweepID}];

% Call MFeval with MF61 parameters
MFout = mfeval(ParameterSet, MFinput, 211);

% Plot raw data vs. fitted model
figure;
hold on;
plot(saSweeps{sweepID}, fySweeps{sweepID},'o');
plot(MFout(:, 8), MFout(:, 2), '-', 'linewidth', 2);
grid on;
xlabel('Slip Angle (rad)');
ylabel('Lateral Force (N)');
title('Pure Lateral Slip Fitting');
legend('Raw Data', 'Fitted Model');

% --- Pure Longitudinal Slip ---
% TODO: Create longitudinal force vs. slip ratio plot

% --- Other Useful Graphs ---
% TODO: Add other plots to check fitting quality