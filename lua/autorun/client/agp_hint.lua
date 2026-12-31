-- Hint boxes of the hand devices and ships: measured first, so a text never runs off the screen in any language.
AGP = AGP or {}

-- the box starts "right" pixels from the right edge, or further left when the text is longer than that
function AGP.HintBox(right, y, text, font, back, col)
    back = Color(back.r, back.g, back.b, math.max(back.a, 170))   -- (dark enough to read the text on bright ground)
    surface.SetFont(font)
    local w = surface.GetTextSize(text) + 16
    return draw.WordBox(8, math.max(4, math.min(ScrW() - right, ScrW() - 20 - w)), y, text, font, back, col)
end

-- the box stands in the middle of the screen
function AGP.HintBoxCentred(y, text, font, back, col)
    surface.SetFont(font)
    local w = surface.GetTextSize(text) + 16
    return draw.WordBox(8, math.max(4, (ScrW() - w) / 2), y, text, font, back, col)
end
