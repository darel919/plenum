// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

// Minimal Web Serial typings; the DOM library does not ship them yet.
interface SerialPortOptions {
  baudRate: number
}

interface SerialPort {
  readonly readable: ReadableStream<Uint8Array> | null
  readonly writable: WritableStream<Uint8Array> | null
  open(options: SerialPortOptions): Promise<void>
  close(): Promise<void>
}

interface Serial {
  requestPort(options?: unknown): Promise<SerialPort>
}

interface Navigator {
  readonly serial?: Serial
}
