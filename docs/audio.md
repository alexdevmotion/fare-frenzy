# Radio Sol

Port Sol’s pirate station plays three original tracks while you drive. **V** advances the playlist. The final ten seconds of a timed fare bring in the faster arrangement. **M** mutes the game.

| Track | Where it plays | Tempo |
|---|---|---|
| [Off the Clock](../audio/title.ogg) | Title and garage | 112 BPM |
| [Pier Pressure](../audio/play.ogg) | Brass, organ and offbeat guitar | 142 BPM |
| [Night Ferry](../audio/ferry.ogg) | Synths, broken chords and a four-on-the-floor beat | 116 BPM |
| [No Small Print](../audio/local.ogg) | Garage rock with a half-time break | 163 BPM |
| [Last Orders](../audio/rush.ogg) | Fare deadline | 169 BPM |

The [synthesizer and scores](../tools/compose.py) render the music, game cues and car sounds from oscillators and filtered noise. No samples or streaming services are used. The four car layers respond to gear changes, acceleration, slipping tires, air speed and boost. All sounds are included in the repository.

## Rebuilding the audio

Use a virtual environment outside the Godot project. The following commands are for macOS or Linux, starting at the repository root.

```sh
python3 -m venv ../fare-synth
../fare-synth/bin/python -m pip install numpy scipy soundfile
../fare-synth/bin/python tools/compose.py
godot --headless --path . --import
```

The packaged audio was generated with Python 3.14, NumPy 2.5.5, SciPy 1.18.1 and SoundFile 0.14.0. The game has no Python dependency. Rebuilding the files writes into `audio/` and may yield different compressed bytes with another codec version.
