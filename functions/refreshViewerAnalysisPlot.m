function result = refreshViewerAnalysisPlot()
    global analysisAx lfp_file time time_back time_forward timeUnitFactor
    global slope_measurement_settings colorsIn channelNames
    global analysis_smooth_enabled analysis_smooth_span analysis_smooth_method
    global stims art_rem_settings visualSettings Fs mean_group_ch
    global measurementsCurrentLabel

    result = [];
    if isempty(analysisAx) || ~all(isgraphics(analysisAx))
        return;
    end

    [center, source, ~] = viewerAnalysisCenter();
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
    channel = min(max(slope_measurement_settings.channel, 1), numel(channelNames));
    interval = [center - time_back, center + time_forward];
    params = struct( ...
        'smoothing_enabled', analysis_smooth_enabled, ...
        'smoothing_span', analysis_smooth_span, ...
        'smoothing_method', analysis_smooth_method, ...
        'remove_artifact', isfield(visualSettings, 'stim_show') && visualSettings.stim_show, ...
        'artifact_window_ms', art_rem_settings.artifact_window_ms, ...
        'artifact_interp_method', art_rem_settings.interp_method, ...
        'stims', stims, ...
        'Fs', Fs, ...
        'mean_group_ch', mean_group_ch);
    [channel_data, time_vector] = getSignalDataForInterval(lfp_file, time, channel, interval, params);
    tRel = (time_vector - center) * timeUnitFactor;

    cla(analysisAx);
    if isempty(channel_data)
        title(analysisAx, 'No signal');
        return;
    end
    hold(analysisAx, 'on');
    yMin = min(channel_data);
    yMax = max(channel_data);
    if ~(isfinite(yMin) && isfinite(yMax)) || yMin == yMax
        yMin = -1;
        yMax = 1;
    end
    pad = 0.08 * (yMax - yMin);
    yLim = [yMin - pad, yMax + pad];

    if slope_measurement_settings.show_baseline
        x1 = slope_measurement_settings.baseline_rel_start * timeUnitFactor;
        x2 = slope_measurement_settings.baseline_rel_end * timeUnitFactor;
        patch(analysisAx, [x1 x2 x2 x1], [yLim(1) yLim(1) yLim(2) yLim(2)], [0.85 0.92 1], ...
            'EdgeColor', 'none', 'FaceAlpha', 0.45);
    end
    if slope_measurement_settings.show_peak
        x1 = slope_measurement_settings.peak_rel_start * timeUnitFactor;
        x2 = slope_measurement_settings.peak_rel_end * timeUnitFactor;
        patch(analysisAx, [x1 x2 x2 x1], [yLim(1) yLim(1) yLim(2) yLim(2)], [1 0.92 0.85], ...
            'EdgeColor', 'none', 'FaceAlpha', 0.45);
    end

    lineColor = [0 0 0];
    if ~isempty(colorsIn) && channel <= numel(colorsIn)
        lineColor = hex2rgb(colorsIn{channel});
    end
    plot(analysisAx, tRel, channel_data, 'Color', lineColor, 'LineWidth', 1.2);

    result = measureViewerAnalysisCenter();
    if slope_measurement_settings.show_baseline && isfinite(result.baseline_value)
        plot(analysisAx, [tRel(1) tRel(end)], [result.baseline_value result.baseline_value], 'b--');
    end
    if slope_measurement_settings.show_peak && isfinite(result.peak_time)
        plot(analysisAx, result.peak_time * timeUnitFactor, result.peak_value, 'ro', 'MarkerFaceColor', 'r');
    end
    if slope_measurement_settings.show_onset && isfinite(result.onset_time)
        plot(analysisAx, result.onset_time * timeUnitFactor, result.onset_value, 'gs', 'MarkerFaceColor', 'g');
    end
    if slope_measurement_settings.show_slope && isfield(result.metadata, 'visualization') ...
            && isfield(result.metadata.visualization, 'slope_line')
        slopeLine = result.metadata.visualization.slope_line.coordinates;
        plot(analysisAx, [slopeLine.x1, slopeLine.x2] * timeUnitFactor, ...
            [slopeLine.y1, slopeLine.y2], 'm-', 'LineWidth', 1.5);
    end

    xlim(analysisAx, [-time_back, time_forward] * timeUnitFactor);
    ylim(analysisAx, yLim);
    xlabel(analysisAx, 'Time');
    ylabel(analysisAx, channelNames{channel}, 'Interpreter', 'none');
    [~, ~, index] = viewerAnalysisCenter();
    title(analysisAx, sprintf('%s %d', source, index), 'Interpreter', 'none');
    hold(analysisAx, 'off');
    grid(analysisAx, 'on');
    if ~isempty(measurementsCurrentLabel) && isgraphics(measurementsCurrentLabel)
        set(measurementsCurrentLabel, 'String', sprintf('Current: %s %d | Slope %.4g | Peak %.4g | Peak time %.4g | Onset %.4g | Baseline %.4g', ...
            source, index, result.slope_value, result.peak_value, ...
            result.peak_time * timeUnitFactor, result.onset_time * timeUnitFactor, result.baseline_value));
    end
end
