<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import { useFirmwareProber } from '~/composables/useFirmwareProber'

const device = useDeviceStore()
const prober = useFirmwareProber()
const open = ref(false)

const baselineText = computed(() =>
  prober.snapshot.value ? `Baseline saved ${new Date(prober.snapshot.value.capturedAt).toLocaleTimeString()}` : 'No baseline yet',
)
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <button type="button" class="flex w-full items-center justify-between text-left" :aria-expanded="open" @click="open = !open">
      <span class="text-xs font-medium uppercase tracking-wide text-muted">Hex console</span>
      <span class="text-xs text-muted">{{ open ? 'Hide' : 'Show' }}</span>
    </button>

    <div v-if="open" class="mt-3 space-y-3">
      <div class="flex flex-wrap gap-2">
        <UButton size="xs" variant="soft" :disabled="device.connection !== 'connected'" @click="device.refreshAll()">Read all</UButton>
        <UButton size="xs" variant="soft" :disabled="device.connection !== 'connected'" @click="prober.takeBaseline()">Snapshot baseline</UButton>
        <UButton size="xs" variant="soft" color="warning" :disabled="!prober.snapshot.value || device.connection !== 'connected'" @click="prober.panicRevert()">Panic revert</UButton>
      </div>
      <p class="text-[11px] text-muted">{{ baselineText }}. Reads and the app's own writes only; no free-form writes.</p>
      <pre class="max-h-64 overflow-auto rounded-lg bg-black/80 p-2 font-mono text-[10px] leading-relaxed text-green-200">{{ device.transcript.join('\n') || 'Nothing yet.' }}</pre>
    </div>
  </section>
</template>
