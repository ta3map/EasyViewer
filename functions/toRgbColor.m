function rgb = toRgbColor(colorValue)
    rgb = [0, 0, 0];
    if isnumeric(colorValue) && numel(colorValue) >= 3
        rgb = double(colorValue(1:3));
        return
    end
    if isstring(colorValue)
        colorValue = char(colorValue);
    end
    if ~ischar(colorValue) || isempty(colorValue)
        return
    end
    named = struct('r', [1 0 0], 'g', [0 1 0], 'b', [0 0 1], 'k', [0 0 0], ...
        'y', [1 1 0], 'c', [0 1 1], 'm', [1 0 1], 'w', [1 1 1], ...
        'red', [1 0 0], 'green', [0 1 0], 'blue', [0 0 1], 'black', [0 0 0], ...
        'yellow', [1 1 0], 'cyan', [0 1 1], 'magenta', [1 0 1], 'white', [1 1 1]);
    key = lower(strtrim(colorValue));
    if isfield(named, key)
        rgb = named.(key);
        return
    end
    if startsWith(key, '#') && numel(key) == 7
        rgb = [hex2dec(key(2:3)), hex2dec(key(4:5)), hex2dec(key(6:7))] / 255;
    end
end
