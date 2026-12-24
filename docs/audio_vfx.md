# Sound, music and visual effects

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Mix

Route Music, Ambience, SFX, Combat, Dialogue and UI into Master. Use 48 kHz WAV masters, short mono positional cues and compressed stereo streams for long beds. Start world attenuation at 4 m and cull at 40 m from camera focus. Keep UI and dialogue centred. Pool 32 world voices. Steal distant low priority sounds before warnings. Test volume controls independently.


| Cue | Trigger | Variants / length | Bus and initial trim | Limit and matching effect |
|---|---|---|---|---|
| SEL | select group | 4 × 1 s | Dialogue −6 dB | one leader line per second, selection ring |
| GO | accepted move | 3 × 0.6 s | Dialogue −8 dB | one per group, ground chevron |
| AXE | axe contact | 5 × 0.35 s | SFX −14 dB | 4, six ochre chips for 0.4 s |
| PICK | rock contact | 4 × 0.3 s | SFX −14 dB | 4, three amber sparks for 0.15 s |
| BUILD | hammer contact | 4 × 0.4 s | SFX −16 dB | 4, dust at base |
| SHOT | arrow release | 3 × 0.25 s | Combat −12 dB | 6, thin trail 0.1 s |
| HIT | weapon impact | 6 × 0.35 s | Combat −10 dB | 8, two metal flecks |
| FALL | structure death | 3 × 2 s | Combat −8 dB | 2, 36 rubble particles 1.4 s |
| BANK | near river | 2 × 40 s loop | Ambience −22 dB | one crossfade, ripple |
| WARN | attack on home | 2 × 1 s | UI −5 dB | 10 s cooldown, outlined map ping |
| DONE | research ends | 1 × 0.6 s | UI −9 dB | one, stamp beside age |

Vary impact pitch by ±4 percent. Do not vary speech pitch. Hide hostile effects and sounds outside permitted visibility. Use pooled particles and unlit textured quads without dynamic lights. Cap visible particles at 1500 and omit minor debris beyond 30 m. Keep rings and objective markers on low settings. Fire and smoke appear below one-third building HP and stop on repair.

## Original soundtrack brief

Menu uses a spare plucked texture over a 90 s loop around 72 BPM. Settlement uses soft reeds and low hand percussion for 180 s at 84 BPM. Add a rhythmic layer at the next phrase after three hostile hits within five seconds. Add low drums for ten engaged units. Return to peace after 20 s quiet with a four-second fade. Keep layers time-aligned and test 10 loops for seams. Use brighter reeds for League and dry struck wood for Compact.

On result stop combat layers and play a short 8 s victory or subdued 6 s defeat cue. Allow music off without muting warnings. Commission original recordings or track licenses before shipping. These are production briefs only. No audio files are included.
