export class ApiError extends Error {
  status: number
  code: string
  details?: Record<string, string[]>

  constructor(message: string, status: number, code: string, details?: Record<string, string[]>) {
    super(message)
    this.status = status
    this.code = code
    this.details = details
  }
}

type ContextHeadersProvider = () => {
  csrfToken: string | null
  propertyId: number | null
  occupancyId: number | null
}

let getContextHeaders: ContextHeadersProvider = () => ({
  csrfToken: null,
  propertyId: null,
  occupancyId: null,
})

let onCsrfTokenReceived: (token: string) => void = () => {}

export function configureApiClient(
  provider: ContextHeadersProvider,
  csrfUpdater: (token: string) => void,
) {
  getContextHeaders = provider
  onCsrfTokenReceived = csrfUpdater
}

function getCookie(name: string): string | null {
  const match = document.cookie.match(new RegExp(`(^| )${name}=([^;]+)`))
  return match ? decodeURIComponent(match[2]) : null
}

export async function apiRequest<T>(
  path: string,
  options: {
    method?: string
    body?: unknown
    isFormData?: boolean
    propertyIdOverride?: number | null
  } = {},
): Promise<T> {
  const method = options.method || 'GET'
  const ctx = getContextHeaders()
  const headers: Record<string, string> = {}

  if (!options.isFormData) {
    headers['Content-Type'] = 'application/json'
  }

  const csrf = ctx.csrfToken || getCookie('XSRF-TOKEN')
  if (csrf && method !== 'GET' && method !== 'HEAD') {
    headers['X-CSRF-Token'] = csrf
  }

  const propId = options.propertyIdOverride !== undefined ? options.propertyIdOverride : ctx.propertyId
  if (propId) {
    headers['X-Property-Id'] = String(propId)
  }
  if (ctx.occupancyId) {
    headers['X-Occupancy-Id'] = String(ctx.occupancyId)
  }

  const response = await fetch(`/api/v1${path}`, {
    method,
    credentials: 'include',
    headers,
    body: options.body
      ? options.isFormData
        ? (options.body as FormData)
        : JSON.stringify(options.body)
      : undefined,
  })

  const headerCsrf = response.headers.get('X-CSRF-Token')
  if (headerCsrf) {
    onCsrfTokenReceived(headerCsrf)
  }

  const json = await response.json().catch(() => ({}))

  if (!response.ok) {
    const err = json?.error || {}
    throw new ApiError(
      err.message || `Request failed with status ${response.status}`,
      response.status,
      err.code || 'api_error',
      err.details,
    )
  }

  return json.data as T
}
