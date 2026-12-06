/* Keep the original network reader and PCM queue for the stock FLAC
 * decoder. STREAMINFO must prove the duration before any samples are queued. */
struct flac_input {
    unsigned char header[42];
    size_t copied;
    unsigned rate, channels, bits, max_block;
    uint64_t samples;
    int failed;
    unsigned (*blocksize)(const void *);
    unsigned (*get_rate)(const void *);
    unsigned (*get_channels)(const void *);
    unsigned (*get_bits)(const void *);
};

static int flac_read(const void *stream, unsigned char *buffer, size_t *size, void *opaque)
{
    (void)stream;
    struct flac_input *input = opaque;
    size_t head = sizeof(input->header) - input->copied;
    if (head > *size) head = *size;
    if (head) {
        memcpy(buffer, input->header + input->copied, head);
        input->copied += head;
    }
    size_t next = stream_read(buffer + head, *size - head, 0);
    *size = head + next;
    return *size ? 0 : transfer_failed ? 2 : 1;
}

static int flac_pcm(const void *stream, const void *frame, const int32_t *const audio[], void *opaque)
{
    (void)frame;
    struct flac_input *input = opaque;
    unsigned frames = input->blocksize(stream);
    if (input->failed || !frames || frames > input->max_block ||
        input->channels != input->get_channels(stream) || input->bits != input->get_bits(stream) ||
        input->rate != input->get_rate(stream) || decoded_frames + frames > input->samples) return 1;
    int16_t pcm[2048 * 2];
    for (unsigned at = 0; at < frames;) {
        unsigned count = frames - at > 2048 ? 2048 : frames - at;
        for (unsigned i = 0; i < count; ++i)
            for (unsigned c = 0; c < input->channels; ++c)
                pcm[i * input->channels + c] = (int16_t)(audio[c][at+i] >> (input->bits - 16));
        if (!queue_decoded_pcm(pcm, input->rate, input->channels, count)) return 1;
        at += count;
    }
    return 0;
}

static void flac_error(const void *stream, int code, void *opaque)
{
    (void)stream;
    (void)code;
    ((struct flac_input *)opaque)->failed = 1;
}

static int convert_flac(void)
{
    struct flac_input input = {0};
    unsigned char *header = input.header;
    if (stream_read(header, sizeof(input.header), 1) != sizeof(input.header) ||
        memcmp(header, "fLaC", 4) || (header[4] & 0x7f) != 0 ||
        header[5] || header[6] || header[7] != 34) return 0;
    input.max_block = (unsigned)header[10] << 8 | header[11];
    input.rate = (unsigned)header[18] << 12 | (unsigned)header[19] << 4 | header[20] >> 4;
    input.channels = ((header[20] >> 1) & 7) + 1;
    input.bits = ((header[20] & 1) << 4 | header[21] >> 4) + 1;
    input.samples = (uint64_t)(header[21] & 15) << 32 | be32(header + 22);
    if (input.rate < 8000 || input.rate > 96000 || input.channels > 2 ||
        input.bits < 16 || input.bits > 24 || !input.max_block || input.max_block > 8192) return 0;
    uint64_t duration = input.samples * 1000 / input.rate;
    uint64_t gap = duration > expected_ms ? duration - expected_ms : expected_ms - duration;
    if (gap > 2500) return 0;

    void *library = dlopen("libFLAC.so.8", RTLD_NOW | RTLD_LOCAL);
    if (!library) return 0;
    void *(*create)(void) = dlsym(library, "FLAC__stream_decoder_new");
    void (*destroy)(void *) = dlsym(library, "FLAC__stream_decoder_delete");
    int (*initialize)(void *, int (*)(const void *, unsigned char *, size_t *, void *),
        void *, void *, void *, void *,
        int (*)(const void *, const void *, const int32_t *const [], void *),
        void *, void (*)(const void *, int, void *), void *) =
        dlsym(library, "FLAC__stream_decoder_init_stream");
    int (*process)(void *) = dlsym(library, "FLAC__stream_decoder_process_until_end_of_stream");
    input.blocksize = dlsym(library, "FLAC__stream_decoder_get_blocksize");
    input.get_rate = dlsym(library, "FLAC__stream_decoder_get_sample_rate");
    input.get_channels = dlsym(library, "FLAC__stream_decoder_get_channels");
    input.get_bits = dlsym(library, "FLAC__stream_decoder_get_bits_per_sample");
    int ok = 0;
    if (create && destroy && initialize && process && input.blocksize &&
        input.get_rate && input.get_channels && input.get_bits) {
        void *stream = create();
        if (stream) {
            ok = !initialize(stream, flac_read, NULL, NULL, NULL, NULL, flac_pcm,
                             NULL, flac_error, &input) &&
                process(stream) && !input.failed && !transfer_failed && decoded_frames == input.samples;
            destroy(stream);
        }
    }
    dlclose(library);
    return ok;
}
