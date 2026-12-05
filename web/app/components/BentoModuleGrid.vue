<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import type { Command } from '~/core/ef/commands'
import { LDAC_BIT } from '~/core/ef/values'

const device = useDeviceStore()

interface Tile {
  id: string
  title: string
  detail: string
  on: boolean | undefined
  toggle: (next: boolean) => Command
}

const tiles = computed<Tile[]>(() => [
  {
    id: 'game',
    title: 'Game Mode',
    detail: '50 ms low latency',
    on: device.state.gameMode,
    toggle: (on) => ({ kind: 'gameMode', on }),
  },
  {
    id: 'ldac',
    title: 'LDAC Hi-Res',
    detail: device.state.qualityBits === undefined ? 'Unknown' : 'Turns off two devices and game mode',
    on: device.state.qualityBits === undefined ? undefined : (device.state.qualityBits & LDAC_BIT) !== 0,
    toggle: (on) => ({ kind: 'ldac', on, base: device.state.qualityBits ?? 0 }),
  },
  {
    id: 'multipoint',
    title: 'Two Devices',
    detail: 'Multipoint',
    on: device.state.multipoint,
    toggle: (on) => ({ kind: 'multipoint', on }),
  },
  {
    id: 'find',
    title: 'Find Earbuds',
    detail: device.state.ringing?.length ? 'Ringing' : 'Play a chirp',
    on: device.state.ringing === undefined ? undefined : device.state.ringing.length > 0,
    toggle: (on) => ({ kind: 'find', ringing: on ? ['left', 'right'] : [] }),
  },
])

function press(tile: Tile): void {
  if (tile.on === undefined) return
  void device.perform(tile.toggle(!tile.on))
}
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <h2 class="mb-3 text-xs font-medium uppercase tracking-wide text-muted">Modules</h2>
    <div class="grid grid-cols-2 gap-2">
      <button
        v-for="tile in tiles"
        :key="tile.id"
        type="button"
        class="tile"
        :class="{ 'tile-on': tile.on }"
        :aria-pressed="tile.on === true"
        :disabled="tile.on === undefined"
        @click="press(tile)"
      >
        <span class="text-xs font-semibold">{{ tile.title }}</span>
        <span class="text-[10px] text-muted">{{ tile.on === undefined ? 'Not read yet' : tile.detail }}</span>
      </button>
    </div>
  </section>
</template>

<style scoped>
.tile {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 2px;
  min-height: 56px;
  border-radius: 12px;
  padding: 10px 12px;
  text-align: left;
  background: var(--fill-quaternary);
  transition: background-color 200ms;
}
.tile-on {
  background: color-mix(in srgb, var(--accent) 28%, transparent);
}
.tile:disabled {
  opacity: 0.5;
}
</style>
