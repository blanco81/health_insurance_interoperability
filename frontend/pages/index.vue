<script setup lang="ts">
// Panel: estado de la API y del catalogo. Fuentes, trabajos y version de
// conocimiento se incorporan en los pasos 1.5 y 1.6.
interface Carrier { id: number; name: string; hios_issuer_id: string }

const { get } = useApi()
const apiStatus = ref('comprobando...')
const carrierCount = ref<number | null>(null)

onMounted(async () => {
  try {
    await get('/api/v1/health')
    apiStatus.value = 'ok'
    const data = await get<{ carriers: Carrier[] }>('/api/v1/carriers')
    carrierCount.value = data.carriers.length
  } catch {
    apiStatus.value = 'sin conexion (esta el stack levantado? make up)'
  }
})
</script>

<template>
  <section class="space-y-3">
    <h2 class="text-xl font-semibold">Panel</h2>
    <ul class="text-sm">
      <li>API: {{ apiStatus }}</li>
      <li>Aseguradoras registradas: {{ carrierCount ?? '—' }}</li>
      <li>Fuentes y trabajos: pendiente del paso 1.6</li>
      <li>Version de conocimiento: pendiente del Corte 3</li>
    </ul>
  </section>
</template>
