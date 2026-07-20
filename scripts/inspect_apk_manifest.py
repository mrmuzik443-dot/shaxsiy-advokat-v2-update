import struct
import os

path = os.path.join(os.environ['TEMP'], 'apk_manifest_only', 'AndroidManifest.xml')
data = open(path, 'rb').read()

RES_STRING_POOL_TYPE = 0x0001
RES_XML_START_ELEMENT = 0x0102

def u16(b, o): return struct.unpack_from('<H', b, o)[0]
def u32(b, o): return struct.unpack_from('<I', b, o)[0]

header_size = u16(data, 2)
strings = []
off = header_size
while off + 8 <= len(data):
    ctype = u16(data, off)
    csize = u32(data, off + 4)
    if csize < 8:
        break
    if ctype == RES_STRING_POOL_TYPE:
        string_count = u32(data, off + 8)
        flags = u32(data, off + 16)
        strings_start = u32(data, off + 20)
        is_utf8 = bool(flags & (1 << 8))
        offsets_base = off + 28
        for i in range(string_count):
            so = u32(data, offsets_base + i * 4)
            s_addr = off + strings_start + so
            if is_utf8:
                def read_len(p):
                    v = data[p]
                    if v & 0x80:
                        return ((v & 0x7f) << 8) | data[p + 1], 2
                    return v, 1
                _, n1 = read_len(s_addr)
                blen, n2 = read_len(s_addr + n1)
                raw = data[s_addr + n1 + n2:s_addr + n1 + n2 + blen]
                strings.append(raw.decode('utf-8', errors='replace'))
            else:
                strlen = u16(data, s_addr)
                raw = data[s_addr + 2:s_addr + 2 + strlen * 2]
                strings.append(raw.decode('utf-16le'))
        break
    off += csize

def sname(idx):
    if idx == 0xFFFFFFFF:
        return None
    if 0 <= idx < len(strings):
        return strings[idx]
    return f'#{idx:#x}'

results = {}
off = header_size
while off + 8 <= len(data):
    ctype = u16(data, off)
    csize = u32(data, off + 4)
    if csize < 8 or off + csize > len(data):
        break
    if ctype == RES_XML_START_ELEMENT:
        # ResXMLTree_node = header(8) + lineNumber(4) + comment(4) => 16
        # ResXMLTree_attrExt follows at off+16
        ext = off + 16
        ns = u32(data, ext)
        name = u32(data, ext + 4)
        attr_start = u16(data, ext + 8)
        attr_size = u16(data, ext + 10)
        attr_count = u16(data, ext + 12)
        elem = sname(name)
        if elem == 'manifest':
            # attributeStart is offset from start of ResXMLTree_attrExt
            a0 = ext + attr_start
            print(f'manifest attrs={attr_count} size={attr_size} start={attr_start} a0={a0}')
            for a in range(attr_count):
                ap = a0 + a * attr_size
                ans = u32(data, ap)
                aname = u32(data, ap + 4)
                araw = u32(data, ap + 8)
                dtype = data[ap + 15]
                vdata = u32(data, ap + 16)
                aname_s = sname(aname)
                raw_s = sname(araw)
                print(
                    f'  [{a}] {aname_s!r} dtype=0x{dtype:02x} '
                    f'data={vdata} raw={raw_s!r}'
                )
                if aname_s in ('versionCode', 'versionName', 'package'):
                    if dtype == 0x03:
                        results[aname_s] = raw_s if raw_s is not None else (
                            strings[vdata] if vdata < len(strings) else vdata
                        )
                    elif dtype in (0x10, 0x11, 0x12):
                        results[aname_s] = vdata
                    elif aname_s == 'versionName' and raw_s is not None:
                        results[aname_s] = raw_s
                    else:
                        results[aname_s] = vdata if dtype != 0x03 else raw_s
    off += csize

print('RESULT', results)
