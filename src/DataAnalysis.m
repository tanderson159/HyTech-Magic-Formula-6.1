% === TTC DATA ANALYSIS ===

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

% --- Notes from Run Guide ---
% 1) Cornering tests are broken into 2 runs
% 2) Test begins w/ 12 "cold-to-hot" SA sweeps @ one load
% 3) Break-in block occurs before main sweeps start
% 3) Main sweeps involve sweeping SA through +/- 12 deg at each op condition
% 4) Test ends w/ a block of IA sweeps @ 0 SA

% --- Pure Lateral Slip ---

% Extract the relevant parameters for graphing
% Correct some units to conform to ISO-W convention
t = LatTireData.ET; % sec
fz = -LatTireData.FZ; % N (pos axis upward)
ia = deg2rad(LatTireData.IA); % rad
p = LatTireData.P .* 1000; % Pa
sa = -deg2rad(LatTireData.SA); % rad
sl = LatTireData.SL; % unitless

% Plot some parameters vs. time to help identify each sweep
figure;
tiles = tiledlayout(5,1);
title(tiles, 'Run 16: Free-Rolling (Cornering)', 'FontWeight', 'Bold');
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

% --- Initial Observations ---
% 1) Pressure varies between 8 psi and 12 psi
% 2) Camber varies between 0 deg, 2 deg, and 4 deg
% --- Camber Boundaries ---
% 1-6 -> 0 deg
% 7-11 -> 2 deg
% 12-16 -> 4 deg
% 17-22 -> 0 deg
% 23-27 -> 2 deg
% 28-32 -> 4 deg
% 33-42 -> 0 deg
% --- Pressure Boundaries ---
% 1-16 -> 8 psi
% 16-42 -> 12 psi

% --- Notes from Run Guide ---
% 1) SA is NOT held constant during the warm up portion of the drive/brake test
% 2) Otherwise, SA is held constant

% --- Pure Longitudinal and Combined Slip ---

% Extract the relevant parameters for graphing
% Correct some units to conform to ISO-W convention
t = LongTireData.ET; % sec
fz = -LongTireData.FZ; % N (pos axis upward)
ia = deg2rad(LongTireData.IA); % rad
p = LongTireData.P .* 1000; % Pa
sa = -deg2rad(LongTireData.SA); % rad
sl = LongTireData.SL; % unitless

% Plot some parameters vs. time to help identify each sweep
figure;
tiles = tiledlayout(5,1);
title(tiles, 'Run 36: Drive/Brake/Combined', 'FontWeight', 'Bold');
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