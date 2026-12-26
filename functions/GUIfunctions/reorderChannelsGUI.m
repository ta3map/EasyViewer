function reorderChannelsGUI()
    global channelNames channelFileOrder
    global channelEnabled scalingCoefficients colorsIn lineCoefficients
    global mean_group_ch csd_avaliable filter_avaliable baseline_subtract_available filterSettings
    global spks lfpVar event_channels autodetection_settings
    global channelGroup stim_channels

    figTag = 'reorderChannelsGUI';
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    if ~isempty(guiFig)
        figure(guiFig);
        return
    end

    n = numel(channelNames);
    order = 1:n;

    fig = figure('Name', 'Reorder channels', 'NumberTitle', 'off', ...
        'Position', [120, 120, 420, 460], 'Resize', 'off', ...
        'MenuBar', 'none', 'ToolBar', 'none', ...
        'Tag', figTag, 'WindowStyle', 'modal');

    channelList = uicontrol('Parent', fig, 'Style', 'listbox', ...
        'Position', [20, 70, 250, 370], ...
        'String', channelNames(order), 'Value', 1);

    uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Up', ...
        'Position', [290, 380, 110, 32], 'Callback', @moveUp);
    uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Down', ...
        'Position', [290, 340, 110, 32], 'Callback', @moveDown);
    uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Top', ...
        'Position', [290, 300, 110, 32], 'Callback', @moveTop);
    uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Bottom', ...
        'Position', [290, 260, 110, 32], 'Callback', @moveBottom);

    saveBtn = uicontrol('Parent', fig, 'Style', 'pushbutton', 'String', 'Save', ...
        'Position', [20, 20, 120, 36], 'Enable', 'off', 'Callback', @saveOrder);

    function moveUp(~, ~)
        k = get(channelList, 'Value');
        if k <= 1
            return
        end
        order([k - 1, k]) = order([k, k - 1]);
        showOrder(k - 1);
    end

    function moveDown(~, ~)
        k = get(channelList, 'Value');
        if k >= n
            return
        end
        order([k, k + 1]) = order([k + 1, k]);
        showOrder(k + 1);
    end

    function moveTop(~, ~)
        k = get(channelList, 'Value');
        order = [order(k), order(1:k - 1), order(k + 1:end)];
        showOrder(1);
    end

    function moveBottom(~, ~)
        k = get(channelList, 'Value');
        order = [order(1:k - 1), order(k + 1:end), order(k)];
        showOrder(n);
    end

    function showOrder(selected)
        set(channelList, 'String', channelNames(order), 'Value', selected);
        state = 'off';
        if ~isequal(order, 1:n)
            state = 'on';
        end
        set(saveBtn, 'Enable', state);
    end

    function saveOrder(~, ~)
        applyDisplayOrder(order);
        saveChannelSettings();
        refreshViewer();
        order = 1:n;
        showOrder(get(channelList, 'Value'));
    end

    function applyDisplayOrder(perm)
        if numel(channelFileOrder) ~= n
            channelFileOrder = 1:n;
        end
        channelFileOrder = channelFileOrder(perm);
        channelNames = channelNames(perm);
        channelEnabled = channelEnabled(perm);
        scalingCoefficients = scalingCoefficients(perm);
        colorsIn = colorsIn(perm);
        lineCoefficients = lineCoefficients(perm);
        mean_group_ch = mean_group_ch(perm);
        csd_avaliable = csd_avaliable(perm);
        filter_avaliable = filter_avaliable(perm);
        baseline_subtract_available = baseline_subtract_available(perm);
        channelGroup = normalizeChannelGroup(channelGroup, n);
        channelGroup = channelGroup(perm);
        filterSettings.channelsToFilter = reorderChannelDim(filterSettings.channelsToFilter, perm);
        spks = reorderChannelVector(spks, perm);
        lfpVar = reorderChannelDim(lfpVar, perm);

        % event_channels and autodetection settings live in session order.
        rank = zeros(1, n);
        rank(perm) = 1:n;
        if ~isempty(event_channels)
            mask = event_channels >= 1 & event_channels <= n;
            event_channels(mask) = rank(event_channels(mask));
        end
        alignStimChannels();
        mask = stim_channels >= 1 & stim_channels <= n;
        stim_channels(mask) = rank(stim_channels(mask));
        if isstruct(autodetection_settings)
            if ~isfield(autodetection_settings, 'ChannelIndexSpace') ...
                    || ~strcmpi(char(autodetection_settings.ChannelIndexSpace), 'session')
                if isfield(autodetection_settings, 'MainChannel')
                    autodetection_settings.MainChannel = fileToSessionChannel(round(double(autodetection_settings.MainChannel)));
                end
                if isfield(autodetection_settings, 'SubtractChannel')
                    autodetection_settings.SubtractChannel = fileToSessionChannel(round(double(autodetection_settings.SubtractChannel)));
                end
                autodetection_settings.ChannelIndexSpace = 'session';
            end
            if isfield(autodetection_settings, 'MainChannel')
                ch = round(double(autodetection_settings.MainChannel));
                if isfinite(ch) && ch >= 1 && ch <= n
                    autodetection_settings.MainChannel = rank(ch);
                end
            end
            if isfield(autodetection_settings, 'SubtractChannel')
                ch = round(double(autodetection_settings.SubtractChannel));
                if isfinite(ch) && ch >= 1 && ch <= n
                    autodetection_settings.SubtractChannel = rank(ch);
                end
            end
        end
    end
end

function refreshViewer()
    viewer = findobj('Type', 'figure', 'Tag', 'SignalViewerGUI');
    if isempty(viewer)
        return
    end
    viewer = viewer(1);
    ud = get(viewer, 'UserData');
    if ~isstruct(ud)
        return
    end
    if isfield(ud, 'updateTable')
        ud.updateTable();
    end
    if isfield(ud, 'updateLocalCoefs')
        ud.updateLocalCoefs();
    end
    if isfield(ud, 'updatePlot')
        ud.updatePlot('full_rebuild');
    end
    syncEventTable();
end
