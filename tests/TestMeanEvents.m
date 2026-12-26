classdef TestMeanEvents < EasyViewerTestCase
    methods (Test)
        function averagesFixtureEventWindows(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            evPath = EasyViewerTestHelper.copyEvents(matPath, info.event_file);
            EasyViewerTestHelper.loadSession(matPath);
            loadEventsFromFile(evPath, struct('skip_callbacks', true, 'skip_mode_change', true));

            global Fs
            meanWindow = info.processing.mean_events.window_s;
            [result, ~] = calculateMeanEvents('events', struct( ...
                'meanWindow', meanWindow, ...
                'removeBaseline', true));

            testCase.verifyEqual(result.nProcessedEvents, info.processing.mean_events.expected_event_count);
            testCase.verifyEqual(size(result.meanData, 1), round(meanWindow * Fs));
            testCase.verifyEqual(size(result.meanData, 2), info.dims.channels);
            testCase.verifyEqual(numel(result.timeAxis), size(result.meanData, 1));
            testCase.verifyTrue(all(isfinite(result.meanData(:))));
        end
    end
end
