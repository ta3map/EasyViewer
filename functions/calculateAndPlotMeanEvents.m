function [mean_f, calculation_result] = calculateAndPlotMeanEvents(sourceType, opts)
if nargin < 1
    sourceType = 'events'; % обратная совместимость
end
if nargin < 2
    opts = struct();
end
fprintf('Please wait...\n');
% Инициализация переменных
global Fs N time ch_inxs  
global shiftCoeff
global lfp_file hd spks
global matFilePath
global timeUnitFactor 
global events 
global newFs
global time_back time_forward
global std_coef binsize % спайки/CSD
global visualSettings
global csd_avaliable filter_avaliable filterSettings
global channelTable csd_smooth_coef csd_contrast_coef csd_contrast_is_display
global csd_split_by_channel_gaps
global lfpVar 
global mean_group_ch
global app_path evfilename offsets
global calculation_result
global art_rem_settings
global stims
global t_mean_profile
global wb
global matFileName
global axes_background_color
global meanControlsState

meanWasCanceled = false;
meanEventsProcessed = 0;
meanEventsTotal = 0;

wbCreatedHere = isempty(wb) || ~isvalid(wb);
if wbCreatedHere
    wb = createCancelableWaitbar(0.10, 'Preparing mean trace...', 'Mean Events');
else
    setappdata(wb, 'canceling', 0);
    waitbar(0.10, wb, 'Preparing mean trace...');
end
drawnow;

if strcmp(sourceType, 'stimuli')
    params.timePoints = stims;
    if isempty(evfilename) || strcmp(evfilename, '')
        if ~isempty(matFileName) && ~strcmp(matFileName, '')
            local_evfilename = matFileName;
        else
            local_evfilename = 'stimuli';
        end
    else
        local_evfilename = evfilename;
    end
    figureName = 'Mean Stimulus Data';
else
    params.timePoints = events;
    local_evfilename = evfilename;
    figureName = 'Mean Event Data';
end
totalTimePoints = numel(params.timePoints);
if isfield(opts, 'startIndex') || isfield(opts, 'endIndex')
    startIndex = 1;
    endIndex = totalTimePoints;
    if isfield(opts, 'startIndex')
        startIndex = round(double(opts.startIndex));
    end
    if isfield(opts, 'endIndex')
        endIndex = round(double(opts.endIndex));
    end
    validRange = totalTimePoints >= 1 && startIndex >= 1 && endIndex <= totalTimePoints && startIndex <= endIndex;
    if ~validRange
        error('Invalid mean index range [%d, %d]. Available range: [1, %d].', startIndex, endIndex, totalTimePoints);
    end
    params.timePoints = params.timePoints(startIndex:endIndex);
end

[mat_file_folder, original_filename, ~] = fileparts(matFilePath);

channelSettings = buildChannelSettingsTable();
activeChannels = find([channelSettings{:, 2}]);
ch_inxs = activeChannels(:)';
params.ch_inxs = ch_inxs;
params.read_ch = ch_inxs;
if isfield(opts, 'csd_split_by_channel_gaps')
    csd_split_by_channel_gaps = logical(opts.csd_split_by_channel_gaps);
end
params.csd_split_by_channel_gaps = csd_split_by_channel_gaps;
buildFigure = ~isfield(opts, 'buildFigure') || logical(opts.buildFigure);
if isfield(opts, 'tiledlayoutSize') && ~isempty(opts.tiledlayoutSize)
    tiledRows = opts.tiledlayoutSize(1);
    tiledCols = opts.tiledlayoutSize(2);
else
    tiledRows = 1;
    tiledCols = 1;
end
% Определяем временное окно для усреднения на основе xLimits
if isfield(opts, 'meanWindow') && ~isempty(opts.meanWindow)
    params.meanWindow = double(opts.meanWindow);
elseif isfield(opts, 'xLimitsSec') && numel(opts.xLimitsSec) == 2
    xLimitsSec = double(opts.xLimitsSec(:)');
    params.meanWindow = max(abs(xLimitsSec)) * 2;
else
    xLimitsSec = [-time_back, time_forward];
    params.meanWindow = max(abs(xLimitsSec)) * 2;
end
if ~isfinite(params.meanWindow) || params.meanWindow <= 0
    error('calculateAndPlotMeanEvents:invalidWindow', 'Mean window must be a positive number of seconds.');
end
if ~isempty(Fs) && Fs > 0 && round(params.meanWindow * Fs) < 2
    error('calculateAndPlotMeanEvents:windowTooShort', ...
        'Mean window %.6g s contains fewer than two samples at %g Hz.', params.meanWindow, Fs);
end
params.hd = hd;
params.sourceType = sourceType;
params.channelSettings = channelSettings;
params.Fs = Fs;
params.lfp_file = lfp_file;
params.N = N;
params.read_ch = ch_inxs;
params.filter_enabled = filter_avaliable;
params.newFs = newFs;
params.filterSettings = filterSettings;
params.stims = stims;
params.artifact_interp_method = art_rem_settings.interp_method;
params.wb = wb;
params.progress = struct('fracLo', 0.15, 'fracHi', 0.85);
params.showWaitbar = isempty(wb) || ~isvalid(wb);
params.time = time;
params.binsize = binsize;
params.spk_threshold = std_coef;
params.spks = spks;
if isfield(opts, 'shiftCoeff')
    params.shiftCoeff = double(opts.shiftCoeff);
else
    params.shiftCoeff = shiftCoeff;
end
params.titlename = local_evfilename;
if isfield(opts, 'show_spikes')
    params.show_spikes = logical(opts.show_spikes);
else
    params.show_spikes = visualSettings.show_spikes;
end
if isfield(opts, 'show_CSD')
    params.show_CSD = logical(opts.show_CSD);
else
    params.show_CSD = visualSettings.show_CSD;
end
params.csd_smooth_coef = csd_smooth_coef;
params.csd_contrast_coef = csd_contrast_coef;
params.csd_active = csd_avaliable(ch_inxs);
params.timeUnitFactor = timeUnitFactor;
params.lfpVar = lfpVar;
params.mean_group_ch = mean_group_ch;
params.t_profile = t_mean_profile;

% Определение параметров удаления артефакта: приоритет у параметров из opts
if isfield(opts, 'removeArtifact')
    params.remove_artifact = strcmp(sourceType, 'stimuli') && logical(opts.removeArtifact);
    if isfield(opts, 'artifactWindow_ms')
        artifact_window_ms = opts.artifactWindow_ms;
    else
        artifact_window_ms = art_rem_settings.artifact_window_ms;
    end
else
    params.remove_artifact = strcmp(sourceType, 'stimuli') && art_rem_settings.artifact_window_ms > 0;
    artifact_window_ms = art_rem_settings.artifact_window_ms;
end
params.artifact_window_ms = artifact_window_ms;
if isfield(opts, 'autoScale')
    params.autoScale = logical(opts.autoScale);
else
    params.autoScale = false;
end
if isfield(opts, 'xLimitsSec') && numel(opts.xLimitsSec) == 2
    xLimitsSec = double(opts.xLimitsSec(:)');
    params.customXLimits = xLimitsSec * timeUnitFactor;
    params.customXLimitsSec = xLimitsSec;
else
    params.customXLimits = [];
    params.customXLimitsSec = [];
end
if isfield(opts, 'showOriginalTraces')
    params.showOriginalTraces = logical(opts.showOriginalTraces);
else
    params.showOriginalTraces = false;
end
if isfield(opts, 'removeBaseline')
    params.removeBaseline = logical(opts.removeBaseline);
else
    params.removeBaseline = false;
end
if isfield(opts, 'SmoothingKernel_s')
    params.SmoothingKernel_s = opts.SmoothingKernel_s;
end
if isfield(opts, 'SubtractMean')
    params.SubtractMean = logical(opts.SubtractMean);
else
    params.SubtractMean = false;
end
if isfield(opts, 'csd_hp_cutoff_hz')
    params.csd_hp_cutoff_hz = max(0, double(opts.csd_hp_cutoff_hz));
else
    params.csd_hp_cutoff_hz = 100;
end
if isfield(opts, 'csd_baseline_boundary_sec') && isscalar(opts.csd_baseline_boundary_sec)
    params.csd_baseline_boundary_sec = double(opts.csd_baseline_boundary_sec);
    params.csd_baseline_boundary = params.csd_baseline_boundary_sec * timeUnitFactor;
else
    if ~isempty(params.customXLimits) && numel(params.customXLimits) == 2
        params.csd_baseline_boundary = params.customXLimits(1) / 2;
    else
        params.csd_baseline_boundary = (-time_back * timeUnitFactor) / 2;
    end
    params.csd_baseline_boundary_sec = params.csd_baseline_boundary / timeUnitFactor;
end
if isfield(opts, 'hpFilterEnabled')
    params.hpFilterEnabled = logical(opts.hpFilterEnabled);
else
    params.hpFilterEnabled = true;
end
if isfield(opts, 'baselineEnabled')
    params.baselineEnabled = logical(opts.baselineEnabled);
else
    params.baselineEnabled = true;
end

if params.remove_artifact && params.show_spikes
    win_r = round(artifact_window_ms * (Fs/1000));
    stim_inxs = ClosestIndex(stims, time, true);
    params.spks = maskSpikesInStimWindows(params.spks, time, stim_inxs, win_r);
end

drawnow;
if isWaitbarCanceled(wb)
    meanWasCanceled = true;
    fprintf('Mean events stopped by user.\n');
    closeMeanEventsWaitbar(wb, wbCreatedHere, meanWasCanceled);
    mean_f = [];
    calculation_result = [];
    return;
end

[params.meanData, params.originalEventsData, meanWasCanceled, meanEventsProcessed, params.processedTimePoints] = ...
    accumulateMeanEventWindows(params);
meanEventsTotal = numel(params.timePoints);
params.nProcessedEvents = meanEventsProcessed;
params.totalEvents = meanEventsTotal;
params.wasCanceled = meanWasCanceled;

if meanEventsProcessed == 0
    if meanWasCanceled
        fprintf('Mean events stopped by user.\n');
    end
    closeMeanEventsWaitbar(wb, wbCreatedHere, meanWasCanceled);
    mean_f = [];
    calculation_result = [];
    if meanWasCanceled
        return;
    end
    error('accumulateMeanEventWindows:noData', 'No event data available for mean trace.');
end

if ~isempty(wb) && isvalid(wb)
    waitbar(0.90, wb, 'Rendering mean trace...');
    drawnow;
end

renderBothModes = params.show_CSD && params.show_spikes;
if renderBothModes
    params_csd = params;
    params_csd.show_CSD = true;
    params_csd.show_spikes = false;
    params_csd = createRenderParams(params_csd, [0, 0]);
    [mean_f_csd, calculation_result_csd] = plotMeanEvents(params_csd);
    [mean_f_csd, calculation_result_csd] = finalizeMeanFigure(mean_f_csd, calculation_result_csd, ' [CSD]', false);

    params_mua = params;
    params_mua.show_CSD = false;
    params_mua.show_spikes = true;
    params_mua = createRenderParams(params_mua, [36, -36]);
    [mean_f_mua, calculation_result_mua] = plotMeanEvents(params_mua);
    [mean_f_mua, calculation_result_mua] = finalizeMeanFigure(mean_f_mua, calculation_result_mua, ' [MUA]', false);

    mean_f = [mean_f_csd, mean_f_mua];
    calculation_result = struct('csd', calculation_result_csd, 'mua', calculation_result_mua);
else
    params = createRenderParams(params, [0, 0]);
    [mean_f, calculation_result] = plotMeanEvents(params);
    [mean_f, calculation_result] = finalizeMeanFigure(mean_f, calculation_result, '', true);
end

if meanWasCanceled
    fprintf('Mean events stopped by user.\n');
else
    fprintf('Mean events calculated.\n');
end
closeMeanEventsWaitbar(wb, wbCreatedHere, meanWasCanceled);
if buildFigure && exist('mean_f', 'var') && ~isempty(mean_f)
    figList = mean_f(isgraphics(mean_f));
    for figIdx = 1:numel(figList)
        set(figList(figIdx), 'Visible', 'on');
    end
end

if ~buildFigure
    return
end

function paramsOut = createRenderParams(paramsIn, positionShift)
paramsOut = paramsIn;
if buildFigure
    paramsOut.figure = figure('Name', figureName, 'Tag', 'meanSignalResult', 'Visible', 'off', ...
        'MenuBar', 'none', 'ToolBar', 'figure');
else
    paramsOut.figure = figure('Name', figureName, 'Tag', 'meanSignalResult', 'Visible', 'off', ...
        'MenuBar', 'none', 'ToolBar', 'figure');
end
basePosition = [32, 64, 1120, 820];
paramsOut.figure.Position = basePosition + [positionShift(1), positionShift(2), 0, 0];
set(paramsOut.figure, 'WindowButtonMotionFcn', []);

hToolbar = findall(paramsOut.figure, 'Type', 'uitoolbar');
if ~isempty(hToolbar)
    set(hToolbar, 'Visible', 'off');
end
plotContainerBottom = 0.06;
paramsOut.plotContainer = uipanel('Parent', paramsOut.figure, ...
    'Tag', 'mean_plot_container', ...
    'Units', 'normalized', ...
    'Position', [0, plotContainerBottom, 1, 1 - plotContainerBottom], ...
    'BorderType', 'none');
setappdata(paramsOut.figure, 'meanPlotContainer', paramsOut.plotContainer);
paramsOut.axesContainer = uipanel('Parent', paramsOut.plotContainer, ...
    'Tag', 'mean_axes_container', ...
    'Units', 'normalized', ...
    'Position', [0.02, 0.08, 0.96, 0.90], ...
    'BorderType', 'none');
setappdata(paramsOut.figure, 'meanAxesContainer', paramsOut.axesContainer);
paramsOut.tiledlayout = tiledlayout(paramsOut.plotContainer, tiledRows, tiledCols, 'TileSpacing', 'compact', 'Padding', 'compact');
set(paramsOut.tiledlayout, 'Visible', 'off');
end

function [figureHandleOut, calculationResultOut] = finalizeMeanFigure(meanFigureIn, calculationResultIn, nameSuffix, drawRangeLabels)
figureHandleOut = meanFigureIn;
calculationResultOut = calculationResultIn;

if strcmp(sourceType, 'stimuli')
    figureHandleOut.Name = [figureName, ': ', local_evfilename, ' (', formatMeanEventsCountLabel('stimuli'), ')', nameSuffix];
else
    figureHandleOut.Name = [figureName, ': ', local_evfilename, ' (', formatMeanEventsCountLabel('events'), ')', nameSuffix];
end

bgHex = axes_background_color;
if isempty(bgHex)
    bgHex = '#FFFFFF';
end
bgRgb = hex2rgb_meanEvents(bgHex);
axesHandles = findobj(figureHandleOut, 'Type', 'axes');
for iAx = 1:numel(axesHandles)
    axh = axesHandles(iAx);
    if isprop(axh, 'Color')
        set(axh, 'Color', bgRgb);
    end
end

if ~isempty(params.customXLimits)
    Xlims = params.customXLimits;
else
    Xlims = [-time_back, time_forward]*timeUnitFactor;
end
xlim(Xlims)
calculationResultOut.xLimits = Xlims;
calculationResultOut.xLimitsSec = Xlims / timeUnitFactor;

if ~buildFigure
    close(figureHandleOut);
    figureHandleOut = [];
    return
end

numChannels = numel(calculationResultOut.ch_inxs);
chIdx = calculationResultOut.ch_inxs(:)';
plotOffsets = zeros(1, numChannels);
for p = 1:numChannels
    plotOffsets(p) = -(p-1) * params.shiftCoeff;
end
y_pixel_size = 768;
y_tick_min_pixel_size = 32;
[chRanges, chRangesOffsets, chRangeIndexes] = calculateChRanges(plotOffsets, params.shiftCoeff, calculationResultOut.meanData, ...
    numChannels, calculationResultOut.scalingCoefficients(chIdx), y_pixel_size, y_tick_min_pixel_size);

if isfield(calculationResultOut, 'baseline_medians')
    baseline_medians = calculationResultOut.baseline_medians;
    for ch_inx = 1:numChannels
        ch_mask = chRangeIndexes == ch_inx;
        chRanges(ch_mask) = chRanges(ch_mask) + baseline_medians(ch_inx) / calculationResultOut.scalingCoefficients(chIdx(ch_inx));
        chRangesOffsets(ch_mask) = chRangesOffsets(ch_mask) + baseline_medians(ch_inx);
    end
end

if drawRangeLabels
    rangesTimeTicks = Xlims(1)+zeros(size(chRangesOffsets)) + 0.02*(Xlims(end) - Xlims(1));
    rangesTimeLabels = Xlims(1)+zeros(size(chRangesOffsets)) + 0.005*(Xlims(end) - Xlims(1));
    colors_in = channelSettings(:, 4)';
    colors_in_selected = colors_in(chIdx);
    ch_inx = 0;
    for color = colors_in_selected
        ch_inx = ch_inx+1;
        group_index = ch_inx == chRangeIndexes;
        text(rangesTimeTicks(group_index), chRangesOffsets(group_index), num2str(chRanges(group_index)', '%.2f'), 'color', color{:}, 'BackgroundColor', 'none')
        scatter(rangesTimeLabels(group_index), chRangesOffsets(group_index), [], 'Marker', '_', 'MarkerEdgeColor', color{:})
    end
end

ax = findobj(figureHandleOut, 'Type', 'axes', '-not', 'Tag', 'legend');
if ~isempty(ax)
    mainAx = [];
    for iAx = 1:numel(ax)
        xLbl = get(get(ax(iAx), 'XLabel'), 'String');
        if ischar(xLbl) && strcmp(xLbl, 'Time')
            mainAx = ax(iAx);
            break
        end
    end
    if isempty(mainAx)
        mainAx = ax(1);
    end
    if visualSettings.show_full_signal
        pl_meanData = calculationResultOut.meanData .* reshape(calculationResultOut.scalingCoefficients(chIdx), 1, []);
        data_with_offsets = pl_meanData + plotOffsets;
        yMin = min(data_with_offsets(:));
        yMax = max(data_with_offsets(:));
        margin = (yMax - yMin) * 0.05;
        Ylims = [yMin - margin, yMax + margin];
    elseif isfield(calculationResultOut, 'baseline_medians')
        baseline_medians = calculationResultOut.baseline_medians;
        minOffset = min(plotOffsets);
        maxOffset = max(plotOffsets);
        minBaseline = min(baseline_medians);
        maxBaseline = max(baseline_medians);
        Ylims = [min([chRangesOffsets(:); minOffset + minBaseline]) - params.shiftCoeff*0.2, ...
                 max([chRangesOffsets(:); maxOffset + maxBaseline]) + params.shiftCoeff*0.2];
    else
        Ylims = [min(chRangesOffsets)-params.shiftCoeff*0.5, max(chRangesOffsets)+params.shiftCoeff*0.5];
    end
    ylim(mainAx, Ylims);
    for iAx = 1:numel(ax)
        if ax(iAx) ~= mainAx
            ylim(ax(iAx), Ylims);
        end
    end
end

xline(0, 'r:');
save_btn_coords = [5, 5, 40, 25];
reset_btn_coords = [5, 33, 40, 25];
savebutton = uicontrol('Parent', figureHandleOut, 'Style', 'pushbutton', 'String', 'Save', ...
    'Visible', 'on', 'Position', save_btn_coords, 'Callback', @SaveClb);
resetbutton = uicontrol('Parent', figureHandleOut, 'Style', 'pushbutton', 'String', 'Reset', ...
    'Visible', 'on', 'Position', reset_btn_coords, 'Callback', @ResetClb);
btnIcon(savebutton, fullfile(getAssetsPath(), 'data-storage.png'), false)
contrast_text_coords = [55, 7, 70, 20];
contrast_edit_coords = [120, 7, 40, 20];
contrast_slider_coords = [162, 9, 70, 18];
hp_text_coords = [280, 7, 38, 20];
hp_edit_coords = [318, 7, 45, 20];
hp_slider_coords = [365, 9, 70, 18];
hp_active_checkbox_coords = [262, 9, 16, 18];
baseline_active_checkbox_coords = [434, 9, 16, 18];
baseline_text_coords = [450, 7, 55, 20];
baseline_edit_coords = [490, 7, 50, 20];
baseline_slider_coords = [543, 9, 70, 18];
smooth_text_coords = [618, 7, 41, 20];
smooth_edit_coords = [657, 7, 41, 20];
smooth_slider_coords = [705, 9, 70, 18];
xmin_text_coords = [787, 7, 32, 20];
xmin_edit_coords = [817, 7, 38, 20];
xmax_text_coords = [857, 7, 32, 20];
xmax_edit_coords = [893, 7, 38, 20];
zmin_text_coords = [940, 7, 32, 20];
zmin_edit_coords = [970, 7, 42, 20];
zmax_text_coords = [1016, 7, 32, 20];
zmax_edit_coords = [1046, 7, 42, 20];
mua_trace_checkbox_coords = [600, 33, 95, 20];
lfp_spacing_text_coords = [250, 33, 78, 20];
lfp_spacing_edit_coords = [326, 33, 44, 20];
lfp_spacing_slider_coords = [372, 35, 86, 18];
secondary_axes_checkbox_coords = [468, 33, 120, 20];
contrastCoefMin = 10;
contrastCoefMax = 250;
contrastSliderMax = 100;
hpSliderMax = 100;
minHpCutoff = 0.01;
baselineSliderMax = 100;
smoothSigmaMin = 0;
smoothSigmaMax = 5;
smoothSliderMax = 100;
shiftSliderMax = 100;
minShiftSpacing = 1;
maxShiftSpacing = max(1000, params.shiftCoeff * 4);
contrastLabel = [];
contrastEdit = [];
contrastSlider = [];
hpLabel = [];
hpEdit = [];
hpSlider = [];
hpActiveCheckbox = [];
hpFilterEnabled = true;
baselineEnabled = true;
baselineLabel = [];
baselineEdit = [];
baselineSlider = [];
baselineActiveCheckbox = [];
smoothLabel = [];
smoothEdit = [];
smoothSlider = [];
lfpSpacingLabel = [];
lfpSpacingEdit = [];
lfpSpacingSlider = [];
secondaryAxesCheckbox = [];
xMinLabel = [];
xMinEdit = [];
xMaxLabel = [];
xMaxEdit = [];
zMinLabel = [];
zMinEdit = [];
zMaxLabel = [];
zMaxEdit = [];
muaTraceWhiteCheckbox = [];
useWhiteTracesInMua = true;
refreshDebounceTimer = [];
refreshDebounceDelay = 0.18;
defaultXlims = Xlims;
currentXlims = Xlims;
currentZlims = [];
currentShiftSpacing = params.shiftCoeff;
showSecondaryAxes = true;
currentHpCutoff = 100;
currentBaselineBoundary = currentXlims(1) / 2;
currentContrastPercent = normalizeCsdContrastCoef(csd_contrast_coef);
currentHeatmapSmoothSigma = defaultHeatmapSmoothSigma();
if isfield(calculationResultOut, 'csd_hp_cutoff_hz')
    currentHpCutoff = calculationResultOut.csd_hp_cutoff_hz;
end
if isfield(calculationResultOut, 'csd_baseline_boundary')
    currentBaselineBoundary = calculationResultOut.csd_baseline_boundary;
end
if isfield(calculationResultOut, 'hpFilterEnabled')
    hpFilterEnabled = logical(calculationResultOut.hpFilterEnabled);
end
if isfield(calculationResultOut, 'baselineEnabled')
    baselineEnabled = logical(calculationResultOut.baselineEnabled);
end
maxHpCutoff = 500;
restoreMeanControlsState();
currentContrastPercent = normalizeCsdContrastCoef(csd_contrast_coef);
[contrastCenter, contrastHalfSpan] = resolveContrastBaseline();
createContrastControls();
createPreCsdControls();

function SaveClb(~,~)
    [file, path] = uiputfile(...
        {'*.png',  'PNG image (*.png)'; ...
         '*.fig',  'MATLAB figure (*.fig)'; ...
         '*.pdf',  'PDF file (*.pdf)'; ...
         '*.eps',  'EPS file (*.eps)'; ...
         '*.*',    'All Files (*.*)'; ...
         '*.mean', 'Mean data (*.mean)'}, ...
        'Save file name', fullfile(mat_file_folder, [local_evfilename '_mean']));
    if isequal(file, 0) || isequal(path, 0)
        disp('User pressed cancel');
        return
    end

    filename = fullfile(path, file);
    [~, ~, ext] = fileparts(filename);

    switch lower(ext)
        case '.mean'
            data_to_save = calculationResultOut;
            save(filename, '-struct', 'data_to_save');
            save(filename, 'original_filename', '-append');
            disp(['Data saved to ', filename]);
        case '.fig'
            fclose('all');
            drawnow;
            deleteSaveButton_meanEvents();
            restoreSaveBtn = onCleanup(@() createSaveButton_meanEvents());
            savefig(figureHandleOut, filename, 'compact');
            disp(['Figure saved to ', filename]);
        case {'.pdf', '.eps', '.png'}
            saveMeanFigureImage(figureHandleOut, filename);
            disp(['Image saved to ', filename]);
        otherwise
            saveas(figureHandleOut, filename);
            disp(['Saved to ', filename]);
    end
end

function ResetClb(~, ~)
    userChoice = questdlg('Reset Mean controls to defaults?', 'Reset controls', 'Yes', 'No', 'No');
    if ~strcmp(userChoice, 'Yes')
        return
    end
    currentXlims = defaultXlims;
    currentZlims = [];
    currentContrastPercent = 100;
    csd_contrast_coef = 100;
    csd_contrast_is_display = true;
    currentHpCutoff = 100;
    currentBaselineBoundary = defaultXlims(1) / 2;
    hpFilterEnabled = true;
    baselineEnabled = true;
    useWhiteTracesInMua = true;
    currentHeatmapSmoothSigma = defaultHeatmapSmoothSigma();
    currentShiftSpacing = params.shiftCoeff;
    syncPreCsdControls();
    applyCurrentColormap();
    applyXlimToAxes();
    saveMeanControlsState();
    saveChannelSettings('csd_contrast_coef', 'csd_contrast_is_display');
    requestDebouncedRefresh();
end

function deleteSaveButton_meanEvents()
if ~isempty(resetbutton) && isgraphics(resetbutton, 'uicontrol')
    delete(resetbutton);
end
if ~isempty(savebutton) && isgraphics(savebutton, 'uicontrol')
    delete(savebutton);
end
deleteContrastControls();
deletePreCsdControls();
end

function createSaveButton_meanEvents()
if ~isgraphics(figureHandleOut, 'figure')
    return
end
savebutton = uicontrol('Parent', figureHandleOut, 'Style', 'pushbutton', 'String', 'Save', ...
    'Visible', 'on', 'Position', save_btn_coords, 'Callback', @SaveClb);
resetbutton = uicontrol('Parent', figureHandleOut, 'Style', 'pushbutton', 'String', 'Reset', ...
    'Visible', 'on', 'Position', reset_btn_coords, 'Callback', @ResetClb);
btnIcon(savebutton, fullfile(getAssetsPath(), 'data-storage.png'), false)
createContrastControls();
createPreCsdControls();
end

function createContrastControls()
if contrastHalfSpan <= 0
    return
end
initialCoef = currentContrastPercent;
initialSliderValue = sliderFromCoef(initialCoef);
contrastLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'Contrast, %', ...
    'Position', contrast_text_coords, 'HorizontalAlignment', 'left');
contrastEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', 'String', num2str(initialCoef, '%.3g'), ...
    'BackgroundColor', 'white', 'Position', contrast_edit_coords, 'Callback', @ContrastEditClb);
contrastSlider = uicontrol('Parent', figureHandleOut, 'Style', 'slider', 'Min', 0, 'Max', contrastSliderMax, ...
    'Value', initialSliderValue, 'Position', contrast_slider_coords, 'Callback', @ContrastSliderClb);
if isempty(currentZlims) || numel(currentZlims) ~= 2 || any(~isfinite(currentZlims)) || currentZlims(1) >= currentZlims(2)
    applyContrast(initialCoef);
else
    applyZlimToAxes();
end
end

function deleteContrastControls()
if ~isempty(contrastLabel) && isgraphics(contrastLabel, 'uicontrol')
    delete(contrastLabel);
end
if ~isempty(contrastEdit) && isgraphics(contrastEdit, 'uicontrol')
    delete(contrastEdit);
end
if ~isempty(contrastSlider) && isgraphics(contrastSlider, 'uicontrol')
    delete(contrastSlider);
end
contrastLabel = [];
contrastEdit = [];
contrastSlider = [];
end

function createPreCsdControls()
currentHpCutoff = clampHp(currentHpCutoff);
currentShiftSpacing = clampShiftSpacing(currentShiftSpacing);
hpLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'HP, Hz', ...
    'Position', hp_text_coords, 'HorizontalAlignment', 'left');
hpEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', sprintf('%.2f', currentHpCutoff), 'BackgroundColor', 'white', ...
    'Position', hp_edit_coords, 'Callback', @HpEditClb);
hpSlider = uicontrol('Parent', figureHandleOut, 'Style', 'slider', ...
    'Min', 0, 'Max', hpSliderMax, 'Value', hpSliderFromValue(currentHpCutoff), ...
    'Position', hp_slider_coords, 'Callback', @HpSliderClb);
hpActiveCheckbox = uicontrol('Parent', figureHandleOut, 'Style', 'checkbox', ...
    'String', '', 'Value', double(hpFilterEnabled), ...
    'Position', hp_active_checkbox_coords, 'Callback', @HpActiveCheckboxClb);

baselineActiveCheckbox = uicontrol('Parent', figureHandleOut, 'Style', 'checkbox', ...
    'String', '', 'Value', double(baselineEnabled), ...
    'Position', baseline_active_checkbox_coords, 'Callback', @BaselineActiveCheckboxClb);
baselineLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'Base to', ...
    'Position', baseline_text_coords, 'HorizontalAlignment', 'left');
baselineEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', num2str(currentBaselineBoundary, '%.3g'), 'BackgroundColor', 'white', ...
    'Position', baseline_edit_coords, 'Callback', @BaselineEditClb);
baselineSlider = uicontrol('Parent', figureHandleOut, 'Style', 'slider', ...
    'Min', 0, 'Max', baselineSliderMax, 'Value', baselineSliderFromValue(currentBaselineBoundary), ...
    'Position', baseline_slider_coords, 'Callback', @BaselineSliderClb);
smoothLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'Smooth', ...
    'Position', smooth_text_coords, 'HorizontalAlignment', 'left');
smoothEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', num2str(currentHeatmapSmoothSigma, '%.3g'), 'BackgroundColor', 'white', ...
    'Position', smooth_edit_coords, 'Callback', @SmoothEditClb);
smoothSlider = uicontrol('Parent', figureHandleOut, 'Style', 'slider', ...
    'Min', 0, 'Max', smoothSliderMax, 'Value', smoothSliderFromValue(currentHeatmapSmoothSigma), ...
    'Position', smooth_slider_coords, 'Callback', @SmoothSliderClb);

xMinLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'X min', ...
    'Position', xmin_text_coords, 'HorizontalAlignment', 'left');
xMinEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', num2str(currentXlims(1), '%.6g'), 'BackgroundColor', 'white', ...
    'Position', xmin_edit_coords, 'Callback', @XlimEditClb);
xMaxLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'X max', ...
    'Position', xmax_text_coords, 'HorizontalAlignment', 'left');
xMaxEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', num2str(currentXlims(2), '%.6g'), 'BackgroundColor', 'white', ...
    'Position', xmax_edit_coords, 'Callback', @XlimEditClb);
zMinLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'Z min', ...
    'Position', zmin_text_coords, 'HorizontalAlignment', 'left');
zMinEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', '', 'BackgroundColor', 'white', ...
    'Position', zmin_edit_coords, 'Callback', @ZlimEditClb);
zMaxLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'Z max', ...
    'Position', zmax_text_coords, 'HorizontalAlignment', 'left');
zMaxEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', '', 'BackgroundColor', 'white', ...
    'Position', zmax_edit_coords, 'Callback', @ZlimEditClb);
muaTraceWhiteCheckbox = uicontrol('Parent', figureHandleOut, 'Style', 'checkbox', ...
    'String', 'white traces', 'Value', double(useWhiteTracesInMua), ...
    'Position', mua_trace_checkbox_coords, 'Callback', @MuaTraceWhiteCheckboxClb);
lfpSpacingLabel = uicontrol('Parent', figureHandleOut, 'Style', 'text', 'String', 'LFP gap', ...
    'Position', lfp_spacing_text_coords, 'HorizontalAlignment', 'left');
lfpSpacingEdit = uicontrol('Parent', figureHandleOut, 'Style', 'edit', ...
    'String', num2str(currentShiftSpacing, '%.6g'), 'BackgroundColor', 'white', ...
    'Position', lfp_spacing_edit_coords, 'Callback', @LfpSpacingEditClb);
lfpSpacingSlider = uicontrol('Parent', figureHandleOut, 'Style', 'slider', ...
    'Min', 0, 'Max', shiftSliderMax, 'Value', shiftSliderFromValue(currentShiftSpacing), ...
    'Position', lfp_spacing_slider_coords, 'Callback', @LfpSpacingSliderClb);
secondaryAxesCheckbox = uicontrol('Parent', figureHandleOut, 'Style', 'checkbox', ...
    'String', 'Profile', 'Value', double(showSecondaryAxes), ...
    'Position', secondary_axes_checkbox_coords, 'Callback', @SecondaryAxesCheckboxClb);
set(muaTraceWhiteCheckbox, 'Visible', ternaryVisibility(isfield(calculationResultOut, 'show_spikes') && calculationResultOut.show_spikes && ...
    (~isfield(calculationResultOut, 'show_CSD') || ~calculationResultOut.show_CSD)));

syncPreCsdControls();
applyCurrentColormap();
applyXlimToAxes();
refreshCsdWithPreprocessing();
end

function deletePreCsdControls()
cancelDebouncedRefresh();
handles = {hpLabel, hpEdit, hpSlider, hpActiveCheckbox, baselineActiveCheckbox, baselineLabel, baselineEdit, baselineSlider, smoothLabel, smoothEdit, smoothSlider, xMinLabel, xMinEdit, xMaxLabel, xMaxEdit, zMinLabel, zMinEdit, zMaxLabel, zMaxEdit, muaTraceWhiteCheckbox, lfpSpacingLabel, lfpSpacingEdit, lfpSpacingSlider, secondaryAxesCheckbox};
for idx = 1:numel(handles)
    h = handles{idx};
    if ~isempty(h) && isgraphics(h, 'uicontrol')
        delete(h);
    end
end
hpLabel = [];
hpEdit = [];
hpSlider = [];
hpActiveCheckbox = [];
baselineActiveCheckbox = [];
baselineLabel = [];
baselineEdit = [];
baselineSlider = [];
smoothLabel = [];
smoothEdit = [];
smoothSlider = [];
xMinLabel = [];
xMinEdit = [];
xMaxLabel = [];
xMaxEdit = [];
zMinLabel = [];
zMinEdit = [];
zMaxLabel = [];
zMaxEdit = [];
muaTraceWhiteCheckbox = [];
lfpSpacingLabel = [];
lfpSpacingEdit = [];
lfpSpacingSlider = [];
secondaryAxesCheckbox = [];
end

function HpSliderClb(~, ~)
currentHpCutoff = hpValueFromSlider(get(hpSlider, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function HpActiveCheckboxClb(src, ~)
hpFilterEnabled = logical(get(src, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function BaselineActiveCheckboxClb(src, ~)
baselineEnabled = logical(get(src, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function HpEditClb(~, ~)
inputValue = str2double(strrep(get(hpEdit, 'String'), ',', '.'));
if isnan(inputValue) || ~isfinite(inputValue)
    inputValue = currentHpCutoff;
end
currentHpCutoff = clampHp(inputValue);
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function BaselineSliderClb(~, ~)
currentBaselineBoundary = baselineValueFromSlider(get(baselineSlider, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function BaselineEditClb(~, ~)
inputValue = str2double(strrep(get(baselineEdit, 'String'), ',', '.'));
if isnan(inputValue) || ~isfinite(inputValue)
    inputValue = currentBaselineBoundary;
end
currentBaselineBoundary = inputValue;
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function XlimEditClb(~, ~)
xMinValue = str2double(strrep(get(xMinEdit, 'String'), ',', '.'));
xMaxValue = str2double(strrep(get(xMaxEdit, 'String'), ',', '.'));
if isnan(xMinValue) || ~isfinite(xMinValue)
    xMinValue = currentXlims(1);
end
if isnan(xMaxValue) || ~isfinite(xMaxValue)
    xMaxValue = currentXlims(2);
end
if xMinValue >= xMaxValue
    xMaxValue = xMinValue + max(1e-6, abs(xMinValue) * 1e-6);
end
currentXlims = [xMinValue, xMaxValue];
syncPreCsdControls();
applyXlimToAxes();
saveMeanControlsState();
requestDebouncedRefresh();
end

function ZlimEditClb(~, ~)
zMinValue = str2double(strrep(get(zMinEdit, 'String'), ',', '.'));
zMaxValue = str2double(strrep(get(zMaxEdit, 'String'), ',', '.'));
if ~(isfinite(zMinValue) && isfinite(zMaxValue))
    syncZlimEdits();
    return
end
if zMinValue >= zMaxValue
    zMaxValue = zMinValue + max(1e-6, abs(zMinValue) * 1e-6);
end
currentZlims = [zMinValue, zMaxValue];
syncZlimEdits();
applyZlimToAxes();
saveMeanControlsState();
end

function MuaTraceWhiteCheckboxClb(src, ~)
useWhiteTracesInMua = logical(get(src, 'Value'));
saveMeanControlsState();
requestDebouncedRefresh();
end

function SmoothSliderClb(~, ~)
currentHeatmapSmoothSigma = smoothValueFromSlider(get(smoothSlider, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function SmoothEditClb(~, ~)
inputValue = str2double(strrep(get(smoothEdit, 'String'), ',', '.'));
if isnan(inputValue) || ~isfinite(inputValue)
    inputValue = currentHeatmapSmoothSigma;
end
currentHeatmapSmoothSigma = clampSmoothSigma(inputValue);
syncPreCsdControls();
saveMeanControlsState();
requestDebouncedRefresh();
end

function LfpSpacingSliderClb(~, ~)
currentShiftSpacing = shiftValueFromSlider(get(lfpSpacingSlider, 'Value'));
syncPreCsdControls();
saveMeanControlsState();
refreshShiftLayout();
end

function LfpSpacingEditClb(~, ~)
inputValue = str2double(strrep(get(lfpSpacingEdit, 'String'), ',', '.'));
if isnan(inputValue) || ~isfinite(inputValue)
    inputValue = currentShiftSpacing;
end
currentShiftSpacing = clampShiftSpacing(inputValue);
syncPreCsdControls();
saveMeanControlsState();
refreshShiftLayout();
end

function SecondaryAxesCheckboxClb(src, ~)
showSecondaryAxes = logical(get(src, 'Value'));
applySecondaryAxesVisibility();
saveMeanControlsState();
end

function requestDebouncedRefresh()
try
    if isempty(refreshDebounceTimer) || ~isvalid(refreshDebounceTimer)
        refreshDebounceTimer = timer('ExecutionMode', 'singleShot', ...
            'StartDelay', refreshDebounceDelay, ...
            'TimerFcn', @DebouncedRefreshTimerFcn);
    else
        stop(refreshDebounceTimer);
    end
    start(refreshDebounceTimer);
catch
    refreshCsdWithPreprocessing();
end
end

function DebouncedRefreshTimerFcn(~, ~)
refreshCsdWithPreprocessing();
end

function refreshShiftLayout()
mainAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_main_axis');
if isempty(mainAxes) || ~isgraphics(mainAxes(1))
    return
end
mainAxLocal = mainAxes(1);
timeAxis = calculationResultOut.timeAxisScaled;
plMeanData = prepareLfpForCsd(timeAxis);
numChannelsLocal = numel(calculationResultOut.ch_inxs);
offsetsLocal = zeros(1, numChannelsLocal);
for p = 1:numChannelsLocal
    offsetsLocal(p) = -(p-1) * currentShiftSpacing;
end
climValue = get(mainAxLocal, 'CLim');
heatmapData = [];
heatmapX = [];
heatmapY = [];
if isfield(calculationResultOut, 'heatmap_handle') && ~isempty(calculationResultOut.heatmap_handle) && isgraphics(calculationResultOut.heatmap_handle)
    heatmapData = get(calculationResultOut.heatmap_handle, 'CData');
    heatmapX = get(calculationResultOut.heatmap_handle, 'XData');
    heatmapY = get(calculationResultOut.heatmap_handle, 'YData');
end
axes(mainAxLocal);
cla(mainAxLocal);
hold(mainAxLocal, 'on');
set(mainAxLocal, 'Color', 'none');
if ~isempty(heatmapData)
    yMin = min(offsetsLocal);
    yMax = max(offsetsLocal);
    heatmapYScaled = heatmapY;
    if numel(heatmapYScaled) >= 2
        srcMin = min(heatmapYScaled(:));
        srcMax = max(heatmapYScaled(:));
        if srcMax > srcMin
            heatmapYScaled = yMin + (heatmapYScaled - srcMin) * (yMax - yMin) / (srcMax - srcMin);
        else
            heatmapYScaled = heatmapYScaled * 0 + yMin;
        end
    end
    calculationResultOut.heatmap_handle = imagesc(mainAxLocal, heatmapX, heatmapYScaled, heatmapData);
    uistack(calculationResultOut.heatmap_handle, 'bottom');
    set(mainAxLocal, 'CLim', climValue);
else
    calculationResultOut.heatmap_handle = [];
end
calculationResultOut.shiftCoeff = currentShiftSpacing;
drawMeanTrace(mainAxLocal, timeAxis, plMeanData, offsetsLocal);
if visualSettings.show_full_signal
    dataWithOffsets = plMeanData + offsetsLocal;
    yMin = min(dataWithOffsets(:));
    yMax = max(dataWithOffsets(:));
    margin = (yMax - yMin) * 0.05;
    Ylims = [yMin - margin, yMax + margin];
elseif isfield(calculationResultOut, 'baseline_medians')
    baselineMedians = calculationResultOut.baseline_medians;
    minOffset = min(offsetsLocal);
    maxOffset = max(offsetsLocal);
    minBaseline = min(baselineMedians);
    maxBaseline = max(baselineMedians);
    Ylims = [minOffset + minBaseline - currentShiftSpacing*0.2, maxOffset + maxBaseline + currentShiftSpacing*0.2];
else
    Ylims = [min(offsetsLocal)-currentShiftSpacing*0.5, max(offsetsLocal)+currentShiftSpacing*0.5];
end
ylim(mainAxLocal, Ylims);
secondaryAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_secondary_axis');
if ~isempty(secondaryAxes) && isgraphics(secondaryAxes(1))
    secondaryAxLocal = secondaryAxes(1);
    yMin = min(offsetsLocal);
    yMax = max(offsetsLocal);
    lineHandles = findobj(secondaryAxLocal, 'Type', 'line');
    textHandles = findobj(secondaryAxLocal, 'Type', 'text');
    srcMin = [];
    srcMax = [];
    for iLine = 1:numel(lineHandles)
        yOld = get(lineHandles(iLine), 'YData');
        yOld = yOld(:);
        if numel(yOld) < 2
            continue
        end
        if isempty(srcMin)
            srcMin = min(yOld);
            srcMax = max(yOld);
        end
        if srcMax > srcMin
            yNew = yMin + (yOld - srcMin) * (yMax - yMin) / (srcMax - srcMin);
        else
            yNew = yOld * 0 + yMin;
        end
        set(lineHandles(iLine), 'YData', yNew);
    end
    if ~isempty(srcMin) && srcMax > srcMin
        for iText = 1:numel(textHandles)
            pos = get(textHandles(iText), 'Position');
            pos(2) = yMin + (pos(2) - srcMin) * (yMax - yMin) / (srcMax - srcMin);
            set(textHandles(iText), 'Position', pos);
        end
    end
    ylim(secondaryAxLocal, Ylims);
end
applyCurrentColormap();
hold(mainAxLocal, 'off');
applyXlimToAxes();
applySecondaryAxesVisibility();
end

function applySecondaryAxesVisibility()
mainAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_main_axis');
if isempty(mainAxes) || ~isgraphics(mainAxes(1))
    return
end
mainAxLocal = mainAxes(1);
secondaryAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_secondary_axis');
if isempty(secondaryAxes)
    updateAxesLayout(mainAxLocal, []);
    return
end
secondaryAxLocal = secondaryAxes(1);
visibleState = ternaryVisibility(showSecondaryAxes);
set(secondaryAxLocal, 'Visible', visibleState);
updateAxesLayout(mainAxLocal, secondaryAxLocal);
end

function updateAxesLayout(mainAxLocal, secondaryAxLocal)
if nargin < 1 || isempty(mainAxLocal) || ~isgraphics(mainAxLocal, 'axes')
    return
end
axesContainer = getappdata(figureHandleOut, 'meanAxesContainer');
if isempty(axesContainer) || ~isgraphics(axesContainer, 'uipanel')
    return
end
set(mainAxLocal, 'Parent', axesContainer, 'Units', 'normalized');
if nargin >= 2 && ~isempty(secondaryAxLocal) && isgraphics(secondaryAxLocal, 'axes')
    set(secondaryAxLocal, 'Parent', axesContainer, 'Units', 'normalized');
end
outerPad = 0.02;
topBottomPad = 0.06;
gap = 0.02;
fullHeight = 1 - 2 * topBottomPad;
if nargin < 2 || isempty(secondaryAxLocal) || ~isgraphics(secondaryAxLocal, 'axes') || ~showSecondaryAxes
    set(mainAxLocal, 'Position', [outerPad, topBottomPad, 1 - 2*outerPad, fullHeight]);
    return
end
availableWidth = 1 - 2*outerPad - gap;
mainWidth = availableWidth * 4 / 5;
secondaryWidth = availableWidth - mainWidth;
set(mainAxLocal, 'Position', [outerPad, topBottomPad, mainWidth, fullHeight]);
set(secondaryAxLocal, 'Position', [outerPad + mainWidth + gap, topBottomPad, secondaryWidth, fullHeight]);
end

function cancelDebouncedRefresh()
if ~isempty(refreshDebounceTimer) && isvalid(refreshDebounceTimer)
    stop(refreshDebounceTimer);
    delete(refreshDebounceTimer);
end
refreshDebounceTimer = [];
end

function syncPreCsdControls()
if ~isempty(hpActiveCheckbox) && isgraphics(hpActiveCheckbox, 'uicontrol')
    set(hpActiveCheckbox, 'Value', double(hpFilterEnabled));
end
if ~isempty(baselineActiveCheckbox) && isgraphics(baselineActiveCheckbox, 'uicontrol')
    set(baselineActiveCheckbox, 'Value', double(baselineEnabled));
end
hpEnabledState = ternaryEnable(hpFilterEnabled);
baselineEnabledState = ternaryEnable(baselineEnabled);
hpLabelColor = [0 0 0];
if ~hpFilterEnabled
    hpLabelColor = [0.5 0.5 0.5];
end
baselineLabelColor = [0 0 0];
if ~baselineEnabled
    baselineLabelColor = [0.5 0.5 0.5];
end
if ~isempty(hpLabel) && isgraphics(hpLabel, 'uicontrol')
    set(hpLabel, 'ForegroundColor', hpLabelColor);
end
if ~isempty(baselineLabel) && isgraphics(baselineLabel, 'uicontrol')
    set(baselineLabel, 'ForegroundColor', baselineLabelColor);
end
if ~isempty(hpEdit) && isgraphics(hpEdit, 'uicontrol')
    set(hpEdit, 'Enable', hpEnabledState);
    set(hpEdit, 'String', sprintf('%.2f', currentHpCutoff));
end
if ~isempty(hpSlider) && isgraphics(hpSlider, 'uicontrol')
    set(hpSlider, 'Enable', hpEnabledState);
    set(hpSlider, 'Value', hpSliderFromValue(currentHpCutoff));
end
if ~isempty(baselineEdit) && isgraphics(baselineEdit, 'uicontrol')
    set(baselineEdit, 'Enable', baselineEnabledState);
    set(baselineEdit, 'String', num2str(currentBaselineBoundary, '%.3g'));
end
if ~isempty(baselineSlider) && isgraphics(baselineSlider, 'uicontrol')
    set(baselineSlider, 'Enable', baselineEnabledState);
    set(baselineSlider, 'Value', baselineSliderFromValue(currentBaselineBoundary));
end
if ~isempty(xMinEdit) && isgraphics(xMinEdit, 'uicontrol')
    set(xMinEdit, 'String', num2str(currentXlims(1), '%.6g'));
end
if ~isempty(xMaxEdit) && isgraphics(xMaxEdit, 'uicontrol')
    set(xMaxEdit, 'String', num2str(currentXlims(2), '%.6g'));
end
syncZlimEdits();
if ~isempty(smoothEdit) && isgraphics(smoothEdit, 'uicontrol')
    set(smoothEdit, 'String', num2str(currentHeatmapSmoothSigma, '%.3g'));
end
if ~isempty(smoothSlider) && isgraphics(smoothSlider, 'uicontrol')
    set(smoothSlider, 'Value', smoothSliderFromValue(currentHeatmapSmoothSigma));
end
if ~isempty(lfpSpacingEdit) && isgraphics(lfpSpacingEdit, 'uicontrol')
    set(lfpSpacingEdit, 'String', num2str(currentShiftSpacing, '%.6g'));
end
if ~isempty(lfpSpacingSlider) && isgraphics(lfpSpacingSlider, 'uicontrol')
    set(lfpSpacingSlider, 'Value', shiftSliderFromValue(currentShiftSpacing));
end
if ~isempty(secondaryAxesCheckbox) && isgraphics(secondaryAxesCheckbox, 'uicontrol')
    set(secondaryAxesCheckbox, 'Value', double(showSecondaryAxes));
end
end

function value = clampHp(valueIn)
value = min(max(valueIn, minHpCutoff), maxHpCutoff);
end

function value = clampBaselineBoundary(valueIn)
baselineUpper = currentXlims(2);
baselineLower = currentXlims(1);
value = min(max(valueIn, baselineLower), baselineUpper);
end

function value = clampSmoothSigma(valueIn)
value = min(max(valueIn, smoothSigmaMin), smoothSigmaMax);
end

function value = clampShiftSpacing(valueIn)
value = min(max(valueIn, minShiftSpacing), maxShiftSpacing);
end

function sliderValue = hpSliderFromValue(hpValue)
sliderValue = hpSliderMax * (hpValue - minHpCutoff) / (maxHpCutoff - minHpCutoff);
end

function hpValue = hpValueFromSlider(sliderValue)
hpValue = minHpCutoff + (maxHpCutoff - minHpCutoff) * sliderValue / hpSliderMax;
end

function sliderValue = baselineSliderFromValue(boundaryValue)
span = currentXlims(2) - currentXlims(1);
if span <= 0
    sliderValue = 0;
    return
end
sliderValue = baselineSliderMax * (boundaryValue - currentXlims(1)) / span;
sliderValue = min(max(sliderValue, 0), baselineSliderMax);
end

function boundaryValue = baselineValueFromSlider(sliderValue)
span = currentXlims(2) - currentXlims(1);
if span <= 0
    boundaryValue = currentXlims(1);
    return
end
boundaryValue = currentXlims(1) + span * sliderValue / baselineSliderMax;
boundaryValue = clampBaselineBoundary(boundaryValue);
end

function sliderValue = smoothSliderFromValue(sigmaValue)
sliderValue = smoothSliderMax * (sigmaValue - smoothSigmaMin) / (smoothSigmaMax - smoothSigmaMin);
end

function sigmaValue = smoothValueFromSlider(sliderValue)
sigmaValue = smoothSigmaMin + (smoothSigmaMax - smoothSigmaMin) * sliderValue / smoothSliderMax;
end

function sliderValue = shiftSliderFromValue(shiftValue)
sliderValue = shiftSliderMax * (shiftValue - minShiftSpacing) / (maxShiftSpacing - minShiftSpacing);
end

function shiftValue = shiftValueFromSlider(sliderValue)
shiftValue = minShiftSpacing + (maxShiftSpacing - minShiftSpacing) * sliderValue / shiftSliderMax;
end

function applyXlimToAxes()
mainAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_main_axis');
if isempty(mainAxes) || ~isgraphics(mainAxes(1))
    return
end
xlim(mainAxes(1), currentXlims);
calculationResultOut.xLimits = currentXlims;
calculationResultOut.xLimitsSec = currentXlims / timeUnitFactor;
end

function refreshCsdWithPreprocessing()
currentHpCutoff = clampHp(currentHpCutoff);
mainAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_main_axis');
if isempty(mainAxes) || ~isgraphics(mainAxes(1))
    return
end
mainAxLocal = mainAxes(1);
timeAxis = calculationResultOut.timeAxisScaled;
plMeanData = prepareLfpForCsd(timeAxis);

numChannelsLocal = numel(calculationResultOut.ch_inxs);
offsetsLocal = zeros(1, numChannelsLocal);
for p = 1:numChannelsLocal
    offsetsLocal(p) = -(p-1) * calculationResultOut.shiftCoeff;
end

axes(mainAxLocal);
currentYlim = ylim(mainAxLocal);
cla(mainAxLocal);
hold(mainAxLocal, 'on');
set(mainAxLocal, 'Color', 'none');

if isfield(calculationResultOut, 'show_CSD') && calculationResultOut.show_CSD
    csdParams.time_in_csd = timeAxis;
    csdParams.data_in_csd = plMeanData;
    csdParams.Fs = calculationResultOut.Fs;
    csdParams.offsets = offsetsLocal;
    csdParams.csd_smooth_coef = calculationResultOut.csd_smooth_coef;
    csdParams.csd_active = calculationResultOut.csd_active;
    csdParams.ch_inxs_original = calculationResultOut.ch_inxs;
    csdParams.csd_split_by_channel_gaps = calculationResultOut.csd_split_by_channel_gaps;
    [csdImage, csdTime, csdCh] = csdCalc(csdParams);
    [csdImage, csdTime, csdCh] = applyHeatmapResampling(csdImage, csdTime, csdCh, currentHeatmapSmoothSigma);
    csdPlotting(csdImage, csdTime, csdCh);
    imageHandles = findobj(mainAxLocal, 'Type', 'image', '-depth', 1);
    if ~isempty(imageHandles)
        calculationResultOut.heatmap_handle = imageHandles(1);
        uistack(calculationResultOut.heatmap_handle, 'bottom');
    end
    calculationResultOut.heatmap_base_clim = get(mainAxLocal, 'CLim');
    [contrastCenter, contrastHalfSpan] = resolveContrastBaseline();
    currentContrast = normalizeCsdContrastCoef(csd_contrast_coef);
    if ~isempty(contrastEdit) && isgraphics(contrastEdit, 'uicontrol')
        editContrast = str2double(get(contrastEdit, 'String'));
        if isfinite(editContrast)
            currentContrast = normalizeCsdContrastCoef(editContrast);
        end
    end
    currentContrastPercent = currentContrast;
    if isempty(currentZlims) || numel(currentZlims) ~= 2 || any(~isfinite(currentZlims)) || currentZlims(1) >= currentZlims(2)
        applyContrast(currentContrast);
    else
        applyZlimToAxes();
    end
elseif isfield(calculationResultOut, 'show_spikes') && calculationResultOut.show_spikes && ...
        isfield(calculationResultOut, 'ev_hists') && ~isempty(calculationResultOut.ev_hists)
    evHists = calculationResultOut.ev_hists;
    evHists = evHists - median(evHists, 2);
    muaX = linspace(timeAxis(1), timeAxis(end), size(evHists, 2));
    [evHists, muaX, muaY] = applyHeatmapResampling(evHists, muaX, offsetsLocal, currentHeatmapSmoothSigma);
    muaImage = imagesc(mainAxLocal, muaX, muaY, evHists);
    calculationResultOut.heatmap_handle = muaImage;
    uistack(calculationResultOut.heatmap_handle, 'bottom');
    calculationResultOut.heatmap_base_clim = get(mainAxLocal, 'CLim');
    [contrastCenter, contrastHalfSpan] = resolveContrastBaseline();
    currentContrast = normalizeCsdContrastCoef(csd_contrast_coef);
    if ~isempty(contrastEdit) && isgraphics(contrastEdit, 'uicontrol')
        editContrast = str2double(get(contrastEdit, 'String'));
        if isfinite(editContrast)
            currentContrast = normalizeCsdContrastCoef(editContrast);
        end
    end
    currentContrastPercent = currentContrast;
    if isempty(currentZlims) || numel(currentZlims) ~= 2 || any(~isfinite(currentZlims)) || currentZlims(1) >= currentZlims(2)
        applyContrast(currentContrast);
    else
        applyZlimToAxes();
    end
else
    calculationResultOut.heatmap_handle = [];
end
applyCurrentColormap();

drawMeanTrace(mainAxLocal, timeAxis, plMeanData, offsetsLocal);
ylim(mainAxLocal, currentYlim);
hold(mainAxLocal, 'off');
calculationResultOut.csd_hp_cutoff_hz = currentHpCutoff;
calculationResultOut.csd_baseline_boundary = currentBaselineBoundary;
calculationResultOut.csd_baseline_boundary_sec = currentBaselineBoundary / timeUnitFactor;
calculationResultOut.hpFilterEnabled = hpFilterEnabled;
calculationResultOut.baselineEnabled = baselineEnabled;
applyXlimToAxes();
applySecondaryAxesVisibility();
end

function plMeanData = prepareLfpForCsd(timeAxis)
chIdx = calculationResultOut.ch_inxs(:)';
plMeanData = calculationResultOut.meanData .* reshape(calculationResultOut.scalingCoefficients(chIdx), 1, []);
plMeanData = double(plMeanData);
processRight = currentXlims(2);
if baselineEnabled
    processRight = currentBaselineBoundary;
end
if hpFilterEnabled && currentHpCutoff > 0
    nyquistFreq = calculationResultOut.Fs / 2;
    hpCutoff = min(currentHpCutoff, nyquistFreq * 0.99);
    processingMask = timeAxis >= currentXlims(1) & timeAxis <= processRight;
    processIdx = find(processingMask);
    if numel(processIdx) >= 9
        dataBeforeFilter = plMeanData;
        [bHp, aHp] = butter(2, hpCutoff / nyquistFreq, 'high');
        plMeanData(processIdx, :) = filtfilt(bHp, aHp, plMeanData(processIdx, :));
        joinIdx = processIdx(end);
        if joinIdx < size(plMeanData, 1)
            rightIdx = (joinIdx + 1):size(plMeanData, 1);
            joinShift = plMeanData(joinIdx, :) - dataBeforeFilter(joinIdx, :);
            plMeanData(rightIdx, :) = plMeanData(rightIdx, :) + joinShift;
        end
    end
end
if baselineEnabled
    baselineBoundaryInRange = currentBaselineBoundary >= currentXlims(1) && currentBaselineBoundary <= currentXlims(2);
    if baselineBoundaryInRange
        baselineMask = timeAxis >= currentXlims(1) & timeAxis <= currentBaselineBoundary;
        if any(baselineMask)
            baselineMedian = median(plMeanData(baselineMask, :), 1);
            plMeanData = plMeanData - baselineMedian;
        end
    end
end
end

function drawMeanTrace(mainAxLocal, timeAxis, plMeanData, offsetsLocal)
channelLabels = calculationResultOut.ch_labels(calculationResultOut.ch_inxs);
channelWidths = calculationResultOut.widths_in(calculationResultOut.ch_inxs);
channelColors = calculationResultOut.colors_in(calculationResultOut.ch_inxs);
isMuaMode = isfield(calculationResultOut, 'show_spikes') && calculationResultOut.show_spikes && ...
    (~isfield(calculationResultOut, 'show_CSD') || ~calculationResultOut.show_CSD);
if isMuaMode && useWhiteTracesInMua
    channelColors = repmat({[1 1 1]}, 1, numel(channelColors));
end
multiplot(timeAxis, plMeanData, ...
    'ChannelLabels', channelLabels, ...
    'shiftCoeff', calculationResultOut.shiftCoeff, ...
    'linewidth', channelWidths, ...
    'color', channelColors);
[~, gapIdx] = splitConsecutiveChannels(calculationResultOut.ch_inxs);
if ~isempty(gapIdx)
    x1 = timeAxis(1);
    x2 = timeAxis(end);
    for k = 1:numel(gapIdx)
        i = gapIdx(k);
        y = (offsetsLocal(i) + offsetsLocal(i+1)) / 2;
        plot(mainAxLocal, [x1, x2], [y, y], '--', 'Color', [0.6 0.6 0.6], 'LineWidth', 1);
    end
end
xline(mainAxLocal, 0, 'r:');
if baselineEnabled
    xline(mainAxLocal, currentBaselineBoundary, '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1);
end
end

function visibleValue = ternaryVisibility(isVisible)
visibleValue = 'off';
if isVisible
    visibleValue = 'on';
end
end

function enableValue = ternaryEnable(isEnabled)
enableValue = 'off';
if isEnabled
    enableValue = 'on';
end
end

function ContrastSliderClb(~, ~)
coef = coefFromSlider(get(contrastSlider, 'Value'));
set(contrastEdit, 'String', num2str(coef, '%.3g'));
currentContrastPercent = coef;
csd_contrast_coef = normalizeCsdContrastCoef(coef);
csd_contrast_is_display = true;
saveMeanControlsState();
saveChannelSettings('csd_contrast_coef', 'csd_contrast_is_display');
applyContrast(coef);
end

function ContrastEditClb(~, ~)
coef = str2double(get(contrastEdit, 'String'));
if isnan(coef) || ~isfinite(coef)
    coef = normalizeCsdContrastCoef(csd_contrast_coef);
end
coef = min(max(coef, contrastCoefMin), contrastCoefMax);
set(contrastEdit, 'String', num2str(coef, '%.3g'));
set(contrastSlider, 'Value', sliderFromCoef(coef));
currentContrastPercent = coef;
csd_contrast_coef = normalizeCsdContrastCoef(coef);
csd_contrast_is_display = true;
saveMeanControlsState();
saveChannelSettings('csd_contrast_coef', 'csd_contrast_is_display');
applyContrast(coef);
end

function sliderValue = sliderFromCoef(coef)
sliderValue = contrastSliderMax * (coef - contrastCoefMin) / (contrastCoefMax - contrastCoefMin);
end

function coef = coefFromSlider(sliderValue)
coef = contrastCoefMin + (contrastCoefMax - contrastCoefMin) * sliderValue / contrastSliderMax;
end

function applyContrast(coef)
heatmapHandle = [];
if isfield(calculationResultOut, 'heatmap_handle')
    heatmapHandle = calculationResultOut.heatmap_handle;
end
if isempty(heatmapHandle) || ~isgraphics(heatmapHandle)
    return
end
mainAxLocal = get(heatmapHandle, 'Parent');
[contrastCenter, contrastHalfSpan] = resolveContrastBaseline();
baseClim = contrastCenter + [-contrastHalfSpan, contrastHalfSpan];
applyHeatmapContrast(mainAxLocal, baseClim, coef);
currentZlims = get(mainAxLocal, 'CLim');
applyZlimToAxes();
end

function applyZlimToAxes()
if isempty(currentZlims) || numel(currentZlims) ~= 2 || any(~isfinite(currentZlims)) || currentZlims(1) >= currentZlims(2)
    return
end
heatmapHandle = [];
if isfield(calculationResultOut, 'heatmap_handle')
    heatmapHandle = calculationResultOut.heatmap_handle;
end
if isempty(heatmapHandle) || ~isgraphics(heatmapHandle)
    return
end
mainAxLocal = get(heatmapHandle, 'Parent');
set(mainAxLocal, 'CLim', currentZlims);
secondaryAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_secondary_axis');
if ~isempty(secondaryAxes) && isgraphics(secondaryAxes(1))
    xlim(secondaryAxes(1), currentZlims);
end
syncZlimEdits();
end

function syncZlimEdits()
zMinStr = '';
zMaxStr = '';
if ~isempty(currentZlims) && numel(currentZlims) == 2 && all(isfinite(currentZlims))
    zMinStr = num2str(currentZlims(1), '%.6g');
    zMaxStr = num2str(currentZlims(2), '%.6g');
end
if ~isempty(zMinEdit) && isgraphics(zMinEdit, 'uicontrol')
    set(zMinEdit, 'String', zMinStr);
end
if ~isempty(zMaxEdit) && isgraphics(zMaxEdit, 'uicontrol')
    set(zMaxEdit, 'String', zMaxStr);
end
end

function applyCurrentColormap()
mainAxes = findobj(figureHandleOut, 'Type', 'axes', 'Tag', 'mean_main_axis');
if isempty(mainAxes) || ~isgraphics(mainAxes(1))
    return
end
colormapName = 'parula';
if isfield(calculationResultOut, 'show_CSD') && calculationResultOut.show_CSD
    colormapName = 'jet';
end
colormap(mainAxes(1), colormapName);
end

function coef = defaultContrastPercent()
coef = normalizeCsdContrastCoef(csd_contrast_coef);
end

function sigma = defaultHeatmapSmoothSigma()
sigma = 0.1 + 1.9 * double(isfield(calculationResultOut, 'show_CSD') && calculationResultOut.show_CSD);
end

function restoreMeanControlsState()
if ~isstruct(meanControlsState)
    return
end
modeKey = currentMeanModeKey();
stateForMode = struct();
if isfield(meanControlsState, modeKey) && isstruct(meanControlsState.(modeKey))
    stateForMode = meanControlsState.(modeKey);
elseif isfield(meanControlsState, 'contrastPercent') || isfield(meanControlsState, 'hpCutoffHz')
    stateForMode = meanControlsState; % обратная совместимость со старым форматом
end
if isfield(stateForMode, 'hpCutoffHz')
    currentHpCutoff = stateForMode.hpCutoffHz;
end
stateForMode = normalizeMeanControlsState(stateForMode, ...
    max(abs([-time_back, time_forward])), timeUnitFactor);
if isfield(stateForMode, 'baselineBoundarySec') && isnumeric(stateForMode.baselineBoundarySec) ...
        && isscalar(stateForMode.baselineBoundarySec)
    currentBaselineBoundary = stateForMode.baselineBoundarySec * timeUnitFactor;
end
if isfield(stateForMode, 'xLimSec') && isnumeric(stateForMode.xLimSec) && numel(stateForMode.xLimSec) == 2
    currentXlims = stateForMode.xLimSec(:).' * timeUnitFactor;
end
if isfield(stateForMode, 'zLim') && isnumeric(stateForMode.zLim) && numel(stateForMode.zLim) == 2
    currentZlims = stateForMode.zLim(:).';
end
if isfield(stateForMode, 'hpFilterEnabled')
    hpFilterEnabled = logical(stateForMode.hpFilterEnabled);
end
if isfield(stateForMode, 'baselineEnabled')
    baselineEnabled = logical(stateForMode.baselineEnabled);
end
if isfield(stateForMode, 'muaWhiteTraces')
    useWhiteTracesInMua = logical(stateForMode.muaWhiteTraces);
end
if isfield(stateForMode, 'heatmapSmoothSigma')
    currentHeatmapSmoothSigma = stateForMode.heatmapSmoothSigma;
end
if isfield(stateForMode, 'lfpSpacing')
    currentShiftSpacing = double(stateForMode.lfpSpacing);
end
if isfield(stateForMode, 'showSecondaryAxes')
    showSecondaryAxes = logical(stateForMode.showSecondaryAxes);
end
if isfield(opts, 'xLimitsSec') && isnumeric(opts.xLimitsSec) && numel(opts.xLimitsSec) == 2
    currentXlims = reshape(double(opts.xLimitsSec), 1, 2) * timeUnitFactor;
end
if isfield(opts, 'zLimits') && isnumeric(opts.zLimits) && numel(opts.zLimits) == 2
    currentZlims = reshape(double(opts.zLimits), 1, 2);
end
if isfield(opts, 'csd_hp_cutoff_hz')
    currentHpCutoff = double(opts.csd_hp_cutoff_hz);
end
if isfield(opts, 'csd_baseline_boundary_sec') && isscalar(opts.csd_baseline_boundary_sec)
    currentBaselineBoundary = double(opts.csd_baseline_boundary_sec) * timeUnitFactor;
end
if isfield(opts, 'hpFilterEnabled')
    hpFilterEnabled = logical(opts.hpFilterEnabled);
end
if isfield(opts, 'baselineEnabled')
    baselineEnabled = logical(opts.baselineEnabled);
end
if isfield(opts, 'muaWhiteTraces')
    useWhiteTracesInMua = logical(opts.muaWhiteTraces);
end
if isfield(opts, 'heatmapSmoothSigma')
    currentHeatmapSmoothSigma = double(opts.heatmapSmoothSigma);
end
if isfield(opts, 'shiftCoeff')
    currentShiftSpacing = double(opts.shiftCoeff);
end
if isfield(opts, 'showSecondaryAxes')
    showSecondaryAxes = logical(opts.showSecondaryAxes);
end
if currentXlims(1) >= currentXlims(2)
    currentXlims = Xlims;
end
currentContrastPercent = normalizeCsdContrastCoef(csd_contrast_coef);
if isfield(opts, 'contrastPercent')
    currentContrastPercent = normalizeCsdContrastCoef(opts.contrastPercent);
end
csd_contrast_coef = currentContrastPercent;
csd_contrast_is_display = true;
currentHpCutoff = clampHp(currentHpCutoff);
currentHeatmapSmoothSigma = clampSmoothSigma(currentHeatmapSmoothSigma);
currentShiftSpacing = clampShiftSpacing(currentShiftSpacing);
calculationResultOut.shiftCoeff = currentShiftSpacing;
saveMeanControlsState();
end

function saveMeanControlsState()
modeKey = currentMeanModeKey();
stateForMode = struct( ...
    'schemaVersion', 2, ...
    'contrastPercent', currentContrastPercent, ...
    'hpCutoffHz', currentHpCutoff, ...
    'baselineBoundarySec', currentBaselineBoundary / timeUnitFactor, ...
    'xLimSec', currentXlims / timeUnitFactor, ...
    'zLim', currentZlims, ...
    'hpFilterEnabled', logical(hpFilterEnabled), ...
    'baselineEnabled', logical(baselineEnabled), ...
    'muaWhiteTraces', logical(useWhiteTracesInMua), ...
    'heatmapSmoothSigma', currentHeatmapSmoothSigma, ...
    'lfpSpacing', currentShiftSpacing, ...
    'showSecondaryAxes', logical(showSecondaryAxes));
if ~isstruct(meanControlsState)
    meanControlsState = struct();
end
meanControlsState.(modeKey) = stateForMode;
saveChannelSettings('meanControlsState', 'csd_contrast_coef', 'csd_contrast_is_display');
end

function modeKey = currentMeanModeKey()
modeKeys = {'mua', 'csd'};
modeKey = modeKeys{1 + double(isfield(calculationResultOut, 'show_CSD') && calculationResultOut.show_CSD)};
end

function [imageOut, xOut, yOut] = applyHeatmapResampling(imageIn, xIn, yIn, sigma)
imageOut = imageIn;
xOut = xIn;
yOut = yIn;
sigma = clampSmoothSigma(sigma);
if sigma <= 0
    return
end
scaleFactor = 1 + sigma;
numRows = size(imageIn, 1);
numCols = size(imageIn, 2);
newRows = max(numRows, round(numRows * scaleFactor));
newCols = max(numCols, round(numCols * scaleFactor));
[xGrid, yGrid] = meshgrid(1:numCols, 1:numRows);
[xQuery, yQuery] = meshgrid(linspace(1, numCols, newCols), linspace(1, numRows, newRows));
imageOut = interp2(xGrid, yGrid, double(imageIn), xQuery, yQuery, 'linear');
xOut = linspace(xIn(1), xIn(end), newCols);
yOut = linspace(yIn(1), yIn(end), newRows);
end

function [climCenterOut, halfSpanOut] = resolveContrastBaseline()
climCenterOut = 0;
halfSpanOut = 0;
baseClim = [];
if isfield(calculationResultOut, 'heatmap_base_clim')
    baseClim = calculationResultOut.heatmap_base_clim;
end
if isempty(baseClim) || numel(baseClim) ~= 2 || any(~isfinite(baseClim))
    return
end
climCenterOut = mean(baseClim);
halfSpanOut = (baseClim(2) - baseClim(1)) / 2;
end
end

function rgb = hex2rgb_meanEvents(hexColor)
hexColor = strrep(hexColor, '#', '');
r = hex2dec(hexColor(1:2)) / 255;
g = hex2dec(hexColor(3:4)) / 255;
b = hex2dec(hexColor(5:6)) / 255;
rgb = [r, g, b];
end

function closeMeanEventsWaitbar(wbIn, createdHere, wasCanceled)
if ~wasCanceled && ~isempty(wbIn) && isvalid(wbIn)
    waitbar(1.0, wbIn, 'Complete');
    drawnow;
end
if createdHere && ~isempty(wbIn) && isvalid(wbIn)
    delete(wbIn);
end
end

function label = formatMeanEventsCountLabel(kind)
if meanWasCanceled && meanEventsProcessed < meanEventsTotal
    label = [num2str(meanEventsProcessed), '/', num2str(meanEventsTotal), ' ', kind, ' (stopped)'];
    return;
end
label = [num2str(meanEventsProcessed), ' ', kind];
end

end