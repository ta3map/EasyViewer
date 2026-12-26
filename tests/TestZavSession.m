classdef TestZavSession < EasyViewerTestCase
    methods (Test)
        function opensV7EventsFile(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.loadSession(matPath);

            global Fs N time stims channelNames numChannels
            testCase.verifyEqual(Fs, info.fs);
            testCase.verifyEqual(numChannels, info.dims.channels);
            testCase.verifyEqual(N, info.dims.samples);
            testCase.verifyEqual(numel(time), info.dims.samples);
            testCase.verifyEqual(time(end), (info.dims.samples - 1) / info.fs, 'AbsTol', 1e-12);
            testCase.verifyEqual(numel(channelNames), info.dims.channels);
            testCase.verifyEqual(stims(:), info.stimuli(:), 'AbsTol', 1e-12);
        end

        function opensV73SweepFile(testCase)
            matName = 'synth_lfp_sweep_v73.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.loadSession(matPath);

            global Fs N time numChannels sweep_info
            testCase.verifyEqual(Fs, info.fs);
            testCase.verifyEqual(numChannels, info.dims.channels);
            testCase.verifyEqual(N, info.flattened_samples);
            testCase.verifyEqual(numel(time), info.flattened_samples);
            testCase.verifyTrue(sweep_info.is_sweep_data);
            testCase.verifyEqual(sweep_info.sweep_count, info.dims.sweeps);
        end

        function loadsMuaSpikes(testCase)
            matName = 'synth_lfp_mua_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.loadSession(matPath);

            global spks stims Fs numChannels
            testCase.verifyEqual(Fs, info.fs);
            testCase.verifyEqual(numChannels, info.dims.channels);
            testCase.verifyEqual(stims(:), info.stimuli(:), 'AbsTol', 1e-12);
            testCase.verifyEqual(numel(spks), info.dims.channels);
            counts = arrayfun(@(s) numel(s.tStamp), spks);
            testCase.verifyEqual(sum(counts), info.spikes.total_spikes);
            testCase.verifyEqual(counts(1), info.spikes.channels(1).count);
        end
    end
end
