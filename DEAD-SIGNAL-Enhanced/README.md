# DEAD SIGNAL — Enhanced PC Prototype

A more atmospheric Godot 4 first-person survival-horror prototype.

## Story
Greybridge went silent after the emergency network began broadcasting a repeating phrase: **"Don't answer the second signal."** Mara, a volunteer radio operator, enters the quarantine district to locate the source. The safe-zone beacon still glows, but infected roam the streets and the signal grows clearer after every wave.

## Included in this build
- First-person movement, mouse look, sprint, weapon viewmodel, firing and reload animation.
- Procedurally assembled infected with simple walk/attack animation.
- Atmospheric sky, fog, directional shadows, street lighting, buildings, windows, debris and abandoned cars.
- Health, ammunition, scavenging, kill counter and escalating waves.
- GitHub Actions workflow for Windows export.

## Run
Install Godot 4.3 or newer, open `project.godot`, then press F6/F5 or Project → Run.

## Build a Windows EXE on GitHub
1. Create a repository and upload the contents of this folder.
2. Open Actions and enable workflows.
3. Run **Build Windows** or push to `main` / `master`.
4. Download `DEAD-SIGNAL-Windows` from the workflow run's Artifacts.

## Honest scope
This is an enhanced playable prototype built from procedural meshes and materials. It is not yet a finished photorealistic commercial game: bespoke sculpted character models, high-resolution PBR texture sets, motion-captured animation, voice acting, sound design, mission scripting and broad QA still require a dedicated art/production pass. No compiled EXE is included; GitHub Actions produces it when run with a compatible Godot export template.
