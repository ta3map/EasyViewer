function setUIControlsEnable(parentHandles, mode)
    if ~iscell(parentHandles)
        parentHandles = {parentHandles};
    end

    for p = 1:length(parentHandles)
        kids = findall(parentHandles{p});
        for i = 1:length(kids)
            if isprop(kids(i), 'Enable')
                set(kids(i), 'Enable', mode);
            end
        end
    end
end
