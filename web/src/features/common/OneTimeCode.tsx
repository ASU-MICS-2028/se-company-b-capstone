import { useState } from 'react'
import { formatDate } from '../../domain/mechanics'
import { ToolIcon } from './ToolIcon'
import { useT } from '../../i18n/i18nContext'

/** A one-time sign-in code with a Copy button. Shown once; the server keeps only a hash. */
export function OneTimeCode({ code, expiresAt, title }: { code: string; expiresAt: string; title: string }) {
  const t = useT()
  const [copied, setCopied] = useState(false)
  async function copy() {
    try {
      await navigator.clipboard.writeText(code)
      setCopied(true)
    } catch {
      setCopied(false) // the code stays on screen to read out
    }
  }
  return (
    <section className="side-card invite-card" aria-label={title}>
      <h2>{title}</h2>
      <p className="invite-code" aria-label={t.codeLabel(code.split('').join(' '))}>
        {code}
      </p>
      <p className="muted small">{t.validUntil(formatDate(expiresAt.slice(0, 10), t))}</p>
      <div className="actions">
        <button type="button" onClick={copy}>
          <ToolIcon name={copied ? 'check' : 'copy'} />
          {copied ? t.copied : t.copyCode}
        </button>
      </div>
      <p className="muted small">{t.codeOnce}</p>
    </section>
  )
}
