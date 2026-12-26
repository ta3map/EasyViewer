function buildApplication()
    p = getDeployPaths();

    addpath(genpath(fullfile(p.projectRoot, 'functions')));

    if exist(p.applicationDir, 'dir')
        rmdir(p.applicationDir, 's');
    end
    mkdir(p.applicationDir);

    mcc('-o', 'EasyView', ...
        '-W', ['main:EasyView,version=' p.version], ...
        '-T', 'link:exe', ...
        '-d', p.applicationDir, ...
        '-R', '-logfile,easVieLog.txt', ...
        '-r', p.iconIco, ...
        fullfile(p.projectRoot, 'SignalViewer.m'));

    copyfile(fullfile(p.projectRoot, 'assets'), fullfile(p.applicationDir, 'assets'));
    copyfile(fullfile(p.projectRoot, 'configs'), fullfile(p.applicationDir, 'configs'));

    splashSrc = fullfile(p.resources, 'app_splash.png');
    if ~isfile(splashSrc)
        splashSrc = fullfile(p.resources, 'splash.png');
    end
    copyfile(splashSrc, fullfile(p.applicationDir, 'splash.png'));
end
