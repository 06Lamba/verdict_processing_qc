%% verdict_fast_lsq_roi.m
% VERDICT ROI analysis for the fast least-squares fit:
%   1. Asks you to choose the VERDICT_RESULTS folder.
%   2. Loads fIC from the fICx1000_Short_LSq DICOMs, and fEES from
%      outputs.mat, as medicalVolume objects (loadVerdictMaps.m).
%      This fit has no fVASC (it is all zeros in outputs.mat).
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

fitDir = fullfile(verdictDir, 'fast_lsq');
assert(isfolder(fitDir), ...
    'There is no fast_lsq folder in %s. Select the VERDICT_RESULTS folder that contains it.', verdictDir);

%% Load the maps and open the viewer
[vols, names] = loadVerdictMaps(fitDir, 'fICx1000_Short_LSq_*.dcm', "fEES");
[fICVol, fEESVol] = vols{:};

viewVerdictMapsROI(vols, names, "Fast LSq");
