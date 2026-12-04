function state = normalizeMeanControlsState(state, refWindowSec, unitFactor)
%NORMALIZEMEANCONTROLSSTATE Canonicalise stored mean-event control state.
%   All time-valued fields are stored in seconds (schemaVersion >= 2).
%   Legacy xLim/baselineBoundary have no unit marker. They are migrated once
%   by choosing the interpretation (raw seconds vs display units) that is
%   physically compatible with the current viewer window.

    global timeUnitFactor
    if nargin < 2
        refWindowSec = [];
    end
    if nargin < 3 || isempty(unitFactor) || ~isfinite(unitFactor) || unitFactor <= 0
        unitFactor = timeUnitFactor;
    end
    if isempty(unitFactor) || ~isfinite(unitFactor) || unitFactor <= 0
        unitFactor = 1;
    end

    if ~isstruct(state)
        state = struct();
        return
    end

    factor = 1;
    legacyX = [];
    if ~isfield(state, 'xLimSec') && isfield(state, 'xLim') ...
            && isnumeric(state.xLim) && numel(state.xLim) == 2
        legacyX = double(state.xLim(:)');
    end

    if ~isempty(legacyX)
        vals = legacyX;
        if unitFactor > 1
            rawScale = max(abs(vals));
            if rawScale > 0 && ~isempty(refWindowSec) && isfinite(refWindowSec) && refWindowSec > 0
                secScore = abs(log(rawScale / refWindowSec));
                displayScore = abs(log((rawScale / unitFactor) / refWindowSec));
                if displayScore < secScore
                    factor = 1 / unitFactor;
                end
            end
        end
        state.xLimSec = vals * factor;
    end
    if isfield(state, 'xLim')
        state = rmfield(state, 'xLim');
    end

    if ~isfield(state, 'baselineBoundarySec') && isfield(state, 'baselineBoundary') ...
            && isnumeric(state.baselineBoundary) && isscalar(state.baselineBoundary)
        state.baselineBoundarySec = double(state.baselineBoundary) * factor;
    end
    if isfield(state, 'baselineBoundary')
        state = rmfield(state, 'baselineBoundary');
    end

    if ~isfield(state, 'schemaVersion')
        state.schemaVersion = 1;
    end
end
