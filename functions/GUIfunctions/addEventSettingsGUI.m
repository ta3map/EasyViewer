function addEventSettingsGUI()
    global add_event_settings SettingsFilepath
    global channelTable

    figTag = 'EventCreation';
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    if ~isempty(guiFig)
        figure(guiFig);
        return
    end

    updatedData = get(channelTable, 'Data');

    if exist(SettingsFilepath, 'file')
        load(SettingsFilepath, 'add_event_settings');
    end

    if isempty(add_event_settings)
        add_event_settings.signal_type = 'lfp';
        add_event_settings.mode = 'manual';
        add_event_settings.channel = 1;
        add_event_settings.polarity = 'positive';
        add_event_settings.timeWindow = 10;
        add_event_settings.minPeakHeight = 10;
        add_event_settings.maxPeakWidth = 50;
    end

    if ~isfield(add_event_settings, 'signal_type')
        add_event_settings.signal_type = 'lfp';
    end
    if ~isfield(add_event_settings, 'minPeakHeight')
        add_event_settings.minPeakHeight = 10;
    end
    if ~isfield(add_event_settings, 'maxPeakWidth')
        add_event_settings.maxPeakWidth = 50;
    end

    ch_inx = add_event_settings.channel;
    channelNames = updatedData(:, 1)';
    if ch_inx > length(channelNames) || ch_inx < 1
        ch_inx = 1;
        add_event_settings.channel = 1;
    end

    fDet = figure('Name', 'Manual events settings', 'Tag', figTag, 'NumberTitle', 'off', ...
        'MenuBar', 'none', 'ToolBar', 'none', 'Position', [100, 100, 360, 260], ...
        'Resize', 'off', 'WindowStyle', 'modal');

    uicontrol('Style', 'text', 'Position', [20, 210, 130, 22], 'String', 'Signal source:', 'HorizontalAlignment', 'left');
    signalTypeList = uicontrol('Style', 'popupmenu', 'Position', [160, 210, 170, 22], 'String', {'lfp', 'CSD'}, 'Value', find(strcmp({'lfp', 'CSD'}, add_event_settings.signal_type)));

    uicontrol('Style', 'text', 'Position', [20, 176, 130, 22], 'String', 'Detection Mode:', 'HorizontalAlignment', 'left');
    modeList = uicontrol('Style', 'popupmenu', 'Position', [160, 176, 170, 22], 'String', {'manual', 'locked', 'peak_detection'}, 'Value', find(strcmp({'manual', 'locked', 'peak_detection'}, add_event_settings.mode)), 'Callback', @modeChanged);

    uicontrol('Style', 'text', 'Position', [20, 142, 130, 22], 'String', 'Channel Number:', 'HorizontalAlignment', 'left');
    popupChannel = uicontrol('Style', 'popupmenu', 'String', channelNames, 'Value', ch_inx, 'Position', [160, 142, 170, 22]);

    uicontrol('Style', 'text', 'Position', [20, 108, 130, 22], 'String', 'Polarity:', 'HorizontalAlignment', 'left');
    polarityList = uicontrol('Style', 'popupmenu', 'Position', [160, 108, 170, 22], 'String', {'positive', 'negative'}, 'Value', find(strcmp({'positive', 'negative'}, add_event_settings.polarity)));

    uicontrol('Style', 'text', 'Position', [20, 74, 130, 22], 'String', 'Time Window (ms):', 'HorizontalAlignment', 'left');
    timeWindow = uicontrol('Style', 'edit', 'Position', [160, 74, 170, 22], 'String', num2str(add_event_settings.timeWindow), 'BackgroundColor', 'white');

    minPeakHeightText = uicontrol('Style', 'text', 'Position', [20, 74, 130, 22], 'String', 'Min Peak Height:', 'Visible', 'off', 'HorizontalAlignment', 'left');
    minPeakHeightEdit = uicontrol('Style', 'edit', 'Position', [160, 74, 170, 22], 'String', num2str(add_event_settings.minPeakHeight), 'Visible', 'off', 'BackgroundColor', 'white');

    maxPeakWidthText = uicontrol('Style', 'text', 'Position', [20, 42, 130, 22], 'String', 'Max Peak Width (ms):', 'Visible', 'off', 'HorizontalAlignment', 'left');
    maxPeakWidthEdit = uicontrol('Style', 'edit', 'Position', [160, 42, 170, 22], 'String', num2str(add_event_settings.maxPeakWidth), 'Visible', 'off', 'BackgroundColor', 'white');

    uicontrol('Style', 'pushbutton', 'Position', [150, 16, 80, 28], 'String', 'Save', 'Callback', @saveSettings);
    uicontrol('Style', 'pushbutton', 'Position', [240, 16, 90, 28], 'String', 'Cancel', 'Callback', @(~,~) close(fDet));

    modeChanged();

    function modeChanged(~, ~)
        modeValue = get(modeList, 'Value');
        if modeValue == 1
            set([popupChannel, polarityList, timeWindow], 'Enable', 'off');
            set([minPeakHeightText, minPeakHeightEdit, maxPeakWidthText, maxPeakWidthEdit], 'Visible', 'off');
            set(timeWindow, 'Visible', 'on');
        elseif modeValue == 2
            set([popupChannel, polarityList, timeWindow], 'Enable', 'on');
            set([minPeakHeightText, minPeakHeightEdit, maxPeakWidthText, maxPeakWidthEdit], 'Visible', 'off');
            set(timeWindow, 'Visible', 'on');
        elseif modeValue == 3
            set([popupChannel, polarityList, timeWindow], 'Enable', 'on');
            set(timeWindow, 'Visible', 'off');
            set([minPeakHeightText, minPeakHeightEdit, maxPeakWidthText, maxPeakWidthEdit], 'Visible', 'on');
            set(fDet, 'Position', [100, 100, 360, 300]);
        end
    end

    function saveSettings(~, ~)
        ch_inx = popupChannel.Value;
        settings.signal_type = get(signalTypeList, 'String');
        settings.signal_type = settings.signal_type{get(signalTypeList, 'Value')};
        settings.mode = get(modeList, 'String');
        settings.mode = settings.mode{get(modeList, 'Value')};
        settings.polarity = get(polarityList, 'String');
        settings.polarity = settings.polarity{get(polarityList, 'Value')};
        settings.channel = ch_inx;
        settings.timeWindow = str2double(get(timeWindow, 'String'));
        settings.minPeakHeight = str2double(get(minPeakHeightEdit, 'String'));
        settings.maxPeakWidth = str2double(get(maxPeakWidthEdit, 'String'));
        add_event_settings = settings;
        save(SettingsFilepath, 'add_event_settings', '-append');
        close(fDet);
    end
end
