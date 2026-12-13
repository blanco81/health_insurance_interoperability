<script setup lang="ts">
// Menu principal: exactamente las 7 pantallas del documento. Sin login.
const screens = [
  { path: '/', label: 'Panel' },
  { path: '/sources', label: 'Fuentes y documentos' },
  { path: '/catalog', label: 'Catalogo y comparacion' },
  { path: '/mappings', label: 'Equivalencias' },
  { path: '/graph', label: 'Grafo y evidencias' },
  { path: '/assistant', label: 'Asistente' },
  { path: '/scenarios', label: 'Cliente y escenarios' },
]
</script>

<template>
  <div class="min-h-screen">
    <header class="border-b px-4 py-3">
      <h1 class="text-lg font-semibold">HIIP · Piloto</h1>
      <nav class="mt-2 flex flex-wrap gap-3 text-sm">
        <NuxtLink v-for="s in screens" :key="s.path" :to="s.path">
          {{ s.label }}
        </NuxtLink>
      </nav>
    </header>
    <main class="mx-auto max-w-5xl p-4">
      <slot />
    </main>
    <footer class="mx-auto max-w-5xl p-4 text-xs opacity-70">
      Escenario hipotetico. No constituye una cotizacion oficial, una garantia de
      cobertura ni una recomendacion. Confirme siempre con la aseguradora.
    </footer>
  </div>
</template>
