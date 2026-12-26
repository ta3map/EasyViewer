function p = getDeployPaths()
    p.deployRoot = fileparts(mfilename('fullpath'));
    p.projectRoot = fileparts(p.deployRoot);
    p.resources = fullfile(p.deployRoot, 'resources');
    p.applicationDir = fullfile(p.deployRoot, 'out', 'application');
    p.updateDir = fullfile(p.deployRoot, 'out', 'update');
    p.updatePublishDirs = {
        'C:\Users\AzaRGajnutdinov\Dropbox\Easy Viewer'
        '\\10.167.11.29\data1\Gainutdinov\Easy Viewer'
        '\\10.167.11.29\data2\Easy Viewer'
    };
    p.fullDir = fullfile(p.deployRoot, 'out', 'full');
    p.updateStub = fullfile(p.deployRoot, 'updateStub', 'UpdateInstaller.cs');
    p.iconIco = fullfile(p.resources, 'icon.ico');
    appText = fileread(fullfile(p.projectRoot, 'initEasyViewer.m'));
    versionTok = regexp(appText, "EV_version = '([^']+)'", 'tokens', 'once');
    p.version = versionTok{1};
end
