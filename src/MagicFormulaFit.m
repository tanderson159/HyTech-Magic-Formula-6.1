% === DATA LOADING ===

% Data file paths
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

% Set nominal parameters of the model
InitialParameterSet.NOMPRES = 55160; % ~8 psi
InitialParameterSet.INFLPRES = InitialParameterSet.NOMPRES;

% Options for the optimization solver (lsqnonlin)
options = optimoptions('lsqnonlin', ...
                        'FunctionTolerance', 1e-08, ... % Function tolerance
                        'MaxIterations', 1000, ... % Maximum number of iterations
                        'MaxFunctionEvaluations', 10000, ... % Maximum number of function calls
                        'Display', 'off'); % Updates progress on command window

% === DATA FILTERING ===

% --- Pure Longitudinal and Combined Slip ---

% Extract slip angle from raw tire data
% Correct units to conform to ISO-W convention
sa = -deg2rad(LongTireData.SA); % rad

% Initialize a new structure for combined slip data
CombTireData = LongTireData;

% Define a threshold for the slip angle
saThreshold = deg2rad(1);

% Isolate ranges of run with ~0 SA for pure longitudinal slip
longIdx = find(sa < saThreshold);
fieldNames = fieldnames(LongTireData);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    LongTireData.(field) = LongTireData.(field)(longIdx);
end

% Isolate ranges of run with nonzero SA for combined slip
combIdx = find(sa >= saThreshold);
for i = 5:length(fieldNames)
    field = fieldNames{i};
    CombTireData.(field) = CombTireData.(field)(combIdx);
end

% === STAGE 1: PURE LATERAL SLIP ===

% Create a vector of initial lateral parameters for fitting
y0 = zeros(1, 27);

y0(1)  = InitialParameterSet.PCY1;   % Shape factor Cfy for lateral forces

y0(2)  = InitialParameterSet.PDY1;   % Lateral friction Muy
y0(3)  = InitialParameterSet.PDY2;   % Variation of friction Muy with load
y0(4)  = InitialParameterSet.PDY3;   % Variation of friction Muy with squared camber

y0(5)  = InitialParameterSet.PEY1;   % Lateral curvature Efy at Fznom
y0(6)  = InitialParameterSet.PEY2;   % Variation of curvature Efy with load
y0(7)  = InitialParameterSet.PEY3;   % Zero order camber dependency of curvature Efy
y0(8)  = InitialParameterSet.PEY4;   % Variation of curvature Efy with camber
y0(9)  = InitialParameterSet.PEY5;   % Variation of curvature Efy with camber squared

y0(10) = InitialParameterSet.PKY1;   % Mayimum value of stiffness Kfy/Fznom
y0(11) = InitialParameterSet.PKY2;   % Load at which Kfy reaches mayimum value
y0(12) = InitialParameterSet.PKY3;   % Variation of Kfy/Fznom with camber
y0(13) = InitialParameterSet.PKY4;   % Curvature of stiffness Kfy
y0(14) = InitialParameterSet.PKY5;   % Peak stiffness variation with camber squared
y0(15) = InitialParameterSet.PKY6;   % Fy camber stiffness factor
y0(16) = InitialParameterSet.PKY7;   % Vertical load dependency of camber stiffness

y0(17) = InitialParameterSet.PHY1;   % Horizontal shift Shy at Fznom
y0(18) = InitialParameterSet.PHY2;   % Variation of shift Shy with load

y0(19) = InitialParameterSet.PVY1;   % Vertical shift in Svy/Fz at Fznom
y0(20) = InitialParameterSet.PVY2;   % Variation of shift Svy/Fz with load
y0(21) = InitialParameterSet.PVY3;   % Variation of shift Svy/Fz with camber
y0(22) = InitialParameterSet.PVY4;   % Variation of shift Svy/Fz with camber and load

y0(23) = InitialParameterSet.PPY1;   % Influence of inflation pressure on cornering stiffness
y0(24) = InitialParameterSet.PPY2;   % Influence of inflation pressure on dependency of nominal tyre load on cornering stiffness
y0(25) = InitialParameterSet.PPY3;   % Linear influence of inflation pressure on lateral peak friction
y0(26) = InitialParameterSet.PPY4;   % Quadratic influence of inflation pressure on lateral peak friction
y0(27) = InitialParameterSet.PPY5;   % Influence of inflation pressure on camber stiffness

% Define the active coefficients to be fitted during this stage
active = [2 3 10 11 12 17 19 23 25];
scale = max(abs(y0(active)), 0.1);

% Declare an anonymous cost function using lsqnonlin
fun = @(z) costPureFy(expandCoefficients(z, y0, active, scale), ...
                     LatTireData, InitialParameterSet);

% Non-linear least squares fitting formula
% lsqnonlin will try to minimize the output of the cost function
z0 = zeros(size(active));
rBefore = fun(z0);
[zFit, ~, rAfter, exitflag, output] = lsqnonlin(fun, z0, [], [], options);
Y_OPTIM = expandCoefficients(zFit, y0, active, scale);

% Output the results of the fitting stage
fprintf('=== STAGE 1: PURE LATERAL SLIP ===\n');
fitOutput(rBefore, rAfter, exitflag, output, 1);

% Create a copy of the initial parameters
OptimParameterSet = InitialParameterSet;

% Replace the fitted parameters in the new parameter set
OptimParameterSet.PCY1 = Y_OPTIM(1);
OptimParameterSet.PDY1 = Y_OPTIM(2);
OptimParameterSet.PDY2 = Y_OPTIM(3);
OptimParameterSet.PDY3 = Y_OPTIM(4);
OptimParameterSet.PEY1 = Y_OPTIM(5);
OptimParameterSet.PEY2 = Y_OPTIM(6);
OptimParameterSet.PEY3 = Y_OPTIM(7);
OptimParameterSet.PEY4 = Y_OPTIM(8);
OptimParameterSet.PEY5 = Y_OPTIM(9);
OptimParameterSet.PKY1 = Y_OPTIM(10);
OptimParameterSet.PKY2 = Y_OPTIM(11);
OptimParameterSet.PKY3 = Y_OPTIM(12);
OptimParameterSet.PKY4 = Y_OPTIM(13);
OptimParameterSet.PKY5 = Y_OPTIM(14);
OptimParameterSet.PKY6 = Y_OPTIM(15);
OptimParameterSet.PKY7 = Y_OPTIM(16);
OptimParameterSet.PHY1 = Y_OPTIM(17);
OptimParameterSet.PHY2 = Y_OPTIM(18);
OptimParameterSet.PVY1 = Y_OPTIM(19);
OptimParameterSet.PVY2 = Y_OPTIM(20);
OptimParameterSet.PVY3 = Y_OPTIM(21);
OptimParameterSet.PVY4 = Y_OPTIM(22);
OptimParameterSet.PPY1 = Y_OPTIM(23);
OptimParameterSet.PPY2 = Y_OPTIM(24);
OptimParameterSet.PPY3 = Y_OPTIM(25);
OptimParameterSet.PPY4 = Y_OPTIM(26);
OptimParameterSet.PPY5 = Y_OPTIM(27);

% === STAGE 2: PURE LONGITUDINAL SLIP ===

% Create a vector of initial longitudinal parameters for fitting
x0 = zeros(1, 19);

x0(1)  = OptimParameterSet.PCX1;  % Shape factor Cfx for longitudinal force

x0(2)  = OptimParameterSet.PDX1;  % Longitudinal friction coefficient at nominal load
x0(3)  = OptimParameterSet.PDX2;  % Variation of longitudinal friction with load
x0(4)  = OptimParameterSet.PDX3;  % Variation of longitudinal friction with squared camber

x0(5)  = OptimParameterSet.PEX1;  % Longitudinal curvature Efx at nominal load
x0(6)  = OptimParameterSet.PEX2;  % Variation of curvature with load
x0(7)  = OptimParameterSet.PEX3;  % Variation of curvature with load squared
x0(8)  = OptimParameterSet.PEX4;  % Slip-sign dependence of curvature (drive/brake asymmetry)

x0(9)  = OptimParameterSet.PKX1;  % Longitudinal slip stiffness Kfx/Fz at nominal load
x0(10) = OptimParameterSet.PKX2;  % Load dependence of the slip-stiffness prefactor
x0(11) = OptimParameterSet.PKX3;  % Exponential load dependence of slip stiffness

x0(12) = OptimParameterSet.PHX1;  % Horizontal shift Shx at nominal load
x0(13) = OptimParameterSet.PHX2;  % Variation of horizontal shift with load

x0(14) = OptimParameterSet.PVX1;  % Vertical shift Svx/Fz at nominal load
x0(15) = OptimParameterSet.PVX2;  % Variation of normalized vertical shift with load

x0(16) = OptimParameterSet.PPX1;  % Linear pressure effect on longitudinal slip stiffness
x0(17) = OptimParameterSet.PPX2;  % Quadratic pressure effect on longitudinal slip stiffness
x0(18) = OptimParameterSet.PPX3;  % Linear pressure effect on longitudinal friction
x0(19) = OptimParameterSet.PPX4;  % Quadratic pressure effect on longitudinal friction

% Define the active coefficients to be fitted during this stage
active = [1 2 3 5 9 12 14 16 18];
scale = max(abs(x0(active)), 0.1);

% Declare an anonymous cost function using lsqnonlin
fun = @(z) costPureFx(expandCoefficients(z, x0, active, scale), ...
                     LongTireData, OptimParameterSet);

% Non-linear least squares fitting formula
% lsqnonlin will try to minimize the output of the cost function
z0 = zeros(size(active));
rBefore = fun(z0);
[zFit, ~, rAfter, exitflag, output] = lsqnonlin(fun, z0, [], [], options);
X_OPTIM = expandCoefficients(zFit, x0, active, scale);

% Output the results of the fitting stage
fprintf('=== STAGE 2: PURE LONGITUDINAL SLIP ===\n');
fitOutput(rBefore, rAfter, exitflag, output, 2);

% Replace the fitted parameters in the new parameter set
OptimParameterSet.PCX1 = X_OPTIM(1);
OptimParameterSet.PDX1 = X_OPTIM(2);
OptimParameterSet.PDX2 = X_OPTIM(3);
OptimParameterSet.PDX3 = X_OPTIM(4);
OptimParameterSet.PEX1 = X_OPTIM(5);
OptimParameterSet.PEX2 = X_OPTIM(6);
OptimParameterSet.PEX3 = X_OPTIM(7);
OptimParameterSet.PEX4 = X_OPTIM(8);
OptimParameterSet.PKX1 = X_OPTIM(9);
OptimParameterSet.PKX2 = X_OPTIM(10);
OptimParameterSet.PKX3 = X_OPTIM(11);
OptimParameterSet.PHX1 = X_OPTIM(12);
OptimParameterSet.PHX2 = X_OPTIM(13);
OptimParameterSet.PVX1 = X_OPTIM(14);
OptimParameterSet.PVX2 = X_OPTIM(15);
OptimParameterSet.PPX1 = X_OPTIM(16);
OptimParameterSet.PPX2 = X_OPTIM(17);
OptimParameterSet.PPX3 = X_OPTIM(18);
OptimParameterSet.PPX4 = X_OPTIM(19);

% === STAGE 3: ALIGNING MOMENT ===

% Create a vector of initial aligning parameters for fitting
m0 = zeros(1, 29);

m0(1)  = OptimParameterSet.QBZ1;   % Pneumatic-trail slope factor at nominal load
m0(2)  = OptimParameterSet.QBZ2;   % Variation of trail slope with load
m0(3)  = OptimParameterSet.QBZ3;   % Variation of trail slope with load squared
m0(4)  = OptimParameterSet.QBZ4;   % Absolute-camber dependence of trail slope
m0(5)  = OptimParameterSet.QBZ5;   % Squared-camber dependence of trail slope
m0(6)  = OptimParameterSet.QBZ9;   % Base contribution to residual-moment slope
m0(7)  = OptimParameterSet.QBZ10;  % Cornering-stiffness contribution to residual-moment slope

m0(8)  = OptimParameterSet.QCZ1;   % Shape factor for pneumatic trail

m0(9)  = OptimParameterSet.QDZ1;   % Pneumatic-trail magnitude factor at nominal load
m0(10) = OptimParameterSet.QDZ2;   % Variation of trail magnitude with load
m0(11) = OptimParameterSet.QDZ3;   % Absolute-camber dependence of trail magnitude
m0(12) = OptimParameterSet.QDZ4;   % Squared-camber dependence of trail magnitude

m0(13) = OptimParameterSet.QDZ6;   % Residual-moment magnitude factor at nominal load
m0(14) = OptimParameterSet.QDZ7;   % Variation of residual-moment magnitude with load
m0(15) = OptimParameterSet.QDZ8;   % Camber contribution to residual-moment magnitude
m0(16) = OptimParameterSet.QDZ9;   % Load dependence of the camber contribution
m0(17) = OptimParameterSet.QDZ10;  % Camber-times-absolute-camber contribution
m0(18) = OptimParameterSet.QDZ11;  % Load dependence of that nonlinear camber contribution

m0(19) = OptimParameterSet.QEZ1;   % Pneumatic-trail curvature at nominal load
m0(20) = OptimParameterSet.QEZ2;   % Variation of trail curvature with load
m0(21) = OptimParameterSet.QEZ3;   % Variation of trail curvature with load squared
m0(22) = OptimParameterSet.QEZ4;   % Slip-angle asymmetry of trail curvature
m0(23) = OptimParameterSet.QEZ5;   % Camber dependence of trail-curvature asymmetry

m0(24) = OptimParameterSet.QHZ1;   % Trail horizontal shift at nominal load
m0(25) = OptimParameterSet.QHZ2;   % Variation of trail horizontal shift with load
m0(26) = OptimParameterSet.QHZ3;   % Camber contribution to trail horizontal shift
m0(27) = OptimParameterSet.QHZ4;   % Load dependence of the camber-induced shift

m0(28) = OptimParameterSet.PPZ1;   % Pressure effect on pneumatic-trail magnitude
m0(29) = OptimParameterSet.PPZ2;   % Pressure effect on camber-induced residual moment

% Define the active coefficients to be fitted during this stage
active = [1 2 8 9 10 13 15 24 28];
scale = max(abs(m0(active)), 0.1);

% Declare an anonymous cost function using lsqnonlin
fun = @(z) costPureMz(expandCoefficients(z, m0, active, scale), ...
                     LatTireData, OptimParameterSet);

% Non-linear least squares fitting formula
% lsqnonlin will try to minimize the output of the cost function
z0 = zeros(size(active));
rBefore = fun(z0);
[zFit, ~, rAfter, exitflag, output] = lsqnonlin(fun, z0, [], [], options);
M_OPTIM = expandCoefficients(zFit, m0, active, scale);

% Output the results of the fitting stage
fprintf('=== STAGE 3: ALIGNING MOMENT ===\n');
fitOutput(rBefore, rAfter, exitflag, output, 3);

% Replace the fitted parameters in the new parameter set
OptimParameterSet.QBZ1  = M_OPTIM(1);
OptimParameterSet.QBZ2  = M_OPTIM(2);
OptimParameterSet.QBZ3  = M_OPTIM(3);
OptimParameterSet.QBZ4  = M_OPTIM(4);
OptimParameterSet.QBZ5  = M_OPTIM(5);
OptimParameterSet.QBZ9  = M_OPTIM(6);
OptimParameterSet.QBZ10 = M_OPTIM(7);
OptimParameterSet.QCZ1  = M_OPTIM(8);
OptimParameterSet.QDZ1  = M_OPTIM(9);
OptimParameterSet.QDZ2  = M_OPTIM(10);
OptimParameterSet.QDZ3  = M_OPTIM(11);
OptimParameterSet.QDZ4  = M_OPTIM(12);
OptimParameterSet.QDZ6  = M_OPTIM(13);
OptimParameterSet.QDZ7  = M_OPTIM(14);
OptimParameterSet.QDZ8  = M_OPTIM(15);
OptimParameterSet.QDZ9  = M_OPTIM(16);
OptimParameterSet.QDZ10 = M_OPTIM(17);
OptimParameterSet.QDZ11 = M_OPTIM(18);
OptimParameterSet.QEZ1  = M_OPTIM(19);
OptimParameterSet.QEZ2  = M_OPTIM(20);
OptimParameterSet.QEZ3  = M_OPTIM(21);
OptimParameterSet.QEZ4  = M_OPTIM(22);
OptimParameterSet.QEZ5  = M_OPTIM(23);
OptimParameterSet.QHZ1  = M_OPTIM(24);
OptimParameterSet.QHZ2  = M_OPTIM(25);
OptimParameterSet.QHZ3  = M_OPTIM(26);
OptimParameterSet.QHZ4  = M_OPTIM(27);
OptimParameterSet.PPZ1  = M_OPTIM(28);
OptimParameterSet.PPZ2  = M_OPTIM(29);

% === STAGE 4: COMBINED SLIP (FX/FY) ===

% Create a vector of initial combined slip parameters for fitting
c0 = zeros(1, 22);

c0(1)  = OptimParameterSet.RBX1;  % Slope factor for longitudinal-force reduction
c0(2)  = OptimParameterSet.RBX2;  % Slip-ratio dependence of the slope factor
c0(3)  = OptimParameterSet.RBX3;  % Camber dependence of the slope factor

c0(4)  = OptimParameterSet.RCX1;  % Shape factor for longitudinal-force reduction

c0(5)  = OptimParameterSet.REX1;  % Curvature factor for longitudinal-force reduction
c0(6)  = OptimParameterSet.REX2;  % Load dependence of the curvature factor

c0(7)  = OptimParameterSet.RHX1;  % Slip-angle shift for longitudinal-force reduction

c0(8)  = OptimParameterSet.RBY1;  % Slope factor for lateral-force reduction
c0(9)  = OptimParameterSet.RBY2;  % Slip-angle dependence of the slope factor
c0(10) = OptimParameterSet.RBY3;  % Slip-angle offset within the slope-factor expression
c0(11) = OptimParameterSet.RBY4;  % Camber dependence of the slope factor

c0(12) = OptimParameterSet.RCY1;  % Shape factor for lateral-force reduction

c0(13) = OptimParameterSet.REY1;  % Curvature factor for lateral-force reduction
c0(14) = OptimParameterSet.REY2;  % Load dependence of the curvature factor

c0(15) = OptimParameterSet.RHY1;  % Slip-ratio shift at nominal load
c0(16) = OptimParameterSet.RHY2;  % Load dependence of the slip-ratio shift

c0(17) = OptimParameterSet.RVY1;  % Magnitude factor for slip-induced lateral-force shift
c0(18) = OptimParameterSet.RVY2;  % Load dependence of the force-shift magnitude
c0(19) = OptimParameterSet.RVY3;  % Camber dependence of the force-shift magnitude
c0(20) = OptimParameterSet.RVY4;  % Slip-angle dependence of the force-shift magnitude
c0(21) = OptimParameterSet.RVY5;  % Shape factor for slip-ratio dependence of force shift
c0(22) = OptimParameterSet.RVY6;  % Slip-ratio scaling within the force-shift expression

% Define the active coefficients to be fitted during this stage
active = [1 2 8 9 15 17 18 19];
scale = max(abs(c0(active)), 0.1);

% Declare an anonymous cost function using lsqnonlin
fun = @(z) costCombinedFxFy(expandCoefficients(z, c0, active, scale), ...
                             CombTireData, OptimParameterSet);

% Non-linear least squares fitting formula
% lsqnonlin will try to minimize the output of the cost function
z0 = zeros(size(active));
rBefore = fun(z0);
[zFit, ~, rAfter, exitflag, output] = lsqnonlin(fun, z0, [], [], options);
C_OPTIM = expandCoefficients(zFit, c0, active, scale);

% Output the results of the fitting stage
fprintf('=== STAGE 4: COMBINED SLIP (FX/FY) ===\n');
fitOutput(rBefore, rAfter, exitflag, output, 4);

% Replace the fitted parameters in the new parameter set
OptimParameterSet.RBX1 = C_OPTIM(1);
OptimParameterSet.RBX2 = C_OPTIM(2);
OptimParameterSet.RBX3 = C_OPTIM(3);
OptimParameterSet.RCX1 = C_OPTIM(4);
OptimParameterSet.REX1 = C_OPTIM(5);
OptimParameterSet.REX2 = C_OPTIM(6);
OptimParameterSet.RHX1 = C_OPTIM(7);
OptimParameterSet.RBY1 = C_OPTIM(8);
OptimParameterSet.RBY2 = C_OPTIM(9);
OptimParameterSet.RBY3 = C_OPTIM(10);
OptimParameterSet.RBY4 = C_OPTIM(11);
OptimParameterSet.RCY1 = C_OPTIM(12);
OptimParameterSet.REY1 = C_OPTIM(13);
OptimParameterSet.REY2 = C_OPTIM(14);
OptimParameterSet.RHY1 = C_OPTIM(15);
OptimParameterSet.RHY2 = C_OPTIM(16);
OptimParameterSet.RVY1 = C_OPTIM(17);
OptimParameterSet.RVY2 = C_OPTIM(18);
OptimParameterSet.RVY3 = C_OPTIM(19);
OptimParameterSet.RVY4 = C_OPTIM(20);
OptimParameterSet.RVY5 = C_OPTIM(21);
OptimParameterSet.RVY6 = C_OPTIM(22);

% === STAGE 5: COMBINED SLIP (MZ) ===

% Create a vector of initial combined slip parameters for fitting
q0 = zeros(1, 4);

q0(1) = OptimParameterSet.SSZ1;
q0(2) = OptimParameterSet.SSZ2;
q0(3) = OptimParameterSet.SSZ3;
q0(4) = OptimParameterSet.SSZ4;

% Declare an anonymous cost function using lsqnonlin
fun = @(Q) costCombinedMz(Q, CombTireData, OptimParameterSet);

% Non-linear least squares fitting formula
% lsqnonlin will try to minimize the output of the cost function
rBefore = fun(q0);
[Q_OPTIM, ~, rAfter, exitflag, output] = lsqnonlin(fun, q0, [], [], options);

% Output the results of the fitting stage
fprintf('=== STAGE 5: COMBINED SLIP (MZ) ===\n');
fitOutput(rBefore, rAfter, exitflag, output, 5);

% Replace the fitted parameters in the new parameter set
OptimParameterSet.SSZ1 = Q_OPTIM(1);
OptimParameterSet.SSZ2 = Q_OPTIM(2);
OptimParameterSet.SSZ3 = Q_OPTIM(3);
OptimParameterSet.SSZ4 = Q_OPTIM(4);

% === TIR OUTPUT ===

if ~isfolder(modelsDir)
    mkdir(modelsDir);
end

% Write fitted parameters to a new TIR file
writeFittedTIR(templateFile, outputFile, OptimParameterSet);

% === COST FUNCTIONS ===

function [error] = costPureFy(Y, Data, ParameterSet)
    % COSTPUREFY Call MFeval and calculate the error between the model and the input data for pure lateral slip.
    % Inputs:
    %   Y - Structure that contains the parameters that are being fitted
    %   Data - Structure that contains the data used to measure the error of the model
    %   ParameterSet - Structure of MF6.1 parameters (used to call MFeval w/o errors)
    % Outputs:
    %   error - The inaccuracy of the guesses of the model compared to the actual data

    % Extract the Magic Formula inputs
    % Correct some units to conform to ISO-W convention
    fy = -Data.FY; % N
    fz = -Data.FZ; % N (pos axis upward)
    sl = zeros(size(fy)); % unitless
    sa = -deg2rad(Data.SA); % rad
    ia = deg2rad(Data.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = Data.V ./ 3.6; % m/s
    p = Data.P .* 1000; % Pa

    % Create the inputs for MFeval
    % NOTE: Turn slip is neglected
    INPUTS = [fz sl sa ia phit v p];

    % Select a use mode for MFeval
    % +1 -> Combined force/moment calculation
    % +10 -> Revoke alpha-star definition
    % +200 -> Ignore limit checks
    USE_MODE = 211;

    % Unpack the parameters that are being fitted
    % Replace them into the parameter set
    ParameterSet.PCY1	=  Y(1);    % Shape factor Cfy for lateral forces
    ParameterSet.PDY1	=  Y(2);    % Lateral friction Muy
    ParameterSet.PDY2	=  Y(3);    % Variation of friction Muy with load
    ParameterSet.PDY3	=  Y(4);    % Variation of friction Muy with squared camber
    ParameterSet.PEY1	=  Y(5);    % Lateral curvature Efy at Fznom
    ParameterSet.PEY2	=  Y(6);    % Variation of curvature Efy with load
    ParameterSet.PEY3	=  Y(7);    % Zero order camber dependency of curvature Efy
    ParameterSet.PEY4	=  Y(8);    % Variation of curvature Efy with camber
    ParameterSet.PEY5	=  Y(9);    % Variation of curvature Efy with camber squared
    ParameterSet.PKY1	=  Y(10);   % Maximum value of stiffness Kfy/Fznom
    ParameterSet.PKY2	=  Y(11);   % Load at which Kfy reaches maximum value
    ParameterSet.PKY3	=  Y(12);   % Variation of Kfy/Fznom with camber
    ParameterSet.PKY4	=  Y(13);   % Curvature of stiffness Kfy
    ParameterSet.PKY5	=  Y(14);   % Peak stiffness variation with camber squared
    ParameterSet.PKY6	=  Y(15);   % Fy camber stiffness factor
    ParameterSet.PKY7	=  Y(16);   % Vertical load dependency of camber stiffness
    ParameterSet.PHY1	=  Y(17);   % Horizontal shift Shy at Fznom
    ParameterSet.PHY2	=  Y(18);   % Variation of shift Shy with load
    ParameterSet.PVY1	=  Y(19);   % Vertical shift in Svy/Fz at Fznom
    ParameterSet.PVY2	=  Y(20);   % Variation of shift Svy/Fz with load
    ParameterSet.PVY3	=  Y(21);   % Variation of shift Svy/Fz with camber
    ParameterSet.PVY4	=  Y(22);   % Variation of shift Svy/Fz with camber and load
    ParameterSet.PPY1	=  Y(23);   % Influence of inflation pressure on cornering stiffness
    ParameterSet.PPY2	=  Y(24);   % Influence of inflation pressure on dependency of nominal tyre load on cornering stiffness
    ParameterSet.PPY3	=  Y(25);   % Linear influence of inflation pressure on lateral peak friction
    ParameterSet.PPY4	=  Y(26);   % Quadratic influence of inflation pressure on lateral peak friction
    ParameterSet.PPY5	=  Y(27);   % Influence of inflation pressure on camber stiffness

    % Call MFeval
    OUTPUT = mfeval(ParameterSet, INPUTS, USE_MODE);

    % Extract Fy from the MFeval output
    fy_pred = OUTPUT(:, 2);

    % Calculate prediction error against the data
    error = fy - fy_pred;
end

function [error] = costPureFx(X, Data, ParameterSet)
    % COSTPUREFX Call MFeval and calculate the error between the model and the input data for pure longitudinal slip.
    % Inputs:
    %   X - Structure that contains the parameters that are being fitted
    %   Data - Structure that contains the data used to measure the error of the model
    %   ParameterSet - Structure of MF6.1 parameters (used to call MFeval w/o errors)
    % Outputs:
    %   error - The inaccuracy of the guesses of the model compared to the actual data

    % Extract the Magic Formula inputs
    % Correct some units to conform to ISO-W convention
    fx = Data.FX; % N
    fz = -Data.FZ; % N (pos axis upward)
    sl = Data.SL; % unitless
    sa = zeros(size(sl)); % rad
    ia = deg2rad(Data.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = Data.V ./ 3.6; % m/s
    p = Data.P .* 1000; % Pa
    n = Data.N .* 2 .* pi ./ 60; % rad/s

    % Create the inputs for MFeval
    % NOTE: Turn slip is neglected
    INPUTS = [fz sl sa ia phit v p n];

    % Select a use mode for MFeval
    % +1 -> Combined force/moment calculation
    % +10 -> Revoke alpha-star definition
    % +200 -> Ignore limit checks
    USE_MODE = 211;

    % Unpack the parameters that are being fitted
    % Replace them into the parameter set
    ParameterSet.PCX1   =   X(1);   % Shape factor Cfx for longitudinal force                  
    ParameterSet.PDX1   =   X(2);   % Longitudinal friction coefficient at nominal load        
    ParameterSet.PDX2   =   X(3);   % Variation of longitudinal friction with load             
    ParameterSet.PDX3   =   X(4);   % Variation of longitudinal friction with squared camber   
    ParameterSet.PEX1   =   X(5);   % Longitudinal curvature Efx at nominal load               
    ParameterSet.PEX2   =   X(6);   % Variation of curvature with load                         
    ParameterSet.PEX3   =   X(7);   % Variation of curvature with load squared                 
    ParameterSet.PEX4   =   X(8);   % Slip-sign dependence of curvature (drive/brake asymmetry)
    ParameterSet.PKX1   =   X(9);   % Longitudinal slip stiffness Kfx/Fz at nominal load       
    ParameterSet.PKX2   =   X(10);  % Load dependence of the slip-stiffness prefactor          
    ParameterSet.PKX3   =   X(11);  % Exponential load dependence of slip stiffness            
    ParameterSet.PHX1   =   X(12);  % Horizontal shift Shx at nominal load                     
    ParameterSet.PHX2   =   X(13);  % Variation of horizontal shift with load                  
    ParameterSet.PVX1   =   X(14);  % Vertical shift Svx/Fz at nominal load                    
    ParameterSet.PVX2   =   X(15);  % Variation of normalized vertical shift with load         
    ParameterSet.PPX1   =   X(16);  % Linear pressure effect on longitudinal slip stiffness    
    ParameterSet.PPX2   =   X(17);  % Quadratic pressure effect on longitudinal slip stiffness 
    ParameterSet.PPX3   =   X(18);  % Linear pressure effect on longitudinal friction          
    ParameterSet.PPX4   =   X(19);  % Quadratic pressure effect on longitudinal friction

    % Call MFeval
    OUTPUT = mfeval(ParameterSet, INPUTS, USE_MODE);
    
    % Extract Fx from the MFeval output
    fx_pred = OUTPUT(:, 1);

    % Calculate prediction error against the data
    error = fx - fx_pred;
end

function [error] = costPureMz(M, Data, ParameterSet)
    % COSTPUREMZ Call MFeval and calculate the error between the model and the input data for pure slip aligning moment.
    % Inputs:
    %   M - Structure that contains the parameters that are being fitted
    %   Data - Structure that contains the data used to measure the error of the model
    %   ParameterSet - Structure of MF6.1 parameters (used to call MFeval w/o errors)
    % Outputs:
    %   error - The inaccuracy of the guesses of the model compared to the actual data

    % Extract the Magic Formula inputs
    % Correct some units to conform to ISO-W convention
    mz = -Data.MZ; % N-m
    fz = -Data.FZ; % N (pos axis upward)
    sl = zeros(size(mz)); % unitless
    sa = -deg2rad(Data.SA); % rad
    ia = deg2rad(Data.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = Data.V ./ 3.6; % m/s
    p = Data.P .* 1000; % Pa

    % Create the inputs for MFeval
    % NOTE: Turn slip is neglected
    INPUTS = [fz sl sa ia phit v p];

    % Select a use mode for MFeval
    % +1 -> Combined force/moment calculation
    % +10 -> Revoke alpha-star definition
    % +200 -> Ignore limit checks
    USE_MODE = 211;

    % Unpack the parameters that are being fitted
    % Replace them into the parameter set
    ParameterSet.QBZ1   =    M(1);   % Pneumatic-trail slope factor at nominal load
    ParameterSet.QBZ2   =    M(2);   % Variation of trail slope with load
    ParameterSet.QBZ3   =    M(3);   % Variation of trail slope with load squared
    ParameterSet.QBZ4   =    M(4);   % Absolute-camber dependence of trail slope
    ParameterSet.QBZ5   =    M(5);   % Squared-camber dependence of trail slope
    ParameterSet.QBZ9   =    M(6);   % Base contribution to residual-moment slope
    ParameterSet.QBZ10  =    M(7);   % Cornering-stiffness contribution to residual-moment slope
    ParameterSet.QCZ1   =    M(8);   % Shape factor for pneumatic trail
    ParameterSet.QDZ1   =    M(9);   % Pneumatic-trail magnitude factor at nominal load
    ParameterSet.QDZ2   =    M(10);  % Variation of trail magnitude with load
    ParameterSet.QDZ3   =    M(11);  % Absolute-camber dependence of trail magnitude
    ParameterSet.QDZ4   =    M(12);  % Squared-camber dependence of trail magnitude
    ParameterSet.QDZ6   =    M(13);  % Residual-moment magnitude factor at nominal load
    ParameterSet.QDZ7   =    M(14);  % Variation of residual-moment magnitude with load
    ParameterSet.QDZ8   =    M(15);  % Camber contribution to residual-moment magnitude
    ParameterSet.QDZ9   =    M(16);  % Load dependence of the camber contribution
    ParameterSet.QDZ10  =    M(17);  % Camber-times-absolute-camber contribution
    ParameterSet.QDZ11  =    M(18);  % Load dependence of that nonlinear camber contribution
    ParameterSet.QEZ1   =    M(19);  % Pneumatic-trail curvature at nominal load
    ParameterSet.QEZ2   =    M(20);  % Variation of trail curvature with load
    ParameterSet.QEZ3   =    M(21);  % Variation of trail curvature with load squared
    ParameterSet.QEZ4   =    M(22);  % Slip-angle asymmetry of trail curvature
    ParameterSet.QEZ5   =    M(23);  % Camber dependence of trail-curvature asymmetry
    ParameterSet.QHZ1   =    M(24);  % Trail horizontal shift at nominal load
    ParameterSet.QHZ2   =    M(25);  % Variation of trail horizontal shift with load
    ParameterSet.QHZ3   =    M(26);  % Camber contribution to trail horizontal shift
    ParameterSet.QHZ4   =    M(27);  % Load dependence of the camber-induced shift
    ParameterSet.PPZ1   =    M(28);  % Pressure effect on pneumatic-trail magnitude
    ParameterSet.PPZ2   =    M(29);  % Pressure effect on camber-induced residual moment

    % Call MFeval
    OUTPUT = mfeval(ParameterSet, INPUTS, USE_MODE);

    % Extract Mz from the MFeval output
    mz_pred = OUTPUT(:, 6);

    % Calculate prediction error against the data
    error = mz - mz_pred;
end

function [error] = costCombinedFxFy(C, Data, ParameterSet)
    % COSTCOMBINEDFXFY Call MFeval and calculate the error between the model and the input data for combined slip.
    % Inputs:
    %   C - Structure that contains the parameters that are being fitted
    %   Data - Structure that contains the data used to measure the error of the model
    %   ParameterSet - Structure of MF6.1 parameters (used to call MFeval w/o errors)
    % Outputs:
    %   error - The inaccuracy of the guesses of the model compared to the actual data

    % Extract the Magic Formula inputs
    % Correct some units to conform to ISO-W convention
    fx = Data.FX; % N
    fy = -Data.FY; % N
    fz = -Data.FZ; % N (pos axis upward)
    sl = Data.SL; % unitless
    sa = -deg2rad(Data.SA); % rad
    ia = deg2rad(Data.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = Data.V ./ 3.6; % m/s
    p = Data.P .* 1000; % Pa
    n = Data.N .* 2 .* pi ./ 60; % rad/s

    % Create the inputs for MFeval
    % NOTE: Turn slip is neglected
    INPUTS = [fz sl sa ia phit v p n];

    % Select a use mode for MFeval
    % +1 -> Combined force/moment calculation
    % +10 -> Revoke alpha-star definition
    % +200 -> Ignore limit checks
    USE_MODE = 211;

    % Unpack the parameters that are being fitted
    % Replace them into the parameter set
    ParameterSet.RBX1 = C(1);   % Slope factor for longitudinal-force reduction
    ParameterSet.RBX2 = C(2);   % Slip-ratio dependence of the slope factor
    ParameterSet.RBX3 = C(3);   % Camber dependence of the slope factor
    ParameterSet.RCX1 = C(4);   % Shape factor for longitudinal-force reduction
    ParameterSet.REX1 = C(5);   % Curvature factor for longitudinal-force reduction
    ParameterSet.REX2 = C(6);   % Load dependence of the curvature factor
    ParameterSet.RHX1 = C(7);   % Slip-angle shift for longitudinal-force reduction
    ParameterSet.RBY1 = C(8);   % Slope factor for lateral-force reduction
    ParameterSet.RBY2 = C(9);   % Slip-angle dependence of the slope factor
    ParameterSet.RBY3 = C(10);  % Slip-angle offset within the slope-factor expression
    ParameterSet.RBY4 = C(11);  % Camber dependence of the slope factor
    ParameterSet.RCY1 = C(12);  % Shape factor for lateral-force reduction
    ParameterSet.REY1 = C(13);  % Curvature factor for lateral-force reduction
    ParameterSet.REY2 = C(14);  % Load dependence of the curvature factor
    ParameterSet.RHY1 = C(15);  % Slip-ratio shift at nominal load
    ParameterSet.RHY2 = C(16);  % Load dependence of the slip-ratio shift
    ParameterSet.RVY1 = C(17);  % Magnitude factor for slip-induced lateral-force shift
    ParameterSet.RVY2 = C(18);  % Load dependence of the force-shift magnitude
    ParameterSet.RVY3 = C(19);  % Camber dependence of the force-shift magnitude
    ParameterSet.RVY4 = C(20);  % Slip-angle dependence of the force-shift magnitude
    ParameterSet.RVY5 = C(21);  % Shape factor for slip-ratio dependence of force shift
    ParameterSet.RVY6 = C(22);  % Slip-ratio scaling within the force-shift expression

    % Call MFeval
    OUTPUT = mfeval(ParameterSet, INPUTS, USE_MODE);

    % Extract Fx and Fy from the MFeval output
    fx_pred = OUTPUT(:, 1);
    fy_pred = OUTPUT(:, 2);

    % Calculate prediction error against the data
    error = [fx - fx_pred, fy - fy_pred];
end

function [error] = costCombinedMz(Q, Data, ParameterSet)
    % COSTCOMBINEDMZ Call MFeval and calculate the error between the model and the input data for combined slip aligning moment.
    % Inputs:
    %   Q - Structure that contains the parameters that are being fitted
    %   Data - Structure that contains the data used to measure the error of the model
    %   ParameterSet - Structure of MF6.1 parameters (used to call MFeval w/o errors)
    % Outputs:
    %   error - The inaccuracy of the guesses of the model compared to the actual data

    % Extract the Magic Formula inputs
    % Correct some units to conform to ISO-W convention
    mz = -Data.MZ; % N-m
    fz = -Data.FZ; % N (pos axis upward)
    sl = Data.SL; % unitless
    sa = -deg2rad(Data.SA); % rad
    ia = deg2rad(Data.IA); % rad
    phit = zeros(size(sa)); % 1/m
    v = Data.V ./ 3.6; % m/s
    p = Data.P .* 1000; % Pa
    n = Data.N .* 2 .* pi ./ 60; % rad/s

    % Create the inputs for MFeval
    % NOTE: Turn slip is neglected
    INPUTS = [fz sl sa ia phit v p n];

    % Select a use mode for MFeval
    % +1 -> Combined force/moment calculation
    % +10 -> Revoke alpha-star definition
    % +200 -> Ignore limit checks
    USE_MODE = 211;

    % Unpack the parameters that are being fitted
    % Replace them into the parameter set
    ParameterSet.SSZ1 = Q(1);  % Base moment arm of Fx contributing to Mz
    ParameterSet.SSZ2 = Q(2);  % Normalized lateral-force dependence of the moment arm
    ParameterSet.SSZ3 = Q(3);  % Camber dependence of the moment arm
    ParameterSet.SSZ4 = Q(4);  % Load dependence of the camber contribution

    % Call MFeval
    OUTPUT = mfeval(ParameterSet, INPUTS, USE_MODE);

    % Extract Mz from the MFeval output
    mz_pred = OUTPUT(:, 6);

    % Calculate prediction error against the data
    error = mz - mz_pred;
end

% === HELPER FUNCTIONS ===

function full = expandCoefficients(z, seed, active, scale)
    full = seed;
    full(active) = seed(active) + scale .* z;
end

function fitOutput(rBefore, rAfter, exitflag, output, numStage)
    fprintf('Exit flag: %d\n', exitflag);
    fprintf('%s\n', output.message);
    fprintf('First-order optimality: %.2f\n', output.firstorderopt);
    rmseBefore = sqrt(mean(rBefore.^2, 1));
    rmseAfter  = sqrt(mean(rAfter.^2, 1));
    if numStage ~= 4
        fprintf('RMSE: %.3f -> %.3f\n\n', rmseBefore, rmseAfter);
    else
        fprintf('RMSE (Fx): %.3f -> %.3f\n', rmseBefore(1), rmseAfter(1));
        fprintf('RMSE (Fy): %.3f -> %.3f\n\n', rmseBefore(2), rmseAfter(2));
    end
end

function writeFittedTIR(templateFile, outputFile, ParameterSet)
    lines = readlines(templateFile);
    commentCol = 50;

    pattern = ['^\s*(?<key>[A-Za-z]\w*)\s*=\s*' ...
               '(?<value>''[^'']*''|[^\s$]+)\s*(?<comment>\$.*)?$'];

    for i = 1:numel(lines)
        line = char(lines(i));
        part = regexp(line, pattern, 'names', 'once');

        if isempty(part)
            continue;
        end
        
        valueText = part.value;

        if isfield(ParameterSet, part.key) && ~startsWith(valueText, "'")
            value = ParameterSet.(part.key);

            if isnumeric(value) && isscalar(value)
                oldValue = str2double(regexprep(valueText, '[dD]', 'e'));
                if oldValue ~= value
                    valueText = sprintf('%.10g', value);
                end
            end
        end

        row = sprintf('%-26s= %s', part.key, valueText);

        if ~isempty(part.comment)
            gap = max(1, commentCol - 1 - length(row));
            row = [row, repmat(' ', 1, gap), part.comment];
        end

        lines(i) = string(row);
    end

    writelines(lines, outputFile);
end