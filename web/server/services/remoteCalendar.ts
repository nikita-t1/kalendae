import { lookup } from 'node:dns/promises'
import { get } from 'node:https'
import ipaddr from 'ipaddr.js'
// Resolve once, refuse mixed public/private records, and connect only to that
// exact IP with the original name retained for certificate checks and SNI.
export async function readRemote(input: string) {
  const url = new URL(input.replace(/^webcal:/i, 'https:'))
  if (
    url.protocol !== 'https:' ||
    url.port ||
    url.username ||
    url.password ||
    !url.hostname.includes('.') ||
    ipaddr.isValid(url.hostname)
  )
    throw Error('Use HTTPS')
  const replies = await lookup(url.hostname, { all: true, family: 4 })
  if (
    !replies.length ||
    replies.some((r) => ipaddr.process(r.address).range() !== 'unicast')
  )
    throw Error('Public addresses only')
  const ip = replies[0]!.address
  return new Promise<string>((resolve, reject) => {
    const req = get(
      {
        hostname: ip,
        servername: url.hostname,
        headers: { Host: url.hostname, Accept: 'text/calendar' },
        path: url.pathname + url.search,
        agent: false,
        signal: AbortSignal.timeout(10000),
      },
      (res) => {
        if (res.statusCode !== 200) {
          res.destroy()
          reject(Error('Feed unavailable'))
          return
        }
        let total = 0
        const chunks: Buffer[] = []
        res.on('data', (chunk) => {
          total += chunk.length
          if (total > 1500000) {
            res.destroy()
            reject(Error('Too large'))
            return
          }
          chunks.push(chunk)
        })
        res.on('error', reject)
        res.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')))
      },
    )
    req.on('error', reject)
  })
}
