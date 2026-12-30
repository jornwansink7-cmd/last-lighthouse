--!strict
-- How numbers are written on the screen, for the client (UiKit.formatNumber) and for texts the server makes.

local SHORT_FROM = 100_000
local SHORT_UNITS = {
	{ size = 1e12, letter = "T" },
	{ size = 1e9, letter = "B" },
	{ size = 1e6, letter = "M" },
	{ size = 1e3, letter = "K" },
}

local NumberFormat = {}

-- 12345 -> "12.345"; from 100.000 on short, rounded down to three digits: "123K", "1,23M", "62,6M", "1,5B".
function NumberFormat.short(value: number): string
	if value >= SHORT_FROM then
		for _, unit in SHORT_UNITS do
			if value >= unit.size then
				local amount = value / unit.size
				local decimals = if amount >= 100 then 0 elseif amount >= 10 then 1 else 2
				-- The small extra keeps 1.2 from becoming 1.19 by a rounding error.
				local text = string.format(`%.{decimals}f`, math.floor(amount * 10 ^ decimals + 1e-6) / 10 ^ decimals)
				if decimals > 0 then
					text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
				end
				return string.gsub(text, "%.", ",") .. unit.letter
			end
		end
	end
	local text = tostring(math.floor(value))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1.")))
	return if string.sub(formatted, 1, 1) == "." then string.sub(formatted, 2) else formatted
end

return NumberFormat
