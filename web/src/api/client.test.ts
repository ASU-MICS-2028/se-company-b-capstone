import { afterEach, describe, expect, it, vi } from 'vitest'
import { ApiError, apiFetch, setUnauthorizedHandler } from './client'

const jsonResponse = (status: number, body: unknown) =>
  ({ ok: status >= 200 && status < 300, status, json: () => Promise.resolve(body) }) as Response

afterEach(() => {
  vi.unstubAllGlobals()
  setUnauthorizedHandler(null)
})

describe('apiFetch', () => {
  it('sends JSON and the bearer token to /api/v1', async () => {
    const fetchMock = vi.fn().mockResolvedValue(jsonResponse(200, { ok: true }))
    vi.stubGlobal('fetch', fetchMock)

    await apiFetch('/admin/mechanics', { method: 'PUT', body: { a: 1 }, token: 'abc' })

    expect(fetchMock).toHaveBeenCalledWith('/api/v1/admin/mechanics', {
      method: 'PUT',
      headers: { Accept: 'application/json', 'Content-Type': 'application/json', Authorization: 'Bearer abc' },
      body: '{"a":1}',
    })
  })

  it('turns the error shape into an ApiError', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue(jsonResponse(403, { error: { code: 'forbidden', message: 'Admins only' } })),
    )

    const err = await apiFetch('/admin/mechanics').catch((e: unknown) => e)

    expect(err).toBeInstanceOf(ApiError)
    expect(err).toMatchObject({ status: 403, code: 'forbidden', message: 'Admins only' })
  })

  it('reports a network failure as network_error', async () => {
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')))

    await expect(apiFetch('/auth/me')).rejects.toMatchObject({ code: 'network_error' })
  })

  it('calls the unauthorized handler on a 401 with a token', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue(jsonResponse(401, { error: { code: 'unauthorized' } })))
    const handler = vi.fn()
    setUnauthorizedHandler(handler)

    await apiFetch('/auth/me', { token: 'expired' }).catch(() => {})

    expect(handler).toHaveBeenCalledOnce()
  })
})
