--@ title: Core: a login step that errors
--@ roots: PolestarUI
--@ stubs: stub_loginerror.lua
-- One ns.AfterLogin step errors: it is logged, and the other steps and every module still start.
assert(#stub.errors == 1 and tostring(stub.errors[1]):find("a login step failed"), "the error not logged once: " .. tostring(stub.errors[1]))
stub.errors = {}
assert(PolestarUI.modules.spellbook.psStarted and PolestarUI.modules.tooltips.psStarted, "the modules never enabled")
