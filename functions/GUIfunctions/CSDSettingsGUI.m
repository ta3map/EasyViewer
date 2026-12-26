function activeChannels = CSDSettingsGUI()

    activeChannels = [];

    global channelNames csd_avaliable matFilePath csd_smooth_coef csd_contrast_coef
    global csd_contrast_is_display csd_split_by_channel_gaps

    figTag = 'CSDSettingsGUI';
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    if ~isempty(guiFig)
        figure(guiFig);
        activeChannels = find(csd_avaliable);
        return
    end

    csd_contrast_coef = normalizeCsdContrastCoef(csd_contrast_coef);
    csd_contrast_is_display = true;

    CSDSettingsFig = figure('Name', 'CSD Displaying Settings', 'Tag', figTag, 'NumberTitle', 'off', ...
                'MenuBar', 'none', 'ToolBar', 'none', ...
                'Position', [300  100  400  460], ...
                'Resize', 'off',  'WindowStyle', 'modal');

    if numel(channelNames) < 2
        close(CSDSettingsFig);
    end

    tableData = [channelNames; num2cell(csd_avaliable)]';
    hTable = uitable('Data', tableData, ...
            'ColumnName', {'Channel', 'Enabled'}, ...
            'ColumnFormat', {'char', 'logical'}, ...
            'ColumnEditable', [false true], ...
            'Position', [16, 150, 368, 290], 'Parent', CSDSettingsFig);

    uicontrol('Style', 'pushbutton', 'String', 'Select ALL', 'Position', [16, 116, 110, 26], 'Callback', @selectAll);
    uicontrol('Style', 'pushbutton', 'String', 'Deselect ALL', 'Position', [134, 116, 120, 26], 'Callback', @deselectAll);

    uicontrol('Style', 'text', 'String', 'Contrast Coef:', 'Position', [16, 82, 110, 20], 'HorizontalAlignment', 'left');
    csdContrastCoeffEdit = uicontrol('Style', 'edit', 'String', num2str(csd_contrast_coef, '%.3g'), ...
        'Position', [140, 80, 80, 24], 'BackgroundColor', 'white');
    uicontrol('Style', 'text', 'String', '%', 'Position', [226, 82, 30, 20], 'HorizontalAlignment', 'left');

    uicontrol('Style', 'text', 'String', 'Smooth Coef:', 'Position', [16, 50, 110, 20], 'HorizontalAlignment', 'left');
    csdSmoothCoefEdit = uicontrol('Style', 'edit', 'String', num2str(csd_smooth_coef), ...
        'Position', [140, 48, 80, 24], 'BackgroundColor', 'white');

    uicontrol('Style', 'pushbutton', 'Position', [196, 12, 90, 28], 'String', 'Apply', 'Callback', @saveSettings);
    uicontrol('Style', 'pushbutton', 'Position', [294, 12, 90, 28], 'String', 'Cancel', 'Callback', @cancelSettings);

    uiwait(CSDSettingsFig);

    function selectAll(~, ~)
        hTable.Data(:,2) = num2cell(true(size(hTable.Data(:,2))));
    end

    function deselectAll(~, ~)
        hTable.Data(:,2) = num2cell(false(size(hTable.Data(:,2))));
    end

    function saveSettings(~, ~)
        updatedData = get(hTable, 'Data');
        csd_avaliable = np_flatten([updatedData{:, 2}]);
        activeChannels = find(csd_avaliable);
        contrastVal = str2double(get(csdContrastCoeffEdit, 'String'));
        csd_contrast_coef = normalizeCsdContrastCoef(contrastVal);
        csd_contrast_is_display = true;
        csd_smooth_coef = str2double(get(csdSmoothCoefEdit, 'String'));
        updatePlot();
        saveChannelSettings('csd_avaliable', 'csd_smooth_coef', 'csd_contrast_coef', 'csd_contrast_is_display', 'csd_split_by_channel_gaps');
        uiresume(CSDSettingsFig);
        close(CSDSettingsFig);
    end

    function cancelSettings(~, ~)
        activeChannels = find(csd_avaliable);
        uiresume(CSDSettingsFig);
        close(CSDSettingsFig);
    end
end
