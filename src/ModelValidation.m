% === DATA LOADING ===

% Define file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');
modelsDir = fullfile(projectDir, 'models');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); % Data for pure lateral slip
longDataFile = fullfile(dataDir, 'B1654run36.mat'); % Data for pure longitudinal and combined slip

oldTirFile = fullfile(dataDir, 'HyTech_Hoosier_LC0_8in_8psi_MF52.tir'); % TIR file from MF52
newTirFile = fullfile(modelsDir, 'HyTech_Hoosier_LC0_8in_8psi_MF61.tir'); % TIR file from MF61

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Load the TIR files from MF52 and MF61 for comparison
oldParameterSet = mfeval.readTIR(oldTirFile);
newParameterSet = mfeval.readTIR(newTirFile);

% === DATA PROCESSING ===

% Prepare and isolate sweeps
[latSweeps, longSweeps, combSweeps] = prepareTireData(LatTireData, LongTireData);

% === PLOT RESULTS ===

config = getFitConfig();

NUM_POINTS = 300; % Number of points used for each plot
USE_MODE = config.useMode; % Use mode for mfeval

% --- Pure Lateral Slip ---

sweepIDs = [9, 25; 8, 24; 10, 26];
plotSweeps(sweepIDs, latSweeps, oldParameterSet, newParameterSet, NUM_POINTS, USE_MODE, 'lat');

% --- Pure Longitudinal Slip ---

sweepIDs = [10, 22; 8, 20; 9, 21];
plotSweeps(sweepIDs, longSweeps, oldParameterSet, newParameterSet, NUM_POINTS, USE_MODE, 'long');

% --- Combined Slip ---

sweepIDs = [6, 30; 6, 30];
plotSweeps(sweepIDs, combSweeps, oldParameterSet, newParameterSet, NUM_POINTS, USE_MODE, 'comb');

% === STIFFNESS TESTS ===

% --- Pure Lateral Slip ---
latResults = compareStiffness(latSweeps, oldParameterSet, newParameterSet, USE_MODE, 'lat');
disp(groupsummary(latResults, {'pNom', 'iaNom', 'vNom'}, 'mean', ...
                {'pctErrorOld', 'pctErrorNew', 'biasOld', 'biasNew'}));

% --- Pure Longitudinal Slip ---
longResults = compareStiffness(longSweeps, oldParameterSet, newParameterSet, USE_MODE, 'long');
disp(groupsummary(longResults, {'pNom', 'iaNom', 'vNom'}, 'mean', ...
                {'pctErrorOld', 'pctErrorNew', 'biasOld', 'biasNew'}));

% === HELPER FUNCTIONS ===

function plotSweeps(sweepIDs, sweeps, oldParameterSet, newParameterSet, NUM_POINTS, USE_MODE, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long', 'comb'});
    
    % Determine the number of rows and columns
    [rows, cols] = size(sweepIDs);

    figure;
    t = tiledlayout(rows, cols, ...
                    'TileSpacing', 'compact', ...
                    'Padding', 'compact');

    if strcmp(flag, 'lat')
        title(t, 'Pure Lateral Slip', 'FontWeight', 'Bold');
        xlabel(t, 'Slip Angle (deg)');
        ylabel(t, 'Lateral Force (N)');
    elseif strcmp(flag, 'long')
        title(t, 'Pure Longitudinal Slip', 'FontWeight', 'Bold');
        xlabel(t, 'Slip Ratio');
        ylabel(t, 'Longitudinal Force (N)');
    elseif strcmp(flag, 'comb')
        title(t, 'Combined Slip', 'FontWeight', 'Bold');
        xlabel(t, 'Slip Ratio');
    end

    for r = 1:rows
        for c = 1:cols
            % Select the sweep to be plotted
            sweepID = sweepIDs(r, c);
            s = sweeps(sweepID);

            % Create the inputs for MFeval
            MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

            % Replicate the operating conditions of the selected sweep
            reference = median(MFinput(:, 1:7), 1, 'omitnan');
            curveInput = repmat(reference, NUM_POINTS, 1);

            if strcmp(flag, 'lat')
                slip = s.sa;
                force = s.fy;
                slipCol = 3;
                forceCol = 2;
            elseif strcmp(flag, 'long')
                slip = s.sl;
                force = s.fx;
                slipCol = 2;
                forceCol = 1;
            elseif strcmp(flag, 'comb')
                slip = s.sl;
                slipCol = 2;

                if mod(r, 2) == 1
                    force = s.fx;
                    forceCol = 1;
                else
                    force = s.fy;
                    forceCol = 2;
                end
            end

            curveInput(:, slipCol) = linspace(min(slip), max(slip), NUM_POINTS)';

            % Call MFeval with both sets of parameters
            oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
            newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

            % Plot raw data vs. fitted models
            ax = nexttile;
            hold on;

            slipFit = curveInput(:, slipCol);
            forceFitOld = oldCurve(:, forceCol);
            forceFitNew = newCurve(:, forceCol);

            % Convert slip angle to degrees for plotting
            if strcmp(flag, 'lat')
                slip = rad2deg(slip);
                slipFit = rad2deg(slipFit);
            end

            plot(slip, force, 'o');
            plot(slipFit, forceFitOld, '--', 'LineWidth', 2);
            plot(slipFit, forceFitNew, '-', 'LineWidth', 2);

            % Assign a separate y-axis label to each combined slip row
            if strcmp(flag, 'comb') && c == 1
                if mod(r, 2) == 1
                    ylabel(ax, 'Longitudinal Force (N)');
                else
                    ylabel(ax, 'Lateral Force (N)');
                end
            end

            grid on;

            fz = reference(1);
            p = reference(7) / 6894.757;
            ia = rad2deg(reference(4));
            sa = rad2deg(reference(3));

            if strcmp(flag, 'comb')
                title(sprintf('Sweep %d | Fz = %.0f N | P = %.0f psi | IA = %.0f° | SA = %.0f°', ...
                            sweepID, fz, p, ia, sa));
            else
                title(sprintf('Sweep %d | Fz = %.0f N | P = %.0f psi | IA = %.0f°', ...
                            sweepID, fz, p, ia));
            end
            
            if r == 1 && c == 1
                lgd = legend('Measured', 'Old Model', 'New Model', ...
                            'Orientation', 'Horizontal');
                lgd.Layout.Tile = 'south';
            end
        end
    end
end

function sweepResults = compareStiffness(sweeps, oldParameterSet, newParameterSet, USE_MODE, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long'});

    % Create a table to hold the stiffness results from each sweep
    sweepResults = table('Size', [numel(sweeps), 8], ...
                        'VariableTypes', repmat({'double'}, 1, 8), ...
                        'VariableNames', {'sweep', 'fz', 'p', 'ia', 'v', ...
                                         'measured', 'old', 'new'});

    for i = 1:numel(sweeps)
        % Extract the sweep
        s = sweeps(i);

        % Create the inputs for MFeval
        MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

        % Replicate the operating conditions of the selected sweep
        reference = median(MFinput(:, 1:7), 1, 'omitnan');

        if strcmp(flag, 'lat')
            slipMeasured = s.sa;
            forceMeasured = s.fy;
            threshold = deg2rad(1);
            slipCol = 3;
            forceCol = 2;
        elseif strcmp(flag, 'long')
            slipMeasured = s.sl;
            forceMeasured = s.fx;
            threshold = 0.01;
            slipCol = 2;
            forceCol = 1;
        end

        idx = abs(slipMeasured) <= threshold;

        % Isolate the linear region
        slipLinear = slipMeasured(idx);
        forceLinear = forceMeasured(idx);

        curveInput = repmat(reference, nnz(idx), 1);
        curveInput(:, slipCol) = slipLinear;

        % Call MFeval with both sets of parameters
        oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
        newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

        % Calculate the stiffnesses
        kMeasured = calculateStiffness(slipLinear, forceLinear, flag);
        kOld = calculateStiffness(slipLinear, oldCurve(:, forceCol), flag);
        kNew = calculateStiffness(slipLinear, newCurve(:, forceCol), flag);

        % Update sweep results
        sweepResults{i, :} = [i, reference(1), reference(7), ...
                        reference(4), reference(6), ...
                        kMeasured, kOld, kNew];
    end

    % Calculate signed percentage errors
    kRef = abs(sweepResults.measured);
    kRef(kRef == 0) = NaN;

    sweepResults.biasOld = 100 * (sweepResults.old - sweepResults.measured) ./ kRef;
    sweepResults.biasNew = 100 * (sweepResults.new - sweepResults.measured) ./ kRef;

    % Calculate absolute percentage errors
    sweepResults.pctErrorOld = abs(sweepResults.biasOld);
    sweepResults.pctErrorNew = abs(sweepResults.biasNew);

    % Determine nominal operating conditions
    sweepResults.pNom = round(sweepResults.p / 6894.757);
    sweepResults.iaNom = round(rad2deg(sweepResults.ia));
    sweepResults.vNom = round(sweepResults.v * 2.23694);

    % Identify unique combinations of operating conditions
    conditions = sweepResults(:, {'pNom', 'iaNom', 'vNom'});
    [groupID, groupConditions] = findgroups(conditions);
    sweepResults.groupID = groupID;

    % Extract and sort each group by vertical load
    numGroups = height(groupConditions);

    % Initialize the figure
    figure;
    t = tiledlayout('flow', ...
                    'TileSpacing', 'compact', ...
                    'Padding', 'compact');

    if strcmp(flag, 'lat')
        title(t, 'Cornering Stiffness vs. Normal Load', 'FontWeight', 'Bold');
        ylabel(t, 'Cornering Stiffness (N/deg)');
        scale = pi / 180;
    elseif strcmp(flag, 'long')
        title(t, 'Longitudinal Slip Stiffness vs. Normal Load', 'FontWeight', 'Bold');
        ylabel(t, 'Longitudinal Slip Stiffness (N/% slip)');
        scale = 1 / 100;
    end

    xlabel(t, 'Normal Load (N)');

    % Pre-allocate axes as a graphics object array
    ax = gobjects(1, numGroups);
    
    for i = 1:numGroups
        idx = sweepResults.groupID == i;

        group = sweepResults(idx, :);
        group = sortrows(group, 'fz', 'ascend');

        ax(i) = nexttile;
        xlim([200, inf]);
        hold on;

        p1 = plot(group.fz, group.old * scale, ...
                '--', 'Color', [0.9600 0.4660 0.1600], 'LineWidth', 2, 'DisplayName', 'Old Model');
        p2 = plot(group.fz, group.new * scale, ...
                '-', 'Color', [1.0000 0.9090 0.3920], 'LineWidth', 2, 'DisplayName', 'New Model');
        p3 = plot(group.fz, group.measured * scale, ...
                'o', 'Color', [0.1490 0.5490 0.8660], 'MarkerFaceColor', [0.1490 0.5490 0.8660], 'MarkerSize', 5, 'DisplayName', 'Measured');

        grid on;

        p = groupConditions.pNom(i);
        ia = groupConditions.iaNom(i);
        v = groupConditions.vNom(i);

        title(sprintf('P = %d psi | IA = %d° | V = %d mph', ...
                        p, ia, v));
        
        if i == 1
            lgd = legend([p3, p1, p2], ...
                    'Orientation', 'horizontal');
            lgd.Layout.Tile = 'south';   
        end
    end

    linkaxes(ax, 'xy');
end

function stiffness = calculateStiffness(slip, force, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long'});

    coeff = polyfit(slip, force, 1);

    if strcmp(flag, 'lat')
        stiffness = -coeff(1);
    elseif strcmp(flag, 'long')
        stiffness = coeff(1);
    end
end