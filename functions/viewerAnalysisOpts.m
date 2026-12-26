function opts = viewerAnalysisOpts(center, source)
    global slope_measurement_settings time_forward time_back
    global analysis_smooth_enabled analysis_smooth_span analysis_smooth_method
    global art_rem_settings visualSettings Fs

    ensureSlopeMeasurementSettings();
    if isempty(analysis_smooth_enabled)
        analysis_smooth_enabled = false;
    end
    if isempty(analysis_smooth_span)
        analysis_smooth_span = 5;
    end
    if isempty(analysis_smooth_method)
        analysis_smooth_method = 'moving';
    end

    opts = struct();
    opts.centers = center;
    opts.windowSize = time_forward;
    opts.baseline_rel = struct( ...
        'start', slope_measurement_settings.baseline_rel_start, ...
        'end', slope_measurement_settings.baseline_rel_end);
    opts.peak_rel = struct( ...
        'start', slope_measurement_settings.peak_rel_start, ...
        'end', slope_measurement_settings.peak_rel_end);
    opts.selectedCenter = source;
    opts.channel = slope_measurement_settings.channel;
    opts.slope_percent = slope_measurement_settings.slope_percent;
    opts.peak_polarity = slope_measurement_settings.peak_polarity;
    opts.onset_method = 'calculated_by_slope';
    opts.onset_threshold = slope_measurement_settings.onset_threshold;
    opts.show_baseline = slope_measurement_settings.show_baseline;
    opts.show_onset = slope_measurement_settings.show_onset;
    opts.show_slope = slope_measurement_settings.show_slope;
    opts.show_peak = slope_measurement_settings.show_peak;
    opts.time_back = time_back;
    opts.time_forward = time_forward;
    opts.analysis_smooth_enabled = analysis_smooth_enabled;
    opts.analysis_smooth_span = analysis_smooth_span;
    opts.analysis_smooth_method = analysis_smooth_method;
    opts.analysis_show_raw_signal = true;
    opts.remove_artifact = isfield(visualSettings, 'stim_show') && visualSettings.stim_show;
    opts.artifact_window_ms = art_rem_settings.artifact_window_ms;
    opts.artifact_interp_method = art_rem_settings.interp_method;
    opts.Fs = Fs;
end
