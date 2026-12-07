import { useEffect, useState } from 'react'

/** The dark pop-up message from the Figma (H2s, H3c, H6s). Disappears after 5 seconds. */
export function useToast(initial: string | null = null) {
  const [message, setMessage] = useState<string | null>(initial)

  useEffect(() => {
    if (!message) return
    const timer = setTimeout(() => setMessage(null), 5000)
    return () => clearTimeout(timer)
  }, [message])

  const toast = message && (
    <div className="toast" role="status">
      <span aria-hidden="true">✓ </span>
      {message}
    </div>
  )
  return { toast, showToast: setMessage }
}
