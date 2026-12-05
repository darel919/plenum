// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { ref } from 'vue'
import { restoreCommands } from '~/core/ef/restore'
import type { EarbudState } from '~/core/ef/state'

export interface BaselineSnapshot {
  capturedAt: number
  state: EarbudState
}

const BASELINE_KEY = 'earfun.baseline.v1'

function load(): BaselineSnapshot | null {
  try {
    const raw = localStorage.getItem(BASELINE_KEY)
    return raw ? (JSON.parse(raw) as BaselineSnapshot) : null
  } catch {
    return null
  }
}

function save(snapshot: BaselineSnapshot): void {
  try {
    localStorage.setItem(BASELINE_KEY, JSON.stringify(snapshot))
  } catch {
    // Without storage the baseline lasts until the page is closed.
  }
}

/**
 * Baseline snapshot and panic revert. The prober can only send reads and the writes the app
 * already uses, so an experiment cannot reach an unmapped register.
 */
export function useFirmwareProber() {
  const device = useDeviceStore()
  const snapshot = ref<BaselineSnapshot | null>(load())

  function takeBaseline(): void {
    const next: BaselineSnapshot = { capturedAt: Date.now(), state: { ...device.state } }
    snapshot.value = next
    save(next)
  }

  async function panicRevert(): Promise<void> {
    if (!snapshot.value) return
    for (const command of restoreCommands(snapshot.value.state)) {
      await device.perform(command)
    }
  }

  return { snapshot, takeBaseline, panicRevert }
}
