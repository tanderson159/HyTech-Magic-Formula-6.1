% === PROJECT SETUP ===

% Determine project root directory
projectDir = fileparts(mfilename('fullpath'));

% Add project source directories to MATLAB path
addpath(genpath(fullfile(projectDir, 'src')));

% Add executable scripts to MATLAB path
addpath(fullfile(projectDir, 'scripts'));

% Add application directory to MATLAB path
addpath(fullfile(projectDir, 'app'));

% Load project paths
paths = getProjectPaths();

% Verify required dependencies
assert(~isempty(which('mfeval')), ...
    'MFeval is missing from the MATLAB path.');

assert(~isempty(which('lsqnonlin')), ...
    'Optimization Toolbox is required.');

% Verify experimental datasets
if ~isfile(paths.latData) || ~isfile(paths.longData)
    warning('Experimental TTC datasets are missing from data/raw/.');
end

% Define output directories
outputDirs = {paths.models, paths.figures, paths.metrics};

% Create missing output directories
for i = 1:numel(outputDirs)
    if ~isfolder(outputDirs{i})
        mkdir(outputDirs{i});
    end
end

% Confirm successful initialization
fprintf('Magic Formula 6.1 project initialized.\n');