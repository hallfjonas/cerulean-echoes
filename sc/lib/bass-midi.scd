// Optional monophonic output for a track's authored bass phrase. Audio remains on the synth's line output.
(
~ce.bassMidiChannel = 0;
~ce.bassMidiEpoch = 0;
~ce.bassMidiDestinations = { |self| if(MIDIClient.initialized) { MIDIClient.destinations } { [] } };
~ce.bassMidiOpen = { |self, destination, ports|
	var out = if(thisProcess.platform.name == \osx) {
		MIDIOut.new(ports.indexOf(destination), destination.uid)
	} {
		MIDIOut.newByName(destination.device, destination.name)
	};
	out.latency = 0;
	out
};
~ce.bassMidiSchedule = { |self, when, fn| SystemClock.schedAbs(when, fn) };
~ce.bassMidiColumn = { |self| var track = self.track ? (), slot = track[\bassMidiSlot];
	if(slot.notNil) { track[\columns][slot] }
};
~ce.bassMidiRelease = { |self|
	self.bassMidiNote !? { |note|
		self.bassMidiNote = nil;
		{ note[\out].noteOff(note[\channel], note[\pitch], 0) }.try
	}
};
~ce.bassMidiFlush = { |self|
	self.bassMidiEpoch = self.bassMidiEpoch + 1;
	self.bassMidiRelease
};
~ce.bassMidiState = { |self|
	var column = self.bassMidiColumn;
	(supported: column.notNil, available: column !? { |c| (c[\colCode] ? ())[\bassMidi] == true } ? false,
		output: self.bassMidiWanted ? "", channel: self.bassMidiChannel + 1,
		connected: self.bassMidiOut.notNil, ports: self.bassMidiUiPorts ? [])
};
~ce.uiBassMidi = { |self, force = false|
	if(self.uiOn) {
		var state = self.toJSON(self.bassMidiState);
		if(force or: { state != self.bassMidiLastUi }) {
			self.bassMidiLastUi = state;
			self.uiSend('/ce/bassmidi', state)
		}
	}
};
~ce.refreshBassMidi = { |self|
	if(self.bassMidiColumn.notNil and: { self.bassMidiDisabled != true }) {
		var ports = self.bassMidiDestinations, target = ports.detect { |p| p.uid.asString == self.bassMidiWanted };
		self.bassMidiUiPorts = ports.collect { |p|
			(id: p.uid.asString, name: if(p.device == p.name) { p.name } { p.device ++ " / " ++ p.name })
		}.sort { |a, b| a[\name] < b[\name] };
		if(target.isNil or: { self.bassMidiOut.isNil }) {
			if(self.bassMidiOut.notNil) { self.bassMidiFlush; self.bassMidiOut = nil };
			target !? { |dest|
				self.bassMidiOut = { self.bassMidiOpen(dest, ports) }.try { nil };
				self.bassMidiOut !? { |out| { out.allNotesOff(self.bassMidiChannel) }.try }
			}
		};
		self.uiBassMidi
	}
};
~ce.setBassMidi = { |self, port, channel|
	if(port != self.bassMidiWanted or: { channel != self.bassMidiChannel }) {
		var samePort = port == self.bassMidiWanted;
		self.bassMidiFlush;
		if(samePort.not) { self.bassMidiOut = nil };
		self.bassMidiWanted = port;
		self.bassMidiChannel = channel;
	};
	self.refreshBassMidi
};
// A note retains its own output and channel. Pending callbacks are invalidated on pause or route changes.
~ce.bassMidiPlay = { |self, column, note, at, hold, level|
	var epoch = self.bassMidiEpoch;
	var ticket = (out: self.bassMidiOut, channel: self.bassMidiChannel, pitch: note[\midi].round.asInteger.clip(0, 127));
	var velocity = (45 + (80 * ((note[\amp] ? 0.3) * level * 4).clip(0, 1))).round.asInteger;
	self.bassMidiSchedule(at, {
		if(epoch == self.bassMidiEpoch and: { self.mixGain(self.track, column[\slot]) > 0 } and: {
			self.noteLevel(column[\stemName], nil) > 0
		}) {
			self.bassMidiRelease;
			{
				ticket[\out].noteOn(ticket[\channel], ticket[\pitch], velocity);
				self.bassMidiNote = ticket;
				self.bassMidiSchedule(at + hold, { if(self.bassMidiNote === ticket) { self.bassMidiRelease }; nil })
			}.try { self.bassMidiFlush; self.bassMidiOut = nil; self.uiBassMidi }
		};
		nil
	})
};
// True means this step goes to the hardware. The designated voice of a layered bass onset gives its MIDI pitch.
~ce.routeBassMidi = { |self, stem, notes, bps, latency, now|
	if(self.bassMidiOut.notNil) {
		var column = self.bassMidiColumn;
		if(column.notNil and: { column[\stemName] == stem } and: { (column[\colCode] ? ())[\bassMidi] == true }) {
			var n = notes.detect { |e| e[\bassMidi] == true and: { e[\midi].isNumber } };
			var level = self.noteLevel(stem, nil);
			if(n.notNil and: { level > 0 } and: { self.mixGain(self.track, column[\slot]) > 0 }) {
				self.bassMidiPlay(column, n, now + latency + ((n[\at] ? 0) / (4 * bps)),
					((n[\hold] ? 1) / (4 * bps) * 0.9).clip(0.015, 2), level)
			};
			true
		} { false }
	} { false }
};
)
