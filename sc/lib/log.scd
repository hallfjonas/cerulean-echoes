// Events for the player's event log (tools/trajectory/event-log.mjs): ~ce.logEvent(kind, text) sends /ce/log to the
// player, which stores it as { src: sc, kind, text, k } (k = the bar clock's 16th) next to the server's and the page's.
// Nothing is sent while the UI is off (tests, renders).
(
~ce.logEvent = { |self, kind, text| self.uiSend('/ce/log', kind.asString, text.asString,
	(TempoClock.default.beats * 4).floor.asInteger) };
)
