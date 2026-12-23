% === PROJECT CONFIGURATION ===

paths = getProjectPaths();
config = getFitConfig();

% === DATA LOADING ===

LatTireData = load(paths.latData);
LongTireData = load(paths.longData);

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