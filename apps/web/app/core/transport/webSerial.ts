// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import type { ByteLink } from '../session'

/**
 * Opens the earbuds' classic Bluetooth serial port through Web Serial. Chrome, Edge and
 * Brave expose the SPP channel as a COM or tty port on Windows, Linux and macOS.
 * Bluetooth GATT is not used: no GATT service is documented for this model.
 */
export interface SerialConnection extends ByteLink {
  close(): Promise<void>
}

export function webSerialSupported(): boolean {
  return typeof navigator !== 'undefined' && navigator.serial !== undefined
}

export async function openSerialConnection(
  onBytes: (bytes: Uint8Array) => void,
  onClosed: (reason: string) => void,
): Promise<SerialConnection> {
  if (!navigator.serial) throw new Error('Web Serial is not available in this browser.')
  const port = await navigator.serial.requestPort()
  await port.open({ baudRate: 115_200 })
  if (!port.readable || !port.writable) throw new Error('The selected port cannot be read and written.')

  const reader = port.readable.getReader()
  const writer = port.writable.getWriter()
  let open = true
  let closingOnPurpose = false

  void (async () => {
    try {
      for (;;) {
        const { value, done } = await reader.read()
        if (done) break
        if (value) onBytes(value)
      }
      if (!closingOnPurpose) onClosed('The earbuds closed the serial port.')
    } catch (error) {
      if (!closingOnPurpose) onClosed(error instanceof Error ? error.message : 'Serial read failed.')
    } finally {
      open = false
    }
  })()

  return {
    async write(bytes) {
      if (!open) throw new Error('The serial port is closed.')
      await writer.write(bytes)
    },
    async close() {
      closingOnPurpose = true
      open = false
      await reader.cancel().catch(() => undefined)
      writer.releaseLock()
      await port.close()
    },
  }
}
