<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import { EQ_BANDS_HZ, GAIN_POSITIONS_DB, masterGainDb } from '~/core/ef/equalizer'
import { filterResponseDb, type PeqFilter } from '~/core/audio/peq'
import { SAMPLE_RATE } from '~/core/audio/autoeq'

const device = useDeviceStore()
const autoEq = useAutoEqCompiler()
const gains = ref<number[]>(device.equalizerGains ?? EQ_BANDS_HZ.map(() => 0))
const showImport = ref(false)

const WIDTH = 300
const HEIGHT = 96
const curvePath = computed(() => {
  const bands: PeqFilter[] = EQ_BANDS_HZ.map((frequency, index) => ({ kind: 'PK', frequency, gainDb: gains.value[index]!, q: 0.7 }))
  const points = Array.from({ length: 120 }, (_, step) => {
    const frequency = 20 * 1000 ** (step / 119)
    const db = bands.reduce((sum, band) => sum + filterResponseDb(band, frequency, SAMPLE_RATE), 0)
    const x = (step / 119) * WIDTH
    const y = HEIGHT / 2 - (Math.max(-8, Math.min(8, db)) / 8) * (HEIGHT / 2 - 4)
    return `${x.toFixed(1)},${y.toFixed(1)}`
  })
  return `M${points.join(' L')}`
})

const master = computed(() => {
  try {
    return masterGainDb(gains.value).toFixed(1)
  } catch {
    return '—'
  }
})

function label(hz: number): string {
  return hz >= 1000 ? `${hz / 1000}k` : `${hz}`
}

function setBand(index: number, step: number): void {
  gains.value = gains.value.map((gain, position) => (position === index ? GAIN_POSITIONS_DB[step]! : gain))
}

function stepOf(gain: number): number {
  return GAIN_POSITIONS_DB.indexOf(gain)
}

function toggleImport(): void {
  showImport.value = !showImport.value
}

function apply(): void {
  void device.applyEqualizer([...gains.value])
}

function flat(): void {
  gains.value = EQ_BANDS_HZ.map(() => 0)
  apply()
}

async function downloadImport(): Promise<void> {
  await autoEq.download()
  if (autoEq.gains.value) {
    gains.value = [...autoEq.gains.value]
    apply()
  }
}

function solveImport(): void {
  autoEq.compile()
  if (autoEq.gains.value) {
    gains.value = [...autoEq.gains.value]
    apply()
  }
}
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <header class="flex items-center justify-between">
      <h2 class="text-xs font-medium uppercase tracking-wide text-muted">Equalizer</h2>
      <span class="font-mono text-[11px] text-muted">Master {{ master }} dB</span>
    </header>

    <svg :viewBox="`0 0 ${WIDTH} ${HEIGHT}`" class="mt-3 w-full rounded-xl bg-[var(--fill-quaternary)]" role="img" aria-label="Equalizer response">
      <line x1="0" :y1="HEIGHT / 2" :x2="WIDTH" :y2="HEIGHT / 2" stroke="var(--separator)" />
      <path :d="curvePath" fill="none" stroke="var(--accent)" stroke-width="2" />
    </svg>

    <div class="mt-3 grid grid-cols-10 gap-1">
      <label v-for="(hz, index) in EQ_BANDS_HZ" :key="hz" class="flex flex-col items-center gap-1">
        <input
          type="range"
          class="band-slider"
          min="0"
          max="20"
          step="1"
          :value="stepOf(gains[index]!)"
          :aria-label="`${label(hz)} Hz gain`"
          @input="setBand(index, Number(($event.target as HTMLInputElement).value))"
          @change="apply"
        />
        <span class="text-[9px] text-muted">{{ label(hz) }}</span>
        <span class="font-mono text-[9px] tabular-nums">{{ gains[index] }}</span>
      </label>
    </div>

    <div class="mt-3 flex flex-wrap items-center gap-2">
      <UButton size="xs" variant="soft" @click="flat">Flat</UButton>
      <UButton size="xs" variant="soft" @click="toggleImport">{{ showImport ? 'Hide import' : 'Import AutoEQ…' }}</UButton>
    </div>

    <div v-if="showImport" class="mt-3 space-y-2">
      <div class="flex items-center gap-2">
        <UInput v-model="autoEq.link.value" placeholder="https:// link to a profile" class="flex-1 font-mono text-xs" />
        <UButton size="xs" :disabled="!autoEq.link.value.trim()" @click="downloadImport">Download</UButton>
      </div>
      <UTextarea v-model="autoEq.source.value" :rows="5" placeholder="Paste EqualizerAPO text or a JSON filter list" class="w-full font-mono text-xs" />
      <div class="flex items-center gap-2">
        <UButton size="xs" :disabled="!autoEq.source.value.trim()" @click="solveImport">Fit to 10 bands</UButton>
        <span v-if="autoEq.error.value" class="text-xs text-red-500">{{ autoEq.error.value }}</span>
      </div>
    </div>
  </section>
</template>

<style scoped>
.band-slider {
  writing-mode: vertical-lr;
  direction: rtl;
  height: 110px;
  accent-color: var(--accent);
}
</style>
