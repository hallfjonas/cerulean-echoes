// Device roles belong to the controller setup. Tracks declare the stems a Drums controller can reach.
(
~ce.drumPorts = Set[];
~ce.drumButtons = ();
~ce.drumKnobKeys = [\activity, \tone, \space];
~ce.drumReady = { |self| (self.track ? ())[\drumReady] == true };
~ce.drumRole = { |self, uid| self.drumPorts.includes(uid) };
~ce.setDrumController = { |self, uid|
	self.drumController = uid;
	self.refreshDrumPorts;
	self.uiPorts
};
~ce.refreshDrumPorts = { |self|
	var previous = self.drumPorts, next = Set[], groups, assigned;
	if(self.drumReady and: { self.drumController.notNil }) {
		groups = self.lcInputGroups.select { |group|
			group[\name].containsi("LCXL3 Auto").not and: { group[\ports].any { |uid|
				self.midiPorts[uid][\driver] != 'lcxl3-daw' or: {
					self.lcDaw[uid] !? { |st| st.state == \on } ? false }
			} }
		};
		assigned = groups.detect { |group| group[\id] == self.drumController };
		if(groups.size >= 2 and: { assigned.notNil }) { next.addAll(assigned[\ports]) }
	};
	self.drumPorts = next;
	previous.difference(next).union(next.difference(previous)).do { |uid|
		self.lcRaw.removeAt(uid);
		self.caught.removeAt(uid);
		self.pickRaw.removeAt(uid);
		self.drumButtons.removeAt(uid);
		if(self.midiPorts[uid].notNil) { self.driverFor(uid) !? { |d| d.repaint(self, uid) } }
	}
};
~ce.drumSlots = { |self| (self.track ? ())[\drumSlots] ? [] };
~ce.drumVariant = { |self, column|
	self.drumSlots.at(column - 1) !? { |slot| self.track.inst.bySlot[slot] }
};
~ce.drumNames = { |self| (1..8).collect { |column| self.drumVariant(column) !? { |v| v[\name] } ? "" } };
~ce.drumKnob = { |self, num|
	var column = num - 12, row = (column - 1) div: 8, key = self.drumKnobKeys[row];
	var variant = self.drumVariant(((column - 1) % 8) + 1);
	variant !? { |v| self.instPerformanceControl(v, key) !? { |ctl|
		(label: ctl[\label] ? self.instPerformanceLabels[key] ? self.instEditLabels[key],
			variant: v, control: ctl, value: self.instControlValue(ctl))
	} }
};
~ce.drumFader = { |self, num| self.drumVariant(num - 4) !? { |v|
	(label: "Volume", variant: v, value: self.patchValues[self.instVolumeId(v)])
} };
~ce.drumHardware = { |self, num| if(num <= 12) { self.drumFader(num) } { self.drumKnob(num) } };
~ce.drumControl = { |self, uid, val, num|
	var k = ((num - 5) % 48) + 5, send = self.instSend;
	if(num.inclusivelyBetween(5, 100)) {
		case
		{ k.inclusivelyBetween(5, 12) } {
			self.drumFader(k) !? { |f|
				var id = self.instVolumeId(f[\variant]), key = ("drum." ++ id).asSymbol;
				self.pickup(uid, key, val / 127, f[\value], { self.setPatchParam(id, val / 127, send) })
			}
		}
		{ k.inclusivelyBetween(13, 36) } {
			var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e }, last = raw[k];
			raw[k] = val;
			if(last.notNil and: { last != val }) { self.drumKnob(k) !? { |knob|
				self.instWriteControl(knob[\control], self.knobNext(last, val, knob[\value]), send)
			} }
		}
		{ k.inclusivelyBetween(37, 44) } {
			var buttons = self.drumButtons[uid] ?? { var set = Set[]; self.drumButtons[uid] = set; set };
			if(val == 0) { buttons.remove(k) } {
				if(buttons.includes(k).not) {
					buttons.add(k);
					self.drumVariant(k - 36) !? { |v| self.instToggle(v) };
					self.uiPush
				}
			}
		}
	}
};
~ce.drumFeedbackTo = { |self, uid|
	var st = self.lcDaw[uid], raw;
	if(st.notNil and: { st.state == \on }) {
		raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		(13..36).do { |k|
			var value = (self.drumKnob(k) !? { |info| info[\value] }) ? 0, byte = (value * 127).round.asInteger;
			if(raw[k] != byte) { raw[k] = byte; self.dawKnobSend(st, k, byte) }
		};
		(5..12).do { |k| self.dawTopLed(st, k) }
	}
};
~ce.drumFeedback = { |self| self.drumPorts.do { |uid| self.drumFeedbackTo(uid) } };
)
