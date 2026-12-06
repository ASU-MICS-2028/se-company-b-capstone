// The shapes of the JSON the API sends (docs/api/contract.md).
// In Dart these would be classes with fromJson. In TypeScript a `type` only
// describes the shape, so the parsed JSON can be used directly.

/** A string that can only be one of these three values, like a Dart enum. */
export type Role = 'driver' | 'mechanic' | 'admin'

export type User = {
  id: number
  full_name: string
  email: string | null // `string | null` is Dart's `String?`
  phone: string | null
  role: Role
}

export type LoginResponse = {
  access_token: string
  token_type: string
  expires_in: number // seconds
  user: User
}
