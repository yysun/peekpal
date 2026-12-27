// Public Pages only navigates. Credentials and the private feed stay on the relay.
export function relayOrigin(value) {
  const input = value.trim()
  if (!/^https:\/\/[a-z0-9.-]+(?::[0-9]{1,5})?\/?$/i.test(input)) return null
  try {
    const url = new URL(input)
    if (!url.hostname.includes('.') || url.port === '0') return null
    if (url.hostname.split('.').some((part) => !/^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/.test(part))) return null
    return url.origin
  } catch {
    return null
  }
}

// Scope the preference to this Pages project on hosts that share an origin.
export function watchLive() {
  const key = 'peekpal.relay.' + location.pathname
  const dialog = document.querySelector('#destination')
  const field = dialog.querySelector('input')
  const error = dialog.querySelector('[role=alert]')
  const forget = dialog.querySelector('#forget-relay')
  function remember(origin) {
    try {
      if (origin) localStorage.setItem(key, origin)
      else localStorage.removeItem(key)
      return true
    } catch {
      return false
    }
  }
  document.querySelector('#watch').onclick = () => {
    try {
      field.value = relayOrigin(localStorage.getItem(key) || '') || ''
    } catch {
      field.value = ''
    }
    forget.hidden = !field.value
    dialog.showModal()
  }
  forget.onclick = () => {
    if (!remember(null)) {
      error.textContent = 'This browser blocked changes to saved addresses.'
      return
    }
    field.value = error.textContent = ''
    forget.hidden = true
    field.focus()
  }
  dialog.onclose = () => {
    error.textContent = ''
    field.value = ''
  }
  dialog.querySelector('form').onsubmit = (event) => {
    event.preventDefault()
    if (event.submitter?.value === 'cancel') return dialog.close()
    const origin = relayOrigin(field.value)
    if (!origin) {
      error.textContent = 'Enter only an HTTPS address, like https://relay.example.org'
      field.focus()
      return
    }
    remember(origin)
    dialog.close()
    location.assign(origin)
  }
}

// Keep the current flight running. A fresh launch reads the deployed demo.
export async function installDemo() {
  if (!('serviceWorker' in navigator)) return
  try {
    const registration = await navigator.serviceWorker.register('./sw.js')
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState === 'visible') registration.active?.postMessage('refresh')
    })
  } catch {
    // Storage restrictions and unsupported hosts still allow ordinary viewing.
  }
}
