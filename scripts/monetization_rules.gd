extends RefCounted
# Phase 59: pure monetization rules (no UI, no SDK) so they can be tested. Used with the mock providers in monetization.gd.
# Principles: nothing here changes gameplay or difficulty; coins and money only buy cosmetics, and every price is shown; every ad is optional and rewarded; a purchase can
# never be granted twice (transaction ids are remembered); one-time products can be restored but never re-pay their coins.

const Economy = preload("res://scripts/economy.gd")
const PRODUCTS = Economy.PRODUCTS
const AD_DAILY_CAP = Economy.AD_DAILY_CAP
const AD_COOLDOWN_S = Economy.AD_COOLDOWN_S
const FREE_COINS_AD = Economy.FREE_COINS_AD
const BONUS_MIN = Economy.AD_BONUS_MIN
const BONUS_MAX = Economy.AD_BONUS_MAX
const PASS = Economy.AD_SKIP_PASS
const SKIPS_PER_DAY = Economy.AD_SKIPS_PER_DAY
const PASS_SECONDS = Economy.PASS_DAYS * 86400


static func find(product_id: String) -> Dictionary:
    for p in PRODUCTS:
        if str(p["id"]) == product_id:
            return p
    return {}


static func has_purchase(ledger: Array, product_id: String) -> bool:
    for e in ledger:
        if typeof(e) == TYPE_DICTIONARY and str(e.get("product", "")) == product_id:
            return true
    return false


static func has_transaction(ledger: Array, tx: String) -> bool:
    for e in ledger:
        if typeof(e) == TYPE_DICTIONARY and str(e.get("tx", "")) == tx:
            return true
    return false


# A one-time product that is already owned cannot be bought again. A subscription can, once it has ended.
static func can_buy(product_id: String, ledger: Array, now: int = -1) -> bool:
    var p: Dictionary = find(product_id)
    if p.is_empty():
        return false
    if str(p["kind"]) == "subscription":
        return not subscription_active(ledger, product_id, now if now >= 0 else int(Time.get_unix_time_from_system()))
    return str(p["kind"]) == "consumable" or not has_purchase(ledger, product_id)


# ---- subscriptions (74.0) ----
# Each purchase or renewal is a ledger entry, active for PASS_SECONDS from its time.
static func subscription_ends(ledger: Array, product_id: String) -> int:
    var ends := 0
    for e in ledger:
        if typeof(e) == TYPE_DICTIONARY and str(e.get("product", "")) == product_id:
            ends = maxi(ends, int(e.get("time", 0)) + PASS_SECONDS)
    return ends


static func subscription_active(ledger: Array, product_id: String, now: int) -> bool:
    return subscription_ends(ledger, product_id) > now


# How many ad skips are left today: none without an active pass.
static func skips_left(state: Dictionary, ledger: Array, today: String, now: int) -> int:
    if not subscription_active(ledger, PASS, now):
        return 0
    var used: int = int(state.get("skips", 0)) if str(state.get("skip_day", "")) == today else 0
    return maxi(0, SKIPS_PER_DAY - used)


# "ok", "none" (no pass or no skips left) or "cap" (the day's ads are used up). Skips don't wait between ads.
static func check_skip(state: Dictionary, ledger: Array, today: String, now: int) -> String:
    if skips_left(state, ledger, today, now) <= 0:
        return "none"
    if ads_left(state, today) <= 0:
        return "cap"
    return "ok"


# A skip uses one skip and counts as one of the day's ads.
static func record_skip(state: Dictionary, today: String) -> Dictionary:
    var out: Dictionary = state.duplicate()
    out["day"] = today
    out["count"] = ads_today(state, today) + 1
    out["skip_day"] = today
    out["skips"] = (int(state.get("skips", 0)) if str(state.get("skip_day", "")) == today else 0) + 1
    return out


# Adds a purchase to the ledger. Returns false (and changes nothing) for an unknown product, a repeated transaction id, or an owned one-time product.
static func record(ledger: Array, product_id: String, tx: String, now: int) -> bool:
    if tx == "" or find(product_id).is_empty() or has_transaction(ledger, tx) or not can_buy(product_id, ledger, now):
        return false
    ledger.append({"product": product_id, "tx": tx, "time": now})
    return true


# Which one-time products the store reports as owned but the save does not know about yet. Unknown ids and consumables are ignored.
# A subscription the store reports is restored when the save doesn't have it running.
static func restore_plan(store_owned: Array, ledger: Array, now: int = -1) -> Array:
    var plan: Array = []
    for id in store_owned:
        var p: Dictionary = find(str(id))
        if p.is_empty() or plan.has(str(id)):
            continue
        if str(p["kind"]) == "subscription":
            if can_buy(str(id), ledger, now):
                plan.append(str(id))
            continue
        if str(p["kind"]) != "non_consumable" or has_purchase(ledger, str(id)):
            continue
        plan.append(str(id))
    return plan


# The cosmetics that the recorded one-time purchases unlock: [{"kind": ..., "id": ...}, ...].
static func purchased_looks(ledger: Array) -> Array:
    var looks: Array = []
    for p in PRODUCTS:
        if has_purchase(ledger, str(p["id"])):
            looks.append_array(p.get("unlocks", []))
    return looks


static func is_supporter(ledger: Array) -> bool:
    return has_purchase(ledger, "supporter")


# ---- rewarded ads ----
# state = {"day": "2026-11-16", "count": 3, "last": unix seconds}

static func ads_today(state: Dictionary, today: String) -> int:
    return int(state.get("count", 0)) if str(state.get("day", "")) == today else 0


static func ads_left(state: Dictionary, today: String) -> int:
    return maxi(0, AD_DAILY_CAP - ads_today(state, today))


# "ok", "cap" (daily limit reached) or "cooldown" (too soon after the last ad).
static func check_ad(state: Dictionary, today: String, now: int) -> String:
    if ads_left(state, today) <= 0:
        return "cap"
    if int(state.get("last", 0)) > 0 and now - int(state.get("last", 0)) < AD_COOLDOWN_S and now >= int(state.get("last", 0)):
        return "cooldown"
    return "ok"


static func record_ad(state: Dictionary, today: String, now: int) -> Dictionary:
    var out: Dictionary = state.duplicate()
    out["day"] = today
    out["count"] = ads_today(state, today) + 1
    out["last"] = now
    return out


static func ad_status_text(status: String) -> String:
    match status:
        "cap":
            return "You have watched all %d bonus ads for today. Come back tomorrow!" % AD_DAILY_CAP
        "cooldown":
            return "Please wait a moment before the next bonus ad."
    return ""


# Coins for watching an ad after a round: the same as the round paid, within limits.
static func bonus_for(reward: int) -> int:
    if reward <= 0:
        return 0
    return clampi(reward, BONUS_MIN, BONUS_MAX)


# ---- loading a save: never trust the file ----

static func clean_ledger(raw) -> Array:
    var out: Array = []
    if typeof(raw) != TYPE_ARRAY:
        return out
    for e in raw:
        if typeof(e) != TYPE_DICTIONARY:
            continue
        var product: String = str(e.get("product", ""))
        var tx: String = str(e.get("tx", ""))
        if find(product).is_empty() or tx == "" or has_transaction(out, tx):
            continue
        if str(find(product)["kind"]) == "non_consumable" and has_purchase(out, product):
            continue
        out.append({"product": product, "tx": tx, "time": int(e.get("time", 0))})
    return out


static func clean_ad_state(raw) -> Dictionary:
    if typeof(raw) != TYPE_DICTIONARY:
        return {}
    return {"day": str(raw.get("day", "")), "count": maxi(0, int(raw.get("count", 0))), "last": maxi(0, int(raw.get("last", 0))), "skip_day": str(raw.get("skip_day", "")), "skips": maxi(0, int(raw.get("skips", 0)))}
