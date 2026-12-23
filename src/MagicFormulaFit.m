% === DATA LOADING ===

% Define file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');
modelsDir = fullfile(projectDir, 'models');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); % Data for pure lateral slip
longDataFile = fullfile(dataDir, 'B1654run36.mat'); % Data for pure longitudinal and combined slip

tirFile = fullfile(dataDir, 'HyTech_Hoosier_LC0_8in_8psi_MF52.tir'); % TIR file from MF52
templateFile = fullfile(dataDir, 'MF61_template.tir'); % Template TIR file for MF61
outputFile = fullfile(modelsDir, 'HyTech_Hoosier_LC0_8in_8psi_MF61.tir'); % Output TIR file for fitted parameters

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Load a TIR file as a starting point for the fitting
InitialParameterSet = mfeval.readTIR(tirFile);

% === FITTING CONFIGURATION ===

% Load configuration
config = getFitConfig();

active = config.active;
options = config.options;
USE_MODE = config.useMode;

% Set nominal model parameters
InitialParameterSet.NOMPRES = config.nomPres;
InitialParameterSet.INFLPRES = config.nomPres;

% === DATA PROCESSING ===

% Prepare and isolate sweeps
[latSweeps, longSweeps, combSweeps] = prepareTireData(LatTireData, LongTireData);

% Construct MFeval input matrices
latData = buildFitData(latSweeps, 'lat');
longData = buildFitData(longSweeps, 'long');
combData = buildFitData(combSweeps, 'comb');

% === PARAMETER OPTIMIZATION ===

OptimParameterSet = InitialParameterSet;

% Stage 1: Pure lateral slip
[OptimParameterSet, results.fy] = fitStage( ...
    OptimParameterSet, latData.inputs, latData.fy, ...
    2, active.fy, options, USE_MODE);

fitOutput(results.fy, 'STAGE 1: PURE LATERAL SLIP');

% Stage 2: Pure longitudinal slip
[OptimParameterSet, results.fx] = fitStage( ...
    OptimParameterSet, longData.inputs, longData.fx, ...
    1, active.fx, options, USE_MODE);

fitOutput(results.fx, 'STAGE 2: PURE LONGITUDINAL SLIP');

% Stage 3: Pure aligning moment
[OptimParameterSet, results.mz] = fitStage( ...
    OptimParameterSet, latData.inputs, latData.mz, ...
    6, active.mz, options, USE_MODE);

fitOutput(results.mz, 'STAGE 3: ALIGNING MOMENT');

% Stage 4: Combined forces
[OptimParameterSet, results.comb] = fitStage( ...
    OptimParameterSet, combData.inputs, ...
    [combData.fx, combData.fy], ...
    [1 2], active.comb, options, USE_MODE);

fitOutput(results.comb, 'STAGE 4: COMBINED SLIP (FX/FY)');

% Stage 5: Combined aligning moment
[OptimParameterSet, results.combMz] = fitStage( ...
    OptimParameterSet, combData.inputs, combData.mz, ...
    6, active.combMz, options, USE_MODE);

fitOutput(results.combMz, 'STAGE 5: COMBINED SLIP (MZ)');

% === TIR OUTPUT ===

% Verify model folder exists
if ~isfolder(modelsDir)
    mkdir(modelsDir);
end

% Verify optimization termination
exitFlags = [results.fy.exitflag, ...
             results.fx.exitflag, ...
             results.mz.exitflag, ...
             results.comb.exitflag, ...
             results.combMz.exitflag];

if any(exitFlags <= 0)
    warning('One or more fitting stages did not converge. TIR export skipped.');
    return;
end

% Write fitted parameters to a new TIR file
writeFittedTIR(templateFile, outputFile, OptimParameterSet);

% Save fitting configuration and optimization results
resultsFile = fullfile(modelsDir, 'FitResults.mat');

save(resultsFile, 'results', 'config', ...
     'InitialParameterSet', 'OptimParameterSet');