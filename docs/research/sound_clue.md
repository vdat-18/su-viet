# Nghe va doan (sound_clue): sources and confidence

Status: AI draft, "Ban nhap, can giao vien kiem tra". No new audio, no new historical claim: every fact is
copied in meaning from data already in the game (checked by tests/sound_clue_tests.gd, test_facts_in_data).

| Item | Audio file (existing) | Fact shown | Where it already is in src/data | Label | Confidence |
|---|---|---|---|---|---|
| drum | assets/audio/cue_drum.wav (era cue of "dung nuoc" stories, ui/story.gd) | Dong Son bronze drums: cast in bronze, many-pointed star, used at festivals and ceremonies | instruments.json, trongdong | true | high (already reviewed data) |
| flute | cue_flute.wav (other eras' story cue) | bamboo tube with holes, clear soft sound | instruments.json, saotruc | true | high |
| stake | sfx_stake.wav | 938: Ngo Quyen used tide and hidden stakes vs the invading fleet on the Bach Dang | episodes/ep11_bachdang938.json | true | high |
| splash | sfx_splash.wav | Bach Dang river mouth is tidal | episodes/ep11_bachdang938.json | true | high |
| shoot | sfx_shoot.wav | Co Loa citadel is real; the magic crossbow and My Chau are legend | cause_effect.json, episodes | legend | high |

Caveats
- The sounds are the game's own synthesised effects/cues, not field recordings. Item names are NOT claimed to
  match how the game uses each sound: the screen says these are the game's own effects and the pupil should match
  each to the most likely meaning (snd_sound_note). The stake item is named "a heavy thud (like driving a stake)";
  its fact line keeps only the verified Bach Dang 938 fact, not a claim about the sound.
- Auto text mode: cues follow the music volume, effects follow the sfx volume (src/core/sfx.gd), so text mode is on
  by default when the game is muted, web audio is locked, or EITHER volume is 0; the snd_auto_note hint shows then.
- Text-mode descriptions were written from measurements of the files (length, pitch, decay), not guessed:
  cue_drum 3.4 s, low (~150 Hz) beats fading out; cue_flute 3.6 s steady ~440 Hz tone; sfx_stake 0.25 s low
  thud; sfx_splash 0.5 s noisy hiss fading fast; sfx_shoot 0.12 s dry snap.
- No second web source was needed because no fact is new. A teacher should still review wording.
