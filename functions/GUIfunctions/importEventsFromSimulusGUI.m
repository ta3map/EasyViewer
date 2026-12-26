function importEventsFromSimulusGUI()
    % Global variables
    global events stims time lfp_file channelNames ch_inxs
    global event_amplitudes event_channels event_widths event_prominences event_metadata

    % Идентификатор (tag) для GUI фигуры
    figTag = 'importEventsFromSimulusGUI';
    
    % Поиск открытой фигуры с заданным идентификатором
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    
    if ~isempty(guiFig)
        % Делаем существующее окно текущим (активным)
        figure(guiFig);
        return
    end
    
    % Initialize GUI
    hFig = figure('Name', 'Import Events from Stimulus', 'NumberTitle', 'off', ...
                  'Position', [100, 100, 340, 430], 'Resize', 'off', ...
                  'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
                  'Tag', figTag,  'WindowStyle', 'modal');

    uicontrol('Style', 'text', 'Position', [16, 396, 200, 20], ...
              'String', 'Select Channels:', 'HorizontalAlignment', 'left');
    channelList = uicontrol('Style', 'listbox', 'Position', [16, 176, 308, 214], ...
                            'String', channelNames(ch_inxs), ...
                            'Max', length(ch_inxs), 'Min', 1);
    uicontrol('Style', 'text', 'Position', [16, 142, 140, 20], ...
              'String', 'Minimum Distance:', 'HorizontalAlignment', 'left');
    minDistEdit = uicontrol('Style', 'edit', 'Position', [170, 140, 154, 24], 'String', '100');

    uicontrol('Style', 'text', 'Position', [16, 110, 140, 20], ...
              'String', 'Amplitude Criterion:', 'HorizontalAlignment', 'left');
    ampCriteriaPopup = uicontrol('Style', 'popupmenu', 'Position', [170, 108, 154, 24], ...
                                 'String', {'Maximum', 'Minimum'});

    uicontrol('Style', 'text', 'Position', [16, 52, 308, 48], ...
              'String', 'Import Selected clusters stimuli closer than the minimum distance and keeps the maximum or minimum averaged sample. Import All copies every stimulus.', ...
              'HorizontalAlignment', 'left');

    analyzeButton = uicontrol('Style', 'pushbutton', 'Position', [16, 14, 120, 28], ...
                              'String', 'Import Selected', 'Callback', @analyzeData);
    importAllButton = uicontrol('Style', 'pushbutton', 'Position', [142, 14, 90, 28], ...
                                'String', 'Import All', 'Callback', @importAllData);
    uicontrol('Style', 'pushbutton', 'Position', [238, 14, 86, 28], ...
              'String', 'Cancel', 'Callback', @(~,~) close(hFig));

    uiwait(hFig);

    function analyzeData(~, ~)
        selectedListPositions = channelList.Value;
        selectedChannels = ch_inxs(selectedListPositions);
        minDist = str2double(minDistEdit.String) / 1000; % Convert ms to seconds
        ampCriterion = ampCriteriaPopup.Value;

        analyzedStims = [];
        analyzedAmplitudes = [];
        analyzedChannels = [];
        analyzedMetadata = [];
        
        i = 1;
        while i <= length(stims)
            stimCluster = stims(i);
            j = i + 1;
            while j <= length(stims) && (stims(j) - stims(i)) < minDist
                stimCluster = [stimCluster; stims(j)];
                j = j + 1;
            end

            stimClusterInxs = ClosestIndex(stimCluster, time, true);
            fileCols = sessionToFileChannel(selectedChannels);
            [fileColsSorted, colOrder] = sort(fileCols);
            rawCols = lfp_file.lfp(stimClusterInxs, fileColsSorted);
            [~, colBack] = sort(colOrder);
            clusterData = mean(rawCols(:, colBack), 2);
            
            if ampCriterion == 1
                % Select maximum amplitude
                [amplitude, maxIdx] = max(clusterData);
                analyzedStims = [analyzedStims; stimCluster(maxIdx)];
                analyzedAmplitudes = [analyzedAmplitudes; amplitude];
                criterion_str = 'Maximum';
            else
                % Select minimum amplitude
                [amplitude, minIdx] = min(clusterData);
                analyzedStims = [analyzedStims; stimCluster(minIdx)];
                analyzedAmplitudes = [analyzedAmplitudes; amplitude];
                criterion_str = 'Minimum';
            end
            
            analyzedChannels = [analyzedChannels; selectedChannels(:)'];
            
            metadata = createDefaultEventMetadata('stimulus', 1);
            metadata.source = 'stimulus';
            metadata.method = criterion_str;
            metadata.data_type = 'LFP';
            metadata.polarity = criterion_str;
            metadata.detection_params = struct(...
                'selectedChannels', selectedChannels, ...
                'minDistance', minDist, ...
                'ampCriterion', criterion_str);
            if isempty(analyzedMetadata)
                analyzedMetadata = metadata;
            else
                analyzedMetadata(end+1, 1) = metadata;
            end

            i = j;
        end

        setEventsState(analyzedStims, ...
            'amplitudes', analyzedAmplitudes, ...
            'channels', analyzedChannels, ...
            'widths', NaN(size(analyzedStims)), ...
            'prominences', NaN(size(analyzedStims)), ...
            'metadata', analyzedMetadata, ...
            'source', 'stimulus', ...
            'sync', false);
        uiresume(hFig);
        close(hFig)
    end

    function importAllData(~, ~)
        meta = createDefaultEventMetadata('stimulus', numel(stims));
        for i = 1:numel(stims)
            meta(i).method = 'import_all';
            meta(i).data_type = 'LFP';
            meta(i).polarity = 'unknown';
        end
        setEventsState(stims(:), ...
            'amplitudes', NaN(numel(stims), 1), ...
            'channels', ones(numel(stims), 1), ...
            'widths', NaN(numel(stims), 1), ...
            'prominences', NaN(numel(stims), 1), ...
            'metadata', meta, ...
            'source', 'stimulus', ...
            'sync', false);
        uiresume(hFig);
        close(hFig)
    end
end
