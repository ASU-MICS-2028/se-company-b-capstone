import { useState } from 'react'

/**
 * A Storyset illustration from /public/illustrations/<name>.svg (free licence: credited in
 * the sidebar). Decorative only, so alt="" and screen readers skip it. If the file isn't
 * there, nothing shows and the page still works.
 */
export function Illustration({ name, className = '' }: { name: string; className?: string }) {
  const [missing, setMissing] = useState(false)
  if (missing) return null
  return (
    <img
      className={`illustration ${className}`}
      src={`/illustrations/${name}.svg`}
      alt=""
      loading="lazy"
      onError={() => setMissing(true)}
    />
  )
}
