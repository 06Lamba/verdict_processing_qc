function fig = viewVerdictMapsROI(vols, names, figTitle)
%VIEWVERDICTMAPSROI Show VERDICT maps side by side (axial) with a shared ROI.
%
%   viewVerdictMapsROI({fICVol, fEESVol, fVASCVol}, ["fIC", "fEES", "fVASC"], "Classic Tikhonov")
%
%   vols     - cell array of medicalVolume objects on the same voxel grid
%   names    - string array of labels, one per volume
%   figTitle - (optional) label for the window, e.g. the fit name
%
%   - Use the slider to move through the axial slices.
%   - Pick a shape and press "Draw ROI", then draw on the first image:
%       Polygon  - click round the region; double-click (or click the
%                  first point) to close it
%       Freehand - click and drag round the region
%       Circle   - click and drag out from the centre
%       Square   - click and drag from one corner
%     The ROI is copied onto every map.
%   - Drag or reshape the ROI on any map and the others follow.
%   - The median of each map inside the ROI (current slice) is shown above
%     each image, along the bottom of the window, and in the Command Window.
%   - The latest results are also stored in the figure's UserData as a table.

if nargin < 3 || strlength(string(figTitle)) == 0
    figTitle = "VERDICT maps";
end
names = string(names);
nMaps = numel(vols);
assert(numel(names) == nMaps, 'Give one name per volume.');
volSize = size(vols{1}.Voxels);
for k = 2:nMaps
    assert(isequal(size(vols{k}.Voxels), volSize), ...
        '%s is %s but %s is %s.', names(k), mat2str(size(vols{k}.Voxels)), names(1), mat2str(volSize));
end
if ~strcmpi(string(vols{1}.Orientation), "transverse")
    warning('Volume orientation is "%s", so the third dimension may not be axial.', vols{1}.Orientation);
end

nSlices    = volSize(3);
cur        = round(nSlices / 2);
rois       = gobjects(1, nMaps);
isClearing = false;

%% Figure and axes
fig = figure('Name', sprintf('%s - axial', figTitle), 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [80 80 380*nMaps 580]);

axPanel = uipanel(fig, 'Units', 'normalized', 'Position', [0 0.16 1 0.84], ...
    'BorderType', 'none', 'BackgroundColor', 'w');
tl = tiledlayout(axPanel, 1, nMaps, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = gobjects(1, nMaps);
im = gobjects(1, nMaps);
for k = 1:nMaps
    ax(k) = nexttile(tl);
    im(k) = imagesc(ax(k), getSlice(k, cur), [0 1]);
    axis(ax(k), 'image', 'off');
    colormap(ax(k), gray);
    colorbar(ax(k));
    title(ax(k), names(k));
end

%% Controls
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 0.09 0.07 0.04], ...
    'String', 'Slice', 'BackgroundColor', 'w', 'HorizontalAlignment', 'right');
slider = uicontrol(fig, 'Style', 'slider', 'Units', 'normalized', ...
    'Position', [0.09 0.095 0.44 0.04], 'Min', 1, 'Max', max(nSlices, 2), 'Value', cur, ...
    'SliderStep', [1 1] / max(nSlices - 1, 1));
addlistener(slider, 'ContinuousValueChange', @onSlice);
sliceLabel = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.54 0.09 0.09 0.04], 'BackgroundColor', 'w', ...
    'String', sprintf('%d / %d', cur, nSlices));

shapeMenu = uicontrol(fig, 'Style', 'popupmenu', 'Units', 'normalized', ...
    'Position', [0.64 0.095 0.11 0.04], ...
    'String', {'Polygon', 'Freehand', 'Circle', 'Square'});

uicontrol(fig, 'Style', 'pushbutton', 'Units', 'normalized', ...
    'Position', [0.76 0.09 0.11 0.05], 'String', 'Draw ROI', 'Callback', @onDraw);
uicontrol(fig, 'Style', 'pushbutton', 'Units', 'normalized', ...
    'Position', [0.88 0.09 0.10 0.05], 'String', 'Clear ROI', 'Callback', @onClear);

resultsText = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.02 0.01 0.96 0.06], 'BackgroundColor', 'w', 'FontSize', 11, ...
    'HorizontalAlignment', 'left', 'String', 'Press "Draw ROI" and draw on the first image.');

%% Callbacks
    function onSlice(~, ~)
        cur = round(slider.Value);
        for kk = 1:nMaps
            im(kk).CData = getSlice(kk, cur);
        end
        sliceLabel.String = sprintf('%d / %d', cur, nSlices);
        updateStats(false);
    end

    function onDraw(~, ~)
        clearROIs();
        shapes = shapeMenu.String;
        switch shapes{shapeMenu.Value}
            case 'Polygon'
                r = drawpolygon(ax(1), 'Color', 'r');
            case 'Freehand'
                r = drawfreehand(ax(1), 'Color', 'r');
            case 'Circle'
                r = drawcircle(ax(1), 'Color', 'r');
            case 'Square'
                r = drawrectangle(ax(1), 'Color', 'r', ...
                    'AspectRatio', 1, 'FixedAspectRatio', true);
        end
        if ~isvalid(r) || ~isDrawn(r)   % drawing cancelled (Esc)
            if isvalid(r), delete(r); end
            return
        end
        if isa(r, 'images.roi.Rectangle')
            % Make sure it is exactly square, whatever was dragged out
            p = r.Position;
            r.Position = [p(1) p(2) min(p(3:4)) min(p(3:4))];
        end
        rois(1) = r;
        makeROI = str2func(class(r));
        copyArgs = [{'Color', r.Color}, extraArgs(r), shapeArgs(r)];
        for kk = 2:nMaps
            rois(kk) = makeROI(ax(kk), copyArgs{:});
        end
        for kk = 1:nMaps
            addlistener(rois(kk), 'ROIMoved',    @onMoved);
            addlistener(rois(kk), 'DeletingROI', @onDeleted);
        end
        updateStats(true);
    end

    function onMoved(src, ~)
        args = shapeArgs(src);
        for kk = 1:nMaps
            if rois(kk) ~= src
                for a = 1:2:numel(args)
                    rois(kk).(args{a}) = args{a+1};
                end
            end
        end
        updateStats(true);
    end

    function onDeleted(~, ~)
        % Deleting the ROI on one map (right-click > Delete) removes them all
        if isClearing, return; end
        clearROIs();
        updateStats(false);
    end

    function onClear(~, ~)
        clearROIs();
        updateStats(false);
    end

%% Helpers
    function args = shapeArgs(r)
        % The properties that define an ROI's shape and position
        if isa(r, 'images.roi.Circle')
            args = {'Center', r.Center, 'Radius', r.Radius};
        else
            args = {'Position', r.Position};
        end
    end

    function args = extraArgs(r)
        % Settings a copied ROI needs so it behaves like the original
        if isa(r, 'images.roi.Rectangle')
            args = {'AspectRatio', 1, 'FixedAspectRatio', true};
        else
            args = {};
        end
    end

    function tf = isDrawn(r)
        if isa(r, 'images.roi.Circle')
            tf = ~isempty(r.Center) && r.Radius > 0;
        else
            tf = ~isempty(r.Position);
        end
    end

    function img = getSlice(k, s)
        % medicalVolume stores voxels with rows and columns swapped relative
        % to the DICOM pixel layout; transposing back gives the standard
        % axial (radiological) view, as shown in a DICOM viewer.
        img = vols{k}.Voxels(:, :, s).';
    end

    function tf = roiExists(r)
        tf = ~isa(r, 'matlab.graphics.GraphicsPlaceholder') && isvalid(r);
    end

    function clearROIs()
        isClearing = true;
        for kk = 1:nMaps
            if roiExists(rois(kk))
                delete(rois(kk));
            end
        end
        rois = gobjects(1, nMaps);
        isClearing = false;
    end

    function updateStats(printIt)
        if ~roiExists(rois(1))
            for kk = 1:nMaps
                title(ax(kk), names(kk));
            end
            resultsText.String = 'Press "Draw ROI" and draw on the first image.';
            fig.UserData = [];
            return
        end
        mask = createMask(rois(1), im(1));   % same grid for every map
        nVox = nnz(mask);
        meds = nan(1, nMaps);
        for kk = 1:nMaps
            sliceData = im(kk).CData;
            meds(kk)  = median(sliceData(mask), 'omitnan');
            title(ax(kk), [names(kk); sprintf("median = %.3f", meds(kk))]);
        end
        summary = sprintf('%s  |  Slice %d  |  ROI %d voxels  |  %s', figTitle, cur, nVox, ...
            strjoin(compose("%s %.3f", names(:), meds(:)), '  |  '));
        resultsText.String = summary;
        fig.UserData = array2table(meds, 'VariableNames', cellstr(names));
        fig.UserData.Slice   = cur;
        fig.UserData.NVoxels = nVox;
        if printIt
            fprintf('%s\n', summary);
        end
    end
end
