<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
const device = useDeviceStore()
const ringLength = 2 * Math.PI * 22

const cells = computed(() => [
  { label: 'Left', value: device.state.batteryLeft, rate: device.batteryRates.left },
  { label: 'Right', value: device.state.batteryRight, rate: device.batteryRates.right },
  { label: 'Case', value: device.state.caseBattery, rate: undefined },
])

const statusText = computed(() => (device.connection === 'connected' ? 'Connected' : device.connection === 'connecting' ? 'Connecting…' : 'Not connected'))
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <header class="flex items-start justify-between gap-3">
      <div class="min-w-0">
        <h1 class="text-base font-semibold">EarFun Air Pro 4i</h1>
        <p class="text-xs text-muted">
          {{ statusText }}<span v-if="device.state.firmware"> · {{ device.state.firmware }}</span>
        </p>
      </div>
      <UButton v-if="device.connection !== 'connected'" size="sm" :loading="device.connection === 'connecting'" @click="device.connect()">
        Connect
      </UButton>
      <UButton v-else size="sm" variant="soft" @click="device.disconnect()">Disconnect</UButton>
    </header>

    <div class="mt-4 grid grid-cols-3 gap-2">
      <div v-for="cell in cells" :key="cell.label" class="flex flex-col items-center gap-1">
        <div class="relative h-14 w-14">
          <svg viewBox="0 0 52 52" class="h-14 w-14 -rotate-90" aria-hidden="true">
            <circle cx="26" cy="26" r="22" fill="none" stroke="var(--ring-track)" stroke-width="4" />
            <circle
              cx="26"
              cy="26"
              r="22"
              fill="none"
              stroke="var(--ring-value)"
              stroke-width="4"
              stroke-linecap="round"
              :stroke-dasharray="ringLength"
              :stroke-dashoffset="ringLength * (1 - (cell.value ?? 0) / 100)"
              class="transition-[stroke-dashoffset] duration-500"
            />
          </svg>
          <span class="absolute inset-0 flex items-center justify-center font-mono text-xs font-semibold tabular-nums">
            {{ cell.value === undefined ? '—' : `${cell.value}%` }}
          </span>
        </div>
        <span class="text-[10px] text-muted">{{ cell.label }}</span>
        <span v-if="cell.rate !== undefined" class="text-[10px] tabular-nums text-muted">{{ cell.rate.toFixed(1) }} %/h</span>
      </div>
    </div>

    <p class="mt-3 text-center text-xs">
      <span class="codec-pill">Codec · {{ device.state.codec ?? '—' }}</span>
    </p>
  </section>
</template>

<style scoped>
.codec-pill {
  display: inline-block;
  border-radius: 9999px;
  padding: 2px 10px;
  background: var(--fill-quaternary);
}
</style>
