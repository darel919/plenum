<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
import { setTouchBinding } from '~/core/ef/commands'
import { offeredActions, TOUCH_ACTIONS, TOUCH_GESTURES, type TouchGestureKey } from '~/core/ef/values'
import { EARBUDS, type Earbud } from '~/core/ef/spec'

const device = useDeviceStore()

const gestureLabels: Record<TouchGestureKey, string> = { single: 'Single', double: 'Double', triple: 'Triple', hold: 'Hold' }

function prettify(name: string): string {
  const words = name.replace(/_/g, ' ')
  return words.charAt(0).toUpperCase() + words.slice(1)
}

function actionAt(gesture: TouchGestureKey, earbud: Earbud): string {
  const index = (earbud === 'left' ? 0 : 4) + TOUCH_GESTURES.indexOf(gesture)
  const byte = device.state.touchMap?.[index]
  return Object.keys(TOUCH_ACTIONS).find((name) => TOUCH_ACTIONS[name] === byte) ?? 'none'
}

function choose(gesture: TouchGestureKey, earbud: Earbud, name: string): void {
  if (!device.state.touchMap) return
  const map = setTouchBinding(device.state.touchMap, TOUCH_GESTURES.indexOf(gesture), earbud, TOUCH_ACTIONS[name]!)
  void device.perform({ kind: 'touchMap', map })
}

function setTouchOff(earbud: Earbud, off: boolean): void {
  const current = device.state.touchOff ?? []
  const next = off ? [...current.filter((item) => item !== earbud), earbud] : current.filter((item) => item !== earbud)
  void device.perform({ kind: 'touchOff', off: next })
}
</script>

<template>
  <section class="glass rounded-2xl p-4">
    <h2 class="mb-3 text-xs font-medium uppercase tracking-wide text-muted">Touch gestures</h2>
    <table class="w-full text-xs">
      <thead>
        <tr class="text-muted">
          <th class="pb-2 text-left font-medium" />
          <th v-for="earbud in EARBUDS" :key="earbud" class="pb-2 text-left font-medium capitalize">{{ earbud }}</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="gesture in TOUCH_GESTURES" :key="gesture">
          <th class="py-1 pr-2 text-left font-medium">{{ gestureLabels[gesture] }}</th>
          <td v-for="earbud in EARBUDS" :key="earbud" class="py-1 pr-2">
            <select
              class="w-full rounded-md bg-[var(--fill-quaternary)] px-1.5 py-1"
              :disabled="device.state.touchMap === undefined"
              :value="actionAt(gesture, earbud)"
              :aria-label="`${gestureLabels[gesture]} on ${earbud}`"
              @change="choose(gesture, earbud, ($event.target as HTMLSelectElement).value)"
            >
              <option v-for="name in offeredActions(gesture)" :key="name" :value="name">{{ prettify(name) }}</option>
            </select>
          </td>
        </tr>
      </tbody>
    </table>
    <div class="mt-3 flex gap-4 text-xs">
      <label v-for="earbud in EARBUDS" :key="earbud" class="flex items-center gap-2">
        <input
          type="checkbox"
          :checked="device.state.touchOff?.includes(earbud) ?? false"
          :disabled="device.state.touchOff === undefined"
          @change="setTouchOff(earbud, ($event.target as HTMLInputElement).checked)"
        />
        Touch off · <span class="capitalize">{{ earbud }}</span>
      </label>
    </div>
  </section>
</template>
