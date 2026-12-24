% === PROJECT CONFIGURATION ===

paths = getProjectPaths();
config = getFitConfig();

active = config.active;

% === DATA LOADING ===

LatTireData = load(paths.latData);
LongTireData = load(paths.longData);

InitialParameterSet = initializeParameters(paths, config);

% === DATA PROCESSING ===

% Prepare and isolate sweeps
[latSweeps, longSweeps, combSweeps] = prepareTireData(LatTireData, LongTireData);

% Construct MFeval input matrices
latData = buildFitData(latSweeps, 'lat', config);
longData = buildFitData(longSweeps, 'long', config);
combData = buildFitData(combSweeps, 'comb', config);

% === PARAMETER OPTIMIZATION ===

OptimParameterSet = InitialParameterSet;

% Stage 1: Pure lateral slip
[OptimParameterSet, results.fy] = fitStage( ...
    OptimParameterSet, latData.inputs, latData.fy, ...
    2, active.fy, config, latData.weights);

fitOutput(results.fy, 'STAGE 1: PURE LATERAL SLIP');

% Stage 2: Pure longitudinal slip
[OptimParameterSet, results.fx] = fitStage( ...
    OptimParameterSet, longData.inputs, longData.fx, ...
    1, active.fx, config, longData.weights);

fitOutput(results.fx, 'STAGE 2: PURE LONGITUDINAL SLIP');

% Stage 3: Pure aligning moment
[OptimParameterSet, results.mz] = fitStage( ...
    OptimParameterSet, latData.inputs, latData.mz, ...
    6, active.mz, config);

fitOutput(results.mz, 'STAGE 3: ALIGNING MOMENT');

% Stage 4: Combined forces
[OptimParameterSet, results.comb] = fitStage( ...
    OptimParameterSet, combData.inputs, ...
    [combData.fx, combData.fy], ...
    [1 2], active.comb, config);

fitOutput(results.comb, 'STAGE 4: COMBINED SLIP (FX/FY)');

% Stage 5: Combined aligning moment
[OptimParameterSet, results.combMz] = fitStage( ...
    OptimParameterSet, combData.inputs, combData.mz, ...
    6, active.combMz, config);

fitOutput(results.combMz, 'STAGE 5: COMBINED SLIP (MZ)');

% === TIR OUTPUT ===

% Verify optimization termination
exitFlags = [results.fy.exitflag, ...
             results.fx.exitflag, ...
             results.mz.exitflag, ...
             results.comb.exitflag, ...
             results.combMz.exitflag];

% Save fitting results
save(paths.fitResults, 'results', 'config', ...
    'InitialParameterSet', 'OptimParameterSet');

% Verify optimization termination
if any(exitFlags <= 0)
    warning('One or more fitting stages did not converge. TIR export skipped.');
    return;
end

% Write fitted parameters to a new TIR file
writeFittedTIR(paths.templateTir, paths.optimizedTir, OptimParameterSet);