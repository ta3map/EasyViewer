function buildUpdateInstaller()
    p = getDeployPaths();
    appExe = fullfile(p.applicationDir, 'EasyView.exe');
    if ~isfile(appExe)
        error('Run deploy/buildApplication first: %s not found', appExe);
    end

    if exist(p.updateDir, 'dir')
        archiveOldFiles(p.updateDir, 'EasyView_*_update.exe');
        entries = dir(p.updateDir);
        for i = 1:numel(entries)
            name = entries(i).name;
            if strcmp(name, '.') || strcmp(name, '..') || strcmp(name, 'old versions')
                continue;
            end
            path = fullfile(p.updateDir, name);
            if entries(i).isdir
                rmdir(path, 's');
            else
                delete(path);
            end
        end
    else
        mkdir(p.updateDir);
    end

    payloadZip = fullfile(p.updateDir, 'payload.zip');
    zip(payloadZip, {'EasyView.exe', 'splash.png', 'assets', 'configs', 'docs'}, p.applicationDir);

    versionFile = fullfile(p.updateDir, 'update_version.txt');
    fid = fopen(versionFile, 'w');
    fprintf(fid, '%s', p.version);
    fclose(fid);

    installerExe = fullfile(p.updateDir, ['EasyView_' p.version '_update.exe']);
    csc = fullfile(getenv('WINDIR'), 'Microsoft.NET', 'Framework64', 'v4.0.30319', 'csc.exe');

    cmd = sprintf('"%s" /nologo /target:winexe /utf8output /win32icon:"%s" /reference:System.Windows.Forms.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /resource:"%s",payload.zip /resource:"%s",UpdateVersion /out:"%s" "%s"', ...
        csc, p.iconIco, payloadZip, versionFile, installerExe, p.updateStub);
    status = system(cmd);
    delete(payloadZip);
    delete(versionFile);
    if status ~= 0
        error('Failed to build update installer');
    end

    installerName = ['EasyView_' p.version '_update.exe'];
    for i = 1:numel(p.updatePublishDirs)
        destDir = p.updatePublishDirs{i};
        if ~exist(destDir, 'dir')
            mkdir(destDir);
        end
        archiveOldFiles(destDir, 'EasyView_*_update.exe');
        copyfile(installerExe, fullfile(destDir, installerName), 'f');
    end
end

function archiveOldFiles(rootDir, pattern)
    oldDir = fullfile(rootDir, 'old versions');
    files = dir(fullfile(rootDir, pattern));
    for i = 1:numel(files)
        if files(i).isdir
            continue;
        end
        if ~exist(oldDir, 'dir')
            mkdir(oldDir);
        end
        movefile(fullfile(rootDir, files(i).name), fullfile(oldDir, files(i).name), 'f');
    end
end
