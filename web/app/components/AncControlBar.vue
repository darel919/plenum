<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import { AMBIENT, CANCEL, type AmbientKey, type CancelKey, type NoiseKey } from '~/core/ef/values'

const device = useDeviceStore()

const modes: { key: NoiseKey; label: string }[] = [
  { key: 'off', label: 'Off' },
  { key: 'ambient', label: 'Ambient' },
  { key: 'anc', label: 'ANC' },
]
const cancelLabels: Record<CancelKey, string> = { default: 'Standard', balance: 'Balanced', wind: 'Wind', adaptive: 'Adaptive' }
const ambientLabels: Record<AmbientKey, string> = { default: 'Standard', natural: 'Natural' }

const subModeOptions = computed(() => {
  if (device.state.noise === 'anc') return (Object.keys(CANCEL) as CancelKey[]).map((key) => ({ value: key, label: cancelLabels[key] }))
  if (device.state.noise === 'ambient') return (Object.keys(AMBIENT) as AmbientKey[]).map((key) => ({ value: key, label: ambientLabels[key] }))
  return []
})

function chooseMode(mode: NoiseKey): void {
  if (mode === device.state.noise) return
  void device.perform({ kind: 'noise', mode })
}

function chooseSubMode(value: string): void {
  if (device.state.noise === 'anc') void device.perform({ kind: 'cancelMode', mode: value as CancelKey })
  if (device.state.noise === 'ambient') void device.perform({ kind: 'ambient', mode: value as AmbientKey })
}

</script>

<template>
  <section class="glass rounded-2xl p-4">
    <h2 class="mb-3 text-xs font-medium uppercase tracking-wide text-muted">Noise control</h2>
    <div class="segmented grid grid-cols-3" role="radiogroup" aria-label="Noise control">
      <button
        v-for="mode in modes"
        :key="mode.key"
        type="button"
        role="radio"
        :aria-checked="device.state.noise === mode.key"
        :disabled="device.state.noise === undefined && device.connection !== 'connected'"
        class="segment"
        :class="{ 'segment-on': device.state.noise === mode.key }"
        @click="chooseMode(mode.key)"
      >
        {{ mode.label }}
      </button>
    </div>
    <label v-if="subModeOptions.length" class="mt-3 flex items-center justify-between gap-3 text-xs">
      <span class="text-muted">{{ device.state.noise === 'anc' ? 'Cancelling profile' : 'Ambient sound' }}</span>
      <select
        class="rounded-md bg-[var(--fill-quaternary)] px-2 py-1"
        :value="device.state.noise === 'anc' ? device.state.cancelMode : device.state.ambient"
        @change="chooseSubMode(($event.target as HTMLSelectElement).value)"
      >
        <option v-for="option in subModeOptions" :key="option.value" :value="option.value">{{ option.label }}</option>
      </select>
    </label>
  </section>
</template>

<style scoped>
.segmented {
  border-radius: 14px;
  padding: 3px;
  background: var(--fill-quaternary);
}
.segment {
  border-radius: 11px;
  padding: 6px 0;
  font-size: 12px;
  font-weight: 500;
  transition: background-color 200ms, color 200ms;
}
.segment-on {
  background: var(--accent);
  color: white;
  box-shadow: 0 1px 2px rgb(0 0 0 / 0.2);
}
.segment:disabled {
  opacity: 0.5;
}
</style>
