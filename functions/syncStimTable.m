function syncStimTable()
    global stims stim_channels timeUnitFactor StimuliTitle

    n = numel(stims);
    if n == 0
        data = cell(0, 3);
    else
        alignStimChannels();
        chs = stim_channels(:);
        factor = 1;
        if ~isempty(timeUnitFactor)
            factor = timeUnitFactor;
        end
        data = [num2cell((1:n)'), num2cell(stims(:) * factor), num2cell(chs)];
    end

    tbl = findobj(0, 'Tag', 'stimulus_table');
    if ~isempty(tbl) && ishandle(tbl(1))
        set(tbl(1), 'Data', data);
    end

    titleStr = 'Stimuli';
    if n > 0
        titleStr = ['Stimuli: ', num2str(n)];
    end
    if ~isempty(StimuliTitle) && ishandle(StimuliTitle)
        set(StimuliTitle, 'String', titleStr);
    end
    titleHandles = findobj(0, 'Tag', 'stimuli_title');
    if ~isempty(titleHandles)
        set(titleHandles, 'String', titleStr);
    end
end
