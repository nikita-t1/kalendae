import { XMLParser, XMLValidator } from 'fast-xml-parser'
import { fail } from '../utils/store'

export const xml = (value: unknown) =>
  String(value)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll('\r', '&#13;')
export const href = (v: string) => '<d:href>' + xml(v) + '</d:href>'
export const ns =
  'xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:a="http://apple.com/ns/ical/" xmlns:s="http://calendarserver.org/ns/"'
export const reports = [
  'c:calendar-query',
  'c:calendar-multiget',
  'd:sync-collection',
]
  .map(
    (t) =>
      '<d:supported-report><d:report><' +
      t +
      '/></d:report></d:supported-report>',
  )
  .join('')
export function response(
  path: string,
  props: Record<string, string>,
  want: string[],
) {
  let good = '',
    missing = ''
  for (const tag of Object.keys(props)) {
    if (want.length && !want.includes(tag.split(':')[1]!)) continue
    good += '<' + tag + '>' + props[tag] + '</' + tag + '>'
  }
  for (const k of want)
    if (
      !Object.keys(props).some((t) => t.endsWith(':' + k)) &&
      /^[a-zA-Z][\w-]*$/.test(k)
    )
      missing += '<d:' + k + '/>'
  const part = (s: string, status: string) =>
    s
      ? '<d:propstat><d:prop>' +
        s +
        '</d:prop><d:status>HTTP/1.1 ' +
        status +
        '</d:status></d:propstat>'
      : ''
  return (
    '<d:response>' +
    href(path) +
    part(good, '200 OK') +
    part(missing, '404 Not Found') +
    '</d:response>'
  )
}
export const absent = (path: string) =>
  '<d:response>' +
  href(path) +
  '<d:status>HTTP/1.1 404 Not Found</d:status></d:response>'
export function parseXML(raw: string) {
  if (!raw) return {}
  if (/<!DOCTYPE|<!ENTITY/i.test(raw) || XMLValidator.validate(raw) !== true)
    return fail(400, 'Malformed XML')
  return new XMLParser({
    removeNSPrefix: true,
    ignoreAttributes: false,
    parseTagValue: false,
    maxNestedTags: 32,
    ignoreDeclaration: true,
  }).parse(raw)
}
