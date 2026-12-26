function data = viewerMeasurementsTableData()
    global slope_measurement_results timeUnitFactor

    n = numel(slope_measurement_results);
    data = cell(n, 13);
    factor = timeUnitFactor;
    for i = 1:n
        row = slope_measurement_results(i);
        meta = row.metadata;
        data{i, 1} = meta.stim_inx;
        data{i, 2} = row.slope_value;
        data{i, 3} = row.peak_time * factor;
        data{i, 4} = (row.peak_time + meta.rel_shift) * factor;
        data{i, 5} = row.peak_value;
        data{i, 6} = row.peak_value - row.baseline_value;
        data{i, 7} = row.onset_time * factor;
        data{i, 8} = (row.onset_time + meta.rel_shift) * factor;
        data{i, 9} = (row.peak_time - row.onset_time) * factor;
        data{i, 10} = row.baseline_value;
        data{i, 11} = meta.channel;
        data{i, 12} = meta.stim_time * factor;
        data{i, 13} = getNavigationStatusText(meta);
    end
end
