--!strict
--[[
	Who owns the Visible flag of each SchoolHud child. Pure, Lune-tested.

	MatchChrome.paint() runs on every DefenseState attribute change (the
	campaign republishes StatTempo about once per second). It shows the
	SHOW_WHILE_PLAYING chrome while playing and hides every other direct
	child, except the ones listed in OWN_VISIBILITY, whose owner module sets
	Visible itself. A widget that is missing from both lists flashes on and
	is hidden again by the next tick (cycle 3 defect: the campaign ItemBar).
]]

local HudOwnership = {}

HudOwnership.ShowWhilePlaying = {
	LifeBar = true,
	Lives = true,
	Coins = true,
	ToolNow = true,
	WaveLine = true,
	PauseButton = true,
	RailBuild = true,
	RailRoles = true,
	RailShop = true,
	Hotbar = true,
	FireButton = true,
	RotateButton = true,
	MoveStick = true,
	TrophyPulse = true,
}

-- Children whose visibility another module (or a later step of paint) owns.
HudOwnership.OwnVisibility = {
	EdgeDrawer = true, -- MatchChrome, after the loop
	ShopDrawer = true, -- MatchChrome, after the loop
	Summary = true, -- MatchChrome, after the loop
	Retry = true, -- MatchChrome, after the loop
	PauseCard = true, -- MatchChrome, after the loop
	Toast = true, -- DefenseHud
	Fallen = true, -- DefenseHud
	KingLine = true, -- GameFeel
	HoldSkip = true, -- MatchChrome, after the loop
	Ready = true, -- MatchChrome, after the loop
	ItemBar = true, -- ItemClient (campaign only; hidden in defense there)
	PromptChip = true, -- MatchChrome.place (campaign short screens, PromptChip)
	CrateOdds = true, -- MatchChrome.place (short-screen mystery odds)
}

-- True when paint() should force this direct child hidden.
function HudOwnership.paintHides(name: string): boolean
	return HudOwnership.ShowWhilePlaying[name] ~= true and HudOwnership.OwnVisibility[name] ~= true
end

return HudOwnership
