classdef TestAnalysisMeasurement < EasyViewerTestCase
    methods (Test)
        function measuresSlopeOnFixtureEvents(testCase)
            matName = 'synth_lfp_events_v7.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            evPath = EasyViewerTestHelper.copyEvents(matPath, info.event_file);
            EasyViewerTestHelper.loadSession(matPath);
            loadEventsFromFile(evPath, struct('skip_callbacks', true, 'skip_mode_change', true));

            global events time art_rem_settings event_channels
            inRange = events >= time(1) & events <= time(end);
            centers = events(inRange);
            channels = event_channels(inRange);
            opts = struct();
            opts.windowSize = 0.6;
            opts.baseline_rel = struct('start', -0.20, 'end', -0.12);
            opts.peak_rel = struct('start', -0.10, 'end', 0.12);
            opts.selectedCenter = 'events';
            opts.slope_percent = 20;
            opts.peak_polarity = 'negative';
            opts.onset_method = 'calculated_by_slope';
            opts.onset_threshold = 3;
            opts.show_baseline = true;
            opts.show_onset = true;
            opts.show_slope = true;
            opts.show_peak = true;
            opts.time_back = 0.6;
            opts.time_forward = 0.6;
            opts.analysis_smooth_enabled = false;
            opts.analysis_smooth_span = 5;
            opts.analysis_smooth_method = 'moving';
            opts.analysis_show_raw_signal = true;
            opts.remove_artifact = false;
            opts.artifact_window_ms = art_rem_settings.artifact_window_ms;
            opts.artifact_interp_method = art_rem_settings.interp_method;

            slopeValues = zeros(numel(centers), 1);
            peakValues = zeros(numel(centers), 1);
            baselineValues = zeros(numel(centers), 1);
            for i = 1:numel(centers)
                opts.centers = centers(i);
                opts.channel = channels(i);
                result = autoMeasureSlopeRanges(opts);
                slopeValues(i) = result.slope_value;
                peakValues(i) = result.peak_value;
                baselineValues(i) = result.baseline_value;
            end
            testCase.verifyEqual(numel(slopeValues), numel(centers));
            testCase.verifyTrue(all(isfinite(slopeValues)));
            testCase.verifyTrue(all(isfinite(peakValues)));
            testCase.verifyTrue(all(isfinite(baselineValues)));
        end
    end
end
