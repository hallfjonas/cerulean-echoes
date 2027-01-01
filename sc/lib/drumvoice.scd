// Column code of every track of a drum machine (drummachine.scd): its hits and its sound come from ~ce.dmNotes.
(
states: (room: 0, echo: 0),
strip: (orbit: 1, roomR: \room, echoSend: \echo),
// asked at level 0 too, so the steps and the playhead go on while a track is silent
gate: false,
notes: { |col, k| col[\ce].dmNotes(col, k) }
)
