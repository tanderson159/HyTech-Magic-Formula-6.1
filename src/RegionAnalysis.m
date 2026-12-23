% === DATA LOADING ===

% Define file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); 
longDataFile = fullfile(dataDir, 'B1654run36.mat');

% Load experimental data
LatTireData = load(latDataFile);
LongTireData = load(longDataFile);

% Load configuration
config = getFitConfig();

% Prepare experimental sweeps
[latSweeps, longSweeps, ~] = prepareTireData(LatTireData, LongTireData);

% === REGIONAL CLASSIFICATION ===

% Select representative lateral sweeps
latIdx = [9, 25, 8, 24, 10, 26];

% Select representative longitudinal sweeps
longIdx = [10, 22, 8, 20, 9, 21];

% Visualize classified regions
plotRegions(latSweeps, latIdx, 'lat', config);
plotRegions(longSweeps, longIdx, 'long', config);
plotRegions(longSweeps, [6, 18, 30, 10], 'long', config);