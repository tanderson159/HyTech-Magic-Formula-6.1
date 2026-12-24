% === PROJECT CONFIGURATION ===

paths = getProjectPaths();
config = getFitConfig();

% === PARAMETER OPIMIZATION ===

fit = fitTireModel(config, paths, @fitOutput);

% === SAVE AND EXPORT ===

saveFitResults(fit, paths);

% === WORKSPACE VARIABLES ===

InitialParameterSet = fit.InitialParameterSet;
OptimParameterSet = fit.OptimParameterSet;
results = fit.results;