classdef TestStnSettings < EasyViewerTestCase
    methods (Test)
        function loadsLogicalFlagsFromCsdSidecar(testCase)
            matPath = EasyViewerTestHelper.copyMat(testCase, 'synth_lfp_csd_v7.mat');
            EasyViewerTestHelper.copySidecar(matPath, 'synth_lfp_csd_channelSettings.stn');
            EasyViewerTestHelper.loadSession(matPath);

            global channelEnabled csd_avaliable filter_avaliable mean_group_ch baseline_subtract_available
            testCase.verifyTrue(islogical(channelEnabled));
            testCase.verifyTrue(islogical(csd_avaliable));
            testCase.verifyTrue(islogical(filter_avaliable));
            testCase.verifyTrue(islogical(mean_group_ch));
            testCase.verifyTrue(islogical(baseline_subtract_available));
            testCase.verifyTrue(all(channelEnabled));
            testCase.verifyEqual(filter_avaliable(1:4), [true false false false]);
        end

        function roundTripsChannelGroupAndUnknownField(testCase)
            matPath = EasyViewerTestHelper.copyMat(testCase, 'synth_lfp_csd_v7.mat');
            sidecarPath = EasyViewerTestHelper.copySidecar(matPath, 'synth_lfp_csd_channelSettings.stn');
            EasyViewerTestHelper.loadSession(matPath);

            global channelGroup numChannels
            channelGroup = [repmat({'deep'}, 1, 16), repmat({'superficial'}, 1, 16)];
            saveChannelSettings();

            saved = load(sidecarPath, '-mat');
            testCase.verifyTrue(isfield(saved, 'unknown_extension'));
            testCase.verifyEqual(saved.unknown_extension.revision, 7);
            testCase.verifyEqual(saved.channelGroup, channelGroup);

            clearZavSession();
            EasyViewerTestHelper.loadSession(matPath);
            testCase.verifyEqual(channelGroup, [repmat({'deep'}, 1, 16), repmat({'superficial'}, 1, 16)]);
            testCase.verifyEqual(numChannels, 32);
        end

        function loadsStimChannelsFromMuaSidecar(testCase)
            matName = 'synth_lfp_mua_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.copySidecar(matPath, 'synth_lfp_mua_channelSettings.stn');
            EasyViewerTestHelper.loadSession(matPath);

            global stims stim_channels mean_group_ch
            testCase.verifyEqual(stims(:), info.stimuli(:), 'AbsTol', 1e-12);
            testCase.verifyEqual(stim_channels(:), [4; 4; 4; 4; 4]);
            testCase.verifyEqual(mean_group_ch(1:3), [true true true]);
            testCase.verifyFalse(any(mean_group_ch(4:end)));
        end
    end
end
