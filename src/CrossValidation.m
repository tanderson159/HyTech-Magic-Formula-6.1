% === DATA LOADING ===

% Define file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); 
longDataFile = fullfile(dataDir, 'B1654run36.mat');

tirFile = fullfile(dataDir, 'HyTech_Hoosier_LC0_8in_8psi_MF52.tir');

% Load experimental data
LatTireData = load(latDataFile);
LongTireData = load(longDataFile);

% Load initial tire model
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

% === SWEEP CLASSIFICATION ===

numSweeps = numel(latSweeps);

sweepInfo = table('Size', [numSweeps, 5], ...
            'VariableTypes', repmat({'double'}, 1, 5), ...
            'VariableNames', {'sweep', 'fzNom', 'pNom', 'iaNom', 'vNom'});

for i = 1:numSweeps
    % Extract current sweep
    s = latSweeps(i);

    % Determine median operating conditions
    fz = median(s.fz, 'omitnan');
    p = median(s.p, 'omitnan');
    ia = median(s.ia, 'omitnan');
    v = median(s.v, 'omitnan');

    % Determine nominal operating conditions
    fzNom = 50 * round(fz / (50 * 4.44822)); % lbf
    pNom = round(p / 6894.757); % psi
    iaNom = round(rad2deg(ia)); % deg
    vNom = round(v * 2.23694); % mph

    % Update sweep information
    sweepInfo{i, :} = [i, fzNom, pNom, iaNom, vNom];
end

% === CROSS-VALIDATION ===

% Identify unique nominal vertical loads
loadLevels = unique(sweepInfo.fzNom);

% Determine number of folds
numFolds = numel(loadLevels);

% Pre-allocate a results table
cvResults = table('Size', [numFolds, 7], ...
            'VariableTypes', repmat({'double'}, 1, 7), ...
            'VariableNames', {'fold', 'fzNom', 'trainRMSE', 'valRMSE', ...
                            'trainNRMSE', 'valNRMSE', 'exitflag'});

% Store optimized parameters and diagnostics
foldModels = cell(numFolds, 1);
foldDiagnostics = cell(numFolds, 1);

% Store held-out residuals and measurements
foldResiduals = cell(numFolds, 1);
foldMeasured = cell(numFolds, 1);

for i = 1:numFolds
    % Select the held-out load
    valLoad = loadLevels(i);

    % Identify training and validation sweeps
    valIdx = sweepInfo.fzNom == valLoad;
    trainIdx = ~valIdx;

    % Partition the dataset
    trainSweeps = latSweeps(trainIdx);
    valSweeps = latSweeps(valIdx);

    % Construct training and validation datasets
    trainData = buildFitData(trainSweeps, 'lat');
    valData = buildFitData(valSweeps, 'lat');

    % Fit pure lateral slip coefficients using training data
    [FoldParameterSet, foldResults] = fitStage( ...
        InitialParameterSet, trainData.inputs, trainData.fy, ...
        2, active.fy, options, USE_MODE);

    % Evaluate model on held-out measurements
    valResidual = modelResidual(FoldParameterSet, ...
        valData.inputs, valData.fy, 2, USE_MODE);
    
    % Calculate training and validation RMSE
    trainRMSE = foldResults.rmseAfter;
    valRMSE = sqrt(mean(valResidual.^2));

    % Calculate normalized RMSE
    trainNRMSE = 100 * trainRMSE / sqrt(mean(trainData.fy.^2));
    valNRMSE = 100 * valRMSE / sqrt(mean(valData.fy.^2));

    % Store cross-validation results
    cvResults{i, :} = [i, valLoad, trainRMSE, valRMSE, ...
                        trainNRMSE, valNRMSE, foldResults.exitflag];
    
    % Retain the optimized parameters and diagnostics
    foldModels{i} = FoldParameterSet;
    foldDiagnostics{i} = foldResults;

    % Retain validation residuals and measured forces
    foldResiduals{i} = valResidual;
    foldMeasured{i} = valData.fy;
end

disp(cvResults);

% === CROSS-VALIDATION SUMMARY ===

% Combine validation results from all folds
allResiduals = vertcat(foldResiduals{:});
allMeasured = vertcat(foldMeasured{:});

% Calculate performance metrics
cvRMSE = sqrt(mean(allResiduals.^2));
cvNRMSE = 100 * norm(allResiduals) / norm(allMeasured);
meanFoldNRMSE = mean(cvResults.valNRMSE);
maxFoldNRMSE = max(cvResults.valNRMSE);

% Display results
fprintf('=== CROSS-VALIDATION SUMMARY ===\n');
fprintf('Overall RMSE: %.3f N\n', cvRMSE);
fprintf('Overall NRMSE: %.3f%%\n', cvNRMSE);
fprintf('Mean fold NRMSE: %.3f%%\n', meanFoldNRMSE);
fprintf('Maximum fold NRMSE: %.3f%%\n', maxFoldNRMSE);

% === CROSS-VALIDATION RESULTS ===

figure;

bar(cvResults.fzNom, [cvResults.trainNRMSE, cvResults.valNRMSE]);

xlabel('Held-Out Normal Load (lbf)');
ylabel('Normalized RMSE (%)');

title('Pure Lateral Slip Cross-Validation', 'FontWeight', 'Bold');

legend('Training', 'Validation', 'Location', 'best');

grid on;