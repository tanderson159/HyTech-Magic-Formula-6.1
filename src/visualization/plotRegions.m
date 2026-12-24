function plotRegions(sweeps, sweepIdx, flag, config)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long'});

    % Define region colors
    colors = [0.20 0.60 1.00;    % Linear
            0.30 0.80 0.40;    % Transitional
            1.00 0.65 0.15];   % Saturation

    regionNames = {'Linear', 'Transitional', 'Saturation'};

    numRegions = numel(regionNames);

    % Determine plot information
    if strcmp(flag, 'lat')
        plotTitle = 'Pure Lateral Slip Regions';
        xLabel = 'Slip Angle (deg)';
        yLabel = 'Lateral Force (N)';
    else
        plotTitle = 'Pure Longitudinal Slip Regions';
        xLabel = 'Slip Ratio';
        yLabel = 'Longitudinal Force (N)';
    end

    % Create tiled layout
    figure;

    layout = tiledlayout(ceil(numel(sweepIdx)/2), 2, ...
                         'TileSpacing', 'compact', ...
                         'Padding', 'compact');

    title(layout, plotTitle, 'FontWeight', 'bold');
    xlabel(layout, xLabel);
    ylabel(layout, yLabel);

    for i = 1:numel(sweepIdx)
        % Extract sweep
        s = sweeps(sweepIdx(i));

        % Classify experimental samples
        regions = classifyRegions(s, flag, config);

        % Extract plotting channels
        if strcmp(flag, 'lat')
            slip = rad2deg(s.sa);
            force = s.fy;
        else
            slip = s.sl;
            force = s.fx;
        end

        % Extract median operating conditions
        fz = median(s.fz, 'omitnan');
        p = median(s.p, 'omitnan') / 6894.757;
        ia = rad2deg(median(s.ia, 'omitnan'));

        % Create subplot
        ax = nexttile;

        hold(ax, 'on');
        grid(ax, 'on');

        h = gobjects(numRegions, 1);

        % Plot each region independently
        for r = 1:numRegions
            idx = regions == r;

            h(r) = scatter(ax, slip(idx), force(idx), ...
                12, colors(r, :), 'filled', ...
                'MarkerFaceAlpha', 0.55);
        end

        title(ax, sprintf( ...
            'Sweep %d | Fz = %.0f N | P = %.0f psi | IA = %.0f°', ...
            sweepIdx(i), fz, p, ia));

        % Create shared legend
        if i == 1
            lgd = legend(ax, h, regionNames, ...
                         'Orientation', 'horizontal');

            lgd.Layout.Tile = 'south';
        end

        hold(ax, 'off');
    end
end