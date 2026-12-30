--!strict
-- Weapon skins of the Robux shop: only looks. A skin is the colour palette of the weapon models in other
-- colours (tools/generate_weapon_skins.py draws them, assets/textures/skins), so every weapon and
-- attachment can wear every skin. The lines keep the colour of the tier.

export type Skin = {
	id: string, -- saved: never reuse an id
	displayName: string,
	text: string,
	texture: string,
	swatch: { Color3 }, -- its main colours, for the menu
	item: string?, -- the item of Config/Shop that sells it
	pack: string?, -- only from this weapon pack (Config/ShopPacks)
	pass: string?, -- only while the player has this pass; never saved as owned
}

local hex = Color3.fromHex

local Skins = {
	list = {
		{ id = "Navy", displayName = "Zeeman", text = "Marineblauw, wit en een rood touw.", texture = "rbxassetid://116862411039517", swatch = { hex("#234272"), hex("#F2EFE6"), hex("#B8322C") }, item = "SkinNavy" },
		{ id = "Forest", displayName = "Bos", text = "Mosgroen met licht hout.", texture = "rbxassetid://111823235285630", swatch = { hex("#587530"), hex("#3C4B29"), hex("#A87B45") }, item = "SkinForest" },
		{ id = "Ice", displayName = "IJs", text = "Helder blauw, met wit als verse sneeuw.", texture = "rbxassetid://81035115604428", swatch = { hex("#4A94C6"), hex("#BFE6F7"), hex("#FFFFFF") }, item = "SkinIce" },
		{ id = "Ghost", displayName = "Spook", text = "Donker als de nacht, met spookgroen.", texture = "rbxassetid://119604935589237", swatch = { hex("#313C4E"), hex("#6BE0AE"), hex("#D9FFEF") }, item = "SkinGhost" },
		{ id = "Lava", displayName = "Lava", text = "Zwarte rots met vloeibaar vuur.", texture = "rbxassetid://139777474014391", swatch = { hex("#2E1F1F"), hex("#F2701A"), hex("#FFD75A") }, item = "SkinLava" },
		{ id = "Gold", displayName = "Goud", text = "Helemaal van goud, met ivoor.", texture = "rbxassetid://136922817374325", swatch = { hex("#D09C22"), hex("#F5CC4E"), hex("#FFFBEE") }, item = "SkinGold" },
		{ id = "Vip", displayName = "Erewacht", text = "Zwart met goud, zolang je VIP bent.", texture = "rbxassetid://109905169321491", swatch = { hex("#26262C"), hex("#E3B540"), hex("#EDE6D2") }, pass = "Vip" },
		{ id = "Sailor", displayName = "Matroos", text = "Blauw en rood met witte touwen.", texture = "rbxassetid://77203884936537", swatch = { hex("#1F4E80"), hex("#AE2D28"), hex("#F6F3E8") }, pack = "PackSailor" },
		{ id = "Skipper", displayName = "Schipper", text = "Zeegroen met messing en roodbruin hout.", texture = "rbxassetid://106742745848542", swatch = { hex("#285752"), hex("#A98A54"), hex("#7A4020") }, pack = "PackSkipper" },
		{ id = "Helmsman", displayName = "Stuurman", text = "Diep paars met zilver.", texture = "rbxassetid://107770332851993", swatch = { hex("#4C2776"), hex("#A968E0"), hex("#C9CFDC") }, pack = "PackHelmsman" },
		{ id = "Captain", displayName = "Kapitein", text = "Nachtblauw en wijnrood met goud beslag.", texture = "rbxassetid://115085044152015", swatch = { hex("#172442"), hex("#651C22"), hex("#D2A640") }, pack = "PackCaptain" },
		{ id = "Keeper", displayName = "Wachter", text = "Rood en wit, zoals de vuurtoren.", texture = "rbxassetid://128363006488470", swatch = { hex("#A9221F"), hex("#FFFFFF"), hex("#F2B82E") }, pack = "PackKeeper" },
		{ id = "Legend", displayName = "Legende", text = "Goud en robijn op bijna zwart.", texture = "rbxassetid://128801801501327", swatch = { hex("#F2BE38"), hex("#D42A60"), hex("#26122F") }, pack = "PackLegend" },
	} :: { Skin },
	byId = {} :: { [string]: Skin }, -- filled in below
}

for _, skin in Skins.list do
	Skins.byId[skin.id] = skin
end

return Skins
