extends RefCounted
# Phase 59: store and ad providers behind one small interface. Only MOCK providers exist: they charge nothing and show no real ads.
# A real provider (Google Play Billing / StoreKit, an ad network) later implements the same three methods per class:
#   store:  name() -> String,  price_text(product) -> String,  purchase(product_id, done),  restore(done)
#   ads:    name() -> String,  show_rewarded(placement, done)
# Every call reports back through `done(result: Dictionary)`. A real SDK answers later; the mocks answer at once.
#   purchase result: {"ok": true, "transaction_id": "...", "product_id": "..."} or {"ok": false, "error": "cancelled" | "pending" | "error"}
#   restore result:  {"ok": true, "products": ["supporter", ...]} or {"ok": false, "error": "..."}
#   ad result:       {"ok": true, "completed": true | false} or {"ok": false, "error": "no_fill" | "error"}
const Rules = preload("res://scripts/monetization_rules.gd")


class MockStore extends RefCounted:
    var mode := "ok"                 # "ok", "cancel", "pending" or "error" (tests and the dev toggle set this)
    var owned: Array = []            # one-time products this pretend store account owns (what restore returns)
    var counter := 0

    func name() -> String:
        return "TEST MODE: no real money is charged"

    func price_text(product: Dictionary) -> String:
        return "TEST " + str(product.get("mock_price", ""))

    func purchase(product_id: String, done: Callable) -> void:
        var p: Dictionary = Rules.find(product_id)
        if p.is_empty():
            done.call({"ok": false, "error": "error"})
            return
        match mode:
            "cancel":
                done.call({"ok": false, "error": "cancelled"})
            "pending":
                done.call({"ok": false, "error": "pending"})
            "error":
                done.call({"ok": false, "error": "error"})
            _:
                counter += 1
                if str(p["kind"]) in ["non_consumable", "subscription"] and not owned.has(product_id):
                    owned.append(product_id)
                done.call({"ok": true, "transaction_id": "mock-%d-%d" % [Time.get_ticks_usec(), counter], "product_id": product_id})

    func restore(done: Callable) -> void:
        if mode == "error":
            done.call({"ok": false, "error": "error"})
            return
        done.call({"ok": true, "products": owned.duplicate()})


class MockAds extends RefCounted:
    var mode := "ok"                 # "ok", "cancel" (closed early), "no_fill" or "error"

    func name() -> String:
        return "TEST MODE: no real ads"

    func show_rewarded(_placement: String, done: Callable) -> void:
        match mode:
            "cancel":
                done.call({"ok": true, "completed": false})
            "no_fill":
                done.call({"ok": false, "error": "no_fill"})
            "error":
                done.call({"ok": false, "error": "error"})
            _:
                done.call({"ok": true, "completed": true})


var store = MockStore.new()
var ads = MockAds.new()
