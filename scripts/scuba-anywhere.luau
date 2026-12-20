-- Scuba Anywhere: the game's own scuba gear, wherever you are. Version 1.0.1 (20-12-2026)
-- https://github.com/nilszh/scuba-anywhere - MIT license
--
-- Tap the key: puts the scuba gear on or takes it off.
-- Hold the key: puts the dive bag from the boats on the ground in front of you, or packs it away again.
-- The gear stays on until you take it off or change clothes. Your clothes come back as they were: the game keeps the
-- scuba gear in an outfit slot of its own, and this script only reads the slots and dresses you. It never saves an outfit.
-- Does nothing in missions. Menu page: VISE Menu > Lua mods > Scuba Anywhere. For GTA VI 1.0.2.1 and VISE 0.9.0.

local CONFIG = {
	key = "K", -- tap: scuba gear on/off, hold: dive bag. Can also be changed in the VISE Menu.
	hold_s = 0.6, -- how long to hold the key for the bag
	keep_on = true, -- puts the gear back on when the game takes it off by itself
	unlimited_air = false, -- the air never runs out while you wear the gear. Can also be changed in the VISE Menu.
	language = "auto", -- "auto" = the game's language if the script has it, else English; or "en", "de"

	-- The short message. Place: its centre as a share of the screen's width and height.
	-- Size: text size on a 1080-line screen; it grows with the resolution like the game's own HUD.
	notice_x = 0.5,
	notice_y = 0.09,
	notice_size = 26,
}

-- To add a language, copy "en", translate it and add the game's code for it to LANGUAGES.
local LANGUAGES = { "de" }
local STRINGS: { [string]: { [string]: string } } = {
	en = {
		title = "Scuba Anywhere",
		about = "The scuba gear, wherever you are",
		gear_on = "Scuba gear on",
		gear_off = "Scuba gear off",
		gear_fail = "Scuba gear not available",
		bag_on = "Dive bag placed",
		bag_off = "Dive bag packed away",
		bag_fail = "No dive bag here",
		busy = "Not available right now",
		gear = "Scuba gear on/off",
		gear_help = "Puts the scuba gear on, or your clothes back on",
		bag = "Place/pack dive bag",
		bag_help = "Puts the dive bag in front of you, or packs it away",
		air = "Unlimited Air",
		air_help = "The air never runs out while you wear the scuba gear",
		key = "Key: %s",
		key_help = "Click, then press the new key (A-Z, 0-9, F1-F12). Esc cancels.",
		press = "Press the new key (Esc cancels)",
		cancelled = "Key not changed",
	},
	de = {
		title = "Scuba Anywhere",
		about = "Die Tauchausrüstung, überall",
		gear_on = "Tauchausrüstung an",
		gear_off = "Tauchausrüstung aus",
		gear_fail = "Tauchausrüstung nicht verfügbar",
		bag_on = "Tauchtasche abgestellt",
		bag_off = "Tauchtasche eingepackt",
		bag_fail = "Hier keine Tauchtasche möglich",
		busy = "Gerade nicht möglich",
		gear = "Tauchausrüstung an/aus",
		gear_help = "Legt die Tauchausrüstung an oder zieht die eigene Kleidung wieder an",
		bag = "Tauchtasche abstellen/einpacken",
		bag_help = "Stellt die Tauchtasche vor dir ab oder packt sie ein",
		air = "Unlimited Air",
		air_help = "Die Luft geht nie aus, solange du die Tauchausrüstung trägst",
		key = "Taste: %s",
		key_help = "Anklicken, dann die neue Taste drücken (A-Z, 0-9, F1-F12). Esc bricht ab.",
		press = "Neue Taste drücken (Esc bricht ab)",
		cancelled = "Taste nicht geändert",
	},
}

local LOG = "scuba-anywhere: "
local CHECK_S = 0.25 -- how often the outfit is checked
local SETTLE_S = 1.5 -- the game needs this long to change clothes
local BAG_WAIT_S = 60 -- the game may have to load the bag first
local BAG_FAR = 60 -- metres after which the bag is packed away
local BAG_NEAR = 6 -- an outfit change this close to a dive bag is the player's own
local TRIES = 2 -- times to put the gear back on before waiting for calmer times

-- The game's outfit slots (a character's "active outfit hash") and ped flags.
local FULL = 0x1D58649E -- scuba gear with the tank
local LIGHT = 0x687CB981 -- scuba gear without it
local SWIMWEAR = 0x44A72B72 -- what the game changes to when it takes the gear off by itself
local DEFAULT = 0x9D26590D -- the character's everyday clothes
local BODY = 0x3DB5F65A -- head, skin, hair: the other slots hold clothes only
local FLAGS = { 206, 425 } -- set by the game together with the gear; 206 = is scuba diver
local BAG_MODEL = vise.mm3_64("prop_am_equipment_diving_01a")
local TAG_KIND, TAG_SCUBA = vise.joaat("pedappearance"), vise.joaat("scuba_gear")
local NAMES = { [vise.joaat("player_jason")] = "jason", [vise.joaat("player_lucia")] = "lucia" }

local N = vise.native.call

local language = "en"
local function T(id: string, ...): string
	local text = STRINGS[language][id] or STRINGS.en[id] or id
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

local function log(text: string)
	vise.log(LOG .. text)
end

-- Short message: small dark pill, green dot = on, grey dot = off -------------------------------------------
-- Drawn with VISE's UI kit (scripts/lib/ui_kit.luau): the game's own font, 1080 units high on every screen.

local NOTICE_S = 2.0
local FADE_S = 0.3
local WARM_UP_S = 3 -- the kit loads its font in the first ticks
local notice_text, notice_on, notice_until = "", false, 0
local warm_until = vise.time.clock() + WARM_UP_S

local has_kit, UI = pcall(require, "ui_kit")
if not has_kit then
	log("no messages on screen: " .. tostring(UI))
end

local function notice(text: string, on: boolean, seconds: number?)
	notice_text, notice_on = text, on
	notice_until = vise.time.clock() + (seconds or NOTICE_S)
end

local function draw_notice()
	local left = notice_until - vise.time.clock()
	if left <= 0 then
		return
	end
	local Draw = UI.draw
	local size = CONFIG.notice_size
	local tw, th = Draw.text(notice_text, 0, 0, { size = size, measure = true })
	local h, dot, gap = size * 1.7, size * 0.45, size * 0.45
	local pad = h * 0.5
	local w = pad + dot + gap + tw + pad
	local x = Draw.width() * CONFIG.notice_x - w / 2
	local y = Draw.height() * CONFIG.notice_y - h / 2
	Draw.set_alpha(math.min(left / FADE_S, 1))
	Draw.round_rect(x, y, w, h, h / 2, { 13, 18, 36, 0.8 })
	Draw.shape("circle", x + pad, y + (h - dot) / 2, dot, dot, if notice_on then { 45, 212, 191, 1 } else { 140, 153, 178, 1 })
	Draw.text(notice_text, x + pad + dot + gap, y + (h - th) / 2, { size = size, color = { 242, 242, 255, 1 } })
	Draw.set_alpha(1)
end

if has_kit then
	UI.hud(draw_notice)
end

-- The kit only runs while there is something to show.
local function tick_notice(dt: number)
	local now = vise.time.clock()
	if has_kit and (now < notice_until or now < warm_until) then
		UI.tick(dt)
	end
end

-- Player ----------------------------------------------------------------------------------------------------

type Who = { ped: string, index: number, char: number, name: string }

local function player(): Who?
	local ped = N("PLAYER::PLAYER_PED_ID", "->h")
	if not vise.native.handle_valid(ped) or not N("ENTITY::DOES_ENTITY_EXIST", "h->b", ped) then
		return nil
	end
	local index = N("PLAYER::GET_PLAYER_INDEX", "->i32")
	local char = N("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", index)
	local name = NAMES[char]
	return if name then { ped = ped, index = index, char = char, name = name } else nil
end

-- Missions, cutscenes, character switches and death belong to the game.
local function hands_off(ped: string): boolean
	local ok, mission = pcall(vise.gameui.mission_flag)
	return (ok and mission == true)
		or N("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b")
		or N("PLAYER::_GET_PLAYER_CHARACTER_SWAP_ACTIVE", "->b")
		or N("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
end

local function in_vehicle(ped: string): boolean
	return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false)
end

local function is_inside(ped: string): boolean
	return N("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped) ~= 0
end

local function outfit(char: number, base: boolean): number
	return N("PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,b->u32", char, base)
end

local function is_scuba(hash: number): boolean
	return hash == FULL or hash == LIGHT
end

local function wears_gear(ped: string): boolean
	return N("PED::_IS_PED_WEARING_ITEM_WITH_TAG", "h,u32,u32->b", ped, TAG_KIND, TAG_SCUBA)
end

local function set_flags(ped: string, on: boolean)
	for _, flag in FLAGS do
		if N("PED::GET_PED_CONFIG_FLAG", "h,i32->b", ped, flag) ~= on then
			N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, flag, on)
		end
	end
end

local function describe(who: Who): string
	return string.format("%s outfit %08X (base %08X), gear worn %s, flags %s/%s, air %.0f s", who.name,
		outfit(who.char, false), outfit(who.char, true), tostring(wears_gear(who.ped)),
		tostring(N("PED::GET_PED_CONFIG_FLAG", "h,i32->b", who.ped, FLAGS[1])),
		tostring(N("PED::GET_PED_CONFIG_FLAG", "h,i32->b", who.ped, FLAGS[2])),
		N("PED::_GET_PED_UNDERWATER_BREATH_REMAINING", "h->f32", who.ped))
end

-- Dive bag --------------------------------------------------------------------------------------------------

type Vec = { x: number, y: number, z: number }
local bag: string? = nil -- our bag
local bag_asked: Vec? = nil -- where the game was asked for one
local bag_asked_at = 0

local function exists(h: string): boolean
	return N("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
end

local function find_bag(x: number, y: number, z: number, radius: number): string?
	for _, mission in { true, false } do
		local h = N("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, BAG_MODEL, 0, mission)
		if vise.native.handle_valid(h) and exists(h) then
			return h
		end
	end
	return nil
end

local function remove_bag()
	if bag and exists(bag) then
		N("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(bag))
	end
	bag = nil
end

local function toggle_bag(who: Who)
	if bag then
		remove_bag()
		log("bag packed away")
		notice(T("bag_off"), false)
		return
	end
	if bag_asked then
		return
	end
	if in_vehicle(who.ped) or N("PED::IS_PED_SWIMMING", "h->b", who.ped) then
		notice(T("bag_fail"), false)
		return
	end
	local x, y, z = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", who.ped, 0, 1.2, -1) -- a ped's position is 1 m above its feet
	if find_bag(x, y, z, 1) then -- one of the game's own: use that one
		log("there is a dive bag here already")
		notice(T("bag_fail"), false)
		return
	end
	if N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", BAG_MODEL, x, y, z, false) == 0 then
		log("the game did not take the request for the bag")
		notice(T("bag_fail"), false)
		return
	end
	bag_asked, bag_asked_at = { x = x, y = y, z = z }, vise.time.clock()
end

local function watch_bag(who: Who, now: number)
	local at = bag_asked
	if at then
		local h = find_bag(at.x, at.y, at.z, 0.5)
		if h then
			bag, bag_asked = h, nil
			local placed = N("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
			local _, _, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
			log(string.format("bag there after %.1f s, on the ground %s, height %.2f > %.2f", now - bag_asked_at,
				tostring(placed), at.z, z))
			notice(T("bag_on"), true)
		elseif now - bag_asked_at > BAG_WAIT_S then
			bag_asked = nil
			log("the game made no bag")
			notice(T("bag_fail"), false)
		end
	elseif bag then
		if not exists(bag) then
			bag = nil
			log("the game removed the bag")
			return
		end
		local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", bag, false)
		local px, py, pz = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who.ped, true)
		if vector.magnitude(vector.create(x - px, y - py, z - pz)) > BAG_FAR then
			remove_bag()
			log("bag left behind: packed away")
		end
	end
end

-- Gear ------------------------------------------------------------------------------------------------------
-- What was worn before the gear (the outfit's hash and every piece) is kept per character in vise.storage, so it
-- survives a reload of the script.

local NO_ITEM = "0x0000000000000000" -- past the last piece of a collection
local LOAD_S = 8 -- seconds the game gets to load the clothes

local function collection(fill: (number) -> ()): number
	local c = N("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
	local ok, err = pcall(fill, c)
	if not ok then
		N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c)
		error(err)
	end
	return c
end

local function pieces(c: number): { string }
	local out = {}
	for i = 0, 255 do
		local piece = N("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
		if piece == NO_ITEM then
			break
		end
		table.insert(out, piece)
	end
	return out
end

local function slot_pieces(char: number, hash: number): { string }
	local c = N("PERSCHAR::_GET_HANDLE_OF_PERSCHAR_OUTFIT", "u32,u32->u32", char, hash)
	return if c == 0xFFFF then {} else pieces(c)
end

local function worn_pieces(ped: string): { string }
	local out: { string } = {}
	local c = collection(function(c)
		N("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", ped, c)
		out = pieces(c)
	end)
	N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c)
	return out
end

-- Body and clothes of a slot; nil when one of them is missing (never dress a ped without its body).
local function slot_look(char: number, hash: number): { string }?
	local body, clothes = slot_pieces(char, BODY), slot_pieces(char, hash)
	if #body == 0 or #clothes == 0 then
		return nil
	end
	for _, piece in clothes do
		table.insert(body, piece)
	end
	return body
end

type Job = { who: Who, coll: number, look: string?, hash: number, prev: number, from: number, until_: number,
	done: (boolean) -> () }
local job: Job? = nil

local AIR_S = 5 -- how often the air is filled up with unlimited air
local next_air = 0
-- Chosen in the menu: kept until CONFIG.unlimited_air is changed.
local unlimited_air = CONFIG.unlimited_air
local saved_air = vise.storage.get("air")
if type(saved_air) == "table" and saved_air.default == CONFIG.unlimited_air then
	unlimited_air = saved_air.on == true
end

local function fill_air(who: Who)
	N("PLAYER::_PLAYER_SET_BREATH_PERCENT_REMAINING", "i32,f32->", who.index, 100)
end

local wanted = false -- the gear should be on
local last_hash = 0
local last_ped, last_char = "", 0
local resync = true -- look at what is worn first: after loading, death, a mission, a character switch
local settle_until = 0
local check_put_on = false
local verify_from, verify_until = 0, 0 -- between these, gear put on by this script is checked: the game may dress the old clothes again
local tries, tries_at, tries_vehicle = 0, 0, false

local function before(who: Who): number
	local hash = vise.storage.get("before_" .. who.name)
	if type(hash) == "table" and type(hash.hash) == "number" and not is_scuba(hash.hash) then
		return hash.hash
	end
	local base = outfit(who.char, true)
	return if base ~= 0 and not is_scuba(base) then base else DEFAULT
end

-- Dresses the character in these pieces and marks the outfit as worn. Takes a few ticks: see watch_job.
local function wear(who: Who, hash: number, look: { string }?, done: (boolean) -> ()): boolean
	if not look or job then
		return false
	end
	local refused = 0
	local c = collection(function(c)
		for _, piece in look do
			if not N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, piece) then
				refused += 1
			end
		end
	end)
	if refused > 0 or not N("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", c) then
		N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c)
		log(string.format("the game refused outfit %08X (%d of %d pieces)", hash, refused, #look))
		return false
	end
	local now = vise.time.clock()
	-- The outfit is marked first: marked after dressing, the game may answer by dressing the old clothes again.
	local prev = outfit(who.char, false)
	N("PERSCHAR::_SET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32,b->", who.char, hash, false)
	last_hash = hash
	job = { who = who, coll = c, look = nil, hash = hash, prev = prev, from = now, until_ = now + LOAD_S, done = done }
	return true
end

local function end_job()
	local j = job
	job = nil
	if j then
		N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", j.coll)
	end
end

local function watch_job(now: number)
	local j = job
	if not j then
		return
	end
	local ok = false
	if exists(j.who.ped) and not hands_off(j.who.ped) then
		j.look = j.look or N("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", j.coll)
		if N("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", j.look) then
			local applied = N("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", j.who.ped, j.look, false)
			N("PERSCHAR::_SET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32,b->", j.who.char, j.hash, false)
			last_hash = j.hash
			settle_until = now + SETTLE_S
			ok = true
			log(string.format("outfit %08X put on after %.2f s%s", j.hash, now - j.from,
				if applied then "" else ", not applied"))
		elseif now < j.until_ then
			return
		end
	end
	end_job()
	if not ok then
		log(string.format("outfit %08X did not load", j.hash))
		if exists(j.who.ped) and outfit(j.who.char, false) == j.hash then
			N("PERSCHAR::_SET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32,b->", j.who.char, j.prev, false)
			last_hash = j.prev
		end
	end
	j.done(ok)
end

local function take_off(who: Who)
	local hash = before(who)
	local kept = vise.storage.get("before_" .. who.name)
	local function done(ok: boolean)
		if ok then
			wanted = false
			set_flags(who.ped, false)
		end
		notice(T(if ok then "gear_off" else "gear_fail"), false)
	end
	-- The very pieces worn before; if the game no longer takes them, the outfit they belong to.
	local exact = type(kept) == "table" and type(kept.pieces) == "table" and #kept.pieces > 0
	if not (exact and wear(who, hash, kept.pieces, done)) and not wear(who, hash, slot_look(who.char, hash), done) then
		notice(T("gear_fail"), false)
	end
end

local function put_on(who: Who, quiet: boolean)
	local started = wear(who, FULL, slot_look(who.char, FULL), function(ok)
		if ok then
			wanted, check_put_on = true, not quiet
			verify_from, verify_until = vise.time.clock() + 0.2, vise.time.clock() + SETTLE_S + 5
			set_flags(who.ped, true)
			if not quiet then
				fill_air(who)
				notice(T("gear_on"), true)
			end
		elseif not quiet then
			notice(T("gear_fail"), false)
		end
	end)
	if not started and not quiet then
		notice(T("gear_fail"), false)
	end
end

local function toggle_gear(who: Who)
	local hash = outfit(who.char, false)
	if is_scuba(hash) then
		take_off(who)
		return
	end
	local worn = worn_pieces(who.ped)
	log(string.format("before: %s, %d pieces", describe(who), #worn))
	vise.storage.set("before_" .. who.name, { hash = hash, pieces = worn })
	tries = 0
	put_on(who, false)
end

local function watch_gear(who: Who, now: number)
	if job then
		return
	end
	local hash = outfit(who.char, false)

	-- Seen after the gear was taken off once: on the first try the game dresses the old clothes again within a
	-- quarter of a second and keeps the gear's outfit. A second try holds. Checked at once, so it is hardly seen.
	if wanted and now >= verify_from and now < verify_until and is_scuba(hash) and hash == last_hash and not wears_gear(who.ped) then
		if tries < TRIES then
			tries += 1
			log(string.format("the game put the old clothes back (%d pieces): gear on again", #worn_pieces(who.ped)))
			put_on(who, true)
		else
			verify_until = 0
			wanted = false
			set_flags(who.ped, false)
			local back = before(who)
			N("PERSCHAR::_SET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32,b->", who.char, back, false)
			last_hash = back
			log("the game keeps putting the old clothes back: gear given up")
			notice(T("gear_fail"), false)
		end
		return
	end
	if now < settle_until then
		return
	end

	if check_put_on then
		check_put_on = false
		log(string.format("after: %s, %d pieces", describe(who), #worn_pieces(who.ped)))
	end

	if resync or who.ped ~= last_ped or who.char ~= last_char then
		resync = false
		last_ped, last_char, last_hash = who.ped, who.char, hash
		wanted, tries = is_scuba(hash), 0
		log("now: " .. describe(who) .. ", inside " .. tostring(is_inside(who.ped)))
	end

	if hash ~= last_hash then
		local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who.ped, true)
		local at_bag = find_bag(x, y, z, BAG_NEAR) ~= nil
		local inside = is_inside(who.ped)
		log(string.format("outfit %08X > %08X, at a bag %s, inside %s, vehicle %s", last_hash, hash, tostring(at_bag),
			tostring(inside), tostring(in_vehicle(who.ped))))
		if is_scuba(hash) then
			if not is_scuba(last_hash) and not wanted then
				vise.storage.set("before_" .. who.name, { hash = last_hash })
			end
			wanted = true
		elseif wanted then
			-- The game takes the gear off by going back to the clothes from before or to swimwear. Anything else,
			-- and any change at a dive bag or inside a building, is the player changing clothes.
			local by_game = (hash == SWIMWEAR or hash == before(who)) and not at_bag and not inside
			if not (by_game and CONFIG.keep_on) then
				wanted = false
				set_flags(who.ped, false)
				log("gear off")
			end
		end
		last_hash = hash
	end

	if not wanted then
		return
	end
	if is_scuba(hash) then
		if hash == FULL then
			set_flags(who.ped, true)
		end
		if unlimited_air and now >= next_air then
			next_air = now + AIR_S
			fill_air(who)
		end
		return
	end
	local vehicle = in_vehicle(who.ped)
	if vehicle ~= tries_vehicle or now - tries_at > 30 then
		tries, tries_vehicle = 0, vehicle
	end
	if tries < TRIES then
		tries += 1
		tries_at = now
		log("the game took the gear off: putting it back on")
		put_on(who, true)
	end
end

-- Key and menu ----------------------------------------------------------------------------------------------

local KEYS: { string } = {}
for c in string.gmatch("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", ".") do
	table.insert(KEYS, c)
end
for i = 1, 12 do
	table.insert(KEYS, "F" .. i)
end

-- A key chosen in the menu is kept until CONFIG.key is changed.
local key = CONFIG.key
local saved = vise.storage.get("key")
if type(saved) == "table" and saved.default == CONFIG.key and table.find(KEYS, saved.key) then
	key = saved.key
end
local down_since: number? = nil
local key_used = true -- a key held while the script loads does nothing
local capture_from: number? = nil -- waiting for a new key since then

local bridge: any = nil
local page: any = nil

local function run(action: (Who) -> ())
	local who = player()
	if not who or job or resync or check_put_on or vise.time.clock() < settle_until or hands_off(who.ped) then
		notice(T("busy"), false)
		return
	end
	action(who)
end

local function build_menu()
	local ok, err = pcall(function()
		bridge = require("menu_bridge").new()
		page = bridge:add_menu("scuba_anywhere", T("title"), T("about"))
		page:add_action("gear", T("gear"), T("gear_help"), function() run(toggle_gear) end)
		page:add_action("bag", T("bag"), T("bag_help"), function() run(toggle_bag) end)
		page:add_toggle("air", T("air"), T("air_help"), unlimited_air, function(on: boolean)
			unlimited_air, next_air = on, 0
			vise.storage.set("air", { on = on, default = CONFIG.unlimited_air })
			log("unlimited air " .. tostring(on))
			notice(T("air"), on)
		end)
		page:add_action("key", T("key", key), T("key_help"), function()
			capture_from = vise.time.clock()
			notice(T("press"), true, 6)
		end)
		bridge:sync(true)
	end)
	if not ok then
		bridge, page = nil, nil
		log("no menu page: " .. tostring(err))
	end
end

-- Takes the next key as the new one; stops after 6 s or with Esc.
local function capture(now: number)
	local since = now - (capture_from :: number)
	if since < 0.3 then
		return
	end
	if since > 6 or vise.input.is_down("ESC") then
		capture_from = nil
		notice(T("cancelled"), false)
		return
	end
	for _, name in KEYS do
		if vise.input.is_down(name) then
			capture_from = nil
			key, key_used = name, true
			vise.storage.set("key", { key = key, default = CONFIG.key })
			log("key " .. key)
			notice(T("key", key), true)
			if page then
				page:set_label("key", T("key", key))
				bridge:sync()
			end
			return
		end
	end
end

local function watch_key(now: number)
	if not vise.input.is_down(key) then
		if down_since and not key_used then
			run(toggle_gear)
		end
		down_since, key_used = nil, false
	elseif not key_used then
		down_since = down_since or now
		if now - (down_since :: number) >= CONFIG.hold_s then
			key_used = true
			run(toggle_bag)
		end
	end
end

local started = false
local next_check = 0

local function tick()
	local now = vise.time.clock()
	if not started then
		started = true
		if CONFIG.language ~= "auto" then
			language = if STRINGS[CONFIG.language] then CONFIG.language else "en"
		else
			-- The game returns the joaat hash of its language code.
			local ok, id = pcall(N, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
			for _, code in LANGUAGES do
				if ok and id == vise.joaat(code) then
					language = code
				end
			end
		end
		build_menu()
	end

	if capture_from then
		capture(now)
	else
		watch_key(now)
	end

	if now < next_check then
		return
	end
	next_check = now + CHECK_S
	if bridge then
		bridge:poll()
	end
	local who = player()
	if not who then
		resync = true
		return
	end
	watch_bag(who, now)
	watch_job(now)
	if hands_off(who.ped) then
		resync, check_put_on = true, false
	else
		watch_gear(who, now)
	end
end

local failed = false
vise.on_tick(function(dt: number)
	if failed or not vise.native.available() then
		return
	end
	local ok, err = pcall(function()
		tick()
		tick_notice(dt)
	end)
	if not ok then
		failed = true
		pcall(remove_bag)
		pcall(end_job)
		log("off, " .. tostring(err))
	end
end)

-- A reload leaves the gear on: the new version carries on with it. Removing the script gives the clothes back.
vise.on_unload(function(reason: string)
	if reason == "shutdown" then
		return
	end
	pcall(remove_bag)
	pcall(end_job)
	if reason == "removed" then
		pcall(function()
			local who = player()
			if who and wanted and not hands_off(who.ped) then
				take_off(who)
				watch_job(vise.time.clock())
				end_job()
			end
		end)
	end
end)

log("loaded 1.0.1, key " .. key)
