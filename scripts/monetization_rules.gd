extends RefCounted
# Phase 59: pure monetization rules (no UI, no SDK) so they can be tested. Used with the mock providers in monetization.gd.
# Principles: nothing here changes gameplay or difficulty; coins only buy cosmetics; every ad is optional and rewarded; a purchase can
# never be granted twice (transaction ids are remembered); one-time products can be restored but never re-pay their coins.

const PRODUCTS := [
    {"id": "coins_small", "name": "Pocket of Coins", "kind": "consumable", "coins": 500, "mock_price": "$0.99", "blurb": "A handful of coins for a new look."},
    {"id": "coins_medium", "name": "Bag of Coins", "kind": "consumable", "coins": 1400, "mock_price": "$2.99", "blurb": "Our most popular pack. 40% more than the pocket."},
    {"id": "coins_large", "name": "Chest of Coins", "kind": "consumable", "coins": 3200, "mock_price": "$5.99", "blurb": "Best value. Plenty for a whole new collection."},
    {"id": "supporter", "name": "Supporter Pack", "kind": "non_consumable", "coins": 1500, "mock_price": "$4.99", "blurb": "One time only. 1,500 coins and a thank-you from the studio. Restorable."}
]

const AD_DAILY_CAP := 8
const AD_COOLDOWN_S := 30
const FREE_COINS_AD := 50
const BONUS_MIN := 5
const BONUS_MAX := 200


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


# A one-time product that is already owned cannot be bought again.
static func can_buy(product_id: String, ledger: Array) -> bool:
    var p: Dictionary = find(product_id)
    if p.is_empty():
        return false
    return str(p["kind"]) == "consumable" or not has_purchase(ledger, product_id)


# Adds a purchase to the ledger. Returns false (and changes nothing) for an unknown product, a repeated transaction id, or an owned one-time product.
static func record(ledger: Array, product_id: String, tx: String, now: int) -> bool:
    if tx == "" or find(product_id).is_empty() or has_transaction(ledger, tx) or not can_buy(product_id, ledger):
        return false
    ledger.append({"product": product_id, "tx": tx, "time": now})
    return true


# Which one-time products the store reports as owned but the save does not know about yet. Unknown ids and consumables are ignored.
static func restore_plan(store_owned: Array, ledger: Array) -> Array:
    var plan: Array = []
    for id in store_owned:
        var p: Dictionary = find(str(id))
        if p.is_empty() or str(p["kind"]) != "non_consumable" or has_purchase(ledger, str(id)) or plan.has(str(id)):
            continue
        plan.append(str(id))
    return plan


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
    return {"day": today, "count": ads_today(state, today) + 1, "last": now}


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
    return {"day": str(raw.get("day", "")), "count": maxi(0, int(raw.get("count", 0))), "last": maxi(0, int(raw.get("last", 0)))}
