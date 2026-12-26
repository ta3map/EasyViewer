classdef TestSweepFlatten < EasyViewerTestCase
    methods (Test)
        function flattensSweepAndShiftsStimuli(testCase)
            matName = 'synth_lfp_sweep_v73.mat';
            info = EasyViewerTestHelper.fixtureInfo(matName);
            matPath = EasyViewerTestHelper.copyMat(testCase, matName);
            EasyViewerTestHelper.loadSession(matPath);

            global stims sweep_info lfpVar
            lfp = EasyViewerTestHelper.sessionLfp();
            testCase.verifyEqual(size(lfp, 1), info.processing.sweep_flatten.flattened_rows);
            testCase.verifyEqual(size(lfp, 2), info.dims.channels);
            testCase.verifyEqual(sweep_info.samples_per_sweep, info.dims.samples_per_sweep);
            testCase.verifyEqual(stims(:), info.stimuli(:), 'AbsTol', 1e-12);
            testCase.verifyEqual(diff(stims(:))', repmat(info.processing.sweep_flatten.stimulus_shift_s, 1, numel(stims) - 1), 'AbsTol', 1e-12);
            testCase.verifyEqual(numel(lfpVar), info.dims.channels);

            probes = info.probes;
            for i = 1:numel(probes)
                probe = probes(i);
                value = lfp(probe.flattened_row + 1, probe.channel + 1);
                testCase.verifyEqual(double(value), probe.value, 'AbsTol', 1e-4);
            end
        end
    end
end
