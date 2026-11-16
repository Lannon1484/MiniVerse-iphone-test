# Phase 41 - Shop redesign: the Treasure Market

## What changed
- New banner (`shop_banner.png`), a wallet strip (coin icon, coins, OWNED x / y across all categories) and a gold-edged message box for purchase results.
- **Landing page**: four illustrated category tiles (Themes, Avatars, Effects, Frames & Badges) with owned counts. Frames & Badges opens Profile > Customize, as before.
- **Category page**: tab row (Themes / Avatars / Effects), an ALL / OWNED / AVAILABLE filter, and a 2-column grid of item cards.
  Each card has a preview picture, name, description, price (coin icon) and one button: BUY / EQUIP / EQUIPPED / UNLOCK AT LEVEL n.
  The equipped item gets a gold border and an EQUIPPED ribbon.
- New pictures: `shop_cat_*.png`, `shop_theme_<id>.png` (a mini menu in each theme colour), `shop_effect_<id>.png` (tools/gen_art_shop.py).
- Rules in `scripts/shop_rules.gd` (item state, button/price text, filters, owned counts).
- Purchases are unchanged (`_shop_purchase`, `_avatar_purchase`, `_effect_purchase`). The shop message is cleared when you switch category.

## Adding items later
Add the item to SHOP_THEMES / SHOP_AVATARS / SHOP_EFFECTS, then draw its preview picture
(themes: add the id and colour to THEMES in tools/gen_art_shop.py and rerun it). A missing picture just leaves the preview box empty.

## Not verified
Nothing was run in Godot. Only the static check and approximate image mocks were used.
