# Phase 59: Monetization (mock providers)

**Status:** written, not run in Godot. Static checks only. Run `RUN_TESTS.bat` and send `monetization.log` if it fails.

## What is in
- `scripts/monetization_rules.gd`: pure rules. Product catalogue (3 coin packs, 1 one-time Supporter Pack), purchase ledger (idempotent by transaction id), restore plan, rewarded-ad limits (8 a day, 30 s apart), bonus amount, save cleaning.
- `scripts/monetization.gd`: `MockStore` and `MockAds` behind a callback interface. Modes ok / cancel / pending / error / no_fill let tests and dev exercise every path.
- `scripts/main.gd`: Coin Store page (Shop > COIN STORE), free-coins ad, optional "WATCH AN AD" bonus on results (matches the round's coins, 5 to 200), Settings > About > PURCHASES > RESTORE, and `purchase_ledger` / `ad_state` in the save file.
- `tests/monetization_test.gd`, RUN_TESTS line, TEST_GUIDE section.

## Rules of the design
- Coins only buy cosmetics. Nothing pay-gated affects gameplay or difficulty.
- Ads are always optional and rewarded. No interstitials.
- A restore returns one-time items and never pays their coins again.
- Prices shown are labelled TEST. No money moves.

## Before release (not done)
1. Replace `MockStore` / `MockAds` with real providers (Google Play Billing, StoreKit, an ad network) implementing the same methods. Real answers arrive asynchronously; the UI already uses callbacks.
2. Verify purchases server-side or with the store's receipt check; the local ledger is not tamper-proof.
3. Create the products in each store with the ids in `PRODUCTS`; set real prices.
4. Fill `PRIVACY_URL` and `TERMS_URL`; add ad consent / age-gate (COPPA/GDPR) as the networks require.
5. Android: add the billing and ad permissions in the export preset.
