// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { defineStore } from 'pinia'
import { ref } from 'vue'
import { commandFrames, planCommand, SafetyError, type Command } from '~/core/ef/commands'
import { bandFrames } from '~/core/ef/equalizer'
import { commandCode, toHex, type EFFrame } from '~/core/ef/frame'
import { OP, READ_ON_CONNECT } from '~/core/ef/spec'
import { applyFrame, predictAfter, type EarbudState } from '~/core/ef/state'
import { BatteryLog, type BatterySample } from '~/core/battery'
import { EarbudSession, type SessionEvent } from '~/core/session'
import { openSerialConnection, webSerialSupported, type SerialConnection } from '~/core/transport/webSerial'

export type ConnectionStatus = 'disconnected' | 'connecting' | 'connected' | 'failed'

const TRANSCRIPT_LIMIT = 400
const OP_NAMES = new Map(Object.entries(OP).map(([name, code]) => [code, name]))

/**
 * The app's one source of truth for the earbuds: connection, last known state,
 * battery history and the transcript. Components send commands through `perform`.
 */
export const useDeviceStore = defineStore('device', () => {
  const state = ref<EarbudState>({})
  const connection = ref<ConnectionStatus>('disconnected')
  const notice = ref<string | null>(null)
  const transcript = ref<string[]>([])
  const equalizerGains = ref<number[] | null>(null)
  const batterySamples = ref<BatterySample[]>([])
  const batteryRates = ref<{ left?: number; right?: number }>({})

  const batteryLog = new BatteryLog(undefined, loadBatteryHistory())
  let link: SerialConnection | null = null
  let session: EarbudSession | null = null

  async function connect(): Promise<void> {
    if (connection.value === 'connected' || connection.value === 'connecting') return
    if (!webSerialSupported()) {
      connection.value = 'failed'
      notice.value = 'Connecting needs Web Serial: use Chrome, Edge or Brave on a desktop.'
      return
    }
    connection.value = 'connecting'
    const opened = new EarbudSession({ write: (bytes) => (link ? link.write(bytes) : Promise.reject(new Error('Not connected.'))) })
    try {
      link = await openSerialConnection(
        (bytes) => opened.receive(bytes),
        (reason) => handleLinkLost(reason),
      )
    } catch (error) {
      opened.close('connection failed')
      connection.value = 'failed'
      notice.value = describe(error)
      return
    }
    session = opened
    session.on(handleEvent)
    connection.value = 'connected'
    notice.value = null
    await refreshAll()
  }

  async function disconnect(): Promise<void> {
    session?.close('Disconnected by you.')
    session = null
    await link?.close().catch(() => undefined)
    link = null
    connection.value = 'disconnected'
  }

  /** Reads every value the UI shows. Replies arrive through the session events. */
  async function refreshAll(): Promise<void> {
    if (!session) return
    for (const code of READ_ON_CONNECT) {
      await session.read(code).catch(() => undefined)
    }
  }

  /** Plans with the safety policy, shows each predicted state at once, then sends. */
  async function perform(...commands: Command[]): Promise<void> {
    if (!session) {
      notice.value = 'Connect the earbuds first.'
      return
    }
    try {
      for (const command of commands) {
        for (const step of planCommand(command, state.value)) {
          state.value = predictAfter(state.value, step)
          await session.send(commandFrames(step))
        }
      }
      notice.value = null
    } catch (error) {
      notice.value = describe(error)
    }
  }

  async function applyEqualizer(gains: number[]): Promise<void> {
    if (!session) {
      notice.value = 'Connect the earbuds first.'
      return
    }
    equalizerGains.value = gains
    await session.send(bandFrames(gains))
  }

  function handleEvent(event: SessionEvent): void {
    if (event.type === 'frame') {
      pushLine(formatFrame(event.frame, event.direction))
      if (event.direction === 'received') absorb(event.frame)
    } else if (event.type === 'readTimedOut') {
      pushLine(`-- no reply to ${commandCode(event.command)}`)
    } else {
      pushLine(`-- ${event.reason}`)
    }
  }

  function absorb(frame: EFFrame): void {
    const next = { ...state.value }
    if (!applyFrame(next, frame)) return
    state.value = next
    recordBattery(next)
  }

  function recordBattery(current: EarbudState): void {
    if (current.batteryLeft === undefined && current.batteryRight === undefined && current.caseBattery === undefined) return
    batteryLog.record({ time: Date.now(), left: current.batteryLeft, right: current.batteryRight, caseLevel: current.caseBattery })
    batterySamples.value = [...batteryLog.all()]
    batteryRates.value = { left: batteryLog.dischargeRatePerHour('left'), right: batteryLog.dischargeRatePerHour('right') }
    saveBatteryHistory(batteryLog.all())
  }

  function handleLinkLost(reason: string): void {
    session?.close(reason)
    session = null
    link = null
    connection.value = 'failed'
    notice.value = `${reason} Reconnect when the earbuds are back in range.`
  }

  function pushLine(line: string): void {
    transcript.value = [...transcript.value.slice(-(TRANSCRIPT_LIMIT - 1)), line]
  }

  return {
    state,
    connection,
    notice,
    transcript,
    equalizerGains,
    batterySamples,
    batteryRates,
    connect,
    disconnect,
    refreshAll,
    perform,
    applyEqualizer,
    pushLine,
  }
})

function formatFrame(frame: EFFrame, direction: 'sent' | 'received'): string {
  const tag = direction === 'sent' ? 'TX' : 'RX'
  const name = OP_NAMES.get(frame.command) ?? 'unknown'
  const payload = frame.payload.length ? toHex(frame.payload).match(/.{2}/g)?.join(' ') : '-'
  return `${tag} ${commandCode(frame.command)} ${payload}  ${name}`
}

export function describe(error: unknown): string {
  if (error instanceof SafetyError) {
    return error.reason === 'ldacIsActive'
      ? 'Turn off LDAC before turning on two devices or game mode.'
      : 'Keep at least one gesture on Play / Pause.'
  }
  return error instanceof Error ? error.message : 'Something went wrong.'
}

const BATTERY_KEY = 'earfun.battery-log.v1'

function loadBatteryHistory(): BatterySample[] {
  try {
    const raw = localStorage.getItem(BATTERY_KEY)
    return raw ? (JSON.parse(raw) as BatterySample[]) : []
  } catch {
    return []
  }
}

function saveBatteryHistory(samples: readonly BatterySample[]): void {
  try {
    localStorage.setItem(BATTERY_KEY, JSON.stringify(samples))
  } catch {
    // Storage can be blocked; the log then lasts for this page only.
  }
}
