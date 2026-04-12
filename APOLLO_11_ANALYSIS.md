# Apollo 11 AGC Source Code Analysis

**Repository:** [chrislgarry/apollo-11](https://github.com/chrislgarry/apollo-11)

## Overview

This repository contains the original Apollo Guidance Computer (AGC) source code for Apollo 11 — the mission that first landed humans on the Moon on July 20, 1969. The code was transcribed from digitized hardcopy images from the MIT Museum and is assembled using the `yaYUL` assembler. The assembly date stamped in the source is **16:27 July 14, 1969** — just two days before launch.

## Repository Statistics

| Metric | Value |
|--------|-------|
| Total files | 290 |
| AGC source files | 175 (.agc) |
| Total lines (Comanche055) | 65,348 |
| Total lines (Luminary099) | 64,838 |
| Comment lines (Comanche055) | ~16,716 |
| Comment lines (Luminary099) | ~16,710 |
| Translations | 69 files across 35+ languages |
| Total commits | 586 |
| First commit | April 3, 2014 |
| Latest commit | January 22, 2026 |

## Two Software Systems

The code is divided into two independent AGC programs, one for each spacecraft:

### Comanche055 — Command Module (CM)

- **85 source files**, 65,348 total lines
- Ran on the AGC in the Command Module (the capsule that orbited the Moon and returned to Earth)
- Contains modules unique to the CM mission profile:
  - **Reentry control** (`REENTRY_CONTROL.agc` — 1,609 lines)
  - **TVC (Thrust Vector Control)** — 6 dedicated modules for SPS engine steering
  - **CM digital autopilot & jet selection logic**
  - **CM body attitude** and **entry lexicon**
  - **S-Band antenna for CM**
  - **Star tables** for celestial navigation
  - **IMU calibration and alignment**

### Luminary099 — Lunar Module (LM)

- **90 source files**, 64,838 total lines
- Ran on the AGC in the Lunar Module (the spacecraft that actually landed on the Moon)
- Contains modules unique to the lunar landing mission:
  - **`THE_LUNAR_LANDING.agc`** — The P63 braking phase guidance
  - **`LUNAR_LANDING_GUIDANCE_EQUATIONS.agc`** (1,474 lines) — core landing math
  - **`BURN_BABY_BURN--MASTER_IGNITION_ROUTINE.agc`** — master engine ignition
  - **`ASCENT_GUIDANCE.agc`** — lifting off from the Moon
  - **Lunar Module autopilot** — P-axis, Q/R-axis RCS autopilots, DAP interface
  - **`THROTTLE_CONTROL_ROUTINES.agc`** — DPS throttle management
  - **Kalman filter** for state estimation
  - **Radar lead-in routines** and **landing analog displays**
  - **AGS initialization** (Abort Guidance System backup)
  - **S-Band antenna for LM**

### Shared Modules (present in both)

Both spacecraft shared a significant common codebase, including:
- **`INTERPRETER.agc`** (~3,070 lines) — a virtual machine for double-precision math
- **`PINBALL_GAME_BUTTONS_AND_LIGHTS.agc`** (~3,800 lines) — the DSKY (display/keyboard) interface
- **`ERASABLE_ASSIGNMENTS.agc`** — memory variable declarations
- **`P20-P25.agc`** — rendezvous navigation programs
- **`CONIC_SUBROUTINES.agc`** (~1,900 lines) — orbital mechanics
- **`P51-P53.agc`** — IMU orientation programs
- **`EXECUTIVE.agc`** and **`WAITLIST.agc`** — the real-time operating system kernel
- **`FRESH_START_AND_RESTART.agc`** — boot and recovery logic

## Largest & Most Complex Modules

### Comanche055 (CM) — Top 5 by size:
1. `PINBALL_GAME_BUTTONS_AND_LIGHTS.agc` — 3,809 lines
2. `ERASABLE_ASSIGNMENTS.agc` — 3,785 lines
3. `P20-P25.agc` — 3,529 lines
4. `INTERPRETER.agc` — 3,063 lines
5. `P40-P47.agc` — 2,429 lines

### Luminary099 (LM) — Top 5 by size:
1. `P20-P25.agc` — 5,182 lines
2. `PINBALL_GAME_BUTTONS_AND_LIGHTS.agc` — 3,798 lines
3. `INTERPRETER.agc` — 3,075 lines
4. `ERASABLE_ASSIGNMENTS.agc` — 2,635 lines
5. `P51-P53.agc` — 2,341 lines

## Notable Code & Historical Details

### The Famous 1202 Alarm

During the actual Apollo 11 landing, the AGC triggered alarm **1202** ("Executive overflow — no core sets"), meaning too many tasks were competing for the computer's limited resources. The alarm code is defined in `EXECUTIVE.agc:208`:

```
OCT  1202
```

And documented in `ASSEMBLY_AND_OPERATION_INFORMATION.agc`:
```
# 01201  * EXECUTIVE OVERFLOW - NO VAC AREAS       EXEC
# 01202  * EXECUTIVE OVERFLOW - NO CORE SETS       EXEC
# 01203  * WAITLIST OVERFLOW - TOO MANY TASKS       WAITLIST
```

The AGC's priority-based scheduling (built into `EXECUTIVE.agc` and `WAITLIST.agc`) allowed it to shed lower-priority tasks and keep running — a design decision that saved the mission.

### "BURN, BABY, BURN"

The master ignition routine is named `BURN_BABY_BURN--MASTER_IGNITION_ROUTINE`. According to Don Eyles (one of its authors), the name was inspired by 1960s Los Angeles disc jockey "Magnificent Montague," who used the phrase "Burn, baby! BURN!" when spinning records.

### "FLAGORGY" — Dionysian Flag Waving

In `THE_LUNAR_LANDING.agc`, the section that initializes flags before the landing burn is labeled `FLAGORGY` with the comment "DIONYSIAN FLAG WAVING" — a playful nod by MIT engineers to the flurry of flag-setting required.

### The PINBALL Machine

The DSKY (Display & Keyboard) interface was nicknamed "PINBALL" by the developers. `PINBALL_GAME_BUTTONS_AND_LIGHTS.agc` is the single largest module in both spacecraft — handling all astronaut interaction via Verb-Noun codes.

## Architecture Highlights

- **Hardware:** 2,048 words of erasable (RAM) memory, 36,864 words of fixed (ROM) rope memory. 15-bit words. ~85,000 instructions/second.
- **OS design:** Cooperative multitasking with priority-based preemption via `EXECUTIVE` (longer jobs) and `WAITLIST` (timed tasks). No linker — the entire program was assembled monolithically, originally from decks of punch cards merged into tape libraries.
- **Interpreter:** A software virtual machine (`INTERPRETER.agc`) provided double-precision trigonometric, vector, and matrix operations — essential for navigation math that the 15-bit hardware couldn't natively support.
- **Restart protection:** `FRESH_START_AND_RESTART.agc` provided robust recovery from hardware glitches and power transients — critical for a spacecraft computer.
- **Bank switching:** The AGC used a banked memory architecture. Source files are organized into `BANK` and `SETLOC` regions, with `EBANK=` directives selecting erasable memory banks.

## Community & Translations

The repository has been translated into **35+ languages** including Arabic, Chinese (Simplified & Traditional), Japanese, Korean, Hindi, Finnish, Swedish, and many more — reflecting the global cultural significance of the Apollo 11 mission. The project continues to receive contributions, with ongoing efforts to proof the transcription against the original page images.

## Summary

This ~130,000-line codebase represents one of the most consequential software systems ever written. It guided humans to the Moon and back using a computer with less processing power than a modern calculator. The code reveals remarkable engineering: a priority-scheduled real-time OS, a software-implemented math interpreter, graceful degradation under overload (the 1202 alarms), and a modular design with significant code reuse between two spacecraft — all written in AGC assembly by a team at MIT's Instrumentation Laboratory, and all fitting in 72 KB of rope memory.
