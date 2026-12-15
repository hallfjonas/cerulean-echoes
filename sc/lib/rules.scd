// Rules (.claude/epics/automations-rules): parts of the track listen to each other. The engine emits an event when a
// change lands at its bar line; a rule listening for it runs its action in the same bar. Events (what lands):
//   macro-start, macro-end   a macro began / ended (source: its name; macro-end carries `natural`)
//   drop                     Break went back on the one (source: break)
//   pattern                  a column's pattern stepped at the bar (source: the slot; `pattern`: its name)
//   chapter                  Chapter switched at its phrase (source: the chapter's name)
//   mute, solo               a press took effect at the bar (source: the slot; `now`: muted / soloed now)
//   swap                     a stem took over a slot (source: the slot; `ref`: the stem)
//   every                    every n bars (a rule's `every`; source: n)
// A rule runs at most once per bar, so its own action cannot start it again and a loop (A starts B starts A) is cut
// at the second firing; rules on one event run in the order they were added. Only changes that land are emitted: a
// press taken back before its bar emits nothing. A rule's action moves controls through bindings, which a hand beats.
(
~ce.ruleEvents = ['macro-start', 'macro-end', 'drop', 'pattern', 'chapter', 'mute', 'solo', 'swap', 'every'];
~ce.ruleReset = { |self| self.rules = List[]; self.ruleNext = 1 };
~ce.ruleReset;

// A rule from its spec: (on: an event, from: a source or nil for any, every: n bars when on is 'every', act: { |event| })
// → the rule, or a String: why not
~ce.ruleAdd = { |self, spec|
	var on = spec[\on].asSymbol, rule;
	case
	{ self.ruleEvents.includes(on).not } { "no event '%': %".format(on, self.ruleEvents.join(", ")) }
	{ on == 'every' and: { (self.bindNum(spec[\every]) ? 0) < 1 } } { "every needs bars, 1 or more" }
	{ spec[\act].isFunction.not } { "a rule needs an action" }
	{ rule = (id: self.ruleNext, on: on, from: spec[\from] !? { |f| f.asString }, every: self.bindNum(spec[\every]),
			act: spec[\act], bar: -1, fired: 0);
		self.ruleNext = self.ruleNext + 1;
		self.rules.add(rule);
		rule } };
~ce.ruleRemove = { |self, rule| self.rules.remove(rule) };
// the bar the bar clock is in
~ce.ruleBar = { |self| self.bindK.max(0) div: 16 };
// run a rule unless it has run this bar
~ce.ruleFire = { |self, rule, event|
	if(rule.bar >= event.bar) { false } {
		rule.bar = event.bar; rule.fired = rule.fired + 1;
		self.logEvent(\rule, "% on % % bar %".format(rule.id, event.on, event[\source] ? "", event.bar));
		rule[\act].(event);
		true } };
// an event landed (on: its name, source: who, extra: an Event of more fields) → how many rules ran
~ce.ruleEmit = { |self, on, source, extra|
	var event = (on: on.asSymbol, source: source !? { |s| s.asString }, bar: self.ruleBar), ran = 0;
	extra !? { |e| event.putAll(e) };
	self.logEvent(\event, "% %".format(event.on, event[\source] ? ""));
	self.rules.copy.do { |rule|
		if(rule.on == event.on and: { rule.from.isNil or: { rule.from == event[\source] } } and: { self.ruleFire(rule, event) }) {
			ran = ran + 1 } };
	ran };
// at a bar line (bindTick): the rules that listen every n bars
~ce.ruleEveryBar = { |self| var bar = self.ruleBar;
	self.rules.copy.do { |rule|
		if(rule.on == 'every' and: { bar % rule[\every].asInteger == 0 }) {
			self.ruleFire(rule, (on: 'every', source: rule[\every].asString, bar: bar)) } } };
)
