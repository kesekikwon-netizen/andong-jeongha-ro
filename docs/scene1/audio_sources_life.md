# Scene 1 Audio Sources Log (Lane: `life`)

All audio assets used by `src/shared/Audio/*` and `src/client/Audio/*` use the modern Roblox **Audio API** (`AudioPlayer`, `AudioEmitter`, `AudioListener`, `AudioDeviceOutput`, `AudioFader`, `AudioEqualizer`, `AudioReverb`, `Wire`).

**Provenance Policy (`verdict_life_1`):**
- **100% verified official libraries only** (`ProSoundEffects` via Roblox Creator Store Free, plus `Roblox` engine built-in fallback).
- **0 unverified user uploads.** All previously flagged user uploads (`Diman_x86` / `98292182866245` / `87317279194053`, `Dima63945`, `YuvoNet`, `StarWithABlox`) were completely removed and replaced with `ProSoundEffects` foley assets shaped by per-surface `AudioEqualizer` + gated playback window.
- **Studio Playback Verification:** Because lane `life` has read-only Studio access (`ORDER.yaml`), `AudioPlayer.IsReady` and `TimeLength > 0` runtime playback verification in Studio is requested from lane `integ` (see `REPORT.yaml -> requests`). Creator Store metadata durations are logged below.

| Key | Asset ID | Name | Creator | License | Catalog Duration | Studio IsReady / TimeLength | Usage |
|---|---|---|---|---|---|---|---|
| `streetQuiet` | `rbxassetid://9117064941` | Neighborhood Quiet Suburbs Happy Birds 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 115.5 s | `pending_integ` | Quiet residential street bed |
| `birdsMorning` | `rbxassetid://9116970949` | Morning Forest Birds 6 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 75.2 s | `pending_integ` | Morning/day neighbourhood birds |
| `nightCrickets` | `rbxassetid://9112765439` | Crickets Varispeed 2 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 51.0 s | `pending_integ` | Evening/night crickets |
| `windLeaves` | `rbxassetid://9116258071` | Leaves Rustle Wind Blowing Through Trees 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 75.8 s | `pending_integ` | Breeze through street trees |
| `farTraffic` | `rbxassetid://9112771906` | Distant Traffic 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 27.0 s | `pending_integ` | 3D far arterial traffic wash |
| `wireHum` | `rbxassetid://9112889082` | Transformer Hum 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 36.0 s | `pending_integ` | 3D utility pole / wire hum |
| `shopDoorBell` | `rbxassetid://9119081659` | Shop Door Bell Small Ceramic Teapot 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 4.4 s | `pending_integ` | 3D shop entrance door chime |
| `shopDoorChime` | `rbxassetid://9125491820` | Door Chimes Various Tone Sequences Door Bell 12 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 4.9 s | `pending_integ` | 3D shop/academy chime |
| `schoolBell` | `rbxassetid://9118780128` | School Bell Exterior Junior High 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 32.8 s | `pending_integ` | 3D school bell at Korean school hours |
| `schoolKids` | `rbxassetid://9114295858` | Elementary School Playground 2 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 45.2 s | `pending_integ` | 3D schoolyard children at arrival/lunch/dismissal |
| `stepPavingA` | `rbxassetid://9114523629` | Foot Stomp 7 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 0.9 s (0.22 s gate) | `pending_integ` | Footstep: asphalt / sidewalk paving |
| `stepPavingB` | `rbxassetid://9114523345` | Foot Stomp 3 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 0.9 s (0.22 s gate) | `pending_integ` | Footstep: sidewalk paving variation |
| `stepDirtA` | `rbxassetid://9118686853` | Rocks Dirt Impacts In Ground 30 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 0.5 s (0.24 s gate) | `pending_integ` | Footstep: schoolyard dirt / unpaved lot |
| `stepGrassA` | `rbxassetid://9116258071` | Leaves Rustle Wind Blowing Through Trees 1 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 75.8 s (0.20 s gate) | `pending_integ` | Footstep: grass / planter strip |
| `stepWoodA` | `rbxassetid://9126267420` | Wood Hit Giant Wood Beam Dull Thuds Knocks 11 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 0.9 s (0.20 s gate) | `pending_integ` | Footstep: indoor floor / wood |
| `stepWoodB` | `rbxassetid://9126267607` | Wood Hit Giant Wood Beam Dull Thuds Knocks 12 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 0.8 s (0.20 s gate) | `pending_integ` | Footstep: indoor floor variation |
| `stepMetalA` | `rbxassetid://9119915468` | Tap Dance Metal Taps 2 (SFX) | ProSoundEffects | Roblox Creator Store Free (Pro Sound Effects) | 3.2 s (0.16 s gate) | `pending_integ` | Footstep: drain grating / metal ramp |
| `stepFallback` | `rbxasset://sounds/action_footsteps_plastic.mp3` | Roblox Built-in Footstep | Roblox | Roblox Engine Built-in | 0.5 s | `built-in` | Offline/fallback footstep |
