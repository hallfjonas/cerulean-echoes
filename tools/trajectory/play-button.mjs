// What the Play button does now: 'play' (load the picked track), 'pause' or 'resume' (the track that is loaded). DOM-free;
// player.html draws the button and acts on it. Another track picked than the loaded one makes it Play again, so a pick
// plus Play switches tracks. picked is '' on a page without a picker: the button then stays with the loaded track.
export const playAction = ({ transport, playingId, picked }) => {
  if (transport === 'stopped' || (picked && picked !== playingId)) return 'play'
  return transport === 'playing' ? 'pause' : 'resume'
}
