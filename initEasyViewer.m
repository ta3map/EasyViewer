function initEasyViewer()
    global EV_path EV_version EV_date EV_author EV_email EV_description

    EV_version = '1.17.08';
    EV_date = '14.12.2026';
    EV_author = 'Azat Gainutdinov';
    EV_email = 'ta3map@gmail.com';
    EV_description = 'Visualization and analysis of electrophysiological data';

    EV_path = getAppRoot();
    addpath(EV_path);
    addpath(genpath(fullfile(EV_path, 'functions')));

    loadGlobalSettings();
    initDbPath();
end
