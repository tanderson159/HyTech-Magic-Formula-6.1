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

% Set nominal model parameters
InitialParameterSet.NOMPRES = config.nomPres;
InitialParameterSet.INFLPRES = config.nomPres;

% === DATA PROCESSING ===

[latSweeps, longSweeps, ~] = prepareTireData(LatTireData, LongTireData);

% === LOAD CROSS-VALIDATION ===

latLoadCV = crossValidate(latSweeps, InitialParameterSet, config, 'lat', 'fzNom');
longLoadCV = crossValidate(longSweeps, InitialParameterSet, config, 'long', 'fzNom');

% === CAMBER CROSS-VALIDATION ===

latCamberCV = crossValidate(latSweeps, InitialParameterSet, config, 'lat', 'iaNom');
longCamberCV = crossValidate(longSweeps, InitialParameterSet, config, 'long', 'iaNom');

% === VELOCITY CROSS-VALIDATION ===

% Classify operating conditions
latInfo = classifySweeps(latSweeps);
longInfo = classifySweeps(longSweeps);

% Select common pressure and camber conditions
latIdx = latInfo.pNom == 12 & latInfo.iaNom == 0;
longIdx = longInfo.pNom == 12 & longInfo.iaNom == 0;

% Extract sweeps for controlled velocity validation
latVelocitySweeps = latSweeps(latIdx);
longVelocitySweeps = longSweeps(longIdx);

% Create a new configuration
velocityConfig = config;

% Remove coefficients requiring pressure or camber variation
velocityConfig.active.fy = setdiff(config.active.fy, ...
    {'PKY3', 'PPY1', 'PPY3'}, 'stable');

velocityConfig.active.fx = setdiff(config.active.fx, ...
    {'PPX1', 'PPX3', 'PCX1'}, 'stable');

latVelocityCV = crossValidate(latVelocitySweeps, InitialParameterSet, ...
                            velocityConfig, 'lat', 'vNom');
longVelocityCV = crossValidate(longVelocitySweeps, InitialParameterSet, ...
                            velocityConfig, 'long', 'vNom');

% === DISPLAY RESULTS ===

displayCVResults(latLoadCV);
displayCVResults(latCamberCV);
displayCVResults(latVelocityCV);

displayCVResults(longLoadCV);
displayCVResults(longCamberCV);
displayCVResults(longVelocityCV);

% === PLOT RESULTS ===

plotCrossValidation(latLoadCV);
plotCrossValidation(latCamberCV);
plotCrossValidation(latVelocityCV);

plotCrossValidation(longLoadCV);
plotCrossValidation(longCamberCV);
plotCrossValidation(longVelocityCV);

% === HELPER FUNCTIONS ===

function sweepInfo = classifySweeps(sweeps)
    numSweeps = numel(sweeps);

    sweepInfo = table('Size', [numSweeps, 5], ...
                'VariableTypes', repmat({'double'}, 1, 5), ...
                'VariableNames', {'sweep', 'fzNom', 'pNom', 'iaNom', 'vNom'});

    for i = 1:numSweeps
        % Extract current sweep
        s = sweeps(i);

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
end

function results = crossValidate(sweeps, InitialParameterSet, config, flag, groupVar)
    % Verify valid function arguments
    mustBeMember(flag, {'lat', 'long'});
    mustBeMember(groupVar, {'fzNom', 'iaNom', 'vNom'});

    % Extract fitting configuration
    options = config.options;
    USE_MODE = config.useMode;

    % Determine fitting stage
    if strcmp(flag, 'lat')
        active = config.active.fy;
        channel = 'fy';
        outputCol = 2;
    elseif strcmp(flag, 'long')
        active = config.active.fx;
        channel = 'fx';
        outputCol = 1;
    end

    % Classify sweeps by nominal operating conditions
    sweepInfo = classifySweeps(sweeps);

    % Identify unique values of the selected operating condition
    levels = unique(sweepInfo.(groupVar));

    % Determine number of folds
    numFolds = numel(levels);

    % Pre-allocate a results table
    cvResults = table('Size', [numFolds, 7], ...
                'VariableTypes', repmat({'double'}, 1, 7), ...
                'VariableNames', {'fold', groupVar, 'trainRMSE', 'valRMSE', ...
                                'trainNRMSE', 'valNRMSE', 'exitflag'});

    % Store optimized parameters and diagnostics
    foldModels = cell(numFolds, 1);
    foldDiagnostics = cell(numFolds, 1);

    % Store held-out residuals and measurements
    foldResiduals = cell(numFolds, 1);
    foldMeasured = cell(numFolds, 1);

    % Disable regional weighting for validation data
    validationConfig = config;
    validationConfig.region.enabled = false;

    for i = 1:numFolds
        % Select the held-out operating condition
        valLevel = levels(i);

        % Identify training and validation sweeps
        valIdx = sweepInfo.(groupVar) == valLevel;
        trainIdx = ~valIdx;

        % Partition the dataset
        trainSweeps = sweeps(trainIdx);
        valSweeps = sweeps(valIdx);

        % Construct training and validation datasets
        trainData = buildFitData(trainSweeps, flag, config);
        valData = buildFitData(valSweeps, flag, validationConfig);

        % Extract measured forces
        trainMeasured = trainData.(channel);
        valMeasured = valData.(channel);

        % Fit coefficients using training data
        [FoldParameterSet, foldResults] = fitStage( ...
            InitialParameterSet, trainData.inputs, trainMeasured, ...
            outputCol, active, options, USE_MODE, trainData.weights);

        % Check optimization termination
        if foldResults.exitflag <= 0
            warning('Optimization did not converge for %s = %g.', ...
                    groupVar, valLevel);
        end

        % Evaluate model on held-out measurements
        valResidual = modelResidual(FoldParameterSet, ...
            valData.inputs, valMeasured, outputCol, USE_MODE);
        
        % Calculate training and validation RMSE
        trainRMSE = foldResults.rmseAfter;
        valRMSE = sqrt(mean(valResidual.^2));

        % Calculate normalized RMSE
        trainNRMSE = 100 * trainRMSE / sqrt(mean(trainMeasured.^2));
        valNRMSE = 100 * valRMSE / sqrt(mean(valMeasured.^2));

        % Store performance metrics
        cvResults{i, :} = [i, valLevel, trainRMSE, valRMSE, ...
                            trainNRMSE, valNRMSE, foldResults.exitflag];
        
        % Retain the optimized parameters and diagnostics
        foldModels{i} = FoldParameterSet;
        foldDiagnostics{i} = foldResults;

        % Retain validation residuals and measurements
        foldResiduals{i} = valResidual;
        foldMeasured{i} = valMeasured;
    end

    % Combine held-out residuals and measurements
    allResiduals = vertcat(foldResiduals{:});
    allMeasured = vertcat(foldMeasured{:});

    % Calculate overall performance
    results.rmse = sqrt(mean(allResiduals.^2));
    results.nrmse = 100 * norm(allResiduals) / norm(allMeasured);
    results.meanFoldNRMSE = mean(cvResults.valNRMSE);
    results.maxFoldNRMSE = max(cvResults.valNRMSE);
    results.converged = all(cvResults.exitflag > 0);

    % Experiment information
    results.flag = flag;
    results.groupVar = groupVar;
    results.active = active;
    results.sweepInfo = sweepInfo;

    % Performance table
    results.cvResults = cvResults;

    % Optimization information
    results.foldModels = foldModels;
    results.foldDiagnostics = foldDiagnostics;

    % Experimental measurements and residuals
    results.foldResiduals = foldResiduals;
    results.foldMeasured = foldMeasured;
end

function displayCVResults(results)

    if strcmp(results.flag, 'lat')
        channel = 'PURE LATERAL SLIP';
    else
        channel = 'PURE LONGITUDINAL SLIP';
    end

    fprintf('=== %s | %s ===\n', channel, results.groupVar);

    disp(results.cvResults);

    fprintf('Overall RMSE: %.3f N\n', results.rmse);
    fprintf('Overall NRMSE: %.3f%%\n', results.nrmse);
    fprintf('Mean Fold NRMSE: %.3f%%\n', results.meanFoldNRMSE);
    fprintf('Maximum Fold NRMSE: %.3f%%\n', results.maxFoldNRMSE);

    if ~results.converged
        warning('One or more optimization folds did not converge.');
    end

    fprintf('\n');
end

function plotCrossValidation(results)
    % Extract validation results
    cvResults = results.cvResults;
    groupVar = results.groupVar;
    flag = results.flag;

    % Determine plot title
    if strcmp(flag, 'lat')
        plotTitle = 'Pure Lateral Slip';
    elseif strcmp(flag, 'long')
        plotTitle = 'Pure Longitudinal Slip';
    end

    % Determine horizontal axis label
    switch groupVar
        case 'fzNom'
            xLabel = 'Held-Out Normal Load (lbf)';
        case 'iaNom'
            xLabel = 'Held-Out Camber Angle (deg)';
        case 'vNom'
            xLabel = 'Held-Out Velocity (mph)';
    end

    % Create bar chart
    figure;

    bar(cvResults.(groupVar), [cvResults.trainNRMSE, cvResults.valNRMSE]);

    xlabel(xLabel);
    ylabel('Normalized RMSE (%)');

    xticks(cvResults.(groupVar));

    title([plotTitle, ' Cross-Validation'], 'FontWeight', 'Bold');

    subtitle(sprintf('Overall NRMSE = %.2f%%', results.nrmse));

    legend('Training', 'Validation');

    grid on;
end