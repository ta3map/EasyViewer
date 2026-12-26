function origin = viewerTimeOrigin()
    global chosen_time_interval selectedCenter visualSettings

    useRelative = ~strcmp(selectedCenter, 'continuous') || logical(visualSettings.relative_time_axis);
    origin = chosen_time_interval(1) * double(useRelative);
end
