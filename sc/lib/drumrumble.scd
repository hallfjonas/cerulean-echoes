// Column code of the drum machine's rumble (drummachine.scd): as drumvoice.scd, in a longer, darker room of its own (orbit 3).
(
states: (room: 0, echo: 0),
strip: (orbit: 3, roomR: \room, echoSend: \echo),
// asked at level 0 too, so the steps and the playhead go on while a track is silent
gate: false,
notes: { |col, k| col[\ce].dmNotes(col, k) }
)
