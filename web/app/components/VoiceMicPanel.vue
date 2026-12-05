<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
const mic = useMicMeter()

/** 0 at -60 dBFS and above, 1 at 0 dBFS. */
const meterWidth = computed(() => `${Math.min(Math.max((mic.levelDb.value + 60) / 60, 0), 1) * 100}%`)
const readout = computed(() => (mic.active.value ? `${mic.levelDb.value.toFixed(1)} dBFS` : 'Off'))
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <header class="flex items-center justify-between">
      <h2 class="text-xs font-medium uppercase tracking-wide text-muted">Microphone check</h2>
      <UButton size="xs" :variant="mic.active.value ? 'soft' : 'solid'" @click="mic.active.value ? mic.stop() : mic.start()">
        {{ mic.active.value ? 'Stop' : 'Start meter' }}
      </UButton>
    </header>
    <div class="mt-3 h-2 overflow-hidden rounded-full bg-[var(--fill-quaternary)]" role="meter" :aria-valuenow="mic.levelDb.value" aria-valuemin="-60" aria-valuemax="0">
      <div class="h-full rounded-full bg-[var(--accent)] transition-[width] duration-75" :style="{ width: meterWidth }" />
    </div>
    <p class="mt-2 text-right font-mono text-xs tabular-nums text-muted">{{ readout }}</p>
    <p v-if="mic.error.value" class="mt-2 text-xs text-red-500">{{ mic.error.value }}</p>
    <p class="mt-3 text-[11px] leading-relaxed text-muted">
      This checks the microphone this browser uses; nothing is recorded or sent. Mic controls on the earbuds
      (6-mic AI noise reduction and call sidetone) are not offered by this model, so they are not shown.
    </p>
  </section>
</template>
