classdef TestSignalProcessing < EasyViewerTestCase
    methods (Test)
        function preparesShortViewerWindow(testCase)
            matPath = EasyViewerTestHelper.copyMat(testCase, 'synth_lfp_events_v7.mat');
            EasyViewerTestHelper.loadSession(matPath);

            global ch_inxs chosen_time_interval time_back
            chosen_time_interval = [1.0, 1.4];
            time_back = 0.2;
            pd = prepareViewerPlotData(struct('ch_inxs', ch_inxs));

            testCase.verifyGreaterThan(size(pd.data_res, 1), 1);
            testCase.verifyEqual(size(pd.data_res, 2), numel(ch_inxs));
            testCase.verifyEqual(numel(pd.time_res), size(pd.data_res, 1));
            testCase.verifyTrue(all(isfinite(pd.data_res(:))));
        end

        function computesCsdOnThirtyTwoChannels(testCase)
            matName = 'synth_lfp_csd_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.copySidecar(matPath, 'synth_lfp_csd_channelSettings.stn');
            EasyViewerTestHelper.loadSession(matPath);

            global time Fs shiftCoeff csd_avaliable csd_smooth_coef csd_split_by_channel_gaps ch_inxs
            lfp = EasyViewerTestHelper.sessionLfp();
            mask = time >= 2.5 & time < 3.5;
            params = struct();
            params.time_in_csd = time(mask);
            params.data_in_csd = double(lfp(mask, :));
            params.Fs = Fs;
            params.offsets = -(0:info.dims.channels - 1) * shiftCoeff;
            params.csd_smooth_coef = csd_smooth_coef;
            params.csd_active = csd_avaliable(ch_inxs);
            params.ch_inxs_original = ch_inxs;
            params.csd_split_by_channel_gaps = csd_split_by_channel_gaps;
            [csdImage, csdTime, csdCh] = csdCalc(params);

            testCase.verifyGreaterThan(size(csdImage, 1), 1);
            testCase.verifyGreaterThan(size(csdImage, 2), 1);
            testCase.verifyGreaterThan(numel(csdTime), 1);
            testCase.verifyEqual(numel(csdCh), size(csdImage, 1));
            testCase.verifyTrue(all(isfinite(csdImage(:))));
        end
    end
end
