function selectViewerTab(tabGroup, title)
    tabs = get(tabGroup, 'Children');
    for i = 1:numel(tabs)
        if strcmp(get(tabs(i), 'Title'), title)
            set(tabGroup, 'SelectedTab', tabs(i));
            return;
        end
    end
end
