-- Robux store catalogue. THE ONLY PLACE TO PASTE IDS.
-- 1. Publish the game, then in Creator Dashboard > your game > Monetization:
--    kind = "pass"    -> Passes            (bought once, kept forever)
--    kind = "product" -> Developer Products (can be bought again and again)
-- 2. Create each item below (name/icon/price up to you; `robux` is just the suggested price and the
--    fallback label - the store shows the real price from Roblox once the id is set).
-- 3. Paste the numeric id into `id`. Items with id = 0 show "Coming soon".
--
-- tab: featured / passes / boosts / coins.  random = true means the result is random: Roblox requires
-- the odds to be shown and the item to be hidden where paid random items are restricted (PolicyService).
export type Item = {
	key: string,
	kind: string,
	id: number,
	robux: number,
	tab: string,
	random: boolean?,
	featured: boolean?,
	attr: string?, -- passes: player attribute set while owned
}

local Products: { Item } = {
	-- passes (permanent)
	{ key = "vip", kind = "pass", id = 0, robux = 299, tab = "passes", featured = true, attr = "VIP" },
	{ key = "bag", kind = "pass", id = 0, robux = 149, tab = "passes", attr = "Bag" },
	{ key = "vaultPlus", kind = "pass", id = 0, robux = 199, tab = "passes", attr = "VaultPlus" },
	{ key = "offline", kind = "pass", id = 0, robux = 149, tab = "passes", attr = "OfflinePass" },
	{ key = "hatchSpeed", kind = "pass", id = 0, robux = 249, tab = "passes", attr = "HatchSpeed" },
	{ key = "trail", kind = "pass", id = 0, robux = 99, tab = "passes", attr = "Trail" },
	-- one-time-offer bundle
	{ key = "starter", kind = "product", id = 0, robux = 99, tab = "featured", featured = true },
	-- boosts (consumable)
	-- egg draws: hatch on the spot with a reveal screen (odds shown in the store)
	{ key = "eggRare", kind = "product", id = 0, robux = 49, tab = "eggs", random = true },
	{ key = "premiumEgg", kind = "product", id = 0, robux = 99, tab = "eggs", featured = true, random = true },
	{ key = "premiumEgg10", kind = "product", id = 0, robux = 899, tab = "eggs", random = true },
	{ key = "luck", kind = "product", id = 0, robux = 49, tab = "boosts", random = true },
	{ key = "instantHatch", kind = "product", id = 0, robux = 39, tab = "boosts" },
	{ key = "lockRepair", kind = "product", id = 0, robux = 25, tab = "boosts" },
	{ key = "guardExtend", kind = "product", id = 0, robux = 49, tab = "boosts" },
	{ key = "koShield", kind = "product", id = 0, robux = 35, tab = "boosts" },
	{ key = "grabBoost", kind = "product", id = 0, robux = 29, tab = "boosts" },
	{ key = "partyRain", kind = "product", id = 0, robux = 99, tab = "boosts" },
	{ key = "summonBoss", kind = "product", id = 0, robux = 149, tab = "boosts" },
	-- coins (scaled to your income so they stay worth it)
	{ key = "coinsS", kind = "product", id = 0, robux = 49, tab = "coins" },
	{ key = "coinsM", kind = "product", id = 0, robux = 199, tab = "coins", featured = true },
	{ key = "coinsL", kind = "product", id = 0, robux = 499, tab = "coins" },
}

return Products
