/* Bounded AAC-LC demultiplexer for Bilibili audio-only fragmented MP4. */
struct span { const unsigned char *p; size_t n; };
struct audio { uint32_t track; unsigned rate, channels; unsigned char asc[16]; unsigned asc_len; int raw_mode; };
struct run { struct span table; uint32_t count, stride, size_at, data_offset; };
struct progressive { struct span sizes, chunks, layout; uint32_t count, fixed, offset_width; };

static unsigned char metadata[128 * 1024];
static unsigned char packet[8191];

static uint32_t be32(const unsigned char *p)
{
    return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3];
}

static int child(struct span *parent, const char *name, struct span *out)
{
    while (parent->n >= 8) {
        uint32_t size = be32(parent->p);
        if (size < 8 || size > parent->n) return 0;
        int match = !memcmp(parent->p + 4, name, 4);
        if (match) *out = (struct span){parent->p + 8, size - 8};
        parent->p += size;
        parent->n -= size;
        if (match) return 1;
    }
    return 0;
}

static int find_box(struct span parent, const char *name, struct span *out)
{
    return child(&parent, name, out);
}

static int descriptor(struct span *s, unsigned tag, struct span *out)
{
    if (!s->n || *s->p++ != tag) return 0;
    --s->n;
    size_t size = 0;
    for (unsigned i = 0; i < 4 && s->n; ++i) {
        unsigned b = *s->p++;
        --s->n;
        size = size * 128 + (b & 127);
        if (!(b & 128)) {
            if (size > s->n) return 0;
            *out = (struct span){s->p, size};
            s->p += size;
            s->n -= size;
            return 1;
        }
    }
    return 0;
}

static int audio_config(struct span esds, struct audio *a)
{
    struct span es, decoder, config;
    if (esds.n < 4 || be32(esds.p) != 0) return 0;
    esds = (struct span){esds.p + 4, esds.n - 4};
    if (!descriptor(&esds, 3, &es) || es.n < 3) return 0;
    /* This source never uses dependency, URL or OCR fields. */
    if (es.p[2] & 0xe0) return 0;
    es = (struct span){es.p + 3, es.n - 3};
    if (!descriptor(&es, 4, &decoder) || decoder.n < 13 || decoder.p[0] != 0x40) return 0;
    decoder = (struct span){decoder.p + 13, decoder.n - 13};
    if (!descriptor(&decoder, 5, &config) || config.n < 2) return 0;
    unsigned aot = config.p[0] >> 3;
    if (aot == 5 || aot == 29 || (aot == 2 && config.n > 2)) {
        if (config.n > sizeof(a->asc)) return 0;
        memcpy(a->asc, config.p, config.n);
        a->asc_len = (unsigned)config.n;
        a->raw_mode = 1;
        return switch_raw_decoder(a->asc, a->asc_len);
    }
    if (aot != 2) return 0;
    a->raw_mode = 0;
    a->rate = (config.p[0] & 7) * 2 + (config.p[1] >> 7);
    a->channels = config.p[1] >> 3 & 15;
    /* ADTS cannot represent a PCE layout or a custom sample rate here. */
    return a->rate < 13 && a->channels >= 1 && a->channels <= 2 && !(config.p[1] & 7);
}

static int moov_config(struct span moov, struct audio *a, struct progressive *p)
{
    struct span trak, extra, tkhd, mdia, hdlr, minf, stbl, stsd, mp4a, esds;
    if (!child(&moov, "trak", &trak) || child(&moov, "trak", &extra) ||
        !child(&trak, "tkhd", &tkhd) || !tkhd.n || tkhd.p[0] > 1 ||
        !child(&trak, "mdia", &mdia) || !find_box(mdia, "hdlr", &hdlr) ||
        hdlr.n < 12 || memcmp(hdlr.p + 8, "soun", 4) ||
        !find_box(mdia, "minf", &minf) || !child(&minf, "stbl", &stbl) ||
        !find_box(stbl, "stsd", &stsd) || stsd.n < 8 || be32(stsd.p + 4) != 1) return 0;
    size_t id_at = tkhd.p[0] == 0 ? 12 : 20;
    if (tkhd.n < id_at + 4 || !(a->track = be32(tkhd.p + id_at))) return 0;
    struct span sizes, offsets, layout, times, mdhd;
    if (find_box(stbl, "stsz", &sizes) && sizes.n >= 12 && be32(sizes.p + 8)) {
        p->fixed = be32(sizes.p + 4);
        p->count = be32(sizes.p + 8);
        if (p->count > 65536 || (!p->fixed && p->count > (sizes.n - 12) / 4)) return 0;
        p->sizes = (struct span){sizes.p + 12, sizes.n - 12};
        p->offset_width = 4;
        if (!find_box(stbl, "stco", &offsets)) {
            if (!find_box(stbl, "co64", &offsets)) return 0;
            p->offset_width = 8;
        }
        if (offsets.n < 8 || !find_box(stbl, "stsc", &layout) || layout.n < 8 ||
            !find_box(stbl, "stts", &times) || times.n < 8 ||
            !find_box(mdia, "mdhd", &mdhd) || mdhd.n < 16 || mdhd.p[0] > 1) return 0;
        uint32_t chunks = be32(offsets.p + 4), runs = be32(layout.p + 4), durations = be32(times.p + 4);
        size_t scale_at = mdhd.p[0] == 1 ? 20 : 12;
        if (mdhd.n < scale_at + 4 || !chunks || chunks > (offsets.n - 8) / p->offset_width ||
            !runs || runs > (layout.n - 8) / 12 || !durations || durations > (times.n - 8) / 8) return 0;
        uint32_t scale = be32(mdhd.p + scale_at);
        uint64_t samples = 0, ticks = 0;
        for (uint32_t i = 0; i < durations; ++i) {
            uint32_t n = be32(times.p + 8 + i * 8), delta = be32(times.p + 12 + i * 8);
            samples += n;
            if (samples > p->count || !delta || delta > 2048) return 0;
            ticks += (uint64_t)n * delta;
        }
        if (!scale || samples != p->count) return 0;
        uint64_t ms = ticks * 1000 / scale, gap = ms > expected_ms ? ms - expected_ms : expected_ms - ms;
        if (gap > 2500) return 0;
        p->chunks = (struct span){offsets.p + 8, (size_t)chunks * p->offset_width};
        p->layout = (struct span){layout.p + 8, (size_t)runs * 12};
    }
    stsd = (struct span){stsd.p + 8, stsd.n - 8};
    if (!child(&stsd, "mp4a", &mp4a) || mp4a.n < 28 || mp4a.p[8] || mp4a.p[9]) return 0;
    mp4a = (struct span){mp4a.p + 28, mp4a.n - 28};
    return child(&mp4a, "esds", &esds) && audio_config(esds, a);
}

static int moof_run(struct span moof, uint32_t track, struct run *r)
{
    struct span traf, extra, tfhd, trun;
    if (!child(&moof, "traf", &traf) || child(&moof, "traf", &extra) ||
        !child(&traf, "tfhd", &tfhd) || tfhd.n < 8 || be32(tfhd.p + 4) != track ||
        !child(&traf, "trun", &trun) || trun.n < 12 || child(&traf, "trun", &extra)) return 0;
    uint32_t header_flags = be32(tfhd.p), flags = be32(trun.p) & 0xffffff;
    if ((header_flags & 0x020001) != 0x020000 || trun.p[0] > 1 ||
        (flags & 0x201) != 0x201 || (flags & ~0xf05u)) return 0;
    r->count = be32(trun.p + 4);
    r->data_offset = be32(trun.p + 8);
    r->size_at = flags & 0x100 ? 4 : 0;
    r->stride = r->size_at + 4 + (flags & 0x400 ? 4 : 0) + (flags & 0x800 ? 4 : 0);
    size_t at = flags & 4 ? 16 : 12;
    if (at > trun.n || !r->count || r->count > (trun.n - at) / r->stride) return 0;
    r->table = (struct span){trun.p + at, trun.n - at};
    return 1;
}

static int consume(uint32_t size, unsigned char *keep)
{
    if (keep) return stream_read(keep, size, 1) == size;
    while (size) {
        size_t chunk = size > sizeof(packet) ? sizeof(packet) : size;
        if (stream_read(packet, chunk, 1) != chunk) return 0;
        size -= (uint32_t)chunk;
    }
    return 1;
}

static int write_packet(struct audio a, uint32_t n)
{
    if (!n || n > sizeof(packet) - 7 || !consume(n, packet)) return 0;
    if (a.raw_mode) return decode_packet(NULL, packet, n);
    uint32_t frame = n + 7;
    unsigned char header[7] = {0xff, 0xf1, 0x40 | a.rate << 2 | a.channels >> 2,
        (a.channels & 3) << 6 | (frame >> 11), frame >> 3, (frame & 7) << 5 | 0x1f, 0xfc};
    return decode_packet(header, packet, n);
}

static int write_packets(struct audio a, struct run r, uint32_t payload)
{
    uint32_t total = 0;
    for (uint32_t i = 0; i < r.count; ++i) {
        uint32_t n = be32(r.table.p + i * r.stride + r.size_at);
        if (!n || n > sizeof(packet) - 7 || n > payload - total) return 0;
        total += n;
    }
    if (total != payload) return 0;
    for (uint32_t i = 0; i < r.count; ++i) {
        uint32_t n = be32(r.table.p + i * r.stride + r.size_at);
        if (!write_packet(a, n)) return 0;
    }
    return 1;
}

static int progressive_packets(struct audio a, struct progressive p, uint64_t start, uint32_t size)
{
    uint64_t at = start, end = at + size;
    uint32_t chunk = 1, sample = 0, per_chunk = 0;
    for (size_t i = 0; i < p.chunks.n; i += p.offset_width, ++chunk) {
        if (p.layout.n && be32(p.layout.p) == chunk) {
            per_chunk = be32(p.layout.p + 4);
            if (be32(p.layout.p + 8) != 1) return 0;
            p.layout.p += 12; p.layout.n -= 12;
        }
        if (!per_chunk || per_chunk > p.count - sample ||
            (p.layout.n && be32(p.layout.p) <= chunk)) return 0;
        uint64_t offset = be32(p.chunks.p + i);
        if (p.offset_width == 8) offset = (offset << 32) | be32(p.chunks.p + i + 4);
        if (offset < at || offset > end || !consume((uint32_t)(offset - at), NULL)) return 0;
        at = offset;
        for (uint32_t j = 0; j < per_chunk; ++j, ++sample) {
            uint32_t n = p.fixed ? p.fixed : be32(p.sizes.p + sample * 4);
            if (n > end - at || !write_packet(a, n)) return 0;
            at += n;
        }
    }
    return sample == p.count && !p.layout.n && consume((uint32_t)(end - at), NULL);
}

static int convert(void)
{
    struct audio a = {0};
    struct run pending = {0};
    struct progressive normal = {0};
    uint32_t fragment_size = 0;
    uint64_t offset = 0;
    unsigned char box[8];
    int wrote = 0;
    for (;;) {
        uint64_t decoded_ms = sample_rate ? decoded_frames * 1000 / sample_rate : 0;
        int required = !wrote || fragment_size || decoded_ms + 3000 < expected_ms;
        size_t n = stream_read(box, sizeof(box), required);
        if (!offset && n==sizeof(box) && (!memcmp(box,"ID3",3) ||
            (box[0]==0xff && (box[1]&0xe6)==0xe2))) return convert_mp3(box);
        if (!n && !transfer_failed) return wrote && !fragment_size;
        if (n != sizeof(box) || be32(box) < 8) return 0;
        offset += 8;
        uint32_t size = be32(box) - 8;
        int moov = !memcmp(box + 4, "moov", 4), moof = !memcmp(box + 4, "moof", 4);
        int mdat = !memcmp(box + 4, "mdat", 4);
        if (fragment_size && !mdat) return 0;
        if (moov || moof) {
            if (size > sizeof(metadata) || !consume(size, metadata)) return 0;
            struct span data = {metadata, size};
            if (moov) {
                if (a.track || !moov_config(data, &a, &normal)) return 0;
            } else {
                if (!a.track || normal.count || !moof_run(data, a.track, &pending)) return 0;
                fragment_size = size + 8;
            }
        } else if (mdat) {
            if (normal.count) {
                if (wrote || !progressive_packets(a, normal, offset, size)) return 0;
            } else if (!fragment_size || pending.data_offset != fragment_size + 8 ||
                !write_packets(a, pending, size)) return 0;
            wrote = 1;
            fragment_size = 0;
        } else if (!consume(size, NULL)) return 0;
        offset += size;
    }
}

