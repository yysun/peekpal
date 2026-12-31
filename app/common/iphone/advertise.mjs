// Windows DNS-SD for one interface and one viewer. Only publish public records.
// The parent owns stdin. No service, pairing key or listener survives its exit.
import { createSocket } from 'node:dgram'
import { isIPv4 } from 'node:net'
import { pathToFileURL } from 'node:url'

const group = '224.0.0.251', port = 5353
const name = value => Buffer.concat([...value.split('.').map(s => Buffer.from(String.fromCharCode(s.length) + s)), Buffer.of(0)])
const word = n => Buffer.of(n >> 8, n & 255)
const service = name('_peekpal._tcp.local')

export function announcement(ip, id, ttl = 120) {
  if (!isIPv4(ip) || !/^[a-f0-9]{16}$/.test(id)) throw Error('Invalid viewer address')
  const instance = name('Windows-' + id + '._peekpal._tcp.local')
  const host = name('peekpal-' + id + '.local')
  const record = (owner, type, data) => Buffer.concat([owner, word(type), word(type === 12 ? 1 : 0x8001),
    Buffer.of(0, 0, 0, ttl), word(data.length), data])
  return Buffer.concat([Buffer.of(0,0,132,0,0,0,0,4,0,0,0,0),
    record(service, 12, instance),
    record(instance, 33, Buffer.concat([word(0), word(0), word(47631), host])),
    record(instance, 16, Buffer.of(0)), record(host, 1, Buffer.from(ip.split('.').map(Number)))])
}

// A first question needs no compression. Never chase pointers or reflect to a sender.
export function asks(packet, id) {
  if (packet.length < 17 || packet[2] & 0x80 || !packet.readUInt16BE(4)) return false
  const question = packet.subarray(12, 112).toString('latin1').toLowerCase()
  return [service, name('windows-' + id + '._peekpal._tcp.local'), name('peekpal-' + id + '.local')]
    .some(owner => question.startsWith(owner.toString('latin1')) && question.length >= owner.length + 4)
}

function advertise(ip, id) {
  const answer = announcement(ip, id)
  const socket = createSocket({ type: 'udp4', reuseAddr: true })
  socket.bind(port, () => {
    socket.addMembership(group, ip)
    socket.setMulticastInterface(ip)
    socket.setMulticastTTL(255)
    let next = 0
    const send = () => {
      if (Date.now() < next) return
      next = Date.now() + 500
      socket.send(answer, port, group)
    }
    socket.on('message', packet => { if (asks(packet, id)) send() })
    send()
    const again = setTimeout(send, 1000)
    process.stdin.on('end', () => {
      clearTimeout(again)
      socket.removeAllListeners('message')
      socket.send(announcement(ip, id, 0), port, group, () => socket.close())
    }).resume()
  })
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) advertise(...process.argv.slice(2))
