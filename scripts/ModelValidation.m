% === PROJECT CONFIGURATION ===

paths = getProjectPaths();
config = getFitConfig();

% === DATA LOADING ===

LatTireData = load(paths.latData);
LongTireData = load(paths.longData);

oldParameterSet = mfeval.readTIR(paths.initialTir);
newParameterSet = mfeval.readTIR(paths.optimizedTir);

% === DATA PROCESSING ===

% Prepare and isolate sweeps
[latSweeps, longSweeps, combSweeps] = prepareTireData(LatTireData, LongTireData);

% === PLOT RESULTS ===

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
[latResults, latGroups] = compareStiffness(latSweeps, oldParameterSet, newParameterSet, USE_MODE, 'lat');
plotStiffness(latResults, latGroups, 'lat');

disp(groupsummary(latResults, {'pNom', 'iaNom', 'vNom'}, 'mean', ...
                {'pctErrorOld', 'pctErrorNew', 'biasOld', 'biasNew'}));

% --- Pure Longitudinal Slip ---
[longResults, longGroups] = compareStiffness(longSweeps, oldParameterSet, newParameterSet, USE_MODE, 'long');
plotStiffness(longResults, longGroups, 'long');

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

function plotStiffness(sweepResults, groupConditions, flag)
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
                'o', 'Color', [0.1490 0.5490 0.8660], 'MarkerFaceColor', [0.1490 0.5490 0.8660], ...
                'MarkerSize', 5, 'DisplayName', 'Measured');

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