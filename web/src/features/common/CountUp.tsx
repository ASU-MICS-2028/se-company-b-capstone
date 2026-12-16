import { useEffect, useState } from 'react'

const reduceMotion = () =>
  typeof window !== 'undefined' && Boolean(window.matchMedia?.('(prefers-reduced-motion: reduce)').matches)

/**
 * A number that counts up when it first appears, like an odometer. Screen readers and
 * "reduce motion" get the final number straight away.
 */
export function CountUp({ value, ms = 400 }: { value: number; ms?: number }) {
  const still = reduceMotion() || value === 0
  // Progress for the current value only; a new value starts again from 0.
  const [progress, setProgress] = useState<{ value: number; p: number }>({ value, p: still ? 1 : 0 })

  useEffect(() => {
    if (still) return
    let frame = 0
    const start = performance.now()
    const tick = (t: number) => {
      const p = Math.min(1, (t - start) / ms)
      setProgress({ value, p })
      if (p < 1) frame = requestAnimationFrame(tick)
    }
    frame = requestAnimationFrame(tick)
    return () => cancelAnimationFrame(frame)
  }, [value, ms, still])

  const final = value.toLocaleString('en-GB')
  const p = still || progress.value !== value ? (still ? 1 : 0) : progress.p
  if (p >= 1) return <>{final}</>
  const shown = Math.round(value * (1 - Math.pow(1 - p, 3))) // ease-out
  return (
    <>
      <span aria-hidden="true">{shown.toLocaleString('en-GB')}</span>
      <span className="visually-hidden">{final}</span>
    </>
  )
}
