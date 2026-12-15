import { useEffect, useState } from 'react'
import { useT } from './i18n/i18nContext'

type Health = { status: string; version: string; db: string }

export function HealthStatus() {
  const t = useT()
  const [health, setHealth] = useState<Health | null>(null)
  const [error, setError] = useState(false)

  useEffect(() => {
    fetch('/api/health')
      .then((res) => res.json())
      .then(setHealth)
      .catch(() => setError(true))
  }, [])

  if (error) return <p role="status">{t.healthUnreachable}</p>
  if (!health) return <p role="status">{t.healthChecking}</p>
  return <p role="status">{t.healthLine(health.status, health.db, health.version)}</p>
}
