function text = viewerMeasurementsAverageText()
    global slope_measurement_results timeUnitFactor

    text = 'Average: —';
    if isempty(slope_measurement_results)
        return;
    end

    factor = timeUnitFactor;
    slopeValue = mean([slope_measurement_results.slope_value], 'omitnan');
    peakTime = mean([slope_measurement_results.peak_time], 'omitnan') * factor;
    peakValue = mean([slope_measurement_results.peak_value], 'omitnan');
    onsetTime = mean([slope_measurement_results.onset_time], 'omitnan') * factor;
    baselineValue = mean([slope_measurement_results.baseline_value], 'omitnan');
    text = sprintf('Average: Slope %.4g | Peak %.4g | Peak time %.4g | Onset %.4g | Baseline %.4g', ...
        slopeValue, peakValue, peakTime, onsetTime, baselineValue);
end
