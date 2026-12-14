--@ title: Merchant: sell junk on open
--@ roots: PolestarUIMerchant
--@ stubs: stub_npc.lua, stub_merchant.lua
--@ saved: PolestarUIDB = { bags = { sellJunk = true } }
-- With "Sell junk at vendors" (PolestarUIDB.bags.sellJunk) on, the greys go as the vendor opens, through the client's own sell-all-junk (the footer's Sell junk, without asking), once per visit. Not while Polestar's own "Sell grey items" is on (it sells them already), not with nothing to sell, and not with the setting off (the default). Shown last: the vendor after the sale.
local T = Enum.PlayerInteractionType
-- Polestar's own "Sell grey items" (QoL/Vendor.lua; its QoL is not loaded in previews).
local polestarSells = true
Polestar.QoL = Polestar.QoL or {}
Polestar.QoL.On = function(k) return k == "sellJunk" and polestarSells end
stub.interact(T.Merchant)
assert(stub.junkSold == 0, "sold beside Polestar's own selling")
PolestarUIMerchant:Hide()
polestarSells = false
stub.interact(T.Merchant)
assert(stub.junkSold == 1, "junk not sold on open")
assert(not PolestarModal or not PolestarModal:IsShown(), "asked first")
PolestarUIMerchant:Hide()
stub.junk = 0
stub.interact(T.Merchant)
assert(stub.junkSold == 1, "sold with no junk")
PolestarUIMerchant:Hide()
stub.junk = 3
PolestarUIDB.bags.sellJunk = false
stub.interact(T.Merchant)
assert(stub.junkSold == 1, "sold with the setting off")
stub.assertNoErrors()
