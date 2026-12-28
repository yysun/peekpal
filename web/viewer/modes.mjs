// The browser uses the first three Godot modes. One second of working flight
// advances the globe's route clock by one second.
import { readFileSync } from 'node:fs'

const source = readFileSync(new URL('../../app/plane/modes.gd', import.meta.url), 'utf8')
export const modes = JSON.parse(source.match(/const ALL := (\[[^\]]+\])/)[1]).slice(0, 3)
const cruise = modes[1].speed
for (const mode of modes) mode.speed /= cruise

// Start times are in seconds along the same stunt tracks used by Godot.
const wind = readFileSync(new URL('../../app/plane/airflow.gd', import.meta.url), 'utf8')
export const bursts = JSON.parse(wind.match(/^const BURSTS := (\{[\s\S]+?^\})/m)[1])
