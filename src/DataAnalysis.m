% === DATA LOADING ===

% Data file paths
srcDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(srcDir);

dataDir = fullfile(projectDir, 'data');

latDataFile = fullfile(dataDir, 'B1965run16.mat'); % Data for pure lateral slip
longDataFile = fullfile(dataDir, 'B1654run36.mat'); % Data for pure longitudinal and combined slip

% Tire model: Hoosier 43075 16x7.5-10 LCO
% Test type: Free-rolling (cornering)
LatTireData = load(latDataFile);

% Tire model: Hoosier 18.0 x 7.5 10 R25B (Item 43105)
% Test type: Drive/Brake/Combined
LongTireData = load(longDataFile);

% Available parameters (and their units):
% AMBTMP: Ambient room temperature (°C)
% ET: Elapsed time (sec)
% FX: Longitudinal force (N)
% FY: Lateral force (N)
% FZ: Normal load (N)
% IA: Inclination angle (deg)
% MX: Overturning moment (N-m)
% MZ: Aligning torque (N-m)
% N: Wheel rotational speed (rpm)
% NFX: Normalized longitudinal force (unitless)
% NFY: Normalized lateral force (unitless)
% P: Tire pressure (kPa)
% RE: Effective radius (cm)
% RL: Loaded radius (cm)
% RST: Road surface temperature (°C)
% SA: Slip angle (deg)
% SL: Slip ratio based on RE (unitless)
% SR: Slip ratio based on RL (unitless)
% TSTC: Tire surface temperature @ center (°C)
% TSTI: Tire surface temperature @ inboard (°C)
% TSTO: Tire surface temperature @ outboard (°C)
% V: Road speed (kph)

% === DATA PLOTTING ===

% --- Run 16: Free-Rolling (Cornering) ---

plotRunData(LatTireData, 'cornering');

% --- Run 36: Drive/Brake/Combined ---

plotRunData(LongTireData, 'drive/brake');

% === HELPER FUNCTIONS ===

function plotRunData(TireData, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'cornering', 'drive/brake'});

    % Extract the relevant parameters for plotting
    % Correct some units to conform to ISO-W convention
    t = TireData.ET; % sec
    sa = -deg2rad(TireData.SA); % rad
    sl = TireData.SL; % unitless
    fz = -TireData.FZ; % N (pos axis upward)
    p = TireData.P .* 1000; % Pa
    ia = deg2rad(TireData.IA); % rad

    figure;
    tiles = tiledlayout(5,1);

    if strcmp(flag, 'cornering')
        title(tiles, 'Run 16: Free-Rolling (Cornering)', 'FontWeight', 'Bold');
    elseif strcmp(flag, 'drive/brake')
        title(tiles, 'Run 36: Drive/Brake/Combined', 'FontWeight', 'Bold');
    end

    xlabel(tiles, 'Time (sec)');
    
    ax(1) = nexttile;
    plot(t, sa);
    ylabel('Slip Angle (rad)');
    grid on;

    ax(2) = nexttile;
    plot(t, sl);
    ylabel('Slip Ratio');
    grid on;

    ax(3) = nexttile;
    plot(t, fz);
    ylabel('Normal Load (N)');
    grid on;

    ax(4) = nexttile;
    plot(t, p);
    ylabel('Pressure (Pa)');
    grid on;

    ax(5) = nexttile;
    plot(t, ia);
    ylabel('Inclination Angle (rad)');
    grid on;

    linkaxes(ax, 'x');
end