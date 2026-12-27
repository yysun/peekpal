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

export function watchLive() {
  const dialog = document.querySelector('#destination')
  const field = dialog.querySelector('input')
  const error = dialog.querySelector('[role=alert]')
  document.querySelector('#watch').onclick = () => dialog.showModal()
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
    dialog.close()
    location.assign(origin)
  }
}
