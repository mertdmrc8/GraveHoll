# Sound Bible: GraveHoll — Kale Savunması

> **Location**: `design/audio/sound-bible.md`
> **Owned By**: audio-director (`team-audio` skill from Claude-Code-Game-Studios)

## Audio Vision

### Sonic Identity
GraveHoll sounds like a warm, handcrafted medieval castle defense — carved oak, taut bowstrings, heavy siege timber, crackling fire pits, resonant war horns, and clinking gold coins sitting inside a natural stone-and-valley acoustic space. Zero harsh synthetic chiptune beeps; every weapon has physical weight and distinct frequency territory so players read combat effortlessly by ear.

### Audio Pillars
1. **Tactile Medieval Weight**: Every tower shot, boulder impact, and barricade thud carries physical low-mid body and crisp wood/stone/steel transients.
2. **Clean Combat Readability**: Strict per-key concurrency caps, cooldowns, and 3-variant round-robin pools ensure 12 simultaneous towers stay punchy and non-fatiguing.
3. **Dopamine Reward Escalation**: Gold coin clinks, ascending kill-streak chimes, and royal harp/brass fanfares make every kill, merge, and perfect wave deeply gratifying.

---

## Music Direction

### Style & Instrumentation Palette
- **Core Instruments**: Karplus-Strong medieval lute & harp, warm bowed cello/string ensemble, resonant French horns & war horns, deep orchestral war drums & taiko.
- **Avoid**: Harsh raw square waves, piercing high-Q synth buzzes, fatiguing constant cymbals.

### Adaptive Music System
| Game State | Style | Key / Tempo | Transition |
|---|---|---|---|
| Menu / Campaign Map | Peaceful Castle Courtyard Harp, Lute & Warm Strings | D Dorian • 88 BPM | 1.2s Crossfade |
| Active Battle | Driving Medieval March (War Drums, Lute Ostinato, Heroic Brass) | D Minor • 120 BPM | 1.2s Crossfade |
| Boss Wave | Intense Fortress Siege (Thunderous Double Drums, Dark Brass & Strings) | E Phrygian • 134 BPM | 1.2s Crossfade |

---

## Mixing & Bus Hierarchy

| Bus | Send | Effects | Role |
|---|---|---|---|
| `Master` | Output | Limiter (`-1.0 dBTP` ceiling) | True-peak protection |
| `MusicDuck` | `Master` | Dynamic tween dip (`-7.0 dB`) | Ducks music under horns & castle hits |
| `Music` | `MusicDuck` | Smooth 1.2s dual-player crossfade | Stereo orchestral loops |
| `SFX` | `Master` | Gentle Compressor (`-10 dB`, `3:1`) + Subtle Warm Hall Reverb (`wet: 0.14`) | Combat foley & weapons |
| `UI` | `Master` | Clean stereo | Coins, upgrades, cards, menus |

### Concurrency & Anti-Spam Rules
- High-frequency combat keys (`stone_shot`, `fire_shot`, `ice_shot`, `lightning_zap`, `ballista_shot`, `acid_splash`, `hit`, `coin`, `boom`, `seismic_slam`) ship with **3 distinct round-robin variations** (`_01`, `_02`, `_03`) + subtle pitch randomization (`±4%`).
- Minimum per-key cooldown (`45ms–110ms`) prevents simultaneous multi-tower phase cancellation and machine-gun fatigue.
- Target loudness: `-14 LUFS` integrated for music, `-12..-16 LUFS` punchy peaks for SFX, `-1.0 dBTP` true-peak ceiling.
