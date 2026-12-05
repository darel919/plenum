// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { onScopeDispose, ref, watch, type Ref } from 'vue'

/**
 * Records one take from the live microphone and plays it back from memory. A take is never
 * uploaded, and the last take is released when the page is closed.
 */
export function useMicTake(stream: Ref<MediaStream | null>) {
  const recording = ref(false)
  const takeUrl = ref<string | null>(null)
  const error = ref<string | null>(null)
  let recorder: MediaRecorder | null = null
  let disposed = false

  function start(): void {
    const source = stream.value
    if (!source || recorder) return
    const started = createRecorder(source)
    if (!started) {
      error.value = 'This browser cannot record the microphone.'
      return
    }
    const parts: Blob[] = []
    started.addEventListener('dataavailable', (event) => {
      if (event.data.size > 0) parts.push(event.data)
    })
    started.addEventListener('stop', () => finish(started.mimeType, parts), { once: true })
    started.start()
    recorder = started
    recording.value = true
    error.value = null
  }

  function stop(): void {
    if (recorder && recorder.state !== 'inactive') recorder.stop()
  }

  function finish(type: string, parts: Blob[]): void {
    recorder = null
    recording.value = false
    if (disposed || parts.length === 0) return
    if (takeUrl.value) URL.revokeObjectURL(takeUrl.value)
    takeUrl.value = URL.createObjectURL(new Blob(parts, { type }))
  }

  // The take is kept after the meter stops, so the last recording can still be played.
  watch(stream, (value) => {
    if (!value) stop()
  })

  onScopeDispose(() => {
    disposed = true
    stop()
    if (takeUrl.value) URL.revokeObjectURL(takeUrl.value)
    takeUrl.value = null
  })

  return { recording, takeUrl, error, start, stop }
}

function createRecorder(source: MediaStream): MediaRecorder | null {
  try {
    return new MediaRecorder(source)
  } catch {
    return null
  }
}
