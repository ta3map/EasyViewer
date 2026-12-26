function [wasApplied, sourceType, meanOpts] = setupMeanEventsGUI(config)
global visualSettings shiftCoeff meanControlsState
global time_back time_forward timeUnitFactor Fs channelEnabled
global csd_split_by_channel_gaps csd_contrast_coef csd_contrast_is_display
global art_rem_settings

if nargin < 1 || ~isstruct(config)
    config = struct();
end
if ~isfield(config, 'hasEvents')
    config.hasEvents = true;
end
if ~isfield(config, 'hasStimuli')
    config.hasStimuli = true;
end
if ~isfield(config, 'eventsCount')
    config.eventsCount = 0;
end
if ~isfield(config, 'stimuliCount')
    config.stimuliCount = 0;
end

wasApplied = false;
sourceType = 'events';
meanOpts = struct();

figTag = 'OptionsMeanEvents';
if activateOrCreateFigure(figTag)
    return
end

sourceItems = {};
sourceValues = {};
if config.hasEvents
    sourceItems{end+1} = 'Events';
    sourceValues{end+1} = 'events';
end
if config.hasStimuli
    sourceItems{end+1} = 'Stimuli';
    sourceValues{end+1} = 'stimuli';
end
if isempty(sourceItems)
    return
end

defaultXlimsSec = [-time_back, time_forward];
if numel(defaultXlimsSec) ~= 2 || defaultXlimsSec(1) >= defaultXlimsSec(2)
    defaultXlimsSec = [-0.5, 0.5];
end

initialState = struct( ...
    'xLimSec', defaultXlimsSec, ...
    'contrastPercent', normalizeCsdContrastCoef(csd_contrast_coef), ...
    'hpCutoffHz', 100, ...
    'baselineBoundarySec', defaultXlimsSec(1) / 2, ...
    'hpFilterEnabled', true, ...
    'baselineEnabled', true, ...
    'muaWhiteTraces', true, ...
    'heatmapSmoothSigma', 0.1, ...
    'csd_split_by_channel_gaps', logical(csd_split_by_channel_gaps));

initialStartIndex = 1;
initialEndIndex = 0;
initialUseAll = true;
initialShowMua = false;
if isfield(visualSettings, 'show_spikes')
    initialShowMua = logical(visualSettings.show_spikes);
end
initialShowCsd = false;
if isfield(visualSettings, 'show_CSD')
    initialShowCsd = logical(visualSettings.show_CSD);
end
initialShiftSpacing = shiftCoeff;
initialRemoveBaseline = true;
if isstruct(meanControlsState) && isfield(meanControlsState, 'preDialog') && isstruct(meanControlsState.preDialog)
    preDialogState = meanControlsState.preDialog;
    if isfield(preDialogState, 'sourceType') && any(strcmp(preDialogState.sourceType, sourceValues))
        defaultSourceIdx = find(strcmp(sourceValues, preDialogState.sourceType), 1);
    end
    if isfield(preDialogState, 'startIndex') && isnumeric(preDialogState.startIndex)
        initialStartIndex = max(1, round(double(preDialogState.startIndex)));
    end
    if isfield(preDialogState, 'endIndex') && isnumeric(preDialogState.endIndex)
        initialEndIndex = max(1, round(double(preDialogState.endIndex)));
    end
    if isfield(preDialogState, 'useAll')
        initialUseAll = logical(preDialogState.useAll);
    end
    if isfield(preDialogState, 'show_spikes')
        initialShowMua = logical(preDialogState.show_spikes);
    end
    if isfield(preDialogState, 'show_CSD')
        initialShowCsd = logical(preDialogState.show_CSD);
    end
    if isfield(preDialogState, 'shiftCoeff')
        initialShiftSpacing = double(preDialogState.shiftCoeff);
    end
    if isfield(preDialogState, 'removeBaseline')
        initialRemoveBaseline = logical(preDialogState.removeBaseline);
    end
end
modeKey = 'mua';
if initialShowCsd
    modeKey = 'csd';
end
if isstruct(meanControlsState) && isfield(meanControlsState, modeKey) && isstruct(meanControlsState.(modeKey))
    savedState = normalizeMeanControlsState(meanControlsState.(modeKey), ...
        max(abs(defaultXlimsSec)), timeUnitFactor);
    initialState = mergeState(initialState, savedState);
end
initialState.contrastPercent = normalizeCsdContrastCoef(csd_contrast_coef);

if isfield(initialState, 'xLimSec') && isnumeric(initialState.xLimSec) && numel(initialState.xLimSec) == 2
    if initialState.xLimSec(1) >= initialState.xLimSec(2)
        initialState.xLimSec = defaultXlimsSec;
    end
else
    initialState.xLimSec = defaultXlimsSec;
end
if ~isfield(initialState, 'baselineBoundarySec') || ~isnumeric(initialState.baselineBoundarySec) ...
        || ~isscalar(initialState.baselineBoundarySec)
    initialState.baselineBoundarySec = defaultXlimsSec(1) / 2;
end

figurePos = [120, 120, 600, 460];
fig = figure('Name', 'Mean Parameters', 'Tag', figTag, ...
    'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Position', figurePos, 'Resize', 'off', 'WindowStyle', 'modal', ...
    'CloseRequestFcn', @cancelCallback);

sourcePanel = uipanel('Parent', fig, 'Title', 'Source', 'Units', 'pixels', 'Position', [16, 250, 340, 194]);
windowPanel = uipanel('Parent', fig, 'Title', 'Mean window', 'Units', 'pixels', 'Position', [16, 56, 340, 186]);
artifactPanel = uipanel('Parent', fig, 'Title', 'Artifact removal', 'Units', 'pixels', 'Position', [368, 250, 216, 194]);

uicontrol('Parent', sourcePanel, 'Style', 'text', 'String', 'Source', ...
    'Position', [12, 146, 90, 20], 'HorizontalAlignment', 'left');
sourcePopup = uicontrol('Parent', sourcePanel, 'Style', 'popupmenu', ...
    'String', sourceItems, 'Position', [120, 144, 200, 24], 'BackgroundColor', 'white');
if ~exist('defaultSourceIdx', 'var') || isempty(defaultSourceIdx)
    defaultSourceIdx = find(strcmp(sourceValues, 'events'), 1);
end
if isempty(defaultSourceIdx)
    defaultSourceIdx = 1;
end
set(sourcePopup, 'Value', defaultSourceIdx);

showMua = initialShowMua;
showCsd = initialShowCsd;
uicontrol('Parent', sourcePanel, 'Style', 'text', 'String', 'Also compute', ...
    'Position', [12, 116, 90, 20], 'HorizontalAlignment', 'left');
showCsdCheckbox = uicontrol('Parent', sourcePanel, 'Style', 'checkbox', 'String', 'CSD', ...
    'Position', [120, 116, 70, 22], 'Value', double(showCsd));
showMuaCheckbox = uicontrol('Parent', sourcePanel, 'Style', 'checkbox', 'String', 'MUA', ...
    'Position', [196, 116, 70, 22], 'Value', double(showMua));
useAllCheckbox = uicontrol('Parent', sourcePanel, 'Style', 'checkbox', 'String', 'All events', ...
    'Position', [12, 88, 120, 22], 'Value', double(initialUseAll), 'Callback', @syncIndexEditsEnable);
uicontrol('Parent', sourcePanel, 'Style', 'text', 'String', 'Start index', ...
    'Position', [12, 58, 90, 20], 'HorizontalAlignment', 'left');
startIndexEdit = uicontrol('Parent', sourcePanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialStartIndex), 'Position', [120, 56, 80, 24]);
uicontrol('Parent', sourcePanel, 'Style', 'text', 'String', 'End index', ...
    'Position', [12, 28, 90, 20], 'HorizontalAlignment', 'left');
endIndexEdit = uicontrol('Parent', sourcePanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialEndIndex), 'Position', [120, 26, 80, 24]);
rangeHintLabel = uicontrol('Parent', sourcePanel, 'Style', 'text', ...
    'String', '', 'Position', [208, 28, 120, 40], ...
    'HorizontalAlignment', 'left', 'ForegroundColor', [0.25 0.25 0.25]);

uicontrol('Parent', windowPanel, 'Style', 'text', 'String', 'X min', ...
    'Position', [12, 136, 90, 20], 'HorizontalAlignment', 'left');
xMinEdit = uicontrol('Parent', windowPanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialState.xLimSec(1) * timeUnitFactor, '%.6g'), 'Position', [120, 134, 100, 24]);
uicontrol('Parent', windowPanel, 'Style', 'text', 'String', 'X max', ...
    'Position', [12, 106, 90, 20], 'HorizontalAlignment', 'left');
xMaxEdit = uicontrol('Parent', windowPanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialState.xLimSec(2) * timeUnitFactor, '%.6g'), 'Position', [120, 104, 100, 24]);
uicontrol('Parent', windowPanel, 'Style', 'text', 'String', 'Channel spacing', ...
    'Position', [12, 76, 100, 20], 'HorizontalAlignment', 'left');
shiftEdit = uicontrol('Parent', windowPanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialShiftSpacing, '%.6g'), 'Position', [120, 74, 100, 24]);
removeBaselineCheckbox = uicontrol('Parent', windowPanel, 'Style', 'checkbox', 'String', 'Remove baseline', ...
    'Position', [12, 48, 160, 22], 'Value', double(initialRemoveBaseline));
showOriginalCheckbox = uicontrol('Parent', windowPanel, 'Style', 'checkbox', 'String', 'Show original traces', ...
    'Position', [12, 26, 180, 22], 'Value', 0);
autoScaleCheckbox = uicontrol('Parent', windowPanel, 'Style', 'checkbox', 'String', 'Auto scale', ...
    'Position', [180, 48, 120, 22], 'Value', 0);

initialRemoveArtifact = false;
initialArtifactWindow = 0;
if isstruct(art_rem_settings) && isfield(art_rem_settings, 'artifact_window_ms')
    initialArtifactWindow = art_rem_settings.artifact_window_ms;
    initialRemoveArtifact = initialArtifactWindow > 0;
end
removeArtifactCheckbox = uicontrol('Parent', artifactPanel, 'Style', 'checkbox', 'String', 'Remove artifact', ...
    'Position', [12, 140, 180, 22], 'Value', double(initialRemoveArtifact), 'Callback', @syncArtifactEnable);
uicontrol('Parent', artifactPanel, 'Style', 'text', 'String', 'Artifact window (ms)', ...
    'Position', [12, 108, 180, 20], 'HorizontalAlignment', 'left');
artifactWindowEdit = uicontrol('Parent', artifactPanel, 'Style', 'edit', 'BackgroundColor', 'white', ...
    'String', num2str(initialArtifactWindow), 'Position', [12, 80, 100, 24]);

set(sourcePopup, 'Callback', @sourceChangedCallback);
sourceChangedCallback();
syncIndexEditsEnable();
syncArtifactEnable();

uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Calculate', ...
    'Position', [368, 16, 100, 32], 'Callback', @applyCallback);
uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Cancel', ...
    'Position', [476, 16, 100, 32], 'Callback', @cancelCallback);

uiwait(fig);

    function out = mergeState(baseState, overrideState)
        out = baseState;
        if ~isstruct(overrideState)
            return
        end
        fields = fieldnames(baseState);
        for k = 1:numel(fields)
            f = fields{k};
            if isfield(overrideState, f)
                out.(f) = overrideState.(f);
            end
        end
    end

    function applyCallback(~, ~)
        sourceType = sourceValues{get(sourcePopup, 'Value')};
        showMuaVal = logical(get(showMuaCheckbox, 'Value'));
        showCsdVal = logical(get(showCsdCheckbox, 'Value'));
        startIndexVal = str2double(strrep(get(startIndexEdit, 'String'), ',', '.'));
        endIndexVal = str2double(strrep(get(endIndexEdit, 'String'), ',', '.'));
        useAllVal = logical(get(useAllCheckbox, 'Value'));

        shiftVal = str2double(strrep(get(shiftEdit, 'String'), ',', '.'));
        xMinVal = str2double(strrep(get(xMinEdit, 'String'), ',', '.'));
        xMaxVal = str2double(strrep(get(xMaxEdit, 'String'), ',', '.'));
        hpVal = initialState.hpCutoffHz;
        baselineVal = initialState.baselineBoundarySec * timeUnitFactor;
        smoothVal = initialState.heatmapSmoothSigma;
        contrastVal = initialState.contrastPercent;
        artifactWindowVal = str2double(strrep(get(artifactWindowEdit, 'String'), ',', '.'));

        numbers = [shiftVal, xMinVal, xMaxVal, hpVal, baselineVal, smoothVal, contrastVal, startIndexVal, endIndexVal, artifactWindowVal];
        if any(~isfinite(numbers)) || any(isnan(numbers))
            errordlg('Please fill all numeric fields with valid numbers.', 'Mean Parameters', 'modal');
            return
        end
        if shiftVal <= 0
            errordlg('Channel spacing must be > 0.', 'Mean Parameters', 'modal');
            return
        end
        if xMinVal >= xMaxVal
            errordlg('X min must be less than X max.', 'Mean Parameters', 'modal');
            return
        end

        xLimitsSec = [xMinVal, xMaxVal] / timeUnitFactor;
        baselineBoundarySec = baselineVal / timeUnitFactor;
        meanWindowSec = max(abs(xLimitsSec)) * 2;
        if ~isempty(Fs) && Fs > 0 && round(meanWindowSec * Fs) < 2
            errordlg(sprintf(['Mean window is shorter than two samples (%.6g s at %g Hz). ' ...
                'Increase X range.'], meanWindowSec, Fs), 'Mean Parameters', 'modal');
            return
        end
        if showCsdVal && ~isempty(channelEnabled) && nnz(channelEnabled) < 4
            errordlg('CSD requires at least 4 enabled channels.', 'Mean Parameters', 'modal');
            return
        end
        selectedCount = sourceCount(sourceType);
        rangeMin = 1;
        rangeMax = max(1, selectedCount);
        startIndexVal = round(startIndexVal);
        endIndexVal = round(endIndexVal);
        calcStart = startIndexVal;
        calcEnd = endIndexVal;
        if useAllVal
            calcStart = rangeMin;
            calcEnd = rangeMax;
        end
        if selectedCount < 1
            errordlg(sprintf('No points available for "%s".', sourceType), 'Mean Parameters', 'modal');
            return
        end
        if calcStart < rangeMin || calcStart > rangeMax || calcEnd < rangeMin || calcEnd > rangeMax || calcStart > calcEnd
            errordlg(sprintf('Invalid index range [%d, %d]. Available range: [%d, %d].', ...
                calcStart, calcEnd, rangeMin, rangeMax), ...
                'Mean Parameters', 'modal');
            return
        end

        removeBaselineVal = logical(get(removeBaselineCheckbox, 'Value'));
        hpEnabledVal = logical(initialState.hpFilterEnabled);
        baselineEnabledVal = logical(initialState.baselineEnabled);
        muaWhiteVal = logical(initialState.muaWhiteTraces);
        splitGroupsVal = logical(initialState.csd_split_by_channel_gaps);
        showOriginalVal = logical(get(showOriginalCheckbox, 'Value'));
        autoScaleVal = logical(get(autoScaleCheckbox, 'Value'));
        removeArtifactVal = logical(get(removeArtifactCheckbox, 'Value'));

        meanOpts = struct();
        meanOpts.removeBaseline = removeBaselineVal;
        meanOpts.show_spikes = showMuaVal;
        meanOpts.show_CSD = showCsdVal;
        meanOpts.shiftCoeff = shiftVal;
        meanOpts.xLimitsSec = xLimitsSec;
        meanOpts.csd_hp_cutoff_hz = hpVal;
        meanOpts.csd_baseline_boundary_sec = baselineBoundarySec;
        meanOpts.hpFilterEnabled = hpEnabledVal;
        meanOpts.baselineEnabled = baselineEnabledVal;
        meanOpts.heatmapSmoothSigma = smoothVal;
        meanOpts.contrastPercent = contrastVal;
        meanOpts.muaWhiteTraces = muaWhiteVal;
        meanOpts.showOriginalTraces = showOriginalVal;
        meanOpts.autoScale = autoScaleVal;
        meanOpts.removeArtifact = removeArtifactVal;
        meanOpts.artifactWindow_ms = artifactWindowVal;
        meanOpts.startIndex = calcStart;
        meanOpts.endIndex = calcEnd;
        meanOpts.csd_split_by_channel_gaps = splitGroupsVal;
        csd_split_by_channel_gaps = splitGroupsVal;
        csd_contrast_coef = normalizeCsdContrastCoef(contrastVal);
        csd_contrast_is_display = true;
        if ~isstruct(meanControlsState)
            meanControlsState = struct();
        end
        modeKey = 'mua';
        if showCsdVal
            modeKey = 'csd';
        end
        meanControlsState.(modeKey) = struct( ...
            'schemaVersion', 2, ...
            'contrastPercent', contrastVal, ...
            'hpCutoffHz', hpVal, ...
            'baselineBoundarySec', baselineBoundarySec, ...
            'xLimSec', xLimitsSec, ...
            'hpFilterEnabled', hpEnabledVal, ...
            'baselineEnabled', baselineEnabledVal, ...
            'muaWhiteTraces', muaWhiteVal, ...
            'heatmapSmoothSigma', smoothVal, ...
            'csd_split_by_channel_gaps', splitGroupsVal);
        meanControlsState.preDialog = struct( ...
            'sourceType', sourceType, ...
            'startIndex', startIndexVal, ...
            'endIndex', endIndexVal, ...
            'useAll', useAllVal, ...
            'show_spikes', showMuaVal, ...
            'show_CSD', showCsdVal, ...
            'shiftCoeff', shiftVal, ...
            'removeBaseline', removeBaselineVal, ...
            'csd_split_by_channel_gaps', splitGroupsVal);
        saveChannelSettings('meanControlsState', 'csd_contrast_coef', 'csd_contrast_is_display', 'csd_split_by_channel_gaps');

        wasApplied = true;
        uiresume(fig);
        delete(fig);
    end

    function cancelCallback(~, ~)
        wasApplied = false;
        if isvalid(fig)
            uiresume(fig);
            delete(fig);
        end
    end

    function sourceChangedCallback(~, ~)
        selectedSourceType = sourceValues{get(sourcePopup, 'Value')};
        selectedCount = sourceCount(selectedSourceType);
        maxIndex = max(1, selectedCount);
        if initialEndIndex < 1
            initialEndIndex = maxIndex;
        end
        set(startIndexEdit, 'String', num2str(min(max(initialStartIndex, 1), maxIndex)));
        set(endIndexEdit, 'String', num2str(min(max(initialEndIndex, 1), maxIndex)));
        set(rangeHintLabel, 'String', sprintf('Available range: 1..%d', maxIndex));
        syncArtifactEnable();
    end

    function syncIndexEditsEnable(~, ~)
        enableState = 'on';
        if logical(get(useAllCheckbox, 'Value'))
            enableState = 'off';
        end
        set(startIndexEdit, 'Enable', enableState);
        set(endIndexEdit, 'Enable', enableState);
    end

    function syncArtifactEnable(~, ~)
        enableState = 'off';
        selectedSourceType = sourceValues{get(sourcePopup, 'Value')};
        if strcmp(selectedSourceType, 'stimuli') && logical(get(removeArtifactCheckbox, 'Value'))
            enableState = 'on';
        end
        set(artifactWindowEdit, 'Enable', enableState);
        set(removeArtifactCheckbox, 'Enable', onOff(strcmp(selectedSourceType, 'stimuli')));
    end

    function state = onOff(flag)
        state = 'off';
        if flag
            state = 'on';
        end
    end

    function count = sourceCount(sourceTypeIn)
        count = config.eventsCount;
        if strcmp(sourceTypeIn, 'stimuli')
            count = config.stimuliCount;
        end
    end
end
