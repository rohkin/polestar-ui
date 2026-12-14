-- A step queued with ns.AfterLogin that errors (core-login-error): queued as the login starts, after every file loaded.
local login = stub.login
function stub.login(...)
	PolestarUI.AfterLogin(function() error("a login step failed") end)
	return login(...)
end
