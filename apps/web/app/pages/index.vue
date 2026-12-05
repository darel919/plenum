<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
const device = useDeviceStore()
</script>

<template>
  <main class="mx-auto w-full max-w-[380px] space-y-4 px-4 py-6 md:max-w-5xl">
    <TelemetryHeader />
    <div class="space-y-4 md:grid md:grid-cols-2 md:items-start md:gap-4 md:space-y-0">
      <div class="space-y-4">
        <AncControlBar />
        <BentoModuleGrid />
        <DeviceSettingsPanel />
        <VoiceMicPanel />
      </div>
      <div class="space-y-4">
        <EqCurveEditor />
        <GestureMapper />
        <HexProbeDrawer />
      </div>
    </div>
    <p v-if="device.notice" role="status" class="rounded-xl bg-amber-500/15 px-3 py-2 text-xs text-amber-700 dark:text-amber-300">
      {{ device.notice }}
    </p>
  </main>
</template>
