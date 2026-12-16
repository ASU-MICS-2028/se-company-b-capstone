import { useState } from 'react'
import { formatDate } from '../../domain/mechanics'
import { ToolIcon } from './ToolIcon'

/** A one-time sign-in code with a Copy button. Shown once; the server keeps only a hash. */
export function OneTimeCode({ code, expiresAt, title }: { code: string; expiresAt: string; title: string }) {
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
      <p className="invite-code" aria-label={`Code ${code.split('').join(' ')}`}>
        {code}
      </p>
      <p className="muted small">Valid until {formatDate(expiresAt.slice(0, 10))}. It works once.</p>
      <div className="actions">
        <button type="button" onClick={copy}>
          <ToolIcon name={copied ? 'check' : 'copy'} />
          {copied ? 'Copied' : 'Copy code'}
        </button>
      </div>
      <p className="muted small">This is the only time the code is shown. Copy it before you leave this page.</p>
    </section>
  )
}
