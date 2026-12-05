<!-- Copyright (C) 2026 darel919. All rights reserved.
     SPDX-License-Identifier: AGPL-3.0-only -->
<script setup lang="ts">
const runtime = useRuntimeConfig()
const sourceUrl = computed(() => String(runtime.public.sourceUrl ?? '').trim())
</script>

<template>
  <div class="min-h-dvh">
    <slot />
    <footer class="px-4 pb-8 text-center text-[11px] text-muted">
      <p>
        EarFun Studio Control · AGPL-3.0-only · Copyright (C) 2026 darel919
      </p>
      <p v-if="sourceUrl">
        <a :href="sourceUrl" class="underline underline-offset-2" target="_blank" rel="noopener noreferrer">Source Code (AGPL-3.0)</a>
      </p>
      <p v-else>Source link not set for this build (NUXT_PUBLIC_SOURCE_URL).</p>
    </footer>
  </div>
</template>
