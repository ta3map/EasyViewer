classdef TestEventFile < EasyViewerTestCase
    methods (Test)
        function loadsFixtureEvents(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            evPath = EasyViewerTestHelper.copyEvents(matPath, info.event_file);
            EasyViewerTestHelper.loadSession(matPath);
            loadEventsFromFile(evPath, struct('skip_callbacks', true, 'skip_mode_change', true));

            global events event_indices event_channels time
            expectedTimes = [info.events.time_s]';
            expectedChannels = [info.events.channel]' + 1;
            testCase.verifyEqual(numel(events), numel(info.events));
            testCase.verifyEqual(events(:), expectedTimes, 'AbsTol', 1e-12);
            testCase.verifyEqual(event_indices(:), [info.events.sample_index_1based]');
            testCase.verifyEqual(event_channels(:), expectedChannels);
            testCase.verifyTrue(all(events >= time(1) & events <= time(end)));
        end

        function savesAndReloadsEventsKeepingViewerData(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            evPath = EasyViewerTestHelper.copyEvents(matPath, info.event_file);
            EasyViewerTestHelper.loadSession(matPath);
            loadEventsFromFile(evPath, struct('skip_callbacks', true, 'skip_mode_change', true));

            global events event_indices event_comments event_amplitudes event_channels
            global event_widths event_prominences event_metadata time
            saveEventsToFile(events, time, matPath, ...
                'filepath', evPath, ...
                'event_indices', event_indices, ...
                'event_comments', event_comments, ...
                'event_amplitudes', event_amplitudes, ...
                'event_channels', event_channels, ...
                'event_widths', event_widths, ...
                'event_prominences', event_prominences, ...
                'event_metadata', event_metadata);

            saved = load(evPath, '-mat');
            testCase.verifyTrue(isfield(saved.viewer_data, 'custom_notes'));
            testCase.verifyEqual(saved.viewer_data.custom_notes.revision, 3);

            loadEventsFromFile(evPath, struct('skip_callbacks', true, 'skip_mode_change', true));
            global events
            testCase.verifyEqual(numel(events), numel(info.events));
            testCase.verifyEqual(events(:), [info.events.time_s]', 'AbsTol', 1e-12);
        end
    end
end
