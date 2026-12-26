classdef EasyViewerTestHelper
    methods (Static)
        function addProjectPath()
            testsDir = fileparts(mfilename('fullpath'));
            root = fileparts(testsDir);
            addpath(root);
            addpath(genpath(fullfile(root, 'functions')));
            addpath(testsDir);
        end

        function fixtureDir = fixtureDir()
            fixtureDir = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'synthetic');
        end

        function manifest = readManifest()
            manifest = jsondecode(fileread(fullfile(EasyViewerTestHelper.fixtureDir(), 'manifest.json')));
        end

        function info = fixtureInfo(matName)
            manifest = EasyViewerTestHelper.readManifest();
            info = manifest.fixtures.(matlab.lang.makeValidName(matName));
        end

        function matPath = copyMat(testCase, matName)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            matPath = fullfile(folder.Folder, matName);
            copyfile(fullfile(EasyViewerTestHelper.fixtureDir(), matName), matPath);
        end

        function sidecarPath = copySidecar(matPath, sidecarName)
            [folder, base, ~] = fileparts(matPath);
            sidecarPath = fullfile(folder, [base '_channelSettings.stn']);
            copyfile(fullfile(EasyViewerTestHelper.fixtureDir(), sidecarName), sidecarPath);
        end

        function evPath = copyEvents(matPath, evName)
            folder = fileparts(matPath);
            evPath = fullfile(folder, evName);
            copyfile(fullfile(EasyViewerTestHelper.fixtureDir(), evName), evPath);
        end

        function loadSession(matPath)
            EasyViewerTestHelper.addProjectPath();
            loadGlobalSettings();
            hWaitBar = waitbar(0, 'Loading fixture');
            set(hWaitBar, 'Visible', 'off');
            loadZavSession(matPath, 'waitbar_handle', hWaitBar, 'force_reload', true);
            global m_coef scalingCoefficients ch_inxs wb EV_version
            m_coef = scalingCoefficients(ch_inxs);
            wb = [];
            EV_version = '1.17.07';
        end

        function data = sessionLfp()
            global lfp_file
            data = lfp_file.lfp;
        end

        function closeWaitbars()
            delete(findall(0, 'Type', 'figure'));
        end
    end
end
