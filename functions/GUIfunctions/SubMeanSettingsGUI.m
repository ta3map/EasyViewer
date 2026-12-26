function SubMeanSettingsGUI()

    figTag = 'SubMeanSettingsGUI';
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    if ~isempty(guiFig)
        figure(guiFig);
        return
    end

    global channelNames mean_group_ch matFilePath

    SubMeanSettingsFig = figure('Name', 'Average subtraction settings', 'Tag', figTag, 'NumberTitle', 'off', ...
                'MenuBar', 'none', 'ToolBar', 'none',...
                'Position', [300  100  380  460], ...
                'Resize', 'off',  'WindowStyle', 'modal');

    if numel(channelNames)<2
        close(SubMeanSettingsFig);
    end
    tableData = [channelNames; num2cell(mean_group_ch)]';
    hTable = uitable('Data', tableData, ...
            'ColumnName', {'Channel', 'Enabled'}, ...
            'ColumnFormat', {'char', 'logical'}, ...
            'ColumnEditable', [false true], ...
            'Position', [16, 90, 348, 350], 'Parent', SubMeanSettingsFig);

    uicontrol('Style', 'pushbutton', 'String', 'Select ALL', 'Position', [16, 54, 110, 26], 'Callback', @selectAll);
    uicontrol('Style', 'pushbutton', 'String', 'Deselect ALL', 'Position', [134, 54, 120, 26], 'Callback', @deselectAll);
    uicontrol('Style', 'pushbutton', 'Position', [176, 14, 90, 28], 'String', 'Apply', 'Callback', @saveSettings);
    uicontrol('Style', 'pushbutton', 'Position', [274, 14, 90, 28], 'String', 'Cancel', 'Callback', @cancelSettings);

    uiwait(SubMeanSettingsFig);

    function selectAll(~, ~)
        hTable.Data(:,2) = num2cell(true(size(hTable.Data(:,2))));
    end

    function deselectAll(~, ~)
        hTable.Data(:,2) = num2cell(false(size(hTable.Data(:,2))));
    end

    function saveSettings(~, ~)
        updatedData = get(hTable, 'Data');
        mean_group_ch = np_flatten([updatedData{:, 2}]);
        updatePlot();
        [path, name, ~] = fileparts(matFilePath);
        channelSettingsFilePath = fullfile(path, [name '_channelSettings.stn']);
        save(channelSettingsFilePath, 'mean_group_ch', '-append');
        uiresume(SubMeanSettingsFig);
        close(SubMeanSettingsFig);
    end

    function cancelSettings(~, ~)
        uiresume(SubMeanSettingsFig);
        close(SubMeanSettingsFig);
    end
end
