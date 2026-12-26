classdef TestEventDetector < EasyViewerTestCase
    methods (Test)
        function detectsFixtureEvents(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.loadSession(matPath);

            global time filterSettings filter_avaliable
            suggested = info.detection.suggested;
            filterSettings.filterType = 'bandpass';
            filterSettings.freqLow = suggested.filter_hz(1);
            filterSettings.freqHigh = suggested.filter_hz(2);
            filterSettings.order = 4;
            filterSettings.filterEnabled = true;
            filter_avaliable = false(size(filter_avaliable));
            filter_avaliable(suggested.main_channel_index + 1) = true;
            params = struct( ...
                'DetectionType', 'one channel negative', ...
                'MinPeakProminence', suggested.min_peak_prominence_uv, ...
                'ChPos', suggested.main_channel_index + 1, ...
                'ChNeg', suggested.main_channel_index + 1, ...
                'MinPeakDistance', suggested.min_peak_distance_s, ...
                'SourceType', 'LFP', ...
                'detect', true, ...
                'max_peak_width', suggested.max_peak_width_s, ...
                'SearchAroundStimuli', false, ...
                'SearchWindow', 0.5, ...
                'SearchAroundDirection', 2, ...
                'UseTimeRange', false, ...
                'StartTime', time(1), ...
                'EndTime', time(end));

            [ev, ~, ~, amplitudes, widths, channels, metadata, prominences, indices, wasCanceled] = ...
                autoEventDetection(params);

            testCase.verifyFalse(wasCanceled);
            testCase.verifyEqual(numel(ev), numel(amplitudes));
            testCase.verifyEqual(numel(ev), numel(widths));
            testCase.verifyEqual(numel(ev), numel(prominences));
            testCase.verifyEqual(numel(ev), numel(indices));
            testCase.verifyEqual(numel(ev), numel(metadata));
            testCase.verifyEqual(size(channels, 1), numel(ev));
            testCase.verifyTrue(all(ev >= time(1) & ev <= time(end)));
            testCase.verifyTrue(all(isfinite(amplitudes)));
            testCase.verifyTrue(all(indices >= 1 & indices <= numel(time)));

            mainChannel = suggested.main_channel_index;
            expectedTimes = [info.events([info.events.channel] == mainChannel).time_s];
            detected = ev(:);
            tol = info.processing.detection.time_tolerance_s;
            hits = arrayfun(@(t) any(abs(detected - t) <= tol), expectedTimes);
            testCase.verifyTrue(all(hits));
            testCase.verifyGreaterThan(numel(detected), 0);
        end
    end
end
