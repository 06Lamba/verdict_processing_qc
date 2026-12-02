%% verdict_classic_tikhonov_roi.m
% VERDICT ROI analysis for the classic Tikhonov fit:
%   1. Asks you to choose the VERDICT_RESULTS folder.
%   2. Loads fIC from the fICx1000_Classic_Tikonhov DICOMs, and fEES and
%      fVASC from outputs.mat, as medicalVolume objects (loadVerdictMaps.m).
%   3. Opens a side-by-side axial viewer for drawing an ROI and measuring
%      the median of each map inside it (viewVerdictMapsROI.m).
%
% Requires the Medical Imaging Toolbox (R2022b or later).

clear; clc;

%% Choose the VERDICT_RESULTS folder
verdictDir = uigetdir(pwd, 'Select the VERDICT_RESULTS folder');
if isequal(verdictDir, 0)
    disp('No folder selected, so nothing was loaded.');
    return
end

fitDir = fullfile(verdictDir, 'classic_tikhonov');
assert(isfolder(fitDir), ...
    'There is no classic_tikhonov folder in %s. Select the VERDICT_RESULTS folder that contains it.', verdictDir);

%% Load the maps and open the viewer
[vols, names] = loadVerdictMaps(fitDir, 'fICx1000_Classic_Tikonhov_*.dcm', ["fEES", "fVASC"]);
[fICVol, fEESVol, fVASCVol] = vols{:};

viewVerdictMapsROI(vols, names, "Classic Tikhonov");
