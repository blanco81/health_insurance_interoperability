// Proxy de /api/** hacia el backend, resuelto en RUNTIME (no en build):
//   desarrollo      -> http://localhost:8000
//   docker compose  -> http://api:8000 (API_PROXY_TARGET)
import { proxyRequest } from 'h3'

export default defineEventHandler((event) => {
  const target = process.env.API_PROXY_TARGET || 'http://localhost:8000'
  return proxyRequest(event, target + event.path)
})
