function [vols, names] = loadVerdictMaps(fitDir, ficPattern, matMaps)
%LOADVERDICTMAPS Load VERDICT maps for one fit as medicalVolume objects.
%
%   [vols, names] = loadVerdictMaps(fitDir, ficPattern, matMaps)
%
%   fitDir     - fit folder, e.g. VERDICT_RESULTS/classic_tikhonov. Must hold
%                a DICOM subfolder and outputs.mat.
%   ficPattern - wildcard for the fIC DICOM files, e.g.
%                'fICx1000_Classic_Tikonhov_*.dcm'
%   matMaps    - names of the maps to take from outputs.mat, e.g.
%                ["fEES", "fVASC"]
%
%   vols  - cell array of medicalVolume objects: fIC first, then matMaps
%   names - matching string array of labels
%
%   Every map is clipped to 0–1. The outputs.mat maps share the fIC volume's
%   spatial referencing; they are rearranged to match it by comparing the
%   outputs.mat fIC with the DICOM fIC.

matMaps  = string(matMaps);
dicomDir = fullfile(fitDir, 'DICOM');
matFile  = fullfile(fitDir, 'outputs.mat');
assert(isfolder(dicomDir), 'DICOM folder not found: %s', dicomDir);
assert(isfile(matFile),    'outputs.mat not found: %s', matFile);

%% fIC from DICOM
listing = dir(fullfile(dicomDir, ficPattern));
assert(~isempty(listing), 'No files matching %s in %s', ficPattern, dicomDir);
ficFiles = string(fullfile({listing.folder}, {listing.name}));

% medicalVolume sorts the slices by position and builds the spatial
% referencing from ImagePositionPatient / ImageOrientationPatient.
fICVol = medicalVolume(ficFiles);

% Stored as uint16 from 0 to 1000 (no RescaleSlope), so divide by 1000
fICVol.Voxels = double(fICVol.Voxels) / 1000;

%% Other maps from outputs.mat
S = load(matFile, 'fIC', matMaps{:});

% The DICOM fIC is the .mat fIC clipped to 0–1 and rounded to 3 decimals.
% Find the rearrangement (medicalVolume swaps rows and columns) that makes
% the two agree, then apply it to the other maps.
ficFromMat = round(min(max(S.fIC, 0), 1) * 1000) / 1000;
[toVolume, matchFrac, layoutName] = findLayout(ficFromMat, fICVol.Voxels);
assert(matchFrac > 0.99, ...
    'Could not line up outputs.mat with the DICOM fIC (best match %.1f%% of voxels, "%s").', ...
    100*matchFrac, layoutName);

vols  = cell(1, 1 + numel(matMaps));
names = ["fIC", matMaps];
vols{1} = fICVol;
for k = 1:numel(matMaps)
    vols{k+1} = medicalVolume(toVolume(min(max(S.(matMaps(k)), 0), 1)), fICVol.VolumeGeometry);
end

%% Summary
[~, fitName] = fileparts(fitDir);
fprintf('Loaded %s\n', fitName);
fprintf('  fIC slices      : %d DICOM files\n', numel(ficFiles));
fprintf('  Maps            : %s\n', strjoin(names, ', '));
fprintf('  Volume size     : %s\n', mat2str(size(fICVol.Voxels)));
fprintf('  Voxel spacing   : %s mm\n', mat2str(fICVol.VoxelSpacing, 4));
fprintf('  Layout applied  : %s\n', layoutName);
fprintf('  Alignment check : %.1f%% of fIC voxels match the DICOMs\n', 100*matchFrac);
end

%% Local functions
function [toVolume, bestFrac, bestName] = findLayout(matArray, volVoxels)
% Tries swapping rows/columns and flipping each dimension, and returns the
% rearrangement that makes matArray agree with volVoxels.
bestFrac = -1;
toVolume = @(A) A;
bestName = "no layout with matching size";
for doSwap = [false true]
    for flips = 0:7
        f = @(A) rearrange(A, doSwap, flips);
        B = f(matArray);
        if ~isequal(size(B), size(volVoxels))
            continue
        end
        frac = mean(abs(B(:) - volVoxels(:)) < 1e-6);
        if frac > bestFrac
            bestFrac = frac;
            toVolume = f;
            bestName = layoutLabel(doSwap, flips);
        end
    end
end
end

function A = rearrange(A, doSwap, flips)
if doSwap
    A = permute(A, [2 1 3]);
end
for d = 1:3
    if bitget(flips, d)
        A = flip(A, d);
    end
end
end

function name = layoutLabel(doSwap, flips)
parts = strings(0);
if doSwap, parts(end+1) = "rows/columns swapped"; end
for d = 1:3
    if bitget(flips, d), parts(end+1) = sprintf("dim %d flipped", d); end
end
if isempty(parts), parts = "unchanged"; end
name = strjoin(parts, ", ");
end
