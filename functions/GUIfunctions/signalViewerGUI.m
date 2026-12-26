function signalViewerGUI(filePath)
    % Все global объявления должны быть в самом начале функции
    % EV_version и EV_date задаются в initEasyViewer
    global EV_path EV_version EV_date
   
    global Fs N time chosen_time_interval ch_inxs m_coef
    global shiftCoeff eventTable
    global lfp_file hd spks spks_events multiax chnlGrp
    
    global matFilePath matFileName channelSettingsFilePath
    global timeUnitFactor selectedUnit
    global initialDir
    global events event_inx events_exist event_comments event_indices
    global event_amplitudes event_channels event_widths event_prominences event_metadata
    global stims stim_inx stims_exist stim_channels
    global channelGroup
    global lastOpenedFiles
    global updatedData
    global zavp newFs selectedCenter
    global time_back time_forward
    global figure_position timeForwardEdit
    global std_coef binsize % спайки/CSD
    global ch_labels_l colors_in_l  widths_in_l
    global add_event_settings
    global timeSlider yLimMinEdit yLimMaxEdit yLimResetBtn menu_visible filterSettings
    global eventNavSlider stimNavSlider freeTimeEdit stimNavEdit
    global rightTabs bottomTabs navTabSyncing
    global shiftCoeffEdit
    global viewerYlimManual viewerYlim
    global previousSliderValue % сохраняем предыдущее значение слайдера
    global data_loaded
    global SettingsFilepath
    global csd_smooth_coef csd_contrast_coef csd_contrast_is_display
    global csd_split_by_channel_gaps
    global autodetection_settings
    global lfpVar windowSize
    global timeCenterPopup viewerNavSyncFunc
    global event_title_string evfilename eventDeleteEdit StimuliTitle
    global stimulusTable selected_stim_rows
    global lastEventsFilePath
    global channelLayoutFilePath
    global channelLayoutNameGrid
    global art_rem_settings
    global lines_and_styles
    global auto_open_last_file
    global visualSettings
    global axes_background_color
    global keyboardpressed previousKey
    global plot_updating loading_text_handle % флаг обновления графика и handle текста
    global ica_flag pca_flag
    global autoSetNewFsFromFs % флаг автоматической установки newFs на основе Fs
    global autoSetTimeWindowsFromSweeps % флаг автоматической установки time_back/time_forward на основе свипов
    global stims_loaded_from_settings % флаг загрузки стимулов из настроек
    
    % Кэшированные данные последнего updatePlot для ручных событий
    global lastPlotTimeResForEvents lastPlotDataResForEvents lastPlotChInxsForEvents
    global viewerPlotDataCache
    % Переменные для работы со свипами
    global sweep_info sweep_inx % информация о свипах и индекс текущего свипа
    global numChannels % число каналов
    global tableData
    global channelTable % отображаемые данные о каналах
    global channelNames % названия каналов
    global channelFileOrder % столбец файла для каждой позиции списка
    global channelEnabled % вкл/выкл каналы
    global scalingCoefficients % множитель амплитуды
    global colorsIn % цвет линии
    global lineCoefficients % толщина линии
    global mean_group_ch % каналы учавствующие в усреднении
    global csd_avaliable % каналы которые показывают CSD
    global filter_avaliable % каналы к которым применяется фильтрация
    global baseline_subtract_available % каналы с вычитанием базовой линии
    global t_mean_profile
    global event_calling outside_calling_filepath zav_calling table_calling 
    global call_mean_events call_csd call_closeall zav_saving 
    global call_resetMainWindowButtons call_updateTable
    global call_setStandardChannelSettings
    global saveChannelSettingsFunc
    global updateTableFunc updateLocalCoefsFunc updatePlotFunc
    global event_label_click_callback stim_label_click_callback
    global meanControlsState
    global full_channel_trace_state
    global mainPlotGfx
    global slope_measurement_settings slope_measurement_results
    global analysis_smooth_enabled analysis_smooth_span analysis_smooth_method
    global viewerAnalysisActive analysisAx viewerAnalysisCurrent
    global analysisChannelPopup analysisPolarityPopup analysisSmoothCheck
    global analysisSpanEdit analysisMethodPopup analysisSlopeEdit analysisSourcePopup
    global analysisWindowTable measurementsTable
    global measurementsCurrentLabel measurementsAverageLabel
    global analysisShowBaseline analysisShowPeak analysisShowSlope analysisShowOnset
    selectedMeasurementRow = [];
    analysisTabSyncing = false;
    viewerAnalysisActive = false;

    debugState('signalViewerGUI', 'Signal Viewer Started')

    if nargin < 1
        filePath = [];
    end

    loadGlobalSettings();

    figTag = 'SignalViewerGUI';
    guiFig = findobj('Type', 'figure', 'Tag', figTag);
    if ~isempty(guiFig)
        if ~isempty(filePath)
            [~, ~, ext] = fileparts(filePath);
            switch lower(ext)
                case {'.ev', '.mua'}
                    outside_calling_filepath = filePath;
                    event_calling();
                case {'.mat', '.abf'}
                    zav_calling(filePath);
                    table_calling();
            end
        end
        registerViewerSessionCallbacks(guiFig);
        figure(guiFig);
        return
    end

    meanControlsState = struct();
    mainPlotGfx = emptyMainPlotGfx();
    viewerPlotDataCache = [];

    if isempty(axes_background_color)
        axes_background_color = '#FFFFFF';
    end
    
    [coordsData, coordsFile] = loadGUICoords('signalViewerGUI_coords.json');
    relativeTags = {'main_axes', 'multiax', 'left_panel', 'bottom_panel', 'right_panel', 'right_tabs', 'bottom_tabs', 'left_tabs'};
    getElementPosition = @(tag) getGUIElementPosition(coordsData, tag, relativeTags);
    
    t_mean_profile = 0;
    
    ica_flag = false;
    pca_flag = false;
    previousKey = '';
    keyboardpressed = false;
    plot_updating = false;
    loading_text_handle = [];
    previousSliderValue = 0; % инициализация предыдущего значения слайдера
    full_channel_trace_state = struct('active', false, 'channel_index', 1, 'target_fs', 10);
    add_event_pending = false;
    add_stim_pending = false;
    selected_stim_rows = [];
    navTabSyncing = false;
    manualEventChannelIdx = 1;
    eventsChannelPopupChIdxs = 1;
    isRestoringStartupState = false;
    restorationWaitBar = [];
    channelUpdateDebounceTimer = timer( ...
        'TimerFcn', @debouncedChannelUpdatePlotCallback, ...
        'StartDelay', 1, ...
        'ExecutionMode', 'singleShot');
    sliderUpdateDebounceTimer = timer( ...
        'TimerFcn', @debouncedSliderUpdatePlotCallback, ...
        'StartDelay', 0.15, ...
        'ExecutionMode', 'singleShot');
    
    % Инициализируем lines_and_styles только если они не были загружены из настроек
    if isempty(lines_and_styles) || ~isfield(lines_and_styles, 'stimulus_lines') || ~isfield(lines_and_styles, 'events_lines')
        lines_and_styles = struct(...
            'stimulus_lines', struct(...
                'Name', 'Line 1', ...
                'LineColor', 'b', ...
                'LineStyle', '--', ...
                'LineWidth', 1, ...
                'LineAlpha', 1, ...
                'LabelText', 'stimuli', ...
                'LabelColor', 'b', ...
                'LabelFontSize', 10, ...
                'LabelBackgroundColor', 'y', ...
                'LabelFontWeight', 'normal', ...
                'LabelVisible', true ...
            ), ...
            'events_lines', struct(...
                'Name', 'Line 2', ...
                'LineColor', 'r', ...
                'LineStyle', '--', ...
                'LineWidth', 2, ...
                'LineAlpha', 1, ...
                'LabelText', 'events', ...
                'LabelColor', 'r', ...
                'LabelFontSize', 10, ...
                'LabelBackgroundColor', 'y', ...
                'LabelFontWeight', 'bold', ...
                'LabelVisible', true ...
            )...
        );
    end
    ensureLinesAndStylesLabelVisible();

    if ~isZavSessionLoaded()
        matFileName = '';
        lastEventsFilePath = '';
        channelLayoutFilePath = '';
        channelLayoutNameGrid = [];
        data_loaded = false;
        viewerYlimManual = false;
        viewerYlim = [0 1];
    end

    if ~isfield(visualSettings, 'stim_show')
        visualSettings.stim_show = true;
    end
    if ~isfield(visualSettings, 'relative_time_axis')
        visualSettings.relative_time_axis = true;
    end
    autoSetNewFsFromFs = true; % по умолчанию включен автоматический расчет newFs
    autoSetTimeWindowsFromSweeps = true; % по умолчанию включен автоматический расчет временных окон на основе свипов
    stims_loaded_from_settings = false; % флаг загрузки стимулов из настроек
    csd_smooth_coef = 5;
    csd_split_by_channel_gaps = false;
    event_title_string = 'Events';
    csd_contrast_coef = 100;
    csd_contrast_is_display = true;
    menu_visible = false;
    file_menu_visible = false;
    view_menu_visible = false;
    analysis_menu_visible = false;
    help_menu_visible = false;
    showSpikesButton = [];
    meanCalculationInProgress = false;
    
    min_scale_coef = 0.8;
    base_figure_position = [20 60 1280 650]*min_scale_coef;

    % добавляем возможность вызвать функцию извне
    zav_calling = @loadMatFile;
    zav_saving = @saveMatFile;
    table_calling = @syncEventTable;
    event_calling = @loadEvents;
    outside_calling_filepath = [];
    call_mean_events = @meanEventsCallback;
    call_csd = @ShowCSDButtonCallback;
    % call_closeall убрано - теперь это делает главное окно app.m
    call_resetMainWindowButtons = @resetMainWindowButtons;
    call_updateTable = @updateTable;
    call_setStandardChannelSettings = @setStandardChannelSettings;
    
    % Присваиваем функции глобальным переменным для внешних редакторов (settingsEditor)
    event_label_click_callback = @selectEventByIndex;
    stim_label_click_callback = @selectStimulusByIndex;

    binsize = 0.005;%s
    if ~isfield(visualSettings, 'show_spikes')
        visualSettings.show_spikes = false;
    end
    if ~isfield(visualSettings, 'show_CSD')
        visualSettings.show_CSD = false;
    end
    if ~isfield(visualSettings, 'mua_use_mask')
        visualSettings.mua_use_mask = true;
    end
    if ~isfield(visualSettings, 'mua_color') || isempty(visualSettings.mua_color)
        visualSettings.mua_color = '#FF0000';
    end
    if ~isfield(visualSettings, 'mua_alpha')
        visualSettings.mua_alpha = 0.9;
    end
    if ~isfield(visualSettings, 'events_show')
        visualSettings.events_show = true;
    end
    if ~isfield(visualSettings, 'show_scale_bars')
        visualSettings.show_scale_bars = true;
    end
    if ~isfield(visualSettings, 'viewer_display_mode') || isempty(visualSettings.viewer_display_mode)
        visualSettings.viewer_display_mode = 'linear';
    end
    std_coef = 0;
    time_back = 0.6;
    time_forward = 0.6;
    
    stims = [];
    stim_inx = 1;
    
    events = [];
    event_indices = [];
    event_inx = 1;
    restored_event_inx = [];
    selected_event_rows = [];
    event_comments = {};
    
    % Новые массивы метаданных событий для расширенной функциональности
    event_amplitudes = [];      % Амплитуды событий
    event_channels = [];        % Каналы событий (может быть массив для многоканальных)
    event_widths = [];          % Ширина пиков (для автодетекции)
    event_prominences = [];     % Выраженность пиков (для автодетекции)
    event_metadata = [];        % Структура с полными метаданными каждого события
    
    % Устанавливаем matFilePath и matFileName из последних открытых файлов
    if ~isempty(lastOpenedFiles)
        matFilePath = lastOpenedFiles{end};
        [~, matFileName, ~] = fileparts(matFilePath);
    else
        matFilePath = '';
        matFileName = '';
    end

    %% координаты графических элементов - теперь загружаются из JSON файла
        %%
    function saveSettings()
        % Не сохраняем положение окна - всегда используем базовое из JSON
        save(SettingsFilepath, 'lastOpenedFiles', 'add_event_settings', '-append');
    end

    % Создание таймера
    timer('TimerFcn', @resetParametersCallback, 'StartDelay', 1, 'ExecutionMode', 'singleShot');
    
    % Создание фигуры и панелей
    f = figure('Name', 'View Signals', ...
           'NumberTitle', 'off',...
           'MenuBar', 'none', ...
           'ToolBar', 'figure', ...
           'Tag', figTag, ...
           'WindowKeyPressFcn', @keyPressFunction);
    
    % Используем базовое положение из JSON файла для начального построения
    base_figure_position = coordsData.base_figure_position;
    f.Position = base_figure_position;
    
    % Тулбар создаём для доступа к инструментам (zoom и т.д.), затем скрываем
    hToolbar = findall(f, 'Type', 'uitoolbar');
    if ~isempty(hToolbar)
        set(hToolbar, 'Visible', 'off');
    end
    
    bottomPanel = uipanel('Parent', f, 'Position', getElementPosition('bottom_panel'), 'Tag', 'bottom_panel');
    leftPanel = uipanel('Parent', f, 'Position', getElementPosition('left_panel'), 'Tag', 'left_panel');
    multiax_position_a = getElementPosition('multiax_position_a');
    multiax_position_b = getElementPosition('multiax_position_b');
    plotPanel = uipanel('Parent', f, ...
        'Position', multiax_position_a, ...
        'BorderType', 'none', ...
        'BackgroundColor', get(f, 'Color'), ...
        'Tag', 'plot_panel');
    multiax = axes('Parent', plotPanel, 'Units', 'normalized', ...
        'Position', [0.08 0.07 0.90 0.875], 'Tag', 'multiax');
    set(multiax,'TickLabelInterpreter','none')
    analysisAx = axes('Parent', plotPanel, 'Units', 'normalized', ...
        'Position', [0.08 0.07 0.90 0.875], 'Tag', 'analysis_ax', 'Visible', 'off');
    set(analysisAx, 'TickLabelInterpreter', 'none')

    if ~isempty(axes_background_color)
        set(multiax, 'Color', hex2rgb_local(axes_background_color));
    end
    
    rightPanel = uipanel('Parent', f, 'Position', getElementPosition('right_panel'), 'Tag', 'right_panel');
    
    % Используем значение из глобальных настроек (загружено через loadGlobalSettings)
    if isempty(visualSettings.side_panel_visible)
        visualSettings.side_panel_visible = true; % fallback на случай если настройки не загрузились
    end
    
    if visualSettings.side_panel_visible
        set(rightPanel, 'Visible', 'on');
    else
        set(rightPanel, 'Visible', 'off');
    end
    
    % Кнопка переключения видимости боковой панели
    rightPanelToggleBtn = uicontrol('Parent', f, 'Style', 'pushbutton', ...
        'Position', getElementPosition('right_panel_toggle_btn'), ...
        'Callback', @toggleRightPanelCallback, ...
        'Tag', 'right_panel_toggle_btn');
    
    % Устанавливаем начальный текст кнопки
    if visualSettings.side_panel_visible
        set(rightPanelToggleBtn, 'String', '×');
    else
        set(rightPanelToggleBtn, 'String', '□');
    end
 
    % Подготовка данных для таблицы каналов
    channelNames = {'Ch1'};
    numChannels = length(channelNames);
    channelEnabled = true(numChannels, 1); % Все каналы активированы по умолчанию
    scalingCoefficients = ones(numChannels, 1); % Коэффициенты масштабирования по умолчанию
    colorsIn = getColors(numChannels); % Инициализация цветов
    lineCoefficients = ones(numChannels, 1)*0.1; % Инициализация толщины линий
    mean_group_ch = false(numChannels, 1); % Ни один канал не участвует в усреднении
    csd_avaliable = true(numChannels, 1); % Все каналы участвуют в CSD
    filter_avaliable = false(numChannels, 1); % Ни один канал не участвует в фильтрации
    baseline_subtract_available = true(numChannels, 1); % Вычитание базовой линии включено по умолчанию

    tableData = [channelNames, num2cell(channelEnabled), num2cell(scalingCoefficients), colorsIn, num2cell(lineCoefficients), num2cell(mean_group_ch), num2cell(csd_avaliable), num2cell(filter_avaliable), num2cell(baseline_subtract_available)];

    rightTabs = uitabgroup('Parent', rightPanel, 'Units', 'normalized', ...
        'Position', getElementPosition('right_tabs'), 'Tag', 'right_tabs', ...
        'SelectionChangedFcn', @onRightTabChanged);
    channelsTab = uitab(rightTabs, 'Title', 'Channels', 'Tag', 'channels_tab');
    eventsTab = uitab(rightTabs, 'Title', 'Events', 'Tag', 'events_tab');
    stimuliTab = uitab(rightTabs, 'Title', 'Stimuli', 'Tag', 'stimuli_tab');
    measurementsTab = uitab(rightTabs, 'Title', 'Measurements', 'Tag', 'measurements_tab');

    % Создание таблицы каналов в GUI
    channelTable = uitable('Parent', channelsTab, ...
                           'Data', tableData, ...
                           'ColumnName', {'Channel', 'Enabled', 'Scale', 'Color', 'Line Width', 'Averaging', 'CSD', 'Filter', 'Baseline'}, ...
                           'ColumnFormat', {'char', 'logical', 'numeric', 'char', 'numeric', 'logical', 'logical', 'logical', 'logical'}, ...
                           'ColumnEditable', [false true true true true true true true true], ...
                           'CellSelectionCallback', @channelTableSelectionChanged, ...
                           'Position', getElementPosition('channel_table'), 'Tag', 'channel_table');
    % Toggle кнопки для свойств каналов (порядок как в таблице: ch, Averaging, CSD, Filter, Baseline)
    toggleAllChannelsBtn = uicontrol('Parent', channelsTab, 'Style', 'togglebutton', 'String', '(De)select ch', 'Position', getElementPosition('toggle_all_channels_btn'), 'Callback', @(src,evt)toggleChannelProperty(src, evt, 2), 'Tag', 'toggle_all_channels_btn');
    toggleAveragingBtn = uicontrol('Parent', channelsTab, 'Style', 'togglebutton', 'String', '(De)select Averaging', 'Position', getElementPosition('toggle_averaging_btn'), 'Callback', @(src,evt)toggleChannelProperty(src, evt, 6), 'Tag', 'toggle_averaging_btn');
    toggleCSDBtn = uicontrol('Parent', channelsTab, 'Style', 'togglebutton', 'String', '(De)select CSD', 'Position', getElementPosition('toggle_csd_btn'), 'Callback', @(src,evt)toggleChannelProperty(src, evt, 7), 'Tag', 'toggle_csd_btn');
    toggleFilterBtn = uicontrol('Parent', channelsTab, 'Style', 'togglebutton', 'String', '(De)select Filter', 'Position', getElementPosition('toggle_filter_btn'), 'Callback', @(src,evt)toggleChannelProperty(src, evt, 8), 'Tag', 'toggle_filter_btn');
    toggleBaselineBtn = uicontrol('Parent', channelsTab, 'Style', 'togglebutton', 'String', '(De)select Baseline', 'Position', getElementPosition('toggle_baseline_btn'), 'Callback', @(src,evt)toggleChannelProperty(src, evt, 9), 'Tag', 'toggle_baseline_btn');
    channelColorPaletteBtn = uicontrol('Parent', channelsTab, 'Style', 'pushbutton', ...
        'String', 'Color Palette', ...
        'Position', getElementPosition('channel_color_palette_btn'), ...
        'Callback', @openChannelColorPalette, ...
        'Tag', 'channel_color_palette_btn');
    
    set(f, 'SizeChangedFcn', @resizeComponents);
    % Сохраняем настройки после изменения размера окна
    set(f, 'WindowButtonUpFcn', @(~,~)saveSettings());
    % Настройка обработчика закрытия для фигуры
    set(f, 'CloseRequestFcn', @(src, event)closeAllCallback(src, event));
        
    % multiax не видим при запуске
    set(multiax, 'Visible', 'off')
    text(multiax, 0.5, 0.5, 'Open MAT or EV file', 'color', 'r', 'horizontalalignment', 'center')
    
    StimuliTitle = uicontrol('Parent', stimuliTab, 'Style', 'text', 'String', 'Stimuli', ...
              'Position', getElementPosition('stimuli_title'), ...
              'HorizontalAlignment', 'left', ...
              'FontSize', 11, ...
              'FontWeight', 'bold', 'Tag', 'stimuli_title');

    EventsTableTitle = uicontrol('Parent', eventsTab, 'Style', 'text', 'String', event_title_string, ...
              'Position', getElementPosition('events_table_title'), ...
              'HorizontalAlignment', 'left', ...
              'FontSize', 11, ...
              'FontWeight', 'bold', 'Tag', 'events_table_title');

    activeChIdxs = find(channelEnabled);
    eventsChannelPopupChIdxs = activeChIdxs;
    manualEventChannelIdx = activeChIdxs(1);
    eventsChannelPopup = uicontrol('Parent', eventsTab, 'Style', 'popup', ...
              'String', channelNames(activeChIdxs), ...
              'Position', getElementPosition('events_channel_popup'), ...
              'Callback', @eventsChannelPopupCallback, 'Tag', 'events_channel_popup', ...
              'Value', 1);

    bottomTabs = uitabgroup('Parent', bottomPanel, 'Units', 'normalized', ...
        'Position', getElementPosition('bottom_tabs'), 'Tag', 'bottom_tabs', ...
        'SelectionChangedFcn', @onBottomTabChanged);
    freeNavTab = uitab(bottomTabs, 'Title', 'Free navigation', 'Tag', 'free_nav_tab');
    eventsNavTab = uitab(bottomTabs, 'Title', 'Events', 'Tag', 'events_nav_tab');
    stimuliNavTab = uitab(bottomTabs, 'Title', 'Stimuli', 'Tag', 'stimuli_nav_tab');

    relativeTimeCheck = uicontrol('Parent', freeNavTab, 'Style', 'checkbox', 'String', 'Relative time', ...
        'Position', getElementPosition('relative_time_check'), 'Value', visualSettings.relative_time_axis, ...
        'Callback', @relativeTimeCheckboxCallback, 'Tag', 'relative_time_check');
    timeSlider = uicontrol('Parent', freeNavTab, 'Style', 'slider', 'Position', getElementPosition('time_slider'), 'Min', 0, 'Max', 1, 'Value', 0, 'Callback', @timeSliderCallback, 'Tag', 'time_slider');
    freeTimeEdit = uicontrol('Parent', freeNavTab, 'Style', 'edit', 'String', '0', 'Position', getElementPosition('free_time_edit'), 'Callback', @timeZeroEditCallback, 'Tag', 'free_time_edit');

    eventNavSlider = uicontrol('Parent', eventsNavTab, 'Style', 'slider', 'Position', getElementPosition('event_nav_slider'), 'Min', 1, 'Max', 2, 'Value', 1, 'SliderStep', [1 1], 'Callback', @eventNavSliderCallback, 'Tag', 'event_nav_slider');
    eventDeleteEdit = uicontrol('Parent', eventsNavTab, 'Style', 'edit', 'String', '1', 'Position', getElementPosition('event_delete_edit'), 'Callback', @eventEdited, 'Tag', 'event_delete_edit');

    stimNavSlider = uicontrol('Parent', stimuliNavTab, 'Style', 'slider', 'Position', getElementPosition('stim_nav_slider'), 'Min', 1, 'Max', 2, 'Value', 1, 'SliderStep', [1 1], 'Callback', @stimNavSliderCallback, 'Tag', 'stim_nav_slider');
    stimNavEdit = uicontrol('Parent', stimuliNavTab, 'Style', 'edit', 'String', '1', 'Position', getElementPosition('stim_nav_edit'), 'Callback', @stimNavEditCallback, 'Tag', 'stim_nav_edit');

    units = {'s', 'ms', 'min'};
    unitsText = uicontrol('Parent', bottomPanel, 'Style', 'text', 'String', 'Units', 'Position', getElementPosition('units_text'), 'Tag', 'units_text');
    timeUnitPopup = uicontrol('Parent', bottomPanel, 'Style', 'popup', 'String', units, 'Position', getElementPosition('time_unit_popup'), 'Callback', @changeTimeUnit, 'Tag', 'time_unit_popup');
    index = find(strcmp(units, selectedUnit));
    set(timeUnitPopup, 'Value', index);

    timeCenterPopup = uicontrol('Parent', f, 'Style', 'popup', 'String', timeCenterNav('modes'), ...
        'Position', [1 1 1 1], 'Visible', 'off', 'Callback', @changeTimeCenter, 'Tag', 'time_center_popup');

    BeforeText = uicontrol('Parent', bottomPanel, 'Style', 'text', 'String', 'Before', 'Position', getElementPosition('before_text'), 'Tag', 'before_text');
    AfterText = uicontrol('Parent', bottomPanel, 'Style', 'text', 'String', 'After', 'Position', getElementPosition('after_text'), 'Tag', 'after_text');
    timeBackEdit = uicontrol('Parent', bottomPanel, 'Style', 'edit', 'String', num2str(time_back*timeUnitFactor), 'Position', getElementPosition('time_back_edit'), 'Callback', @timeBackEditCallback, 'Tag', 'time_back_edit');
    timeForwardEdit = uicontrol('Parent', bottomPanel, 'Style', 'edit', 'String', num2str(time_forward*timeUnitFactor), 'Position', getElementPosition('time_forward_edit'), 'Callback', @timeForwardEditCallback, 'Tag', 'time_forward_edit');

    leftTabs = uitabgroup('Parent', leftPanel, 'Units', 'normalized', ...
        'Position', getElementPosition('left_tabs'), 'Tag', 'left_tabs', ...
        'SelectionChangedFcn', @onLeftTabChanged);
    overviewTab = uitab(leftTabs, 'Title', 'Overview', 'Tag', 'overview_tab');
    analysisTab = uitab(leftTabs, 'Title', 'Response analysis', 'Tag', 'response_analysis_tab');

    viewTitle = uicontrol('Parent', overviewTab, 'Style', 'text', 'String', 'View', ...
        'Position', getElementPosition('view_section_title'), 'HorizontalAlignment', 'left', ...
        'FontWeight', 'bold', 'Tag', 'view_section_title');
    showStimButton = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'Stimuli', 'Position', getElementPosition('show_stim_button'), 'Value', visualSettings.stim_show, 'Callback', @ShowStimButtonCallback, 'Tag', 'show_stim_button');
    showEventsButton = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'Events', 'Position', getElementPosition('show_events_button'), 'Value', visualSettings.events_show, 'Callback', @ShowEventsButtonCallback, 'Tag', 'show_events_button');
    showCSDbutton = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'CSD', ...
        'Position', getElementPosition('show_csd_button'), ...
        'Callback', @ShowCSDButtonCallback, 'Tag', 'show_csd_button', 'Visible', 'on');
    showSpikesButton = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'MUA', ...
        'Position', getElementPosition('show_spikes_button'), 'Value', visualSettings.show_spikes, ...
        'Callback', @ShowSpikesButtonCallback, 'Tag', 'show_spikes_button', 'Visible', 'on');
    muaSettingsBtn = uicontrol('Parent', overviewTab, 'Style', 'pushbutton', 'String', 'MUA Settings', ...
        'Position', getElementPosition('mua_settings_btn'), 'Callback', @(~,~)openMUASettingsGUI(), 'Tag', 'mua_settings_btn');
    csdSettingsBtn = uicontrol('Parent', overviewTab, 'Style', 'pushbutton', 'String', 'CSD settings', ...
        'Position', getElementPosition('csd_settings_btn'), 'Callback', @openCsdSettingsFromPanel, 'Tag', 'csd_settings_btn');
    previousbutton = uicontrol('Parent', freeNavTab, 'Style', 'pushbutton', 'String', '<', 'Position', getElementPosition('previous_button'), 'Callback', {@shiftTime, -1, timeForwardEdit}, 'Tag', 'previous_button');
    nextbutton = uicontrol('Parent', freeNavTab, 'Style', 'pushbutton', 'String', '>', 'Position', getElementPosition('next_button'), 'Callback', {@shiftTime, 1, timeForwardEdit}, 'Tag', 'next_button');
    eventPrevBtn = uicontrol('Parent', eventsNavTab, 'Style', 'pushbutton', 'String', '<', 'Position', getElementPosition('event_prev_button'), 'Callback', {@shiftTime, -1, timeForwardEdit}, 'Tag', 'event_prev_button');
    eventNextBtn = uicontrol('Parent', eventsNavTab, 'Style', 'pushbutton', 'String', '>', 'Position', getElementPosition('event_next_button'), 'Callback', {@shiftTime, 1, timeForwardEdit}, 'Tag', 'event_next_button');
    stimPrevBtn = uicontrol('Parent', stimuliNavTab, 'Style', 'pushbutton', 'String', '<', 'Position', getElementPosition('stim_prev_button'), 'Callback', {@shiftTime, -1, timeForwardEdit}, 'Tag', 'stim_prev_button');
    stimNextBtn = uicontrol('Parent', stimuliNavTab, 'Style', 'pushbutton', 'String', '>', 'Position', getElementPosition('stim_next_button'), 'Callback', {@shiftTime, 1, timeForwardEdit}, 'Tag', 'stim_next_button');

    yParamsTitle = uicontrol('Parent', overviewTab, 'Style', 'text', 'String', 'Y parameters', ...
        'Position', getElementPosition('y_params_title'), 'HorizontalAlignment', 'left', ...
        'FontWeight', 'bold', 'Tag', 'y_params_title');
    yLimMaxText = uicontrol('Parent', overviewTab, 'Style', 'text', 'String', 'Y max', 'Position', getElementPosition('y_lim_max_text'), 'HorizontalAlignment', 'left', 'Tag', 'y_lim_max_text');
    yLimMaxEdit = uicontrol('Parent', overviewTab, 'Style', 'edit', 'String', '1', 'Position', getElementPosition('y_lim_max_edit'), 'Callback', @yLimEditCallback, 'Tag', 'y_lim_max_edit');
    yLimMinText = uicontrol('Parent', overviewTab, 'Style', 'text', 'String', 'Y min', 'Position', getElementPosition('y_lim_min_text'), 'HorizontalAlignment', 'left', 'Tag', 'y_lim_min_text');
    yLimMinEdit = uicontrol('Parent', overviewTab, 'Style', 'edit', 'String', '0', 'Position', getElementPosition('y_lim_min_edit'), 'Callback', @yLimEditCallback, 'Tag', 'y_lim_min_edit');
    manualYCheck = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'Manual', ...
        'Position', getElementPosition('manual_y_check'), 'Value', viewerYlimManual, ...
        'Callback', @manualYCheckboxCallback, 'Tag', 'manual_y_check');
    shiftCoefText = uicontrol('Parent', overviewTab, 'Style', 'text', 'String', 'Ch. Shift', 'Position', getElementPosition('shift_coef_text'), 'HorizontalAlignment', 'left', 'Tag', 'shift_coef_text');
    autoShiftCheck = uicontrol('Parent', overviewTab, 'Style', 'checkbox', 'String', 'Auto', ...
        'Position', getElementPosition('auto_shift_check'), 'Value', visualSettings.auto_shift, ...
        'Callback', @autoShiftCheckboxCallback, 'Tag', 'auto_shift_check');
    shiftCoeffEdit = uicontrol('Parent', overviewTab, 'Style', 'edit', 'String', '200', 'Position', getElementPosition('shift_coeff_edit'), 'Callback', @shiftCoeffEditCallback, 'Tag', 'shift_coeff_edit');
    yLimResetBtn = uicontrol('Parent', overviewTab, 'Style', 'pushbutton', 'String', 'Reset', 'Position', getElementPosition('y_lim_reset_btn'), 'Callback', @yLimResetCallback, 'Tag', 'y_lim_reset_btn');

    ensureSlopeMeasurementSettings();
    if isempty(slope_measurement_results)
        slope_measurement_results = struct('baseline_value', {}, 'slope_value', {}, ...
            'peak_time', {}, 'peak_value', {}, 'onset_time', {}, 'onset_value', {}, ...
            'onset_method', {}, 'metadata', {});
    end
    if isempty(analysis_smooth_enabled)
        analysis_smooth_enabled = false;
    end
    if isempty(analysis_smooth_span)
        analysis_smooth_span = 5;
    end
    if isempty(analysis_smooth_method)
        analysis_smooth_method = 'moving';
    end
    viewerAnalysisActive = false;
    viewerAnalysisCurrent = [];

    analysisSubTabs = uitabgroup('Parent', analysisTab, 'Units', 'normalized', ...
        'Position', [0 0 1 1], 'Tag', 'analysis_sub_tabs');
    analysisManualTab = uitab(analysisSubTabs, 'Title', 'Manual', 'Tag', 'analysis_manual_tab');
    analysisAutoTab = uitab(analysisSubTabs, 'Title', 'Automatic', 'Tag', 'analysis_automatic_tab');

    uicontrol('Parent', analysisManualTab, 'Style', 'text', 'String', 'Channel:', ...
        'Position', getElementPosition('analysis_channel_label'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_channel_label');
    analysisChannelPopup = uicontrol('Parent', analysisManualTab, 'Style', 'popupmenu', ...
        'String', channelNames, 'Value', min(slope_measurement_settings.channel, numel(channelNames)), ...
        'Position', getElementPosition('analysis_channel_popup'), 'Callback', @analysisChannelCallback, 'Tag', 'analysis_channel_popup');
    uicontrol('Parent', analysisManualTab, 'Style', 'text', 'String', 'Polarity:', ...
        'Position', getElementPosition('analysis_polarity_label'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_polarity_label');
    analysisPolarityPopup = uicontrol('Parent', analysisManualTab, 'Style', 'popupmenu', ...
        'String', {'Positive', 'Negative'}, 'Value', strcmp(slope_measurement_settings.peak_polarity, 'negative') + 1, ...
        'Position', getElementPosition('analysis_polarity_popup'), 'Callback', @analysisPolarityCallback, 'Tag', 'analysis_polarity_popup');
    analysisSmoothCheck = uicontrol('Parent', analysisManualTab, 'Style', 'checkbox', 'String', 'Smoothing', ...
        'Position', getElementPosition('analysis_smooth_check'), 'Value', analysis_smooth_enabled, ...
        'Callback', @analysisSmoothCallback, 'Tag', 'analysis_smooth_check');
    uicontrol('Parent', analysisManualTab, 'Style', 'text', 'String', 'Span:', ...
        'Position', getElementPosition('analysis_span_label'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_span_label');
    analysisSpanEdit = uicontrol('Parent', analysisManualTab, 'Style', 'edit', ...
        'String', num2str(analysis_smooth_span), 'Position', getElementPosition('analysis_span_edit'), ...
        'Callback', @analysisSpanCallback, 'Tag', 'analysis_span_edit');
    analysisMethodPopup = uicontrol('Parent', analysisManualTab, 'Style', 'popupmenu', ...
        'String', {'Moving average', 'Median'}, 'Value', strcmp(analysis_smooth_method, 'median') + 1, ...
        'Position', getElementPosition('analysis_method_popup'), 'Callback', @analysisMethodCallback, 'Tag', 'analysis_method_popup');
    analysisShowBaseline = uicontrol('Parent', analysisManualTab, 'Style', 'checkbox', 'String', 'Baseline', ...
        'Position', getElementPosition('analysis_show_baseline'), 'Value', slope_measurement_settings.show_baseline, ...
        'Callback', @analysisShowCallback, 'Tag', 'analysis_show_baseline');
    analysisShowPeak = uicontrol('Parent', analysisManualTab, 'Style', 'checkbox', 'String', 'Peak', ...
        'Position', getElementPosition('analysis_show_peak'), 'Value', slope_measurement_settings.show_peak, ...
        'Callback', @analysisShowCallback, 'Tag', 'analysis_show_peak');
    analysisShowSlope = uicontrol('Parent', analysisManualTab, 'Style', 'checkbox', 'String', 'Slope', ...
        'Position', getElementPosition('analysis_show_slope'), 'Value', slope_measurement_settings.show_slope, ...
        'Callback', @analysisShowCallback, 'Tag', 'analysis_show_slope');
    analysisShowOnset = uicontrol('Parent', analysisManualTab, 'Style', 'checkbox', 'String', 'Onset', ...
        'Position', getElementPosition('analysis_show_onset'), 'Value', slope_measurement_settings.show_onset, ...
        'Callback', @analysisShowCallback, 'Tag', 'analysis_show_onset');
    analysisWindowTable = uitable('Parent', analysisManualTab, ...
        'Position', getElementPosition('analysis_window_table'), ...
        'ColumnName', {'Window', 'From, ms', 'To, ms'}, ...
        'ColumnEditable', [false true true], ...
        'Data', analysisWindowTableData(), ...
        'CellEditCallback', @analysisWindowEdited, 'Tag', 'analysis_window_table');
    uicontrol('Parent', analysisManualTab, 'Style', 'text', 'String', 'Slope:', ...
        'Position', getElementPosition('analysis_slope_label'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_slope_label');
    analysisSlopeEdit = uicontrol('Parent', analysisManualTab, 'Style', 'edit', ...
        'String', num2str(slope_measurement_settings.slope_percent), ...
        'Position', getElementPosition('analysis_slope_edit'), 'Callback', @analysisSlopeCallback, 'Tag', 'analysis_slope_edit');
    uicontrol('Parent', analysisManualTab, 'Style', 'text', 'String', 'Source:', ...
        'Position', getElementPosition('analysis_source_label'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_source_label');
    analysisSourcePopup = uicontrol('Parent', analysisManualTab, 'Style', 'popupmenu', ...
        'String', {'Stimuli', 'Events'}, 'Position', getElementPosition('analysis_source_popup'), ...
        'Callback', @analysisSourceCallback, 'Tag', 'analysis_source_popup');
    uicontrol('Parent', analysisAutoTab, 'Style', 'text', ...
        'String', 'Run Auto Event Detection, then measure every applied event with the same analysis settings.', ...
        'Position', getElementPosition('analysis_detect_hint'), 'HorizontalAlignment', 'left', 'Tag', 'analysis_detect_hint');
    uicontrol('Parent', analysisAutoTab, 'Style', 'pushbutton', 'String', 'Detect events...', ...
        'Position', getElementPosition('analysis_detect_btn'), 'Callback', @analysisDetectCallback, 'Tag', 'analysis_detect_btn');

    % Окошко для выбора частоты дискретизации
    FsText = uicontrol('Parent', bottomPanel, 'Style', 'text', 'String', 'Fs:', 'Position', getElementPosition('fs_text'), 'Tag', 'fs_text');
    FsCoeffEdit = uicontrol('Parent', bottomPanel, 'Style', 'edit', 'String', '1000', 'Position', getElementPosition('fs_coeff_edit'), 'Callback', @FsCoeffEditCallback, 'Tag', 'fs_coeff_edit');
    
    fileMenu = uimenu(f, 'Label', 'File', 'Tag', 'file_menu');
    uimenu(fileMenu, 'Label', 'Open...', 'Callback', @(~,~)OpenZavLfpFile([], []), 'Tag', 'open_action');
    reloadMenu = uimenu(fileMenu, 'Label', 'Reload', 'Callback', @reloadCurrentFile, 'Tag', 'reload_action');
    recentMenu = uimenu(fileMenu, 'Label', 'Open Recent', 'Tag', 'open_recent_menu');
    uimenu(fileMenu, 'Label', 'Copy file name', 'Callback', @copyCurrentFileName, 'Separator', 'on', 'Tag', 'copy_file_name_action');
    uimenu(fileMenu, 'Label', 'Copy file path', 'Callback', @copyCurrentFilePath, 'Tag', 'copy_file_path_action');
    uimenu(fileMenu, 'Label', 'Copy file name and path', 'Callback', @copyCurrentFileNameAndPath, 'Tag', 'copy_file_name_path_action');
    saveFileMenu = uimenu(fileMenu, 'Label', 'Save file...', 'Callback', @(~,~)saveMatFile(matFilePath), 'Tag', 'save_file_action');
    convertMenu = uimenu(fileMenu, 'Label', 'Convert', 'Tag', 'convert_menu');
    uimenu(convertMenu, 'Label', 'ABF...', 'Callback', @(~,~)convertAbf2zavGUI(), 'Tag', 'convert_abf_action');
    uimenu(convertMenu, 'Label', 'Neuralynx...', 'Callback', @(~,~)convertNlx2zavGUI(), 'Tag', 'convert_nlx_action');
    uimenu(convertMenu, 'Label', 'Open Ephys...', 'Callback', @(~,~)convertOEP2zavGUI(), 'Tag', 'convert_oep_action');
    uimenu(fileMenu, 'Label', 'Save plot image...', 'Callback', @(~,~)saveMainAxisAs(), 'Tag', 'save_image_action');
    uimenu(fileMenu, 'Label', 'Load events...', 'Callback', @(~,~)loadEvents([], []), 'Separator', 'on', 'Tag', 'load_events_action');
    saveEventsMenu = uimenu(fileMenu, 'Label', 'Save events', 'Callback', @(~,~)saveEvents([], []), 'Tag', 'save_events_action');
    saveEventsAsMenu = uimenu(fileMenu, 'Label', 'Save events as...', 'Callback', @(~,~)saveEvents([], []), 'Tag', 'save_events_as_action');
    uimenu(fileMenu, 'Label', 'Close', 'Callback', @(~,~)close(f), 'Separator', 'on', 'Tag', 'close_action');
    uimenu(fileMenu, 'Label', 'Exit', 'Callback', @(~,~)close(f), 'Tag', 'exit_action');

    editMenu = uimenu(f, 'Label', 'Edit', 'Tag', 'edit_menu');
    undoMenu = uimenu(editMenu, 'Label', 'Undo', 'Enable', 'off', 'Tag', 'undo_action');
    redoMenu = uimenu(editMenu, 'Label', 'Redo', 'Enable', 'off', 'Tag', 'redo_action');

    viewMenu = uimenu(f, 'Label', 'View', 'Tag', 'view_menu');
    showStimuliMenu = uimenu(viewMenu, 'Label', 'Show stimuli', 'Checked', onOffChecked(visualSettings.stim_show), 'Callback', @ShowStimButtonCallback, 'Tag', 'show_stimuli_action');
    showEventsMenu = uimenu(viewMenu, 'Label', 'Show events', 'Checked', onOffChecked(visualSettings.events_show), 'Callback', @ShowEventsButtonCallback, 'Tag', 'show_events_action');
    showCsdMenu = uimenu(viewMenu, 'Label', 'Show CSD', 'Checked', 'off', 'Callback', @ShowCSDButtonCallback, 'Separator', 'on', 'Tag', 'show_csd_action');
    uimenu(viewMenu, 'Label', 'CSD displaying...', 'Callback', @openCsdSettingsFromPanel, 'Tag', 'csd_display_action');
    uimenu(viewMenu, 'Label', 'Lines and styles...', 'Callback', @(~,~)lineStyleGUI('stimulus_lines'), 'Tag', 'line_styles_action');
    muaMenu = uimenu(viewMenu, 'Label', 'MUA...', 'Callback', @(~,~)openMUASettingsGUI(), 'Tag', 'mua_menu_action');
    fullSignalMenu = uimenu(viewMenu, 'Label', 'Full signal', 'Checked', onOffChecked(visualSettings.show_full_signal), 'Callback', @(~,~)toggleFullSignal(), 'Separator', 'on', 'Tag', 'full_signal_action');
    languageMenu = uimenu(viewMenu, 'Label', 'Language', 'Separator', 'on', 'Tag', 'language_menu');
    uimenu(languageMenu, 'Label', 'English', 'Checked', 'on', 'Tag', 'language_english_action');
    leftPanelMenu = uimenu(viewMenu, 'Label', 'Left panel', 'Checked', 'on', 'Callback', @toggleLeftPanelMenu, 'Separator', 'on', 'Tag', 'left_panel_action');
    rightPanelMenu = uimenu(viewMenu, 'Label', 'Right panel', 'Checked', onOffChecked(visualSettings.side_panel_visible), 'Callback', @(~,~)showHideRightPanel(), 'Tag', 'right_panel_action');
    bottomPanelMenu = uimenu(viewMenu, 'Label', 'Bottom panel', 'Checked', 'on', 'Callback', @toggleBottomPanelMenu, 'Tag', 'bottom_panel_action');

    optionMenu = uimenu(f, 'Label', 'Option', 'Tag', 'option_menu');
    uimenu(optionMenu, 'Label', 'Load channel settings...', 'Callback', @loadChannelSettingsFromDialog, 'Tag', 'load_settings_action');
    uimenu(optionMenu, 'Label', 'Save channel settings', 'Callback', @(~,~)saveChannelSettings(), 'Tag', 'save_settings_action');
    uimenu(optionMenu, 'Label', 'Save channel settings as...', 'Callback', @saveChannelSettingsAs, 'Tag', 'save_settings_as_action');
    uimenu(optionMenu, 'Label', 'Filtering...', 'Callback', @openFilteringFromMenu, 'Separator', 'on', 'Tag', 'filtering_action');
    uimenu(optionMenu, 'Label', 'Average subtraction...', 'Callback', @(~,~)SubMeanSettingsGUI(), 'Tag', 'average_subtraction_action');
    uimenu(optionMenu, 'Label', 'Removal of Artifacts...', 'Callback', @(~,~)optionsRemovalArtifactsGUI(), 'Tag', 'artifact_removal_action');
    uimenu(optionMenu, 'Label', 'Import events from stimuli...', 'Callback', @(~,~)importEventsFromSimulus(), 'Separator', 'on', 'Tag', 'import_stimuli_action');
    uimenu(optionMenu, 'Label', 'Manual events settings...', 'Callback', @(~,~)addEventSettingsGUI(), 'Separator', 'on', 'Tag', 'manual_event_settings_action');
    meanEventsMenu = uimenu(optionMenu, 'Label', 'Mean Events...', 'Callback', @(~,~)meanEventsCallback(), 'Separator', 'on', 'Tag', 'mean_events_action');
    uimenu(optionMenu, 'Label', 'Reset Y limits', 'Callback', @yLimResetCallback, 'Separator', 'on', 'Tag', 'reset_y_action');

    analysisMenu = uimenu(f, 'Label', 'Analysis', 'Tag', 'analysis_menu');
    autodetectionMenu = uimenu(analysisMenu, 'Label', 'Autodetection...', 'Callback', @(~,~)openAutoEventDetectionWindow([], []), 'Tag', 'autodetection_action');
    uimenu(analysisMenu, 'Label', 'Response analysis...', 'Callback', @(~,~)enterViewerAnalysis(), 'Separator', 'on', 'Tag', 'response_analysis_action');

    settingsMenu = uimenu(f, 'Label', 'Settings', 'Tag', 'settings_menu');
    uimenu(settingsMenu, 'Label', 'Settings...', 'Callback', @(~,~)showGlobalSettings(), 'Tag', 'settings_action');

    helpMenu = uimenu(f, 'Label', 'Help', 'Tag', 'help_menu');
    uimenu(helpMenu, 'Label', 'About EasyViewer', 'Callback', @(~,~)showAboutProgram(), 'Tag', 'about_action');
    diagnosticsMenu = uimenu(helpMenu, 'Label', 'Diagnostics', 'Tag', 'diagnostics_menu');
    uimenu(diagnosticsMenu, 'Label', 'Show log...', 'Callback', @(~,~)showAboutCurrentFile(), 'Tag', 'diagnostics_action');
    uimenu(helpMenu, 'Label', 'Report a problem...', 'Callback', @(~,~)showHelp('signal_viewer'), 'Tag', 'report_problem_action');

    rebuildRecentMenu();
    setViewerMenusEnable('off');
    %%
    % Таблица для отображения событий с расширенными колонками
    event_table_data = [num2cell([]), num2cell([]), num2cell([]), num2cell([]), num2cell([])];    
    eventTable = uitable('Parent', eventsTab, ...
                     'Position', getElementPosition('event_table'), ...
                     'ColumnName', {'Time', 'Comment', 'Amplitude', 'Channel', 'Source'}, ...
                     'ColumnFormat', {'bank', 'char', 'bank', 'numeric', 'char'}, ...
                     'Data', event_table_data, ...
                     'ColumnEditable', [false true false false false], 'Tag', 'event_table', ...
                     'CellSelectionCallback', @eventTableSelectionChanged);

    eventAdd = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Add', 'Position', getElementPosition('event_add'), 'Callback', @addEvent, 'Tag', 'event_add');
    DeleteEventBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Delete', 'Position', getElementPosition('delete_event_btn'), 'Callback', @deleteEvent, 'Tag', 'delete_event_btn');
    clearTableBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Clear', 'Position', getElementPosition('clear_table_btn'), 'Callback', @clearTable, 'Tag', 'clear_table_btn');
    MeanEventsBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Average', 'Position', getElementPosition('mean_events_btn'), 'Callback', @meanEventsCallback, 'Tag', 'mean_events_btn');
    loadEventsBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Load', 'Position', getElementPosition('load_events_btn'), 'Callback', @loadEvents, 'Tag', 'load_events_btn');
    saveEventsBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Save', 'Position', getElementPosition('save_events_btn'), 'Callback', @saveEvents, 'Tag', 'save_events_btn');
    shiftEventsBtn = uicontrol('Parent', eventsTab, 'Style', 'pushbutton', 'String', 'Shift', 'Position', getElementPosition('shift_events_btn'), 'Callback', @shiftEventsCallback, 'Tag', 'shift_events_btn');
    AutoEventDetectionBtn = uicontrol('Parent', eventsTab,'Style', 'pushbutton', 'String', 'Auto',...
        'Position', getElementPosition('auto_event_detection_btn'), 'Callback', @openAutoEventDetectionWindow, 'Tag', 'auto_event_detection_btn');
    meanEventsWindowText = uicontrol('Parent', eventsTab, 'Style', 'text', 'String', 'Window(+/-, s):', 'Position', getElementPosition('mean_events_window_text'), 'visible', 'off', 'Tag', 'mean_events_window_text');
    meanEventsWindowEdit = uicontrol('Parent', eventsTab, 'Style', 'edit', 'String', '1', 'Position', getElementPosition('mean_events_window_edit'), 'visible', 'off', 'Tag', 'mean_events_window_edit');

    stimulusTable = uitable('Parent', stimuliTab, ...
                     'Position', getElementPosition('stimulus_table'), ...
                     'ColumnName', {'N', 'Time', 'Channel'}, ...
                     'ColumnFormat', {'numeric', 'bank', 'numeric'}, ...
                     'Data', cell(0, 3), ...
                     'ColumnEditable', [false true true], 'Tag', 'stimulus_table', ...
                     'CellSelectionCallback', @stimulusTableSelectionChanged, ...
                     'CellEditCallback', @stimulusTableEdited);
    stimAddBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Add', 'Position', getElementPosition('stim_add_btn'), 'Callback', @addStimulus, 'Tag', 'stim_add_btn');
    stimDeleteBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Delete', 'Position', getElementPosition('stim_delete_btn'), 'Callback', @deleteStimuli, 'Tag', 'stim_delete_btn');
    stimClearBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Clear', 'Position', getElementPosition('stim_clear_btn'), 'Callback', @clearStimuli, 'Tag', 'stim_clear_btn');
    stimMeanBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Average', 'Position', getElementPosition('stim_mean_btn'), 'Callback', @meanEventsCallback, 'Tag', 'stim_mean_btn');
    stimLoadBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Load', 'Position', getElementPosition('stim_load_btn'), 'Callback', @loadStimuli, 'Tag', 'stim_load_btn');
    stimSaveBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Save', 'Position', getElementPosition('stim_save_btn'), 'Callback', @saveStimuli, 'Tag', 'stim_save_btn');
    stimShiftBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Shift', 'Position', getElementPosition('stim_shift_btn'), 'Callback', @shiftStimuliCallback, 'Tag', 'stim_shift_btn');
    stimAutoBtn = uicontrol('Parent', stimuliTab, 'Style', 'pushbutton', 'String', 'Auto', 'Position', getElementPosition('stim_auto_btn'), 'Callback', @(~,~)importEventsFromSimulus(), 'Tag', 'stim_auto_btn');

    measurementsCurrentLabel = uicontrol('Parent', measurementsTab, 'Style', 'text', 'String', '', ...
        'Position', getElementPosition('measurements_current_label'), 'HorizontalAlignment', 'left', ...
        'Tag', 'measurements_current_label');
    measurementsTable = uitable('Parent', measurementsTab, ...
        'Position', getElementPosition('measurements_table'), ...
        'ColumnName', {'Stimulus', 'Slope', 'Peak Time (rel)', 'Peak Time (abs)', 'Peak Amplitude', 'Peak Value (rel)', 'Onset Time (rel)', 'Onset Time (abs)', 'Peak - Onset', 'Baseline', 'Channel', 'Stim Time', 'Info'}, ...
        'Data', cell(0, 13), 'Tag', 'measurements_table', ...
        'CellSelectionCallback', @measurementsTableSelected);
    measurementsAverageLabel = uicontrol('Parent', measurementsTab, 'Style', 'text', 'String', 'Average: —', ...
        'Position', getElementPosition('measurements_average_label'), 'HorizontalAlignment', 'left', ...
        'Tag', 'measurements_average_label');
    uicontrol('Parent', measurementsTab, 'Style', 'pushbutton', 'String', 'Add', ...
        'Position', getElementPosition('measurements_add_btn'), 'Callback', @measurementsAddCallback, 'Tag', 'measurements_add_btn');
    uicontrol('Parent', measurementsTab, 'Style', 'pushbutton', 'String', 'Delete', ...
        'Position', getElementPosition('measurements_delete_btn'), 'Callback', @measurementsDeleteCallback, 'Tag', 'measurements_delete_btn');
    uicontrol('Parent', measurementsTab, 'Style', 'pushbutton', 'String', 'Measure all', ...
        'Position', getElementPosition('measurements_all_btn'), 'Callback', @measurementsAllCallback, 'Tag', 'measurements_all_btn');
    uicontrol('Parent', measurementsTab, 'Style', 'pushbutton', 'String', 'Clear', ...
        'Position', getElementPosition('measurements_clear_btn'), 'Callback', @measurementsClearCallback, 'Tag', 'measurements_clear_btn');
    uicontrol('Parent', measurementsTab, 'Style', 'pushbutton', 'String', 'Save...', ...
        'Position', getElementPosition('measurements_save_btn'), 'Callback', @measurementsSaveCallback, 'Tag', 'measurements_save_btn');
    
    % Применяем полное состояние боковой панели после создания всех элементов
    if ~visualSettings.side_panel_visible
        set(plotPanel,'Position', multiax_position_b);
    end
    
    normalizeViewerDisplayMode();
    syncViewMenuChecks();

    f.WindowButtonDownFcn = @(src, event)ButtonDownFcn(multiax, f);
    f.WindowButtonMotionFcn = @(src, event)ButtonMotionFcn(multiax, f);
    f.WindowButtonUpFcn = @(src, event)ButtonUpFcn(multiax, f);
    
    % Используем базовое положение из JSON (как в signalAnalysisGUI.m)
    figure_position = base_figure_position;
    
    % Разворачиваем окно после успешной инициализации
    f.WindowState = 'maximized';
    
    function xLocal = decodePlotClickX(x, clickAx)
        xLocal = x;
        global channelGridGfx
        if ~isViewerGridDisplayActive()
            return;
        end
        if ~isgraphics(clickAx) || clickAx ~= multiax
            return;
        end
        if isempty(channelGridGfx) || ~isstruct(channelGridGfx) || ~isfield(channelGridGfx, 'Xlims')
            return;
        end
        xLocal = mapTimeFromGrid(x, channelGridGfx.Xlims, channelGridGfx.nCols);
    end

    function ButtonDownFcn(ax, fig)
        % Проверяем, зажата ли клавиша Ctrl
        modifiers = get(fig, 'CurrentModifier');
        clickAx = resolveClickAxes(fig, ax);
        if ismember('control', modifiers) % Если зажата Ctrl
            % Добавление интерактивного маркера при клике на график 
            addMarker(clickAx);
            updateMarkersDiff(clickAx);
            
        elseif ismember('shift', modifiers) % Добавление события по клику (та же логика, что у маркера)
            cp = get(clickAx, 'CurrentPoint');
            x = decodePlotClickX(cp(1, 1), clickAx);
            time_origin = viewerTimeOrigin();
            t_absolute = time_origin + x / timeUnitFactor;
            addEventAtTime(t_absolute);
        elseif add_event_pending
            cp = get(clickAx, 'CurrentPoint');
            x = decodePlotClickX(cp(1, 1), clickAx);
            time_origin = viewerTimeOrigin();
            t_absolute = time_origin + x / timeUnitFactor;
            addEventAtTime(t_absolute);
            add_event_pending = false;
        elseif add_stim_pending
            cp = get(clickAx, 'CurrentPoint');
            x = decodePlotClickX(cp(1, 1), clickAx);
            time_origin = viewerTimeOrigin();
            t_absolute = time_origin + x / timeUnitFactor;
            addStimulusAtTime(t_absolute);
            add_stim_pending = false;
        end
    end

    function clickAx = resolveClickAxes(fig, fallbackAx)
        clickAx = fallbackAx;
        if ~isViewerGridDisplayActive()
            return;
        end
        hit = hittest(fig);
        while ~isempty(hit) && isgraphics(hit)
            if isequal(hit, multiax)
                clickAx = multiax;
                return;
            end
            hit = get(hit, 'Parent');
        end
    end
    
    function ButtonMotionFcn(ax, fig)
        modifiers = get(fig, 'CurrentModifier');
        need_plus = add_event_pending || add_stim_pending || ismember('control', modifiers) || ismember('shift', modifiers);
        if need_plus
            set(fig, 'Pointer', 'crosshair');
        else
            set(fig, 'Pointer', 'arrow');
        end
    end
    
    function ButtonUpFcn(ax, fig)
        modifiers = get(fig, 'CurrentModifier');
        need_plus = add_event_pending || add_stim_pending || ismember('control', modifiers) || ismember('shift', modifiers);
        if ~need_plus
            set(fig, 'Pointer', 'arrow');
        end
    end

    function zoomButtonCallback(src, ~)
        useBuiltinTool('zoom');
        debugState('zoomButtonCallback', 'Built-in zoom activated');
    end

    function panButtonCallback(src, ~)
        useBuiltinTool('pan');
        debugState('panButtonCallback', 'Built-in pan activated');
    end

    function cursorButtonCallback(src, ~)
        useBuiltinTool('datacursor');
        debugState('cursorButtonCallback', 'Data cursor activated');
    end

    function homeButtonCallback(src, ~)
        disableBuiltinTools();
        updatePlot('visual'); % Восстанавливаем исходные границы осей
        debugState('homeButtonCallback', 'All tools reset, view restored');
    end

    function brushButtonCallback(src, ~)
        useBuiltinTool('brush');
        debugState('brushButtonCallback', 'Built-in brush activated');
    end
    
    function disableBuiltinTools()
        zoom(f, 'off');
        pan(f, 'off');
        datacursormode(f, 'off');
        brush(f, 'off');
        if isappdata(f, 'viewer_active_tool')
            rmappdata(f, 'viewer_active_tool');
        end
    end

    function useBuiltinTool(toolName)
        disableBuiltinTools();
        plotAx = resolvePlotAxes();
        setappdata(f, 'viewer_active_tool', toolName);
        switch toolName
            case 'zoom'
                zoom(f, 'on');
                zoom(plotAx, 'on');
            case 'pan'
                pan(f, 'on');
                pan(plotAx, 'on');
            case 'datacursor'
                datacursormode(f, 'on');
            case 'brush'
                brush(f, 'on');
                brush(plotAx, 'on');
        end
    end
    
    % Функция для добавления маркера
    function marker = addMarker(ax)
        cp = ax.CurrentPoint;
        x = cp(1,1);
        xLabel = decodePlotClickX(x, ax);
        
        marker = line(ax, [x x], ylim, 'Color', 'r', 'LineWidth', 2, 'Tag', 'Draggable');
        
        hT = text(x, ax.YLim(2), sprintf('%.2f', xLabel), 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'center');
        
        draggable(ax, marker, hT, 'h');
    end
    
%     resizeComponents();
    % Функция, вызываемая при закрытии фигуры
    function closeAllCallback(src, ~)
        if exist('channelUpdateDebounceTimer', 'var') && ~isempty(channelUpdateDebounceTimer) && isvalid(channelUpdateDebounceTimer)
            stop(channelUpdateDebounceTimer);
            delete(channelUpdateDebounceTimer);
        end
        if exist('sliderUpdateDebounceTimer', 'var') && ~isempty(sliderUpdateDebounceTimer) && isvalid(sliderUpdateDebounceTimer)
            stop(sliderUpdateDebounceTimer);
            delete(sliderUpdateDebounceTimer);
        end

        % Фиксируем текущий MUA coef в настройках записи перед закрытием
        try
            saveChannelSettings('std_coef', 'event_inx');
        catch
            % Игнорируем ошибки сохранения при закрытии
        end

        % Сохраняем настройки перед закрытием
        try
            saveSettings();
        catch
            % Игнорируем ошибки сохранения при закрытии
        end
        
        % Закрываем все зависимые окна
        closeChildWindows();

        % Сбрасываем состояние загруженного файла перед закрытием окна
        % Сессия ZAV остаётся в памяти для других GUI
        
        % Удаляем окно
        delete(src);
        
        manageMainWindows('SignalViewerGUI');
    end

    % Функция closeAllButOne убрана - теперь это делает главное окно app.m

    % Callback для сброса параметров
    function resetParametersCallback(~, ~)
        try
            resetGraphParameters()
        catch
            debugState('resetParametersCallback', '')
        end
    end

    function resetGraphParameters()
    end

    function AnalysisMenuSelectionCallback(~, ~)

    end
    
    function showImportFormatDialog()
        formats = {'ABF', 'NLX', 'Open Ephys', 'ZAV (.mat)'};
        [selection, ok] = listdlg('ListString', formats, ...
            'SelectionMode', 'single', ...
            'PromptString', 'Select format to import:', ...
            'Name', 'Import Format', ...
            'ListSize', [200 120]);
        
        if ok && ~isempty(selection)
            switch selection
                case 1
                    convertToZavGUI('abf');
                case 2
                    convertToZavGUI('nlx');
                case 3
                    convertToZavGUI('oep');
                case 4
                    importLFPGUI();
            end
        end
    end
    
    function reloadCurrentFile(~, ~)
        loadMatFile(matFilePath);
    end

    function copyCurrentFileName(~, ~)
        clipboard('copy', matFileName);
    end

    function copyCurrentFilePath(~, ~)
        clipboard('copy', matFilePath);
    end

    function copyCurrentFileNameAndPath(~, ~)
        clipboard('copy', [matFileName, ' — ', matFilePath]);
    end

    function rebuildRecentMenu()
        delete(get(recentMenu, 'Children'));
        for i = numel(lastOpenedFiles):-1:1
            recentPath = lastOpenedFiles{i};
            uimenu(recentMenu, 'Label', recentPath, 'Callback', @(~,~)loadMatFile(recentPath));
        end
    end

    function loadChannelSettingsFromDialog(~, ~)
        [file, path] = uigetfile('*.stn', 'Load channel settings', fileparts(matFilePath));
        if isequal(file, 0)
            return;
        end
        channelSettingsFilePath = fullfile(path, file);
        loadSettingsFile();
        updateChannelSelection();
    end

    function saveChannelSettingsAs(~, ~)
        saveChannelSettings();
        [file, path] = uiputfile('*.stn', 'Save channel settings as', channelSettingsFilePath);
        if isequal(file, 0)
            return;
        end
        copyfile(channelSettingsFilePath, fullfile(path, file));
    end

    function openFilteringFromMenu(~, ~)
        wasApplied = setupSignalFilteringGUI();
        if wasApplied
            updateTable();
            updatePlot('filter_change');
        end
    end

    function toggleLeftPanelMenu(~, ~)
        leftVisible = strcmp(get(leftPanel, 'Visible'), 'on');
        set(leftPanel, 'Visible', onOffChecked(~leftVisible));
        set(leftPanelMenu, 'Checked', onOffChecked(~leftVisible));
    end

    function toggleBottomPanelMenu(~, ~)
        bottomVisible = strcmp(get(bottomPanel, 'Visible'), 'on');
        set(bottomPanel, 'Visible', onOffChecked(~bottomVisible));
        set(bottomPanelMenu, 'Checked', onOffChecked(~bottomVisible));
    end

    function checked = onOffChecked(flag)
        checked = 'off';
        if flag
            checked = 'on';
        end
    end

    function syncViewMenuChecks()
        set(showStimuliMenu, 'Checked', onOffChecked(visualSettings.stim_show));
        set(showEventsMenu, 'Checked', onOffChecked(visualSettings.events_show));
        set(showCsdMenu, 'Checked', onOffChecked(visualSettings.show_CSD));
        set(fullSignalMenu, 'Checked', onOffChecked(visualSettings.show_full_signal));
        set(rightPanelMenu, 'Checked', onOffChecked(visualSettings.side_panel_visible));
        set(leftPanelMenu, 'Checked', get(leftPanel, 'Visible'));
        set(bottomPanelMenu, 'Checked', get(bottomPanel, 'Visible'));
    end

    function setViewerMenusEnable(mode)
        set([reloadMenu, saveFileMenu, saveEventsMenu, saveEventsAsMenu, viewMenu, optionMenu, analysisMenu, muaMenu, meanEventsMenu, autodetectionMenu], 'Enable', mode);
        set(fileMenu, 'Enable', 'on');
    end

    function loadChannelProfile()
        initialDirLocal = '';
        if ~isempty(lastOpenedFiles)
            initialDirLocal = fileparts(lastOpenedFiles{end});
        end
        [file, path] = uigetfile( ...
            {'*.xlsx;*.xls', 'Excel channel profile (*.xlsx, *.xls)'}, ...
            'Load channel profile', initialDirLocal);
        if isequal(file, 0) || isequal(path, 0)
            return;
        end
        channelLayoutFilePath = fullfile(path, file);
        channelLayoutNameGrid = parseChannelLayout(channelLayoutFilePath);
        syncChannelEnabledFromLayout();
        updateTable();
        updateLocalCoefs();
        visualSettings.viewer_display_mode = 'grid';
        saveChannelSettings('channelLayoutFilePath', 'channelLayoutNameGrid', 'visualSettings', 'channelEnabled');
        syncViewerDisplayModeMenuLabel();
        syncCSDControlsState();
        updatePlot('layout_mode');
    end

    function clearChannelProfile()
        channelLayoutFilePath = '';
        channelLayoutNameGrid = [];
        visualSettings.viewer_display_mode = 'linear';
        clearChannelGrid();
        set(multiax, 'Visible', 'on');
        saveChannelSettings('channelLayoutFilePath', 'channelLayoutNameGrid', 'visualSettings');
        syncViewerDisplayModeMenuLabel();
        syncCSDControlsState();
        updatePlot('layout_mode');
    end

    function toggleViewerDisplayMode()
        normalizeViewerDisplayMode();
        if isViewerGridDisplayActive()
            visualSettings.viewer_display_mode = 'linear';
        else
            if isempty(channelLayoutNameGrid)
                errordlg('Load a channel profile first (File → Load channel profile).', 'Grid display');
                return;
            end
            visualSettings.viewer_display_mode = 'grid';
        end
        syncViewerDisplayModeMenuLabel();
        syncCSDControlsState();
        saveChannelSettings('visualSettings');
        updatePlot('layout_mode');
    end

    function syncViewerDisplayModeMenuLabel()
        syncViewMenuChecks();
    end


    function importEventsFromSimulus()
        if not(isempty(stims))
            importEventsFromSimulusGUI()
            if not(isempty(events))
                event_title_string = [matFileName, ' stimulus imported'];
                evfilename = matFileName;
                event_inx = ClosestIndex(get(timeSlider, 'Value'), events);
                selectedCenter = 'events';
                syncTimeCenterPopup();
                changeTimeCenter(timeCenterPopup);
                syncEventTable();
                syncStimTable();
                updatePlot('visual');
            end
        end
    end

    function saveMainAxisAs()
        
        [mat_file_folder, original_filename, ~] = fileparts(matFilePath);
        defaultName = [original_filename '_snapshot'];
        
        [file, path] = uiputfile(...
            {'*.pdf', 'PDF files (*.pdf)';...
             '*.eps', 'EPS files (*.eps)';...
             '*.png', 'PNG files (*.png)';...
             '*.*', 'All Files (*.*)'},...
             'Save file name', fullfile(mat_file_folder, defaultName));
        if isequal(file,0) || isequal(path,0)
           debugState('saveMainAxisAs', 'User pressed cancel');
        else
           filename = fullfile(path, file);
           [~, ~, ext] = fileparts(filename);
           exportTarget = multiax;
           if isViewerGridDisplayActive()
               exportTarget = plotPanel;
           end
           switch lower(ext)
               case {'.pdf', '.eps'}
                   exportgraphics(exportTarget, filename, 'ContentType', 'vector');
               case '.png'
                   exportgraphics(exportTarget, filename, 'Resolution', 300);
               otherwise
                   exportgraphics(exportTarget, filename);
           end
           debugState('saveMainAxisAs', 'Image saved to %s', filename);
        end

    end

    
    % вызов файл-менеджера
    function fileManagerBtnClb(~, ~)
        fileManagerGUI();
    end
    
    function showHideRightPanel()
        
        if visualSettings.side_panel_visible
            debugState('showHideRightPanel', 'Hiding Side Panel')
            set(rightPanel, 'Visible', 'off');
            set(plotPanel,'Position', multiax_position_b);
            str_out = 'View Channel Settings';
        else
            debugState('showHideRightPanel', 'Showing Side Panel')
            set(rightPanel, 'Visible', 'on');            
            set(plotPanel,'Position', multiax_position_a);
            str_out = 'Hide Channel Settings';
        end

        visualSettings.side_panel_visible = ~visualSettings.side_panel_visible;
        syncViewMenuChecks();
        
        % Обновляем текст кнопки переключения
        if exist('rightPanelToggleBtn', 'var') && isvalid(rightPanelToggleBtn)
            if visualSettings.side_panel_visible
                set(rightPanelToggleBtn, 'String', '×');
            else
                set(rightPanelToggleBtn, 'String', '□');
            end
        end
        
        % Сохраняем состояние в общие настройки
        save(SettingsFilepath, 'visualSettings', '-append');
    end

    function toggleRightPanelCallback(~, ~)
        showHideRightPanel();
    end

    function showHideStimulus()
        if visualSettings.stim_show
            debugState('showHideStimulus', 'Hiding Stimulus')
        else
            debugState('showHideStimulus', 'Showing Stimulus')
        end

        toggleVisualSetting('stim_show', showStimButton, false, 3, {'Show stimulus','Hide stimulus'});
        updatePlot('overlay_toggle')
    end

    function toggleFullSignal()
        toggleVisualSetting('show_full_signal', [], true, 5, {'Show full signal','Hide full signal'});
        syncViewMenuChecks();
        updatePlot('ylim_shift')
    end

    function toggleAutoShift()
        if visualSettings.auto_shift
            debugState('toggleAutoShift', 'Disabling auto channel shift')
        else
            debugState('toggleAutoShift', 'Enabling auto channel shift')
        end

        toggleVisualSetting('auto_shift', autoShiftCheck, true, 7, {'Auto channel shift','Manual channel shift'});
        syncYShiftControls();
        updatePlot('ylim_shift')
    end

    function toggleVisualSetting(fieldName, uiHandle, saveFlag, updateMenuIndex, labels)
        setVisualSetting(fieldName, ~visualSettings.(fieldName), uiHandle, saveFlag, updateMenuIndex, labels);
    end

    function setVisualSetting(fieldName, value, uiHandle, saveFlag, updateMenuIndex, labels)
        visualSettings.(fieldName) = logical(value);
        if nargin >= 3 && ~isempty(uiHandle) && isvalid(uiHandle)
            set(uiHandle, 'Value', visualSettings.(fieldName));
        end
        syncViewMenuChecks();
        if saveFlag
            save(SettingsFilepath, 'visualSettings', '-append');
        end
    end

    function toggleFullChannelTraceMode()
        if full_channel_trace_state.active
            full_channel_trace_state.active = false;
            setUIControlsEnable({leftPanel, rightPanel, bottomPanel}, 'on');
            set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit, yLimResetBtn], 'Enable', 'on');
            set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit], 'Visible', 'on');
            syncYShiftControls();
            updatePlot('full_rebuild');
            return;
        end
        viewFullChannelGUI(@applyFullChannelTraceToMainAxes);
    end

    function applyFullChannelTraceToMainAxes(traceData)
        full_channel_trace_state.active = true;
        full_channel_trace_state.channel_index = traceData.channel_index;
        full_channel_trace_state.target_fs = traceData.target_fs;

        keepLoading = gobjects(0);
        if ~isempty(loading_text_handle) && isvalid(loading_text_handle)
            keepLoading = loading_text_handle;
        end
        clearMainAxesPlotContent(multiax, keepLoading);
        mainPlotGfx = emptyMainPlotGfx();
        viewerPlotDataCache = [];
        plot(multiax, traceData.time, traceData.signal, 'Color', [0 0 0], 'LineWidth', 1);
        setUIControlsEnable({leftPanel, rightPanel, bottomPanel}, 'off');
        set(yLimResetBtn, 'Enable', 'on');
        set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit], 'Visible', 'off');
        set(multiax, ...
            'XTickMode', 'auto', ...
            'YTickMode', 'auto', ...
            'XTickLabelMode', 'auto', ...
            'YTickLabelMode', 'auto');
        xlim(multiax, [traceData.time(1), traceData.time(end)]);
        signalMin = min(traceData.signal);
        signalMax = max(traceData.signal);
        signalSpan = max(signalMax - signalMin, eps);
        ylim(multiax, [signalMin - 0.02 * signalSpan, signalMax + 0.02 * signalSpan]);
        xlabel(multiax, 'Time, s');
        ylabel(multiax, traceData.channel_name, 'Interpreter', 'none');
        grid(multiax, 'off');
    end

    function openMUASettingsGUI()
        wasApplied = MUASettingsGUI();
        syncMUAControlsState();
        if wasApplied
            updatePlot('spikes_toggle');
        end
    end

    function activateBuiltInZoom()
        useBuiltinTool('zoom');
        debugState('activateBuiltInZoom', 'Built-in zoom activated');
    end

    function activateBuiltInPan()
        useBuiltinTool('pan');
        debugState('activateBuiltInPan', 'Built-in pan activated');
    end

    function activateDataCursor()
        useBuiltinTool('datacursor');
        debugState('activateDataCursor', 'Data cursor activated');
    end


    function resizeUIControls(panelHandle, scaleX, scaleY)
        % Находим все uicontrols и uitable внутри указанной панели
        controls = findall(panelHandle, 'Type', 'uicontrol');
        controls = [controls; findall(panelHandle, 'Type', 'uitable')];

        % Перебираем каждый элемент управления для изменения размера
        for i = 1:length(controls)
            control = controls(i);

            % Получаем текущее положение элемента управления
            currentPosition = get(control, 'Position');

            % Масштабируем положение согласно заданным коэффициентам
            newPosition = [currentPosition(1) * scaleX, currentPosition(2) * scaleY, ...
                           currentPosition(3) * scaleX, currentPosition(4) * scaleY];

            % Применяем новое положение элемента управления
            set(control, 'Position', newPosition);
        end

        % Получаем и изменяем размер самой панели
        panelPosition = get(panelHandle, 'Position');
        newPanelPosition = [panelPosition(1) * scaleX, panelPosition(2) * scaleY, ...
                            panelPosition(3) * scaleX, panelPosition(4) * scaleY];
        set(panelHandle, 'Position', newPanelPosition);
    end


    function resizeComponents(~, ~)
        try
            % Применяем текущее состояние боковой панели без изменения настройки
            if visualSettings.side_panel_visible
                set(rightPanel, 'Visible', 'on');
                set(plotPanel,'Position', multiax_position_a);
            else
                set(rightPanel, 'Visible', 'off');
                set(plotPanel,'Position', multiax_position_b);
            end
            ResizeElements(f, coordsFile);
        catch ME
        end
    end

    function openAutoEventDetectionWindow(~, ~)
        global wb
        if isempty(wb) || ~isvalid(wb)
            wb = createCancelableWaitbar(0.01, 'Opening Auto Event Detection...', 'Event Detection');
            drawnow;
        else
            setappdata(wb, 'canceling', 0);
            waitbar(0.01, wb, 'Opening Auto Event Detection...');
            drawnow;
        end
        autoEventDetectionGUI();
        if ~isempty(wb) && isvalid(wb)
            delete(wb);
        end
    end
    
    % Nested function to check key press
    function check_key_press(~, ~)
%         drawnow; % Process GUI events
        key = get(f, 'CurrentCharacter');
        if ~isempty(key)
            debugState('check_key_press', 'Key pressed: %s', key);
%             set(gcf, 'CurrentCharacter', ''); % Reset current character
        end
    end

    % Функция обработки нажатия клавиш
    function keyPressFunction(src, event)
%         disp('key pressed:')
%         disp(event.Key)
        % Если кнопка уже была нажата или идет обновление графика - блокируем исполнение
        if keyboardpressed || plot_updating
           return;
        end
        
        switch event.Key            
            case 'leftarrow'
                shiftTime(src, [], -1, timeForwardEdit); % Или вызов Callback функции previousButton
            case 'rightarrow'
                shiftTime(src, [], 1, timeForwardEdit); % Или вызов Callback функции nextButton
            case 'delete'
                deleteEvent();
        end
        
%         previousKey = event.Key
    end
%% Построение среднего графика
    function meanEventsCallback(~, ~)
        if meanCalculationInProgress
            return
        end
        meanCalculationInProgress = true;

        has_events = isscalar(events_exist) && events_exist;
        has_stims = isscalar(stims_exist) && stims_exist;
        
        if ~has_events && ~has_stims
            errordlg('No events or stimuli available. Please load events or a file with stimuli.', 'Error');
            meanCalculationInProgress = false;
            return;
        end
        [wasApplied, sourceType, meanOpts] = setupMeanEventsGUI(struct( ...
            'hasEvents', has_events, ...
            'hasStimuli', has_stims, ...
            'eventsCount', numel(events), ...
            'stimuliCount', numel(stims)));
        if ~wasApplied
            meanCalculationInProgress = false;
            return;
        end
        try
            calculateAndPlotMeanEvents(sourceType, meanOpts);
        catch ME
            meanCalculationInProgress = false;
            rethrow(ME);
        end
        meanCalculationInProgress = false;
    end
%%

    function shiftCoeffEditCallback(src, ~)
        if plot_updating
            return;
        end
        newShiftCoeff = str2double(get(src, 'String'));
        if isnan(newShiftCoeff) || newShiftCoeff <= 0
            debugState('shiftCoeffEditCallback', 'Invalid Shift Coeff Value');
            return;
        end
        if visualSettings.auto_shift
            setVisualSetting('auto_shift', false, autoShiftCheck, true, 7, {'Auto channel shift','Manual channel shift'});
        end
        shiftCoeff = newShiftCoeff;
        saveChannelSettings();
        updatePlot('ylim_shift');
    end

    function FsCoeffEditCallback(src, ~)
        newFsCoeff = str2double(get(src, 'String'));
        if isnan(newFsCoeff) || newFsCoeff <= 0
            debugState('FsCoeffEditCallback', 'Invalid Fs Value');
            return;
        end
        newFs = newFsCoeff;
        saveChannelSettings();
        updatePlot('filter_change');
    end
    
    function ShowEventsButtonCallback(~, ~)
        toggleVisualSetting('events_show', showEventsButton, false, [], {});
        updatePlot('overlay_toggle');
    end

    function ShowStimButtonCallback(~, ~)
        toggleVisualSetting('stim_show', showStimButton, false, [], {});
        updatePlot('overlay_toggle');
    end

    function ensureLinesAndStylesLabelVisible()
        if ~isfield(lines_and_styles, 'events_lines')
            return;
        end
        if ~isfield(lines_and_styles.events_lines, 'LabelVisible')
            lines_and_styles.events_lines.LabelVisible = true;
        end
        if ~isfield(lines_and_styles, 'stimulus_lines')
            return;
        end
        if ~isfield(lines_and_styles.stimulus_lines, 'LabelVisible')
            lines_and_styles.stimulus_lines.LabelVisible = true;
        end
    end


    function ShowSpikesButtonCallback(~, ~)
        if ~hasUsableMuaData(spks)
            visualSettings.show_spikes = false;
            syncMUAControlsState();
            return;
        end
        toggleVisualSetting('show_spikes', showSpikesButton, true, [], {});
        updatePlot('spikes_toggle');
    end

    function toggleScaleBars()
        toggleVisualSetting('show_scale_bars', [], true, [], {});
        updatePlot('overlay_toggle');
    end

    function toggleAmpLabels()
        toggleVisualSetting('show_amplitude_labels', [], true, [], {});
        updatePlot('amp_labels');
    end

    function openCsdSettingsFromPanel(~, ~)
        CSDSettingsGUI();
        updateTable();
        updatePlot('csd_toggle');
    end

    function manualYCheckboxCallback(src, ~)
        viewerYlimManual = logical(get(src, 'Value'));
        viewerYlim = [str2double(get(yLimMinEdit, 'String')), str2double(get(yLimMaxEdit, 'String'))];
        saveChannelSettings('viewerYlim', 'viewerYlimManual');
        syncYShiftControls();
        updatePlot('ylim_manual');
    end

    function autoShiftCheckboxCallback(src, ~)
        setVisualSetting('auto_shift', logical(get(src, 'Value')), autoShiftCheck, true, 7, {'Auto channel shift','Manual channel shift'});
        syncYShiftControls();
        updatePlot('ylim_shift');
    end

    function syncYShiftControls()
        yEnable = 'off';
        if viewerYlimManual
            yEnable = 'on';
        end
        set([yLimMinEdit, yLimMaxEdit], 'Enable', yEnable);
        set(manualYCheck, 'Value', logical(viewerYlimManual));
        shiftEnable = 'on';
        if visualSettings.auto_shift
            shiftEnable = 'off';
        end
        set(shiftCoeffEdit, 'Enable', shiftEnable);
        set(autoShiftCheck, 'Value', logical(visualSettings.auto_shift));
    end

    function relativeTimeCheckboxCallback(src, ~)
        setVisualSetting('relative_time_axis', logical(get(src, 'Value')), relativeTimeCheck, true, [], {});
        updatePlot('visual');
    end

    function ShowCSDButtonCallback(~, ~)
        if isViewerGridDisplayActive()
            visualSettings.show_CSD = false;
            syncCSDControlsState();
            return;
        end
        prev_show_csd = visualSettings.show_CSD;
        new_show_csd = ~prev_show_csd;

        if new_show_csd
            csd_orig = ch_inxs(csd_avaliable(ch_inxs));
            if ~isEnoughCsd(csd_orig)
                set(showCSDbutton, 'Value', prev_show_csd);
                activeChannels = CSDSettingsGUI();
                if isempty(activeChannels)
                    visualSettings.show_CSD = false;
                    return;
                end
                visualSettings.show_CSD = true;
            else
                visualSettings.show_CSD = true;
            end
        else
            visualSettings.show_CSD = false;
        end
        set(showCSDbutton, 'Value', visualSettings.show_CSD);
        saveChannelSettings('visualSettings');
        syncViewMenuChecks();
        updatePlot('csd_toggle');
    end

    function enough = isEnoughCsd(chIndices)
        if isempty(chIndices)
            enough = false;
            return;
        end
        [segments, ~] = splitConsecutiveChannels(chIndices);
        maxLen = max(segments(:,2) - segments(:,1) + 1);
        if isempty(maxLen)
            maxLen = 0;
        end
        enough = (maxLen >= 4) * logical(csd_split_by_channel_gaps) + (numel(chIndices) >= 4) * ~logical(csd_split_by_channel_gaps);
        enough = logical(enough);
    end

    % Функция обратного вызова для timeBackEdit
    function timeBackEditCallback(src, ~)        
        time_back = str2double(get(src, 'String'))/timeUnitFactor;% time_back - в секундах
        timeForwardEditCallback(timeForwardEdit);% используем функционал обратного вызова timeForwardEdit
    end
    % Функция обратного вызова для timeForwardEdit
    function timeForwardEditCallback(src, ~)
%         disp('time edited')
        windowSize = str2double(get(src, 'String'))/timeUnitFactor;% time_forward - в секундах
        time_forward = windowSize;
        if isnan(windowSize) || windowSize <= 0
            debugState('timeForwardEditCallback', 'Invalid time window size.');
            return;
        end
        debugState('timeForwardEditCallback', 'windowSize=%.3f, stim_inx=%d', windowSize, stim_inx);
                
        timeCenterNav('applyInterval', windowSize);
        
        saveChannelSettings();
        finishNavigationAndSync('time_window');
    end

    % Функция обратного вызова для выпадающего списка
    function changeTimeUnit(src, ~)
        selectedUnit = src.String{src.Value};
        switch selectedUnit
            case 'ms'
                timeUnitFactor = 1000; % секунды в миллисекунды
            case 's'
                timeUnitFactor = 1; % секунды
            case 'min'
                timeUnitFactor = 1/60; % секунды в минуты
        end
        
        
        set(timeBackEdit, 'String', num2str(time_back*timeUnitFactor));
        set(timeForwardEdit, 'String', num2str(time_forward*timeUnitFactor));        
        
        UpdateEventTable();
        syncStimTable();
        updatePlot('time_window');
        
        % сохраняем фактор в глобальные настройки              
        save(SettingsFilepath, 'selectedUnit', 'timeUnitFactor', '-append');
    end

    function changeTimeCenter(src, ~)
        selectedCenter = src.String{src.Value};
        timeCenterNav('resetIndex');
        updateSliderMaxValue();
        timeForwardEditCallback(timeForwardEdit)
        syncNavTabsToCenter();
    end

    function syncTimeCenterPopup()
        timeCenterNav('syncPopup', timeCenterPopup, time_forward);
        syncNavTabsToCenter();
        syncStimTable();
    end

    function onLeftTabChanged(~, evt)
        if analysisTabSyncing
            return;
        end
        if strcmp(evt.NewValue.Title, 'Response analysis')
            enterViewerAnalysis();
        else
            leaveViewerAnalysis();
        end
    end

    function enterViewerAnalysis()
        if ~data_loaded
            return;
        end
        viewerAnalysisActive = true;
        analysisTabSyncing = true;
        selectTabByTitle(leftTabs, 'Response analysis');
        analysisTabSyncing = false;
        if strcmp(selectedCenter, 'continuous') && isscalar(stims_exist) && stims_exist && ~isempty(stims)
            selectedCenter = 'stimulus';
            stim_inx = min(max(stim_inx, 1), numel(stims));
            timeCenterNav('applyInterval', time_forward);
        elseif strcmp(selectedCenter, 'continuous') && isscalar(events_exist) && events_exist && ~isempty(events)
            selectedCenter = 'events';
            event_inx = min(max(event_inx, 1), numel(events));
            timeCenterNav('applyInterval', time_forward);
        end
        set(multiax, 'Visible', 'off');
        set(analysisAx, 'Visible', 'on');
        selectTabByTitle(rightTabs, 'Measurements');
        syncViewerAnalysisChannelPopup();
        updatePlot('navigation');
        refreshMeasurementsTable();
    end

    function leaveViewerAnalysis()
        viewerAnalysisActive = false;
        cla(analysisAx);
        set(analysisAx, 'Visible', 'off');
        set(multiax, 'Visible', 'on');
        syncNavTabsToCenter();
        updatePlot('full_rebuild');
    end

    function analysisWindowTableDataLocal = analysisWindowTableData()
        analysisWindowTableDataLocal = {
            'Baseline', slope_measurement_settings.baseline_rel_start * 1000, slope_measurement_settings.baseline_rel_end * 1000;
            'Response', slope_measurement_settings.peak_rel_start * 1000, slope_measurement_settings.peak_rel_end * 1000
            };
    end

    function syncViewerAnalysisChannelPopup()
        if isempty(analysisChannelPopup) || ~isgraphics(analysisChannelPopup)
            return;
        end
        set(analysisChannelPopup, 'String', channelNames);
        channel = min(max(slope_measurement_settings.channel, 1), numel(channelNames));
        slope_measurement_settings.channel = channel;
        set(analysisChannelPopup, 'Value', channel);
    end

    function refreshViewerAnalysisAfterEdit()
        if viewerAnalysisActive
            updatePlot('visual');
            refreshMeasurementsTable();
        end
    end

    function analysisChannelCallback(src, ~)
        slope_measurement_settings.channel = get(src, 'Value');
        refreshViewerAnalysisAfterEdit();
    end

    function analysisPolarityCallback(src, ~)
        polarities = {'positive', 'negative'};
        slope_measurement_settings.peak_polarity = polarities{get(src, 'Value')};
        refreshViewerAnalysisAfterEdit();
    end

    function analysisSmoothCallback(src, ~)
        analysis_smooth_enabled = logical(get(src, 'Value'));
        refreshViewerAnalysisAfterEdit();
    end

    function analysisSpanCallback(src, ~)
        span = str2double(get(src, 'String'));
        analysis_smooth_span = max(5, span);
        if isnan(analysis_smooth_span)
            analysis_smooth_span = 5;
        end
        set(src, 'String', num2str(analysis_smooth_span));
        refreshViewerAnalysisAfterEdit();
    end

    function analysisMethodCallback(src, ~)
        methods = {'moving', 'median'};
        analysis_smooth_method = methods{get(src, 'Value')};
        refreshViewerAnalysisAfterEdit();
    end

    function analysisShowCallback(~, ~)
        slope_measurement_settings.show_baseline = logical(get(analysisShowBaseline, 'Value'));
        slope_measurement_settings.show_peak = logical(get(analysisShowPeak, 'Value'));
        slope_measurement_settings.show_slope = logical(get(analysisShowSlope, 'Value'));
        slope_measurement_settings.show_onset = logical(get(analysisShowOnset, 'Value'));
        refreshViewerAnalysisAfterEdit();
    end

    function analysisWindowEdited(~, ~)
        data = get(analysisWindowTable, 'Data');
        slope_measurement_settings.baseline_rel_start = str2double(string(data{1, 2})) / 1000;
        slope_measurement_settings.baseline_rel_end = str2double(string(data{1, 3})) / 1000;
        slope_measurement_settings.peak_rel_start = str2double(string(data{2, 2})) / 1000;
        slope_measurement_settings.peak_rel_end = str2double(string(data{2, 3})) / 1000;
        refreshViewerAnalysisAfterEdit();
    end

    function analysisSlopeCallback(src, ~)
        slope_measurement_settings.slope_percent = str2double(get(src, 'String'));
        refreshViewerAnalysisAfterEdit();
    end

    function analysisSourceCallback(src, ~)
        sources = {'stimulus', 'events'};
        selectedCenter = sources{get(src, 'Value')};
        timeCenterNav('resetIndex');
        timeCenterNav('applyInterval', time_forward);
        syncNavTabsToCenter();
        refreshViewerAnalysisAfterEdit();
    end

    function analysisDetectCallback(~, ~)
        openAutoEventDetectionWindow([], []);
        if ~(isscalar(events_exist) && events_exist && ~isempty(events))
            return;
        end
        slope_measurement_results = measureViewerAnalysisAll('events');
        refreshMeasurementsTable();
        updatePlot('visual');
    end

    function refreshMeasurementsTable()
        if isempty(measurementsTable) || ~isgraphics(measurementsTable)
            return;
        end
        set(measurementsTable, 'Data', viewerMeasurementsTableData());
        [~, source, index] = viewerAnalysisCenter();
        viewerAnalysisCurrent = measureViewerAnalysisCenter();
        set(measurementsCurrentLabel, 'String', sprintf('Current: %s %d | Slope %.4g | Peak %.4g | Peak time %.4g | Onset %.4g | Baseline %.4g', ...
            source, index, viewerAnalysisCurrent.slope_value, viewerAnalysisCurrent.peak_value, ...
            viewerAnalysisCurrent.peak_time * timeUnitFactor, viewerAnalysisCurrent.onset_time * timeUnitFactor, ...
            viewerAnalysisCurrent.baseline_value));
        set(measurementsAverageLabel, 'String', viewerMeasurementsAverageText());
        srcValue = 1 + strcmp(source, 'events');
        set(analysisSourcePopup, 'Value', srcValue);
    end

    function measurementsAddCallback(~, ~)
        viewerAnalysisCurrent = measureViewerAnalysisCenter();
        slope_measurement_results(end+1) = viewerAnalysisCurrent;
        refreshMeasurementsTable();
    end

    function measurementsTableSelected(~, evt)
        selectedMeasurementRow = [];
        if isempty(evt.Indices)
            return;
        end
        selectedMeasurementRow = evt.Indices(1);
        meta = slope_measurement_results(selectedMeasurementRow).metadata;
        if strcmp(meta.selectedCenter, 'stimulus') && isfinite(meta.stim_inx)
            selectedCenter = 'stimulus';
            stim_inx = meta.stim_inx;
        elseif strcmp(meta.selectedCenter, 'events') && isfinite(meta.event_inx)
            selectedCenter = 'events';
            event_inx = meta.event_inx;
        end
        timeCenterNav('applyInterval', time_forward);
        updatePlot('navigation');
    end

    function measurementsDeleteCallback(~, ~)
        slope_measurement_results(selectedMeasurementRow) = [];
        selectedMeasurementRow = [];
        refreshMeasurementsTable();
    end

    function measurementsAllCallback(~, ~)
        sources = {'stimulus', 'events'};
        source = sources{get(analysisSourcePopup, 'Value')};
        centers = stims;
        if strcmp(source, 'events')
            centers = events;
        end
        if isempty(centers)
            return;
        end
        slope_measurement_results = measureViewerAnalysisAll(source);
        refreshMeasurementsTable();
    end

    function measurementsClearCallback(~, ~)
        slope_measurement_results = slope_measurement_results([]);
        refreshMeasurementsTable();
    end

    function measurementsSaveCallback(~, ~)
        [file, path] = uiputfile('*.xlsx', 'Save analysis results');
        if isequal(file, 0)
            return;
        end
        saveSlopeMeasurementResults(slope_measurement_results, fullfile(path, file), timeUnitFactor, matFilePath, matFileName);
    end

    function onRightTabChanged(~, evt)
        if strcmp(evt.NewValue.Title, 'Measurements')
            return;
        end
        applyNavTabTitle(evt.NewValue.Title);
    end

    function onBottomTabChanged(~, evt)
        title = evt.NewValue.Title;
        if strcmp(title, 'Free navigation')
            title = 'Channels';
        end
        applyNavTabTitle(title);
    end

    function applyNavTabTitle(title)
        if navTabSyncing
            return;
        end
        switch title
            case 'Events'
                selectedCenter = 'events';
            case 'Stimuli'
                selectedCenter = 'stimulus';
            otherwise
                selectedCenter = 'continuous';
        end
        timeCenterNav('resetIndex');
        modes = timeCenterNav('modes');
        set(timeCenterPopup, 'String', modes);
        idx = find(strcmp(modes, selectedCenter), 1);
        if isempty(idx)
            idx = 1;
        end
        set(timeCenterPopup, 'Value', idx);
        syncNavTabsToCenter();
        updateSliderMaxValue();
        timeForwardEditCallback(timeForwardEdit);
    end

    function syncNavTabsToCenter()
        navTabSyncing = true;
        switch selectedCenter
            case 'events'
                selectTabByTitle(bottomTabs, 'Events');
                if ~viewerAnalysisActive
                    selectTabByTitle(rightTabs, 'Events');
                end
            case 'stimulus'
                selectTabByTitle(bottomTabs, 'Stimuli');
                if ~viewerAnalysisActive
                    selectTabByTitle(rightTabs, 'Stimuli');
                end
            otherwise
                selectTabByTitle(bottomTabs, 'Free navigation');
                if ~viewerAnalysisActive
                    selectTabByTitle(rightTabs, 'Channels');
                end
        end
        navTabSyncing = false;
    end

    function selectTabByTitle(tabGroup, title)
        tabs = get(tabGroup, 'Children');
        for i = 1:numel(tabs)
            if strcmp(get(tabs(i), 'Title'), title)
                set(tabGroup, 'SelectedTab', tabs(i));
                return;
            end
        end
    end
    
    function updateSliderMaxValue()
        events_exist = ~isempty(events);
        stims_exist = ~isempty(stims);
        switch selectedCenter
            case 'stimulus'
                if stims_exist
                    setSliderRangeSafe(timeSlider, stims(1), stims(end));
                else
                    setSliderRangeSafe(timeSlider, time(1), time(end));
                end
            case 'events'
                if events_exist
                    setSliderRangeSafe(timeSlider, events(1), events(end));
                else
                    setSliderRangeSafe(timeSlider, time(1), time(end));
                end
            case 'continuous'
                setSliderRangeSafe(timeSlider, time(1), time(end));
        end
        nEvents = max(numel(events), 1);
        nStims = max(numel(stims), 1);
        set(eventNavSlider, 'Min', 1, 'Max', max(nEvents, 2), 'SliderStep', [1 1] / max(nEvents, 2));
        set(stimNavSlider, 'Min', 1, 'Max', max(nStims, 2), 'SliderStep', [1 1] / max(nStims, 2));
        set(eventNavSlider, 'Value', min(max(event_inx, 1), nEvents));
        set(stimNavSlider, 'Value', min(max(stim_inx, 1), nStims));
        set(eventDeleteEdit, 'String', num2str(event_inx));
        set(stimNavEdit, 'String', num2str(stim_inx));
    end

    function setSliderRangeSafe(sliderHandle, newMin, newMax)
        if ~isfinite(newMin) || ~isfinite(newMax) || newMax <= newMin
            return;
        end
        oldMin = get(sliderHandle, 'Min');
        oldMax = get(sliderHandle, 'Max');
        oldValue = get(sliderHandle, 'Value');

        wideMin = min(oldMin, newMin);
        wideMax = max(oldMax, newMax);
        if wideMin < oldMin || wideMax > oldMax
            set(sliderHandle, 'Min', wideMin, 'Max', wideMax);
        end

        clampedValue = min(max(oldValue, newMin), newMax);
        set(sliderHandle, 'Value', clampedValue);

        if oldMin ~= newMin || oldMax ~= newMax
            set(sliderHandle, 'Min', newMin, 'Max', newMax);
        end
    end
    
    % Функция обратного вызова слайдера
    function timeSliderCallback(src, ~)
        
        
        % Если идет обновление графика - игнорируем
        if plot_updating
            % Возвращаем значение обратно
            set(src, 'Value', previousSliderValue);
            return;
        end
        
        sliderValue = get(src, 'Value'); % Текущее значение слайдера
        sliderMin = get(src, 'Min');
        sliderMax = get(src, 'Max');
        
        % Определяем шаг слайдера (обычно это небольшая величина)
        % Используем 1% от диапазона как порог для определения клика по стрелке
        sliderRange = sliderMax - sliderMin;
        sliderStep = sliderRange / 100; % примерный шаг
        
        % Определяем направление изменения
        valueChange = sliderValue - previousSliderValue;
        
        % Если изменение небольшое (меньше 2% от диапазона) - это клик по стрелке
        if abs(valueChange) < sliderStep * 2 && abs(valueChange) > 0
            % Это клик по стрелке - используем shiftTime
            direction = sign(valueChange); % 1 для вперед, -1 для назад
            % Возвращаем значение обратно
            set(src, 'Value', previousSliderValue);
            % Вызываем shiftTime
            shiftTime(src, [], direction, timeForwardEdit);
            return;
        end
        
        % Иначе это перетаскивание ползунка - работаем как обычно
        previousSliderValue = sliderValue;
        selectedCenter = 'continuous';
        
        windowSize = str2double(get(timeForwardEdit, 'String'))/timeUnitFactor;
        navState = timeCenterNav('setAnchor', sliderValue, windowSize);
        if ~isempty(navState.event_inx)
            set(eventDeleteEdit, 'String', num2str(navState.event_inx));
        end
        
        requestDebouncedSliderUpdatePlot();
    end

    function requestDebouncedSliderUpdatePlot()
        if isRestoringStartupState
            return;
        end
        if ~exist('sliderUpdateDebounceTimer', 'var') || isempty(sliderUpdateDebounceTimer) || ~isvalid(sliderUpdateDebounceTimer)
            sliderUpdateDebounceTimer = timer( ...
                'TimerFcn', @debouncedSliderUpdatePlotCallback, ...
                'StartDelay', 0.15, ...
                'ExecutionMode', 'singleShot');
        end
        stop(sliderUpdateDebounceTimer);
        start(sliderUpdateDebounceTimer);
    end

    function debouncedSliderUpdatePlotCallback(~, ~)
        if isRestoringStartupState || plot_updating
            return;
        end
        finishNavigationAndSync('navigation');
    end

    function timeZeroEditCallback(src, ~)
        if plot_updating
            return;
        end
        tor_restore = chosen_time_interval(1);
        t_disp = str2double(get(src, 'String'));
        if isnan(t_disp)
            set(src, 'String', num2str(tor_restore * timeUnitFactor));
            return;
        end
        if isempty(time)
            set(src, 'String', num2str(tor_restore * timeUnitFactor));
            return;
        end
        selectedCenter = 'continuous';
        sliderValue = t_disp / timeUnitFactor;
        windowSize = str2double(get(timeForwardEdit, 'String')) / timeUnitFactor;
        if isnan(windowSize) || windowSize <= 0
            set(src, 'String', num2str(tor_restore * timeUnitFactor));
            return;
        end
        navState = timeCenterNav('setAnchor', sliderValue, windowSize);
        set(timeSlider, 'Value', navState.anchorTime);
        previousSliderValue = navState.anchorTime;
        if ~isempty(navState.event_inx)
            set(eventDeleteEdit, 'String', num2str(navState.event_inx));
        end
        finishNavigationAndSync('navigation');
    end

    function yLimEditCallback(~, ~)
        if plot_updating
            return;
        end
        ymin = str2double(get(yLimMinEdit, 'String'));
        ymax = str2double(get(yLimMaxEdit, 'String'));
        if isnan(ymin) || isnan(ymax) || ymin >= ymax
            set(yLimMinEdit, 'String', sprintf('%.6g', viewerYlim(1)));
            set(yLimMaxEdit, 'String', sprintf('%.6g', viewerYlim(2)));
            return;
        end
        viewerYlimManual = true;
        viewerYlim = [ymin ymax];
        saveChannelSettings('viewerYlim', 'viewerYlimManual');
        syncYShiftControls();
        updatePlot('ylim_manual');
    end

    function yLimResetCallback(~, ~)
        viewerYlimManual = false;
        saveChannelSettings('viewerYlimManual');
        setUIControlsEnable({leftPanel, rightPanel, bottomPanel}, 'on');
        set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit, yLimResetBtn], 'Enable', 'on');
        set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit], 'Visible', 'on');
        syncYShiftControls();
        updatePlot('ylim_shift');
    end

    % Функция для обновления данных на основе выбора в таблице
    function updateChannelSelection(~, ~)
        % Получение данных из таблицы
        updatedData = get(channelTable, 'Data');
        
        channelNames = updatedData(:, 1)';% имена каналов
        channelEnabled = [updatedData{:, 2}];
        scalingCoefficients = [updatedData{:, 3}];
        colorsIn = updatedData(:, 4)';
        lineCoefficients = [updatedData{:, 5}];
        mean_group_ch = [updatedData{:, 6}];% каналы учавствующие в усреднении
        csd_avaliable = [updatedData{:, 7}];% каналы которые показывают CSD
        filter_avaliable  = [updatedData{:, 8}];%каналы к которым применяется фильтрация
        baseline_subtract_available = [updatedData{:, 9}];% каналы с вычитанием базовой линии
        filterSettings.channelsToFilter = np_flatten(filter_avaliable);

        updateLocalCoefs()% локальные аналоги для текущего учаска времени

        saveChannelSettings();
        if isRestoringStartupState
            if ~isempty(channelUpdateDebounceTimer) && isvalid(channelUpdateDebounceTimer)
                stop(channelUpdateDebounceTimer);
            end
            return;
        end

        if ~exist('channelUpdateDebounceTimer', 'var') || isempty(channelUpdateDebounceTimer) || ~isvalid(channelUpdateDebounceTimer)
            channelUpdateDebounceTimer = timer( ...
                'TimerFcn', @debouncedChannelUpdatePlotCallback, ...
                'StartDelay', 1.5, ...
                'ExecutionMode', 'singleShot');
        end
        stop(channelUpdateDebounceTimer);
        start(channelUpdateDebounceTimer);
    end

    function debouncedChannelUpdatePlotCallback(~, ~)
        if isRestoringStartupState
            return;
        end
        updatePlot('channel_change');
    end

    function updateLocalCoefs()
        ch_inxs = find(channelEnabled); % Индексы активированных каналов
        m_coef = np_flatten(scalingCoefficients(ch_inxs));% Обновленные коэффициенты масштабирования
    ch_labels_l = channelNames(ch_inxs);
    colors_in_l = colorsIn(ch_inxs);
    widths_in_l = lineCoefficients(ch_inxs);
        
        updateEventsChannelPopup();
        syncViewerAnalysisChannelPopup();
    end

    function updateEventsChannelPopup()
        activeChIdxsLocal = find(channelEnabled);
        if isempty(activeChIdxsLocal)
            set(eventsChannelPopup, 'String', {'-'}, 'Value', 1);
            eventsChannelPopupChIdxs = [];
            manualEventChannelIdx = 1;
            return;
        end
        
        eventsChannelPopupChIdxs = activeChIdxsLocal;
        set(eventsChannelPopup, 'String', channelNames(activeChIdxsLocal));
        
        if isempty(manualEventChannelIdx) || ~ismember(manualEventChannelIdx, activeChIdxsLocal)
            manualEventChannelIdx = activeChIdxsLocal(1);
        end
        valueIdx = find(eventsChannelPopupChIdxs == manualEventChannelIdx, 1, 'first');
        if ~isempty(valueIdx)
            set(eventsChannelPopup, 'Value', valueIdx);
        else
            set(eventsChannelPopup, 'Value', 1);
        end
    end

    function channelTableSelectionChanged(~, event)
        if isempty(event.Indices)
            set(channelTable, 'UserData', []);
            return
        end
        set(channelTable, 'UserData', event.Indices);
    end

    function openChannelColorPalette(~, ~)
        selectedIndices = get(channelTable, 'UserData');
        tableDataLocal = get(channelTable, 'Data');
        if isempty(tableDataLocal)
            return
        end

        if isempty(selectedIndices)
            selectedRows = find(channelEnabled);
        else
            selectedRows = unique(selectedIndices(:, 1));
        end

        selectedRows = selectedRows(selectedRows >= 1 & selectedRows <= size(tableDataLocal, 1));
        if isempty(selectedRows)
            return
        end

        currentColor = '';
        firstRow = selectedRows(1);
        if size(tableDataLocal, 2) >= 4
            v = tableDataLocal{firstRow, 4};
            if ischar(v) || isstring(v)
                currentColor = char(v);
            end
        end

        createChannelColorEditDialog(selectedRows, currentColor);
    end

    function openBackgroundColorPalette(~, ~)
        currentColor = '';
        if ~isempty(axes_background_color)
            currentColor = axes_background_color;
        end
        createBackgroundColorEditDialog(currentColor);
    end

    function createChannelColorEditDialog(selectedRows, currentColor)
        colors = getColors(30);
        grayColors = {'#000000', '#404040', '#808080', '#BFBFBF', '#FFFFFF'};

        dialogWidth = 400;
        buttonHeight = 30;
        margin = 10;
        buttonWidth = 80;
        colorButtonSize = 35;
        gridCols = 6;
        gridRows = 5;
        gridSpacing = 5;
        gridWidth = gridCols * colorButtonSize + (gridCols - 1) * gridSpacing;
        grayColWidth = colorButtonSize;
        totalGridWidth = gridWidth + gridSpacing + grayColWidth;
        gridHeight = gridRows * colorButtonSize + (gridRows - 1) * gridSpacing;
        dialogHeight = gridHeight + buttonHeight + 3 * margin + 20;
        dialogWidth = max(dialogWidth, totalGridWidth + 2 * margin);

        dialogFig = figure('Position', [100, 100, dialogWidth, dialogHeight], ...
            'Name', 'Edit Channel Color', ...
            'NumberTitle', 'off', ...
            'MenuBar', 'none', ...
            'Resize', 'off', ...
            'WindowStyle', 'modal');

        gridStartX = (dialogWidth - totalGridWidth) / 2;
        gridStartY = dialogHeight - gridHeight - margin - 20;

        selectedColorHex = '';
        if ~isempty(currentColor)
            selectedColorHex = currentColor;
        end

        for row = 1:gridRows
            for col = 1:gridCols
                colorIdx = (row - 1) * gridCols + col;
                if colorIdx > 30
                    break
                end

                colorHex = colors{colorIdx};
                colorRGB = hex2rgb_local(colorHex);

                xPos = gridStartX + (col - 1) * (colorButtonSize + gridSpacing);
                yPos = gridStartY + (gridRows - row) * (colorButtonSize + gridSpacing);

                isSelected = strcmp(colorHex, selectedColorHex);

                colorBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
                    'Position', [xPos, yPos, colorButtonSize, colorButtonSize], ...
                    'BackgroundColor', colorRGB, ...
                    'Tag', 'colorButton', ...
                    'UserData', colorHex, ...
                    'String', '', ...
                    'Callback', @(src,~) selectColorButton(src, dialogFig, colorHex));

                if isSelected
                    set(colorBtn, 'String', '✓', 'ForegroundColor', [1 1 1], 'FontSize', 16, 'FontWeight', 'bold');
                end
            end
        end

        grayX = gridStartX + gridWidth + gridSpacing;
        for row = 1:gridRows
            grayHex = grayColors{row};
            grayRGB = hex2rgb_local(grayHex);
            yPos = gridStartY + (gridRows - row) * (colorButtonSize + gridSpacing);

            isSelected = strcmp(grayHex, selectedColorHex);
            grayBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
                'Position', [grayX, yPos, colorButtonSize, colorButtonSize], ...
                'BackgroundColor', grayRGB, ...
                'Tag', 'colorButton', ...
                'UserData', grayHex, ...
                'String', '', ...
                'Callback', @(src,~) selectColorButton(src, dialogFig, grayHex));

            if isSelected
                set(grayBtn, 'String', '✓', 'ForegroundColor', [1 1 1], 'FontSize', 16, 'FontWeight', 'bold');
            end
        end

        applyBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
            'Position', [dialogWidth - 2*margin - 2*buttonWidth - 10, margin, buttonWidth, buttonHeight], ...
            'String', 'Apply', ...
            'Callback', @(src,~) applyChannelColorEdit(src, selectedRows));

        cancelBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
            'Position', [dialogWidth - margin - buttonWidth, margin, buttonWidth, buttonHeight], ...
            'String', 'Cancel', ...
            'Callback', @(src,~) cancelChannelColorEdit(src));

        set(dialogFig, 'UserData', selectedColorHex);
    end

    function selectColorButton(src, dialogFig, colorHex)
        colorButtons = findobj(dialogFig, 'Tag', 'colorButton');
        for i = 1:length(colorButtons)
            set(colorButtons(i), 'String', '', 'ForegroundColor', [0 0 0]);
        end
        set(src, 'String', '✓', 'ForegroundColor', [1 1 1], 'FontSize', 16, 'FontWeight', 'bold');
        set(dialogFig, 'UserData', colorHex);
    end

    function applyChannelColorEdit(src, selectedRows)
        dialogFig = ancestor(src, 'figure');
        selectedColorHex = get(dialogFig, 'UserData');
        if isempty(selectedColorHex)
            close(dialogFig);
            return
        end

        tableDataLocal = get(channelTable, 'Data');
        if isempty(tableDataLocal)
            close(dialogFig);
            return
        end

        if size(tableDataLocal, 2) < 4
            close(dialogFig);
            return
        end

        for k = 1:numel(selectedRows)
            r = selectedRows(k);
            tableDataLocal{r, 4} = selectedColorHex;
        end

        set(channelTable, 'Data', tableDataLocal);
        updateChannelSelection();

        close(dialogFig);
    end

    function createBackgroundColorEditDialog(currentColor)
        colors = getColors(30);
        grayColors = {'#000000', '#404040', '#808080', '#BFBFBF', '#FFFFFF'};

        dialogWidth = 400;
        buttonHeight = 30;
        margin = 10;
        buttonWidth = 80;
        colorButtonSize = 35;
        gridCols = 6;
        gridRows = 5;
        gridSpacing = 5;
        gridWidth = gridCols * colorButtonSize + (gridCols - 1) * gridSpacing;
        grayColWidth = colorButtonSize;
        totalGridWidth = gridWidth + gridSpacing + grayColWidth;
        gridHeight = gridRows * colorButtonSize + (gridRows - 1) * gridSpacing;
        dialogHeight = gridHeight + buttonHeight + 3 * margin + 20;
        dialogWidth = max(dialogWidth, totalGridWidth + 2 * margin);

        dialogFig = figure('Position', [100, 100, dialogWidth, dialogHeight], ...
            'Name', 'Edit Background Color', ...
            'NumberTitle', 'off', ...
            'MenuBar', 'none', ...
            'Resize', 'off', ...
            'WindowStyle', 'modal');

        gridStartX = (dialogWidth - totalGridWidth) / 2;
        gridStartY = dialogHeight - gridHeight - margin - 20;

        selectedColorHex = '';
        if ~isempty(currentColor)
            selectedColorHex = currentColor;
        end

        for row = 1:gridRows
            for col = 1:gridCols
                colorIdx = (row - 1) * gridCols + col;
                if colorIdx > 30
                    break
                end

                colorHex = colors{colorIdx};
                colorRGB = hex2rgb_local(colorHex);

                xPos = gridStartX + (col - 1) * (colorButtonSize + gridSpacing);
                yPos = gridStartY + (gridRows - row) * (colorButtonSize + gridSpacing);

                isSelected = strcmp(colorHex, selectedColorHex);

                colorBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
                    'Position', [xPos, yPos, colorButtonSize, colorButtonSize], ...
                    'BackgroundColor', colorRGB, ...
                    'Tag', 'colorButton', ...
                    'UserData', colorHex, ...
                    'String', '', ...
                    'Callback', @(src,~) selectColorButton(src, dialogFig, colorHex));

                if isSelected
                    set(colorBtn, 'String', '✓', 'ForegroundColor', [1 1 1], 'FontSize', 16, 'FontWeight', 'bold');
                end
            end
        end

        grayX = gridStartX + gridWidth + gridSpacing;
        for row = 1:gridRows
            grayHex = grayColors{row};
            grayRGB = hex2rgb_local(grayHex);
            yPos = gridStartY + (gridRows - row) * (colorButtonSize + gridSpacing);

            isSelected = strcmp(grayHex, selectedColorHex);
            grayBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
                'Position', [grayX, yPos, colorButtonSize, colorButtonSize], ...
                'BackgroundColor', grayRGB, ...
                'Tag', 'colorButton', ...
                'UserData', grayHex, ...
                'String', '', ...
                'Callback', @(src,~) selectColorButton(src, dialogFig, grayHex));

            if isSelected
                set(grayBtn, 'String', '✓', 'ForegroundColor', [1 1 1], 'FontSize', 16, 'FontWeight', 'bold');
            end
        end

        applyBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
            'Position', [dialogWidth - 2*margin - 2*buttonWidth - 10, margin, buttonWidth, buttonHeight], ...
            'String', 'Apply', ...
            'Callback', @(src,~) applyBackgroundColorEdit(src));

        cancelBtn = uicontrol('Parent', dialogFig, 'Style', 'pushbutton', ...
            'Position', [dialogWidth - margin - buttonWidth, margin, buttonWidth, buttonHeight], ...
            'String', 'Cancel', ...
            'Callback', @(src,~) cancelChannelColorEdit(src));

        set(dialogFig, 'UserData', selectedColorHex);
    end

    function applyBackgroundColorEdit(src)
        dialogFig = ancestor(src, 'figure');
        selectedColorHex = get(dialogFig, 'UserData');
        if isempty(selectedColorHex)
            close(dialogFig);
            return
        end

        axes_background_color = selectedColorHex;
        bgRgb = hex2rgb_local(selectedColorHex);
        set(multiax, 'Color', bgRgb);
        applyAxesBackgroundToChannelGrid(bgRgb);
        saveChannelSettings('axes_background_color');
        close(dialogFig);
    end

    function applyAxesBackgroundToChannelGrid(bgRgb)
        global channelGridGfx
        if isempty(channelGridGfx) || ~isstruct(channelGridGfx)
            return;
        end
        if isempty(channelGridGfx.axes)
            return;
        end
        axMask = isgraphics(channelGridGfx.axes);
        set(channelGridGfx.axes(axMask), 'Color', bgRgb);
    end

    function cancelChannelColorEdit(src)
        dialogFig = ancestor(src, 'figure');
        close(dialogFig);
    end

    function rgb = hex2rgb_local(hexColor)
        hexColor = strrep(hexColor, '#', '');
        r = hex2dec(hexColor(1:2)) / 255;
        g = hex2dec(hexColor(3:4)) / 255;
        b = hex2dec(hexColor(5:6)) / 255;
        rgb = [r, g, b];
    end
    
    function eventsChannelPopupCallback(~, ~)
        if isempty(eventsChannelPopupChIdxs)
            return;
        end
        val = get(eventsChannelPopup, 'Value');
        if val >= 1 && val <= numel(eventsChannelPopupChIdxs)
            manualEventChannelIdx = eventsChannelPopupChIdxs(val);
        end
    end
    % Функция для обновления данных на основе выбора в таблице
    function updateEventTable(~, ~)
        % Получение данных из таблицы
        updatedEventData = get(eventTable, 'Data');
        event_comments = updatedEventData(:, 2);
    end
    
    function eventTableSelectionChanged(~, event)
        if isempty(event.Indices) || isempty(events)
            return;
        end
        
        selected_event_rows = unique(event.Indices(:, 1))';
        selected_event_rows = selected_event_rows(selected_event_rows > 0 & selected_event_rows <= length(events));

        selected_row = selected_event_rows(1);
        event_inx = selected_row;
        selectedCenter = 'events';

        windowSize = time_forward;
        chosen_time_interval(1) = events(event_inx);
        chosen_time_interval(2) = events(event_inx) + windowSize;

        set(eventDeleteEdit, 'String', num2str(event_inx));

        finishNavigationAndSync('navigation');
    end

    function selectEventByIndex(ev_ix)
        if isempty(events) || ev_ix < 1 || ev_ix > numel(events)
            return;
        end
        event_inx = ev_ix;
        selectedCenter = 'events';
        windowSize = time_forward;
        chosen_time_interval(1) = events(event_inx);
        chosen_time_interval(2) = events(event_inx) + windowSize;
        set(eventDeleteEdit, 'String', num2str(event_inx));
        finishNavigationAndSync('navigation');
    end

    function selectStimulusByIndex(st_ix)
        if isempty(stims) || st_ix < 1 || st_ix > numel(stims)
            return;
        end
        stim_inx = st_ix;
        selectedCenter = 'stimulus';
        windowSize = time_forward;
        chosen_time_interval(1) = stims(stim_inx);
        chosen_time_interval(2) = stims(stim_inx) + windowSize;
        finishNavigationAndSync('navigation');
    end
    
    % Внутренние функции для обработки событий GUI
    function OpenZavLfpFile(~, ~)
        
        % Получение пути к последнему открытому файлу или использование стандартной директории
        initialDir = pwd;
        if ~isempty(lastOpenedFiles)
            initialDir = fileparts(lastOpenedFiles{end});
        end
        
        [file, path] = uigetfile({'*.mat'; '*.abf'}, 'Load .mat File (ZAV or Heka format) or ABF file', initialDir);
        if isequal(file, 0)
            debugState('OpenZavLfpFile', 'File selection canceled.');
            return;
        end
        filepath = fullfile(path, file);
        
        clearEventsState();
        loadMatFile(filepath)
        
        syncEventTable();
        set(eventDeleteEdit, 'String', num2str(event_inx));   
        
        saveSettings();
        
        data_loaded = true;
        
        
    end
    
    function saveMatFile(filepath)
        % Get initial path and file name from the provided filepath
        if nargin < 1
            filepath = ''; % Default to empty if no filepath is provided
        end

        % Split the filepath into path and file name components
        [initialPath, initialFile, ext] = fileparts(filepath);
        if isempty(ext)
            ext = '.mat'; % Default extension if none provided
        end

        % Open a file save dialog with initial path and file name
        [file, path] = uiputfile(['*' ext], 'Save ZAV (.mat) File', fullfile(initialPath, [initialFile ext]));
        if isequal(file, 0) || isequal(path, 0)
            debugState('saveMatFile', 'User canceled the operation');
            return;
        end
        filepath = fullfile(path, file);

        % Extract the file name without extension
        [~, matFileName, ~] = fileparts(filepath);
        debugState('saveMatFile', 'Saving mat file: %s', matFileName);
        
        % записываем отредактированные стимулы
        zavp.realStim = struct('r', stims'/zavp.siS);
        
        
        % Save the variables to the specified file.
        % lfp/hd/zavp/chnlGrp are raw file-order data. spks and lfpVar
        % live in session order, so convert them back to file order first.
        rank = channelFileRank();
        zavOut = struct();
        zavOut.spks = reorderChannelVector(spks, rank);
        zavOut.lfp = lfp_file.lfp;
        zavOut.hd = hd;
        zavOut.zavp = zavp;
        zavOut.chnlGrp = chnlGrp;
        zavOut.lfpVar = reorderChannelDim(lfpVar, rank);
        save(filepath, '-struct', 'zavOut', '-v7.3');
        clear zavOut;

        % The saved file becomes the active session file so that channel
        % settings (including channelFileOrder) are written next to it.
        matFilePath = filepath;
        [~, matFileName, ~] = fileparts(filepath);
        channelSettingsFilePath = fullfile(fileparts(filepath), [matFileName '_channelSettings.stn']);

        % Сохраняем настройки каналов
        saveChannelSettings()
    end



    function metadata = loadMatFile(filepath)
        metadata = struct('hd', [], 'stims', [], 'filePath', '');
        closeChildWindows();
        debugState('loadMatFile', 'loading mat file:');
        ica_flag = false;
        pca_flag = false;
        viewerYlimManual = false;
        
        windowSize = str2double(get(timeForwardEdit, 'String'))/timeUnitFactor;% должен быть в секундах
        

        % если идет вызов снаружи
        if ~isempty(outside_calling_filepath)
            filepath = outside_calling_filepath;
            outside_calling_filepath = [];          
        end
        
        % Автоконверсия ABF файлов
        [~, ~, ext] = fileparts(filepath);
        if strcmpi(ext, '.abf')
            debugState('loadMatFile', 'ABF file detected, converting to ZAV...');
            zavFilePath = autoConvertAbfToZav(filepath);
            if ~isempty(zavFilePath) && exist(zavFilePath, 'file')
                filepath = zavFilePath;
            else
                debugState('loadMatFile', 'Failed to convert ABF file');
                resetToNoFileState();
                metadata = [];
                return;
            end
        end
        
        if isZavSessionLoaded(filepath)
            debugState('loadMatFile', 'Reusing ZAV session: %s', filepath);
            setupViewerUIAfterSessionReady();
            metadata = struct('hd', hd, 'stims', stims, 'filePath', matFilePath);
            return;
        end

        stims_loaded_from_settings = false;
        
        debugState('loadMatFile', '%s', filepath);

        if isRestoringStartupState && ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
            loadZavSession(filepath, ...
                'profile', 'viewer', ...
                'auto_set_time_windows', autoSetTimeWindowsFromSweeps, ...
                'auto_set_fs', autoSetNewFsFromFs, ...
                'waitbar_handle', restorationWaitBar, ...
                'keep_waitbar_open', true, ...
                'notify_source', 'SignalViewerGUI');
        else
            loadZavSession(filepath, ...
                'profile', 'viewer', ...
                'auto_set_time_windows', autoSetTimeWindowsFromSweeps, ...
                'auto_set_fs', autoSetNewFsFromFs, ...
                'notify_source', 'SignalViewerGUI');
        end

        lastOpenedFiles{end + 1} = filepath;
        setupViewerUIAfterSessionReady();

        metadata = struct('hd', hd, 'stims', stims, 'filePath', filepath);
    end

    function syncViewerControlsFromSession()
        syncViewerNavigationFromSession();
        if ~isempty(axes_background_color)
            bgRgb = hex2rgb_local(axes_background_color);
            set(multiax, 'Color', bgRgb);
            applyAxesBackgroundToChannelGrid(bgRgb);
        end
        syncCSDControlsState();
        syncMUAControlsState();
        normalizeViewerDisplayMode();
        syncViewerDisplayModeMenuLabel();
    end

    function syncViewerNavigationFromSession()
        set(FsCoeffEdit, 'String', num2str(newFs));
        set(shiftCoeffEdit, 'String', num2str(shiftCoeff));
        set(timeBackEdit, 'String', num2str(time_back * timeUnitFactor));
        set(timeForwardEdit, 'String', num2str(time_forward * timeUnitFactor));
        syncTimeCenterPopup();
    end

    function resetViewerNoFileUI()
        viewerYlimManual = false;
        syncStimTable();
        axes(multiax);
        keepLoading = gobjects(0);
        if ~isempty(loading_text_handle) && isvalid(loading_text_handle)
            keepLoading = loading_text_handle;
        end
        clearMainAxesPlotContent(multiax, keepLoading);
        mainPlotGfx = emptyMainPlotGfx();
        viewerPlotDataCache = [];
        clearChannelGrid();
        channelLayoutFilePath = '';
        channelLayoutNameGrid = [];
        updateViewerPlotTitle('');
        text(multiax, 0.5, 0.5, 'Open MAT or EV file', 'color', 'r', 'horizontalalignment', 'center', 'Units', 'normalized');
        set(multiax, 'Visible', 'off');
        loadingOverlay(get(multiax, 'Parent'), false);
        setViewerMenusEnable('off');
        setUIControlsEnable({leftPanel, rightPanel, bottomPanel}, 'off');
        set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit, yLimResetBtn], 'Enable', 'off');
        set(loadEventsBtn, 'Enable', 'on');
        set(stimLoadBtn, 'Enable', 'on');
        updateMUAControlsVisibility();
        syncEventTable();
        data_loaded = false;
    end

    function resetToNoFileState()
        clearZavSession();
        ch_inxs = [];
        clearEventsState();
        N = []; Fs = []; newFs = []; sweep_inx = 1; selectedCenter = 'continuous'; stim_inx = 1;
        chosen_time_interval = [0, 0];
        resetViewerNoFileUI();
    end

    function setupViewerUIAfterSessionReady()
        ensureMetadataFields({'spks', 'lfpVar', 'chnlGrp'});
        ensureChannelSettingsForSession();

        debugState('loadMatFile', 'stims_exist=%d, selectedCenter=%s, stim_inx=%d', ...
            stims_exist, selectedCenter, stim_inx);

        syncStimTable();

        resetMainWindowButtons();

        [path, name, ~] = fileparts(matFilePath);
        channelSettingsFilePath = fullfile(path, [name '_channelSettings.stn']);
        settingsPath = channelSettingsPathForMat(matFilePath);
        if isChannelSettingsApplied(settingsPath)
            syncViewerControlsFromSession();
            updateTable();
            updateLocalCoefs();
        elseif isfile(channelSettingsFilePath)
            loadSettingsFile();
            updateChannelSelection();
            syncViewerControlsFromSession();
        else
            loadGroupSettingsAndCreateIndividual(matFilePath, numChannels, Fs, EV_version);
        end

        mainPlotGfx = emptyMainPlotGfx();
        viewerPlotDataCache = [];
        gridActive = isViewerGridDisplayActive();
        if ~gridActive
            clearChannelGrid();
        end
        syncEventTable();
        syncTimeCenterPopup();
        updateSliderMaxValue();
        timeCenterNav('applyInterval', time_forward);
        if gridActive
            updatePlot('layout_mode');
        else
            updatePlot('navigation');
        end
        data_loaded = true;
        setViewerMenusEnable('on');
        rebuildRecentMenu();
        syncViewMenuChecks();
        setUIControlsEnable({leftPanel, rightPanel, bottomPanel}, 'on');
        set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit, yLimResetBtn], 'Enable', 'on');
        syncYShiftControls();
        updateMUAControlsVisibility();
        syncViewerAnalysisChannelPopup();
        if strcmp(get(get(leftTabs, 'SelectedTab'), 'Title'), 'Response analysis')
            enterViewerAnalysis();
        end
    end

    function onPeerSessionNavigation()
        if ~data_loaded
            return;
        end
        syncViewerNavigationFromSession();
        updateSliderMaxValue();
        updatePlot('peer_sync');
    end

    function onPeerSessionFileLoaded()
        if isempty(matFilePath)
            return;
        end
        setupViewerUIAfterSessionReady();
    end

    function registerViewerSessionCallbacks(figHandle)
        ud = get(figHandle, 'UserData');
        if ~isstruct(ud)
            ud = struct();
        end
        ud.navigation = @onPeerSessionNavigation;
        ud.fileLoaded = @onPeerSessionFileLoaded;
        ud.updatePlot = @updatePlot;
        ud.updateTable = @updateTable;
        ud.updateLocalCoefs = @updateLocalCoefs;
        ud.saveChannelSettings = @saveChannelSettings;
        set(figHandle, 'UserData', ud);

        updatePlotFunc = @updatePlot;
        updateTableFunc = @updateTable;
        updateLocalCoefsFunc = @updateLocalCoefs;
        saveChannelSettingsFunc = @saveChannelSettings;
        viewerNavSyncFunc = @syncTimeCenterPopup;
    end

    function closeChildWindows()
        % Список тегов окон для закрытия
        windowTags = {
            'editStimulusTimesGUI', ...
            'EventDetection', ...
            'ZScoreGUI', ...
            'spectralDensityGUI', ...
            'chCrossCorrelationGUI', ...
            'eventCrossCorrelationGUI', ...
            'muaCrossCorrelationGUI', ...
            'ICA', ...
            'PCA', ...
            'performChannelOperationsGUI', ...
            'convertAbf2zavGUI', ...
            'convertOEP2zavGUI', ...
            'importLFPGUI', ...
            'RemovalArtifactsGUI', ...
            'SubMeanSettingsGUI', ...
            'SignalFiltering', ...
            'OptionsMeanEvents', ...
            'lineStyleGUI', ...
            'CSDSettingsGUI', ...
            'EventCreation', ...
            'importEventsFromSimulusGUI', ...
            'meanSignalResult', ...
            'reorderChannelsGUI'
        };
        
        % Закрываем окна по тегам
        for i = 1:length(windowTags)
            figs = findall(0, 'Type', 'figure', 'Tag', windowTags{i});
            if ~isempty(figs)
                delete(figs);
            end
        end
        
        % Закрываем окна без тегов по имени
        allFigs = findall(0, 'Type', 'figure');
        for i = 1:length(allFigs)
            figName = get(allFigs(i), 'Name');
            % Закрываем окно конвертации NLX (без тега)
            if strcmp(figName, 'Convert to ZAV')
                delete(allFigs(i));
            end
        end
    end

    


    function resetMainWindowButtons()
        if ~isfield(visualSettings, 'events_show')
            visualSettings.events_show = true;
        end
        
        % разрешение опций
        setViewerMenusEnable('on');
        syncViewMenuChecks();
        
        set(showCSDbutton, 'Value', visualSettings.show_CSD);
        syncCSDControlsState();
        syncMUAControlsState();
        set(showEventsButton, 'Value', visualSettings.events_show);
        set(showStimButton, 'Value', visualSettings.stim_show);
        set(relativeTimeCheck, 'Value', visualSettings.relative_time_axis);
        syncYShiftControls();
        updateMUAControlsVisibility();
        
        syncTimeCenterPopup();
        
        set(timeBackEdit, 'String', num2str(time_back*timeUnitFactor));% time window before
        set(timeForwardEdit, 'String', num2str(time_forward*timeUnitFactor));% time window after
        set(shiftCoeffEdit, 'String', num2str(shiftCoeff));
        set(FsCoeffEdit, 'String', num2str(newFs));
        
        % Обновление максимального значения слайдера
        updateSliderMaxValue();
        
        % Включаем все элементы управления если файл загрузился в первый
        % раз
        if ~data_loaded
            setUIControlsEnable({leftPanel, rightPanel, bottomPanel} , 'on')
            set([yLimMinText, yLimMinEdit, yLimMaxText, yLimMaxEdit, yLimResetBtn], 'Enable', 'on');
            syncYShiftControls();
            data_loaded = true;
        end
        
        % включаем multiax
        if isgraphics(multiax) && ~viewerAnalysisActive
            set(multiax, 'Visible', 'on')
        end
    end

    function updateMUAControlsVisibility()
        set(muaSettingsBtn, 'Visible', 'on');
        if ~isempty(showSpikesButton) && isgraphics(showSpikesButton, 'uicontrol')
            set(showSpikesButton, 'Visible', 'on');
        end
        syncMUAControlsState();
    end

    function syncMUAControlsState()
        hasMua = hasUsableMuaData(spks);
        if ~hasMua
            visualSettings.show_spikes = false;
        end
        enableState = 'off';
        if hasMua
            enableState = 'on';
        end
        if ~isempty(showSpikesButton) && isgraphics(showSpikesButton, 'uicontrol')
            set(showSpikesButton, 'Value', logical(visualSettings.show_spikes), 'Enable', enableState);
        end
        if ~isempty(muaSettingsBtn) && isgraphics(muaSettingsBtn, 'uicontrol')
            set(muaSettingsBtn, 'Enable', enableState);
        end
    end

    function syncCSDControlsState()
        layoutActive = isViewerGridDisplayActive();
        enableState = 'on';
        if layoutActive
            enableState = 'off';
        end
        if ~isempty(showCSDbutton) && isgraphics(showCSDbutton, 'uicontrol')
            set(showCSDbutton, 'Value', logical(visualSettings.show_CSD) && ~layoutActive, 'Enable', enableState);
        end
    end

    function toggleChannelProperty(~, ~, columnIndex)
        % Общая функция для toggle кнопок свойств каналов
        % columnIndex: 2=Enabled, 6=Averaging, 7=CSD, 8=Filter, 9=Baseline
        updatedData = get(channelTable, 'Data');
        currentValues = [updatedData{:, columnIndex}];
        
        % Определение нового состояния: если все включены - выключаем все, иначе включаем все
        allEnabled = all(currentValues);
        newState = ~allEnabled;
        
        % Обновление данных в таблице
        for i = 1:size(updatedData, 1)
            updatedData{i, columnIndex} = newState;
        end
        set(channelTable, 'Data', updatedData);
        
        % Обновление соответствующих глобальных переменных
        switch columnIndex
            case 2
                channelEnabled(:) = newState;
            case 6
                mean_group_ch(:) = newState;
            case 7
                csd_avaliable(:) = newState;
            case 8
                filter_avaliable(:) = newState;
                filterSettings.channelsToFilter = filter_avaliable;
            case 9
                baseline_subtract_available(:) = newState;
        end
        
        % Обновление выбора каналов и графика
        updateChannelSelection();
    end

    function updateTable()
        tableData = buildChannelSettingsTable();

        set(channelTable, 'Data', tableData, ...
                   'ColumnName', {'Channel', 'Enabled', 'Scale', 'Color', 'Line Width', 'Averaging', 'CSD', 'Filter', 'Baseline'}, ...
                   'ColumnFormat', {'char', 'logical', 'numeric', 'char', 'numeric', 'logical', 'logical', 'logical', 'logical'}, ...
                   'ColumnEditable', [false true true true true true true true true]);

        updateLocalCoefs()
    end

% Функция загрузки настроек из файла
function loadSettingsFile()
    try
        applied = applyChannelSettingsFromFile(channelSettingsFilePath, numChannels);
        if ~applied
            return;
        end
        updateTable();
        syncViewerControlsFromSession();
        set(showCSDbutton, 'Value', visualSettings.show_CSD);
        syncCSDControlsState();
        syncMUAControlsState();
        syncStimTable();
        if ~isempty(time_forward)
            switch selectedCenter
                case 'stimulus'
                    if stims_exist && stim_inx > 0 && stim_inx <= numel(stims)
                        chosen_time_interval = [stims(stim_inx), stims(stim_inx) + time_forward];
                    else
                        chosen_time_interval = [0, time_forward];
                    end
                otherwise
                    chosen_time_interval = [0, time_forward];
            end
        end
        debugState('loadSettingsFile', 'Channel settings loaded successfully');
    catch
        createNewChoice = questdlg('An error occurred when loading channel settings. Do you want to create new channel settings file?', ...
            'Save Results', ...
            'Yes', 'No', 'Yes');
        if strcmp(createNewChoice, 'Yes')
            createNewSettingsFile();
        end
    end
end

    % Функция создания нового файла настроек
    function createNewSettingsFile()
        [path, name, ~] = fileparts(matFilePath);
        channelSettingsFilePath = fullfile(path, [name '_channelSettings.stn']);
        
        if exist(channelSettingsFilePath, 'file')
            delete(channelSettingsFilePath);
            debugState('createNewSettingsFile', 'Deleted old settings file');
        end
        
        setStandardChannelSettings();
        
        csd_smooth_coef = 5;
        csd_contrast_coef = 100;
        csd_contrast_is_display = true;
        channelLayoutFilePath = '';
        channelLayoutNameGrid = [];
        viewerYlimManual = false;
        viewerYlim = [0 1];
        clearChannelGrid();
        
        saveChannelSettings();
        
        updateTableFunc();
        updateLocalCoefsFunc();
        updateChannelSelection();
        updatePlotFunc();
        
        debugState('createNewSettingsFile', 'Created new settings file');
    end

    function idx = getRestoredEventIndex(loadedData, eventsCount)
        idx = 1;
        if eventsCount < 1
            return;
        end

        if nargin > 0 && isstruct(loadedData) && isfield(loadedData, 'viewer_data') && isstruct(loadedData.viewer_data) && isfield(loadedData.viewer_data, 'event_inx')
            candidate_idx = round(double(loadedData.viewer_data.event_inx));
            if isfinite(candidate_idx) && candidate_idx >= 1
                idx = candidate_idx;
            end
        elseif ~isempty(restored_event_inx)
            idx = restored_event_inx;
        end

        idx = min(max(idx, 1), eventsCount);
    end

    % Функция загрузки настроек каналов
    function loadChannelSettings()
        [path, name, ~] = fileparts(matFilePath);
        channelSettingsFilePath = fullfile(path, [name '_channelSettings.stn']);
        
        if isfile(channelSettingsFilePath)
            % Индивидуальные настройки существуют - загружаем их полностью
            debugState('loadChannelSettings', 'Loading individual channel settings...');
            loadSettingsFile()
            updateChannelSelection();
        else
            % Индивидуальных настроек нет - загружаем групповые + создаем индивидуальные
            debugState('loadChannelSettings', 'No individual settings found, loading group settings...');
            loadGroupSettingsAndCreateIndividual(matFilePath, numChannels, Fs, EV_version)
        end
        
    end
    

    
    function setStandardChannelSettings()
            fileRank = channelFileRank();
            spks = reorderChannelVector(spks, fileRank);
            lfpVar = reorderChannelDim(lfpVar, fileRank);
            if ~isempty(event_channels)
                event_channels = sessionToFileChannel(event_channels);
            end
            alignStimChannels();
            stim_channels = sessionToFileChannel(stim_channels);
            if isstruct(autodetection_settings)
                if isfield(autodetection_settings, 'MainChannel')
                    autodetection_settings.MainChannel = sessionToFileChannel(round(double(autodetection_settings.MainChannel)));
                end
                if isfield(autodetection_settings, 'SubtractChannel')
                    autodetection_settings.SubtractChannel = sessionToFileChannel(round(double(autodetection_settings.SubtractChannel)));
                end
            end
            channelFileOrder = 1:numChannels;
            channelNames = np_flatten(hd.recChNames);
            channelEnabled = true(1, numChannels); % Все каналы активированы по умолчанию
            scalingCoefficients = ones(1, numChannels); % Коэффициенты масштабирования по умолчанию
            colorsIn = np_flatten(getColors(numChannels)); % Инициализация цветов
            lineCoefficients = ones(1, numChannels)*0.5; % Инициализация толщины линий
            mean_group_ch = false(1, numChannels);% Ни один канал не участвует в усреднении
            csd_avaliable = true(1, numChannels);% Все каналы участвуют в CSD
            filter_avaliable = false(1, numChannels);% Ни один канал не участвует в фильтрации
            baseline_subtract_available = true(1, numChannels);% Вычитание базовой линии включено по умолчанию
            channelGroup = repmat({''}, 1, numChannels);
            
            filterSettings.filterType = 'highpass';
            filterSettings.freqLow = 10;
            filterSettings.freqHigh = 50;
            filterSettings.order = 4;
            filterSettings.channelsToFilter = false(numChannels, 1);% Ни один канал не участвует в фильтрации
            filterSettings.smoothSpan = 0;
            filterSettings.smoothMethod = 'moving';
    end

    function resetRecordSettings()
        % Функция для сброса настроек записи к значениям по умолчанию
        if ~data_loaded
            debugState('resetRecordSettings', 'No data loaded. Please load a MAT file first.');
            return;
        end
        
        % Запрос подтверждения у пользователя
        choice = questdlg('Are you sure you want to reset all channel settings to default values? This action cannot be undone.', ...
                          'Reset Record Settings', ...
                          'Yes', 'No', 'No');
        switch choice
            case 'Yes'
                % Удаляем файл настроек каналов, если он существует
                [path, name, ~] = fileparts(matFilePath);
                channelSettingsFilePath = fullfile(path, [name '_channelSettings.stn']);
                
                if exist(channelSettingsFilePath, 'file')
                    delete(channelSettingsFilePath);
                    debugState('resetRecordSettings', 'Settings file deleted.');
                end
                
                % Создаем новый файл настроек с настройками по умолчанию
                createNewSettingsFile();
                
                debugState('resetRecordSettings', 'Channel settings have been reset to default values.');
                
            case 'No'
                % Пользователь отменил операцию
                return;
        end
    end

    function UpdateEventTable()
        syncEventTable();
    end

    function addEvent(~, ~)
        zoom(f, 'off');
        pan(f, 'off');
        datacursormode(f, 'off');
        brush(f, 'off');
        add_event_pending = true;
        set(f, 'Pointer', 'crosshair');
    end

    function addEventAtTime(t_absolute)
        evAmp = NaN;
        if ~isempty(lastPlotTimeResForEvents) && ~isempty(lastPlotDataResForEvents) && ~isempty(lastPlotChInxsForEvents)
            [~, idxPlot] = min(abs(lastPlotTimeResForEvents - t_absolute));
            ch_plot_idx = find(lastPlotChInxsForEvents == manualEventChannelIdx, 1, 'first');
            if ~isempty(ch_plot_idx)
                evAmp = lastPlotDataResForEvents(idxPlot, ch_plot_idx);
            end
        end
        appendEvent(t_absolute, evAmp, manualEventChannelIdx, 'manual');
        updatePlot('overlay_toggle');
    end

    function clearTable(~, ~)
        choice = questdlg('Are you sure you want to clear the table?', ...
                          'Clear Table', ...
                          'Yes','No','No');
        switch choice
            case 'Yes'
                clearEventsState();
                syncEventTable();
                updatePlot('visual');
            case 'No'
        end
    end


    function switchSelectedCenterToTime()
        selectedCenter = 'continuous';
        syncTimeCenterPopup();
        updateSliderMaxValue();
    end

    function finishNavigationAndSync(plotReason)
        if nargin < 1 || isempty(plotReason)
            plotReason = 'navigation';
        end
        updatePlot(plotReason);
        commitSessionNavigation('SignalViewerGUI');
    end

    function shiftTime(~, ~, direction, timeForwardEdit)
        if plot_updating
            return;
        end
        if keyboardpressed
           return;
        end
        keyboardpressed = true;
        
        windowSize = str2double(get(timeForwardEdit, 'String'))/timeUnitFactor;
        debugState('shiftTime', 'windowSize=%.3f, stims_exist=%d, stim_inx=%d', windowSize, stims_exist, stim_inx);

        timeCenterNav('shift', direction, windowSize);
        syncTimeCenterPopup();
        updateSliderMaxValue();
        set(eventDeleteEdit, 'String', num2str(event_inx));
        set(stimNavEdit, 'String', num2str(stim_inx));
        
        keyboardpressed = false;
        debugState('shiftTime', 'chosen_time_interval=[%.3f, %.3f]', chosen_time_interval(1), chosen_time_interval(2));
        finishNavigationAndSync('navigation');
        debugState('shiftTime', 'plot updated');
    end
    
    function deleteEvent(~, ~)
        if ~isempty(selected_event_rows)
            idxs = selected_event_rows;
        else
            idxs = str2double(get(eventDeleteEdit, 'String'));
        end
        
        idxs = idxs(~isnan(idxs) & idxs > 0 & idxs <= length(events));
        if isempty(idxs)
            editStr = strtrim(get(eventDeleteEdit, 'String'));
            if isempty(selected_event_rows) && (isempty(editStr) || isnan(str2double(editStr)))
                showErrorDialog('Select an event in the table to delete.');
            else
                showErrorDialog('Invalid event index.');
            end
            return;
        end

        deleteEventsByIndex(idxs);
        selected_event_rows = [];
        
        if event_inx > numel(events)
            event_inx = max(numel(events), 1);
        end
        
        if events_exist
            chosen_time_interval(1) = events(event_inx);
            chosen_time_interval(2) = events(event_inx) + windowSize;
        else
            if stims_exist && ~isempty(stims)
                selectedCenter = 'stimulus';
                stim_inx = 1;
                syncTimeCenterPopup();
                chosen_time_interval(1) = stims(stim_inx);
                chosen_time_interval(2) = stims(stim_inx) + windowSize;
            else
                selectedCenter = 'continuous';
                syncTimeCenterPopup();
                chosen_time_interval = [0, windowSize];
            end
            updateSliderMaxValue();
        end
        
        updatePlot('visual');
    end

    function eventEdited(~, ~)
        eventIndex = str2double(get(eventDeleteEdit, 'String'));
        if isnan(eventIndex) || eventIndex <= 0 || eventIndex > size(events, 1)
            showErrorDialog('Invalid event index.');
            return;
        else
            event_inx = eventIndex;
        end
        selectedCenter = 'events';
        
        if events_exist
            chosen_time_interval(1) = events(event_inx);
            chosen_time_interval(2) = events(event_inx)+windowSize;
        end
        
        finishNavigationAndSync('navigation');
    end

    function applyEventsLoadedState()
        selectedCenter = 'events';
        syncTimeCenterPopup();
        chosen_time_interval(1) = events(event_inx);
        chosen_time_interval(2) = events(event_inx) + time_forward;
        updateSliderMaxValue();
        set(eventNavSlider, 'Value', event_inx);
        if ~isRestoringStartupState
            updatePlot('visual');
        end
    end


    function eventNavSliderCallback(src, ~)
        selectEventByIndex(round(get(src, 'Value')));
    end

    function stimNavSliderCallback(src, ~)
        selectStimulusByIndex(round(get(src, 'Value')));
    end

    function stimNavEditCallback(~, ~)
        selectStimulusByIndex(round(str2double(get(stimNavEdit, 'String'))));
    end

    function stimulusTableSelectionChanged(~, event)
        if isempty(event.Indices) || isempty(stims)
            return;
        end
        selected_stim_rows = unique(event.Indices(:, 1))';
        selected_stim_rows = selected_stim_rows(selected_stim_rows > 0 & selected_stim_rows <= numel(stims));
        selectStimulusByIndex(selected_stim_rows(1));
    end

    function stimulusTableEdited(~, ~)
        tableLocal = get(stimulusTable, 'Data');
        n = size(tableLocal, 1);
        newTimes = zeros(n, 1);
        newChs = zeros(n, 1);
        for i = 1:n
            newTimes(i) = tableLocal{i, 2} / timeUnitFactor;
            newChs(i) = tableLocal{i, 3};
        end
        stims = newTimes;
        stim_channels = newChs;
        [stims, sortIdx] = sort(stims);
        stim_channels = stim_channels(sortIdx);
        stims_exist = ~isempty(stims);
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        updatePlot('visual');
    end

    function addStimulus(~, ~)
        zoom(f, 'off');
        pan(f, 'off');
        datacursormode(f, 'off');
        brush(f, 'off');
        add_stim_pending = true;
        set(f, 'Pointer', 'crosshair');
    end

    function addStimulusAtTime(t_absolute)
        stims = [stims(:); t_absolute];
        alignStimChannels();
        stim_channels = [stim_channels(:); manualEventChannelIdx];
        [stims, sortIdx] = sort(stims);
        stim_channels = stim_channels(sortIdx);
        stims_exist = true;
        stim_inx = ClosestIndex(t_absolute, stims);
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        selectStimulusByIndex(stim_inx);
    end

    function deleteStimuli(~, ~)
        idxs = selected_stim_rows;
        idxs = idxs(~isnan(idxs) & idxs > 0 & idxs <= numel(stims));
        if isempty(idxs)
            showErrorDialog('Select a stimulus in the table to delete.');
            return;
        end
        keep = true(numel(stims), 1);
        keep(idxs) = false;
        stims = stims(keep);
        alignStimChannels();
        stim_channels = stim_channels(keep);
        stims_exist = ~isempty(stims);
        selected_stim_rows = [];
        stim_inx = min(max(stim_inx, 1), max(numel(stims), 1));
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        updatePlot('visual');
    end

    function clearStimuli(~, ~)
        choice = questdlg('Are you sure you want to clear the stimuli?', ...
                          'Clear Stimuli', 'Yes', 'No', 'No');
        if ~strcmp(choice, 'Yes')
            return;
        end
        stims = [];
        stim_channels = [];
        stims_exist = false;
        stim_inx = 1;
        selected_stim_rows = [];
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        updatePlot('visual');
    end

    function shiftEventsCallback(~, ~)
        rows = selected_event_rows;
        if isempty(rows)
            showErrorDialog('Select events in the table to shift.');
            return;
        end
        answer = inputdlg(['Shift by (' selectedUnit '):'], 'Shift events', 1, {'0'});
        if isempty(answer)
            return;
        end
        delta = str2double(answer{1}) / timeUnitFactor;
        events(rows) = max(events(rows) + delta, 0);
        [events, sortIdx] = sort(events(:));
        event_comments = event_comments(sortIdx);
        event_amplitudes = event_amplitudes(sortIdx);
        event_channels = event_channels(sortIdx, :);
        event_indices = event_indices(sortIdx);
        event_widths = event_widths(sortIdx);
        event_prominences = event_prominences(sortIdx);
        event_metadata = event_metadata(sortIdx);
        saveChannelSettings();
        syncEventTable();
        updatePlot('visual');
    end

    function shiftStimuliCallback(~, ~)
        rows = selected_stim_rows;
        if isempty(rows)
            showErrorDialog('Select stimuli in the table to shift.');
            return;
        end
        answer = inputdlg(['Shift by (' selectedUnit '):'], 'Shift stimuli', 1, {'0'});
        if isempty(answer)
            return;
        end
        delta = str2double(answer{1}) / timeUnitFactor;
        stims(rows) = stims(rows) + delta;
        stims(stims < 0) = 0;
        [stims, sortIdx] = sort(stims(:));
        alignStimChannels();
        stim_channels = stim_channels(sortIdx);
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        updatePlot('visual');
    end

    function loadStimuli(~, ~)
        initialDirLocal = pwd;
        if ~isempty(matFilePath)
            initialDirLocal = fileparts(matFilePath);
        end
        [file, path] = uigetfile({'*.ev;*.mean', 'Event files (*.ev, *.mean)'}, 'Load Stimuli', initialDirLocal);
        if isequal(file, 0)
            return;
        end
        loadedData = load(fullfile(path, file), '-mat');
        eventIndices = round([loadedData.manlDet.t]);
        eventIndices = eventIndices(eventIndices >= 1 & eventIndices <= numel(time));
        stims = time(eventIndices(:));
        stims = stims(:);
        stim_channels = zeros(numel(stims), 1);
        stims_exist = ~isempty(stims);
        stim_inx = 1;
        saveChannelSettings('stims');
        syncStimTable();
        updateSliderMaxValue();
        updatePlot('visual');
    end

    function saveStimuli(~, ~)
        stimIndices = zeros(numel(stims), 1);
        for k = 1:numel(stims)
            [~, stimIndices(k)] = min(abs(time(:) - stims(k)));
        end
        saveEventsToFile(stims, time, matFilePath, ...
            'event_indices', stimIndices, ...
            'event_comments', repmat({'Stimulus'}, numel(stims), 1), ...
            'event_metadata', createDefaultEventMetadata('stimulus_export', numel(stims)), ...
            'dialogTitle', 'Save Stimuli as Events', ...
            'defaultFileNameSuffix', '_stimuli', ...
            'matFileName', matFileName, ...
            'autodetection_settings', autodetection_settings, ...
            'add_event_settings', add_event_settings, ...
            'EV_version', EV_version);
    end

% Функция загрузки событий
function loadEvents(~, ~)
    debugState('loadEvents', '%s', outside_calling_filepath);
    if isempty(outside_calling_filepath)
        initialDir = pwd;
        if ~isempty(lastOpenedFiles)
            initialDir = fileparts(lastOpenedFiles{end});
        end

        [file, path] = uigetfile({'*.ev;*.mean;*.xlsx;*.xls', 'Events / Excel files (*.ev, *.mean, *.xlsx, *.xls)'}, 'Load Events', initialDir);
        if isequal(file, 0)
            debugState('loadEvents', 'File selection canceled.');
            return;
        end
        filepath = fullfile(path, file);
    else
        debugState('loadEvents', 'loading file from outside');
        filepath = outside_calling_filepath;
        [path, file, ext] = fileparts(outside_calling_filepath);
        file = [file, ext];
        outside_calling_filepath = [];
    end

    [~, ~, fileExt] = fileparts(filepath);
    if ismember(lower(fileExt), {'.xlsx', '.xls'})
        loadEventsFromExcel(filepath, file);
        return;
    end

    loadedData = load(filepath, '-mat');
    if isfield(loadedData, 'viewer_data')
        if isfield(loadedData.viewer_data, 'matFilePath') && ~isempty(loadedData.viewer_data.matFilePath)
            if exist(loadedData.viewer_data.matFilePath, 'file')
                if ~strcmp(loadedData.viewer_data.matFilePath, matFilePath) || isempty(time)
                    loadMatFile(loadedData.viewer_data.matFilePath);
                end
            end
        end
    end

    if strcmpi(fileExt, '.mua')
        loadMUAFromEvData(loadedData, file);
        return;
    end

    if ~isfield(loadedData, 'manlDet')
        debugState('loadEvents', 'No events found in the file.');
        return;
    end

    loadEventsFromFile(filepath, struct('skip_callbacks', true, 'skip_mode_change', true));
    finalizeLoadedEventFile(filepath, file, '', true, loadedData, numel(events));
end

    function finalizeLoadedEventFile(filepath, file, titleSuffix, applyLoadedState, loadedData, eventCount)
        event_title_string = [file titleSuffix];
        lastEventsFilePath = filepath;
        event_inx = getRestoredEventIndex(loadedData, eventCount);
        events_exist = true;
        saveChannelSettings('lastEventsFilePath', 'event_inx');
        UpdateEventTable();
        if applyLoadedState
            applyEventsLoadedState();
        end
    end

    function finalizeLoadedMUA(filepath, titleSuffix, hasEvents, debugMessage)
        event_title_string = titleSuffix;
        lastEventsFilePath = filepath;
        saveChannelSettings('lastEventsFilePath', 'event_inx');
        visualSettings.show_spikes = true;
        UpdateEventTable();
        updateMUAControlsVisibility();
        if hasEvents
            applyEventsLoadedState();
        end
        updatePlot('spikes_toggle');
        debugState('loadMUAFromEvData', debugMessage);
    end

    function loadMUAFromEvData(loadedData, file)
        if isfield(loadedData, 'spks_events') && ~isempty(loadedData.spks_events)
            if ~isfield(loadedData, 'event_times_sec') || numel(loadedData.event_times_sec) ~= numel(loadedData.spks_events)
                debugState('loadMUAFromEvData', 'spks_events requires event_times_sec of same length.');
                return;
            end
            spks_events = loadedData.spks_events(:);
            evtSec = loadedData.event_times_sec(:);
            nT = numel(spks_events);
            numCh = numel(spks_events{1});
            spks = repmat(struct('tStamp', [], 'ampl', []), numCh, 1);
            for ch = 1:numCh
                ta = [];
                aa = [];
                for k = 1:nT
                    ts = spks_events{k}(ch).tStamp;
                    if isempty(ts)
                        continue;
                    end
                    ta = [ta; double(ts(:)) + evtSec(k) * 1000];
                    aa = [aa; double(spks_events{k}(ch).ampl(:))];
                end
                spks(ch).tStamp = ta;
                spks(ch).ampl = aa;
            end
            setEventsState(evtSec(:), ...
                'source', 'mua_trials', ...
                'title', [file ' (MUA trials)'], ...
                'event_inx', getRestoredEventIndex(loadedData, numel(evtSec)), ...
                'sync', false);
            finalizeLoadedMUA(filepath, event_title_string, true, sprintf('Loaded MUA trials n=%d from %s', nT, file));
            return;
        end

        if isfield(loadedData, 'spks') && ~isempty(loadedData.spks)
            spks_events = {};
            spks = loadedData.spks;
            loadedCount = sum(cellfun(@numel, {spks.tStamp}));
            clearEventsState();
            event_title_string = [file ' (MUA)'];
            finalizeLoadedMUA(filepath, event_title_string, false, sprintf('Loaded %d MUA spikes from %s', loadedCount, file));
            return;
        end

        if ~isfield(loadedData, 'manlDet') || isempty(loadedData.manlDet)
            debugState('loadMUAFromEvData', 'No MUA data (spks/manlDet) found in the file.');
            return;
        end

        if isempty(Fs) || ~isfinite(Fs) || Fs <= 0
            debugState('loadMUAFromEvData', 'Fs is unavailable. Load .mat file first.');
            return;
        end

        event_indices_local = round([loadedData.manlDet.t])';
        event_indices_local = max(1, event_indices_local);

        if isfield(loadedData.manlDet, 'amplitude')
            mua_amplitudes = [loadedData.manlDet.amplitude]';
        else
            mua_amplitudes = NaN(size(event_indices_local));
        end

        if isfield(loadedData.manlDet, 'channels')
            raw_channels = [loadedData.manlDet.channels]';
        elseif isfield(loadedData.manlDet, 'ch')
            raw_channels = [loadedData.manlDet.ch]';
        else
            raw_channels = ones(size(event_indices_local));
        end

        mua_channels = round(raw_channels);
        mua_channels(~isfinite(mua_channels) | mua_channels < 1) = 1;

        tStampMs = ((double(event_indices_local) - 1) ./ Fs) * 1000;

        maxChannel = max(mua_channels);
        emptySpk = struct('tStamp', [], 'ampl', [], 'shape', []);
        newSpks = repmat(emptySpk, maxChannel, 1);

        [sortedChannels, sortOrder] = sort(mua_channels);
        sortedTime = tStampMs(sortOrder);
        sortedAmpl = mua_amplitudes(sortOrder);
        channelBoundaries = [1; find(diff(sortedChannels) > 0) + 1; numel(sortedChannels) + 1];

        for b = 1:(numel(channelBoundaries) - 1)
            startIdx = channelBoundaries(b);
            endIdx = channelBoundaries(b + 1) - 1;
            ch = sortedChannels(startIdx);
            newSpks(ch).tStamp = sortedTime(startIdx:endIdx);
            newSpks(ch).ampl = sortedAmpl(startIdx:endIdx);
        end

        spks = newSpks;
        spks_events = {};
        clearEventsState();
        event_title_string = [file ' (MUA)'];
        finalizeLoadedMUA(filepath, event_title_string, false, sprintf('Loaded %d MUA spikes from %s', numel(tStampMs), file));
    end

    function loadEventsFromExcel(filepath, file)
        T = readtable(filepath);
        colNames = T.Properties.VariableNames;

        [colIdx, ok] = listdlg('ListString', colNames, ...
            'SelectionMode', 'single', ...
            'PromptString', 'Выберите колонку с временами событий (в секундах):', ...
            'ListSize', [300, 200]);
        if ~ok
            return;
        end

        eventTimes = T{:, colIdx};
        eventTimes = eventTimes(~isnan(eventTimes));

        setEventsState(eventTimes(:), ...
            'source', 'excel', ...
            'title', file, ...
            'sync', false);
        finalizeLoadedEventFile(filepath, file, '', true, struct(), numel(events));
    end

    function saveEvents(~, ~)
        choice = questdlg('Select file format:', 'Save Events', ...
            'Excel (.xlsx)', '.ev file', 'Cancel', '.ev file');
        
        if isempty(choice) || strcmp(choice, 'Cancel')
            return;
        end
        
        saveExcel = strcmp(choice, 'Excel (.xlsx)');

        % Индексы событий обязательны для saveEventsToFile.
        % При ручном добавлении/редактировании событий event_indices может
        % остаться пустым/несинхронным, поэтому пересчитаем их перед сохранением.
        timeVec = time(:);
        eventsVec = events(:);
        event_indices_to_save = zeros(numel(eventsVec), 1);
        for k = 1:numel(eventsVec)
            [~, event_indices_to_save(k)] = min(abs(timeVec - eventsVec(k)));
        end
        
        saveEventsToFile(events, time, matFilePath, ...
            'event_indices', event_indices_to_save, ...
            'event_comments', event_comments, ...
            'event_amplitudes', event_amplitudes, ...
            'event_channels', event_channels, ...
            'event_widths', event_widths, ...
            'event_prominences', event_prominences, ...
            'event_metadata', event_metadata, ...
            'dialogTitle', 'Save Events', ...
            'defaultFileNameSuffix', '_events', ...
            'matFileName', matFileName, ...
            'event_inx', event_inx, ...
            'autodetection_settings', autodetection_settings, ...
            'add_event_settings', add_event_settings, ...
            'EV_version', EV_version, ...
            'saveExcel', saveExcel);
    end

    function saveMUA(~, ~)
        saveMUADialog(spks, hd, matFilePath, events, lfpVar, std_coef, Fs, time, ...
            matFileName, autodetection_settings, add_event_settings, EV_version, lastEventsFilePath, matFilePath);
    end

    set(eventTable, 'CellEditCallback', @updateEventTable);
    set(channelTable, 'CellEditCallback', @updateChannelSelection);
    registerViewerSessionCallbacks(f);
    
    if ~isempty(filePath)
        [~, ~, ext] = fileparts(filePath);
        switch lower(ext)
            case {'.ev', '.mua'}
                outside_calling_filepath = filePath;
                loadEvents();
            case {'.mat', '.abf'}
                loadMatFile(filePath);
                UpdateEventTable();
        end
    else
        if ~isempty(lastOpenedFiles) && isZavSessionLoaded(lastOpenedFiles{end})
            debugState('loadMatFile', 'Reusing shared ZAV session on startup');
            setupViewerUIAfterSessionReady();
        else
            resetViewerNoFileUI();
            autoOpenLastFile();
        end
    end
    
    function autoOpenLastFile(forceRestore)
        % Автоматически открывает последний открытый файл при запуске GUI
        if nargin < 1
            forceRestore = false;
        end
        
        % Проверяем настройку автоматического открытия
        if (~exist('auto_open_last_file', 'var') || isempty(auto_open_last_file)) && ~forceRestore
            return; % Если настройка не загружена - не открываем
        end
        
        if ~auto_open_last_file && ~forceRestore
            return;
        end
        
        try
            isRestoringStartupState = true;
            restorationWaitBar = waitbar(0.05, 'Checking recent files...', 'Name', 'Loading file');
            % Проверяем, есть ли список последних файлов
            if isempty(lastOpenedFiles)
                isRestoringStartupState = false;
                if ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
                    close(restorationWaitBar);
                end
                restorationWaitBar = [];
                return;
            end
            
            % Берем последний файл из списка
            lastFile = lastOpenedFiles{end};
            waitbar(0.18, restorationWaitBar, 'Validating last MAT file...');
            
            % Проверяем, существует ли файл
            if ~exist(lastFile, 'file')
                % Удаляем несуществующий файл из списка
                lastOpenedFiles(end) = [];
                isRestoringStartupState = false;
                if ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
                    close(restorationWaitBar);
                end
                restorationWaitBar = [];
                return;
            end
            
            if isZavSessionLoaded(lastFile)
                waitbar(0.5, restorationWaitBar, 'Reusing ZAV session...');
                setupViewerUIAfterSessionReady();
                isRestoringStartupState = false;
                waitbar(1, restorationWaitBar, 'Done');
                if ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
                    close(restorationWaitBar);
                end
                restorationWaitBar = [];
                return;
            end

            % Загружаем файл
            waitbar(0.22, restorationWaitBar, 'Loading MAT data...');
            loadMatFile(lastFile);
            loadedEventsOnStartup = false;
            waitbar(0.74, restorationWaitBar, 'Checking events file...');
            if isLastEventsFileMatchingCurrentMat(lastEventsFilePath, matFilePath)
                outside_calling_filepath = lastEventsFilePath;
                waitbar(0.86, restorationWaitBar, 'Loading events...');
                loadEvents();
                loadedEventsOnStartup = events_exist;
            end
            if ~isempty(channelUpdateDebounceTimer) && isvalid(channelUpdateDebounceTimer)
                stop(channelUpdateDebounceTimer);
            end
            if ~isempty(sliderUpdateDebounceTimer) && isvalid(sliderUpdateDebounceTimer)
                stop(sliderUpdateDebounceTimer);
            end
            isRestoringStartupState = false;
            if loadedEventsOnStartup
                updatePlot('navigation');
            end
            waitbar(1, restorationWaitBar, 'Done');
            if ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
                close(restorationWaitBar);
            end
            restorationWaitBar = [];
        catch ME
            % Игнорируем ошибки при автоматической загрузке
            isRestoringStartupState = false;
            if ~isempty(restorationWaitBar) && isvalid(restorationWaitBar)
                close(restorationWaitBar);
            end
            restorationWaitBar = [];
        end
    end

    function isMatch = isLastEventsFileMatchingCurrentMat(eventsFilePath, currentMatPath)
        isMatch = false;
        if isempty(eventsFilePath) || isempty(currentMatPath)
            return;
        end
        if ~exist(eventsFilePath, 'file')
            return;
        end

        try
            eventsData = load(eventsFilePath, '-mat');
        catch
            return;
        end

        if ~isfield(eventsData, 'viewer_data')
            return;
        end
        if ~isstruct(eventsData.viewer_data)
            return;
        end
        if ~isfield(eventsData.viewer_data, 'matFilePath')
            return;
        end
        if isempty(eventsData.viewer_data.matFilePath)
            return;
        end

        [~, currentMatName, ~] = fileparts(currentMatPath);
        [~, linkedMatName, ~] = fileparts(eventsData.viewer_data.matFilePath);
        isMatch = strcmp(linkedMatName, currentMatName);
    end

end

