local Stats = {}

-- Percentages use fractions (0.2 = +20%). Each source contributes once.
function Stats.combine(sources)
    local flat, percent, multiplier = 0, 0, 1
    for _, bonus in pairs(sources) do
        flat += bonus.flat or 0
        percent += bonus.percent or 0
        multiplier *= bonus.multiplier or 1
    end
    return flat, percent, multiplier
end

function Stats.apply(base, flat, percent, multiplier)
    return (base + flat) * (1 + percent) * multiplier
end

return Stats
