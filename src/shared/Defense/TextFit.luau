--!strict
--[[
	Label fitting without breaking a word (cycle 4 finding 4: "Recarregar"
	wrapped as "Recarreg / ar" in the 69 px hotbar slot on iPhone 7). Pure:
	the caller passes a measure function (TextService on the client, a fake
	in Lune).

	TextFit.choose tries each candidate text (full first, then shorter
	ones) at each size (largest first) and returns the first that fits:
	every word no wider than the box, and the greedy word wrap no taller
	than the box. ok = false means nothing fit; the caller then uses the
	last candidate at the smallest size with wrapping off (one line, scaled).
]]

local TextFit = {}

export type Measure = (text: string, size: number) -> number

function TextFit.words(text: string): { string }
	local out = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(out, word)
	end
	return out
end

-- Lines needed by a greedy wrap, or nil when a single word is too wide.
function TextFit.lines(text: string, size: number, measure: Measure, width: number): number?
	local count = 0
	for _, para in string.split(text, "\n") do
		local lineW = 0
		local lines = 1
		local space = measure(" ", size)
		for _, word in TextFit.words(para) do
			local ww = measure(word, size)
			if ww > width then
				return nil
			end
			if lineW == 0 then
				lineW = ww
			elseif lineW + space + ww <= width then
				lineW += space + ww
			else
				lines += 1
				lineW = ww
			end
		end
		count += lines
	end
	return count
end

function TextFit.choose(
	candidates: { string },
	sizes: { number },
	measure: Measure,
	width: number,
	height: number
): (string, number, boolean)
	for _, text in candidates do
		for _, size in sizes do
			local n = TextFit.lines(text, size, measure, width)
			if n and n * size * 1.15 <= height + 0.5 then
				return text, size, true
			end
		end
	end
	return candidates[#candidates], sizes[#sizes], false
end

-- Cycle 6 B1: a campaign toast fits its pill. One line at the largest size
-- that fits (down to oneLineMin); else two lines (wrap at words), the pill
-- grows to two lines; else two lines at minSize, scaled (ok = false).
-- Returns size, lines, the pill height in pixels, ok.
function TextFit.pill(
	text: string,
	measure: Measure,
	width: number,
	baseH: number,
	maxSize: number,
	oneLineMin: number,
	minSize: number
): (number, number, number, boolean)
	for size = maxSize, oneLineMin, -1 do
		if TextFit.lines(text, size, measure, width) == 1 and size * 1.15 <= baseH then
			return size, 1, baseH, true
		end
	end
	for size = maxSize, minSize, -1 do
		local n = TextFit.lines(text, size, measure, width)
		if n and n <= 2 then
			return size, 2, math.max(baseH, math.ceil(2 * size * 1.15) + 8), true
		end
	end
	return minSize, 2, math.max(baseH, math.ceil(2 * minSize * 1.15) + 8), false
end

-- First word wider than width at this size, or nil (the audit uses it).
function TextFit.brokenWord(text: string, size: number, measure: Measure, width: number): string?
	for _, word in TextFit.words(text) do
		if measure(word, size) > width + 0.5 then
			return word
		end
	end
	return nil
end

return TextFit
