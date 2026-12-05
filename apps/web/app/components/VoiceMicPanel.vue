<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
const mic = useMicMeter()
const take = useMicTake(mic.stream)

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
    <div class="mt-3 flex h-10 items-end gap-0.5" role="img" aria-label="Microphone spectrum">
      <div
        v-for="(bar, index) in mic.spectrum.value"
        :key="index"
        class="flex-1 rounded-sm bg-[var(--accent)]"
        :style="{ height: `${Math.max(bar, 0.02) * 100}%` }"
      />
    </div>
    <div class="mt-3 flex items-center gap-2">
      <UButton size="xs" variant="soft" :disabled="!mic.active.value" @click="take.recording.value ? take.stop() : take.start()">
        {{ take.recording.value ? 'Stop take' : 'Record take' }}
      </UButton>
      <audio v-if="take.takeUrl.value" controls class="h-8 min-w-0 flex-1" :src="take.takeUrl.value" />
    </div>
    <p v-if="mic.error.value || take.error.value" class="mt-2 text-xs text-red-500">{{ mic.error.value ?? take.error.value }}</p>
    <p class="mt-3 text-[11px] leading-relaxed text-muted">
      This checks the microphone this browser uses. A take stays in this tab's memory and is never uploaded. Mic controls
      on the earbuds (6-mic AI noise reduction and call sidetone) are not offered by this model, so they are not shown.
    </p>
  </section>
</template>
