// Cliente base de la API. Rutas relativas: el servidor Nitro las proxifica.
export function useApi() {
  const get = <T>(path: string): Promise<T> => $fetch<T>(path)
  const post = <T>(path: string, body: unknown): Promise<T> =>
    $fetch<T>(path, { method: 'POST', body })
  return { get, post }
}
