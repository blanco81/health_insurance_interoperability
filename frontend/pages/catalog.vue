<script setup lang="ts">
// Catalogo: aseguradoras registradas. Los planes y la comparacion con costes
// del motor llegan en los pasos 1.6 a 1.8.
interface Carrier {
  id: number
  name: string
  hios_issuer_id: string
  fact_class: string
  validation_state: string
}

const { get, post } = useApi()
const carriers = ref<Carrier[]>([])
const errorMessage = ref('')
const name = ref('')
const issuerId = ref('')

async function load(): Promise<void> {
  try {
    carriers.value = (await get<{ carriers: Carrier[] }>('/api/v1/carriers')).carriers
    errorMessage.value = ''
  } catch {
    errorMessage.value = 'No se pudo contactar la API.'
  }
}

async function register(): Promise<void> {
  if (!name.value.trim() || !issuerId.value.trim()) return
  try {
    await post('/api/v1/carriers', {
      name: name.value,
      hios_issuer_id: issuerId.value,
    })
    name.value = ''
    issuerId.value = ''
    await load()
  } catch (e: unknown) {
    const err = e as { data?: { mensaje?: string } }
    errorMessage.value = err?.data?.mensaje ?? 'No se pudo registrar la aseguradora.'
  }
}

onMounted(load)
</script>

<template>
  <section class="space-y-4">
    <h2 class="text-xl font-semibold">Catalogo y comparacion</h2>

    <form class="flex flex-wrap gap-2" @submit.prevent="register">
      <input v-model="name" class="border rounded px-2 py-1" placeholder="Nombre" />
      <input v-model="issuerId" class="border rounded px-2 py-1" placeholder="HIOS Issuer ID" />
      <button type="submit" class="border rounded px-3 py-1">Registrar</button>
    </form>

    <p v-if="errorMessage" class="text-sm text-red-700">{{ errorMessage }}</p>

    <table v-else class="w-full text-sm">
      <thead>
        <tr class="text-left">
          <th>Nombre</th><th>Issuer ID</th><th>Clase</th><th>Validacion</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="c in carriers" :key="c.id">
          <td>{{ c.name }}</td>
          <td>{{ c.hios_issuer_id }}</td>
          <td>{{ c.fact_class }}</td>
          <td>{{ c.validation_state }}</td>
        </tr>
      </tbody>
    </table>

    <p class="text-xs opacity-70">
      Planes, filtros y comparacion con costes del motor: pasos 1.6 a 1.8.
    </p>
  </section>
</template>
