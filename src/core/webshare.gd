extends RefCounted
## Small web-only helpers (share a result, install as an app). Everything is a no-op off the web.


static func available() -> bool:
	return OS.has_feature("web")


## Opens the phone's share sheet, or copies the text when sharing is not supported. Returns "shared" / "copied" / "".
static func share(text: String) -> String:
	if not available():
		return ""
	var js := "(function(t){ var u = location.href.split('#')[0];" \
		+ " if (navigator.share) { navigator.share({title: document.title, text: t, url: u}).catch(function(){}); return 'shared'; }" \
		+ " if (navigator.clipboard) { navigator.clipboard.writeText(t + ' ' + u); return 'copied'; } return ''; })(%s)" % JSON.stringify(text)
	var r: Variant = JavaScriptBridge.eval(js, true)
	return str(r) if r != null else ""


## True when the browser offered an install prompt (Chrome / Edge / Android); opens it.
static func install() -> bool:
	if not available():
		return false
	var r: Variant = JavaScriptBridge.eval("(function(){ var e = window.__installEv; if (!e) return false; e.prompt(); return true; })()", true)
	return bool(r)


static func can_install() -> bool:
	if not available():
		return false
	return bool(JavaScriptBridge.eval("!!window.__installEv", true))
