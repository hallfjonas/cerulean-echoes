// A log file for debugging on a device (CE_DEBUG_LOG=1): one line per event, "seconds 16th tag text", in logs/<start>.log at
// the repo root (outside git). Without CE_DEBUG_LOG nothing is opened or written.
(
~ce.debugLogFile = nil;
~ce.debugLog = { |self, tag, text|
	if("CE_DEBUG_LOG".getenv == "1") {
		if(self.debugLogFile.isNil) {
			var dir = self.root.dirname +/+ "logs";
			File.mkdir(dir);
			self.debugLogStart = SystemClock.seconds;
			self.debugLogFile = File(dir +/+ (Date.getDate.format("%Y%m%d-%H%M%S") ++ ".log"), "w") };
		self.debugLogFile.write("% % % %\n".format((SystemClock.seconds - self.debugLogStart).round(0.001), self.bindK, tag, text));
		self.debugLogFile.flush } };
)
