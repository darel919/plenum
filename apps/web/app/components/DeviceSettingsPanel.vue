<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import { AUTO_OFF, VOICE_PROMPT, VOLUME_LIMIT, type AutoOffKey, type VolumeLimitKey, type VoiceKey } from '~/core/ef/values'
import { requiresConfirmation, type Command } from '~/core/ef/commands'

const device = useDeviceStore()

const voiceOptions = (Object.keys(VOICE_PROMPT) as VoiceKey[]).map((key) => ({ value: key, label: `${key}%` }))
const limitOptions = (Object.keys(VOLUME_LIMIT) as VolumeLimitKey[]).map((key) => ({
  value: key,
  label: key === 'off' ? 'Off' : `${key} dB`,
}))
const autoOffOptions = (Object.keys(AUTO_OFF) as AutoOffKey[]).map((key) => ({
  value: key,
  label: key === 'never' ? 'Never' : key === '120' ? '2 hours' : `${key} min`,
}))

function choose(command: Command): void {
  void device.perform(command)
}

function powerOff(): void {
  const command: Command = { kind: 'powerOff' }
  if (requiresConfirmation(command) && window.confirm('Power off the earbuds? You will need to turn them back on.')) {
    void device.perform(command)
  }
}
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <h2 class="mb-3 text-xs font-medium uppercase tracking-wide text-muted">Device</h2>
    <div class="grid gap-3 text-xs">
      <label class="flex items-center justify-between gap-3">
        <span>Voice prompt volume</span>
        <select class="rounded-md bg-[var(--fill-quaternary)] px-2 py-1" :disabled="!device.state.voicePrompt" :value="device.state.voicePrompt" @change="choose({ kind: 'voicePrompt', key: ($event.target as HTMLSelectElement).value as VoiceKey })">
          <option v-for="option in voiceOptions" :key="option.value" :value="option.value">{{ option.label }}</option>
        </select>
      </label>
      <label class="flex items-center justify-between gap-3">
        <span>Volume limit</span>
        <select class="rounded-md bg-[var(--fill-quaternary)] px-2 py-1" :disabled="!device.state.volumeLimit" :value="device.state.volumeLimit" @change="choose({ kind: 'volumeLimit', key: ($event.target as HTMLSelectElement).value as VolumeLimitKey })">
          <option v-for="option in limitOptions" :key="option.value" :value="option.value">{{ option.label }}</option>
        </select>
      </label>
      <label class="flex items-center justify-between gap-3">
        <span>Auto power-off</span>
        <select class="rounded-md bg-[var(--fill-quaternary)] px-2 py-1" :disabled="!device.state.autoOff" :value="device.state.autoOff" @change="choose({ kind: 'autoOff', key: ($event.target as HTMLSelectElement).value as AutoOffKey })">
          <option v-for="option in autoOffOptions" :key="option.value" :value="option.value">{{ option.label }}</option>
        </select>
      </label>
      <UButton size="sm" color="error" variant="soft" :disabled="device.connection !== 'connected'" @click="powerOff">Power off earbuds…</UButton>
    </div>
  </section>
</template>
