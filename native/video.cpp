// Saves pictures and sound from the game as an MP4 (H.264 and AAC) with Windows Media Foundation.
//
// One recording at a time. The game thread hands over pictures and sound; a worker thread opens
// the file, converts, encodes and closes it, so the game never waits for the encoder. Pictures are
// read back from OpenGL through a ring of buffers and collected a frame or more later, so the game
// does not wait for the graphics card either. Media Foundation is loaded by name: a Windows without
// it (the N editions) loses only video saving.
#include "gdextension_interface.h"
#define WIN32_LEAN_AND_MEAN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <cguid.h>
#include <initguid.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <mftransform.h>
#include <GL/gl.h>
#include <GL/glext.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace {
using Bytes = std::vector<uint8_t>;
constexpr int64_t SECOND = 10000000;  // Media Foundation counts time in units of 100 ns.
// Pictures waiting for the encoder. Beyond this new ones are left out, which holds memory at
// about 100 MB for 1080p.
constexpr size_t MOST_WAITING = 12;

enum State { IDLE, OPENING, RUNNING, FINISHING, DONE, FAILED };
enum Info { STATE, RESULT, PICTURES, LEFT_OUT, HARDWARE, COPY_WORST_US, COPY_TOTAL_US };

struct Item {
    bool picture;
    int64_t time;
    Bytes data;
};

struct Recording {
    std::wstring path;
    int width = 0, height = 0, fps = 0, bitrate = 0, rate_in = 0, rate_out = 0;
    std::mutex lock;
    std::condition_variable wake;
    std::deque<Item> queue;
    size_t pictures_waiting = 0;
    std::vector<Bytes> spare;
    bool ending = false;
    std::atomic<int> state{IDLE}, result{0}, pictures{0}, left_out{0}, hardware{0};
    int64_t copy_worst = 0, copy_total = 0;
    // Position in the input sound of the next output sample, and the sample before this block.
    double cursor = 0.0;
    float previous[2] = {0.0f, 0.0f};
    int64_t sound_written = 0;
} rec;
std::thread worker;
// Set once a hardware encoder has failed, so later recordings use Windows' own.
std::atomic<bool> avoid_hardware{false};

int64_t microseconds() {
    return std::chrono::duration_cast<std::chrono::microseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count();
}

// ---- Media Foundation, on the worker thread only

template<class T> struct Com {
    T *p = nullptr;
    Com() = default;
    Com(const Com &) = delete;
    Com &operator=(const Com &) = delete;
    ~Com() { clear(); }
    void clear() {
        if (p) p->Release();
        p = nullptr;
    }
    T *operator->() const { return p; }
    T **out() {
        clear();
        return &p;
    }
};

struct Foundation {
    decltype(&::MFStartup) startup = nullptr;
    decltype(&::MFShutdown) shutdown = nullptr;
    decltype(&::MFCreateMediaType) media_type = nullptr;
    decltype(&::MFCreateAttributes) attributes = nullptr;
    decltype(&::MFCreateMemoryBuffer) buffer = nullptr;
    decltype(&::MFCreateSample) sample = nullptr;
    decltype(&::MFCreateSinkWriterFromURL) writer = nullptr;

    template<class T> static void find(HMODULE from, const char *name, T &to) {
        to = from ? reinterpret_cast<T>(reinterpret_cast<void *>(GetProcAddress(from, name))) : nullptr;
    }
    bool load() {
        if (writer) return true;
        HMODULE platform = LoadLibraryExW(L"mfplat.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
        HMODULE reader = LoadLibraryExW(L"mfreadwrite.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
        find(platform, "MFStartup", startup);
        find(platform, "MFShutdown", shutdown);
        find(platform, "MFCreateMediaType", media_type);
        find(platform, "MFCreateAttributes", attributes);
        find(platform, "MFCreateMemoryBuffer", buffer);
        find(platform, "MFCreateSample", sample);
        if (startup && shutdown && media_type && attributes && buffer && sample)
            find(reader, "MFCreateSinkWriterFromURL", writer);
        return writer != nullptr;
    }
} mf;

#define TRY(call) do { HRESULT hr_ = (call); if (FAILED(hr_)) return hr_; } while (0)

uint64_t pair(uint32_t high, uint32_t low) { return uint64_t(high) << 32 | low; }

struct Writer {
    Com<IMFSinkWriter> sink;
    DWORD video = 0, sound = 0;
};

HRESULT video_type(IMFMediaType *type, const GUID &format) {
    TRY(type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video));
    TRY(type->SetGUID(MF_MT_SUBTYPE, format));
    TRY(type->SetUINT64(MF_MT_FRAME_SIZE, pair(rec.width, rec.height)));
    TRY(type->SetUINT64(MF_MT_FRAME_RATE, pair(rec.fps, 1)));
    TRY(type->SetUINT64(MF_MT_PIXEL_ASPECT_RATIO, pair(1, 1)));
    TRY(type->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive));
    TRY(type->SetUINT32(MF_MT_YUV_MATRIX, MFVideoTransferMatrix_BT709));
    TRY(type->SetUINT32(MF_MT_VIDEO_PRIMARIES, MFVideoPrimaries_BT709));
    TRY(type->SetUINT32(MF_MT_TRANSFER_FUNCTION, MFVideoTransFunc_709));
    return type->SetUINT32(MF_MT_VIDEO_NOMINAL_RANGE, MFNominalRange_16_235);
}

HRESULT sound_type(IMFMediaType *type, const GUID &format) {
    TRY(type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio));
    TRY(type->SetGUID(MF_MT_SUBTYPE, format));
    TRY(type->SetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16));
    TRY(type->SetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rec.rate_out));
    return type->SetUINT32(MF_MT_AUDIO_NUM_CHANNELS, 2);
}

HRESULT open_writer(Writer &to, bool hardware) {
    Com<IMFAttributes> options;
    TRY(mf.attributes(options.out(), 3));
    TRY(options->SetGUID(MF_TRANSCODE_CONTAINERTYPE, MFTranscodeContainerType_MPEG4));
    TRY(options->SetUINT32(MF_READWRITE_ENABLE_HARDWARE_TRANSFORMS, hardware));
    // keep_pace() below holds back the pictures instead.
    TRY(options->SetUINT32(MF_SINK_WRITER_DISABLE_THROTTLING, TRUE));
    TRY(mf.writer(rec.path.c_str(), nullptr, options.p, to.sink.out()));

    Com<IMFMediaType> type;
    TRY(mf.media_type(type.out()));
    TRY(video_type(type.p, MFVideoFormat_H264));
    TRY(type->SetUINT32(MF_MT_AVG_BITRATE, rec.bitrate));
    TRY(type->SetUINT32(MF_MT_MPEG2_PROFILE, 100));  // High
    TRY(to.sink->AddStream(type.p, &to.video));
    TRY(mf.media_type(type.out()));
    TRY(video_type(type.p, MFVideoFormat_NV12));
    TRY(type->SetUINT32(MF_MT_DEFAULT_STRIDE, rec.width));
    TRY(to.sink->SetInputMediaType(to.video, type.p, nullptr));

    TRY(mf.media_type(type.out()));
    TRY(sound_type(type.p, MFAudioFormat_AAC));
    TRY(type->SetUINT32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, 24000));
    TRY(to.sink->AddStream(type.p, &to.sound));
    TRY(mf.media_type(type.out()));
    TRY(sound_type(type.p, MFAudioFormat_PCM));
    TRY(type->SetUINT32(MF_MT_AUDIO_BLOCK_ALIGNMENT, 4));
    TRY(type->SetUINT32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, rec.rate_out * 4));
    TRY(to.sink->SetInputMediaType(to.sound, type.p, nullptr));
    TRY(to.sink->BeginWriting());

    Com<IMFTransform> encoder;
    Com<IMFAttributes> about;
    UINT32 length = 0;
    rec.hardware = SUCCEEDED(to.sink->GetServiceForStream(to.video, IID_NULL, IID_IMFTransform,
                                                          reinterpret_cast<void **>(encoder.out())))
        && SUCCEEDED(encoder->GetAttributes(about.out())) && about.p
        && SUCCEEDED(about->GetStringLength(MFT_ENUM_HARDWARE_URL_Attribute, &length));
    return S_OK;
}

// RGBA to NV12, BT.709 at the video range of 16 to 235.
void to_nv12(const uint8_t *from, uint8_t *to, int width, int height) {
    for (int y = 0; y < height; y++) {
        const uint8_t *in = from + size_t(y) * width * 4;
        uint8_t *luma = to + size_t(y) * width;
        for (int x = 0; x < width; x++)
            luma[x] = uint8_t(16 + ((47 * in[x * 4] + 157 * in[x * 4 + 1] + 16 * in[x * 4 + 2] + 128) >> 8));
    }
    uint8_t *chroma = to + size_t(width) * height;
    for (int y = 0; y < height; y += 2) {
        const uint8_t *a = from + size_t(y) * width * 4, *b = a + size_t(width) * 4;
        for (int x = 0; x < width; x += 2, a += 8, b += 8, chroma += 2) {
            int red = a[0] + a[4] + b[0] + b[4];
            int green = a[1] + a[5] + b[1] + b[5];
            int blue = a[2] + a[6] + b[2] + b[6];
            chroma[0] = uint8_t(128 + ((-26 * red - 86 * green + 112 * blue + 512) >> 10));
            chroma[1] = uint8_t(128 + ((112 * red - 102 * green - 10 * blue + 512) >> 10));
        }
    }
}

template<class Fill> HRESULT write(Writer &to, DWORD stream, DWORD size, int64_t time, int64_t duration, Fill fill) {
    Com<IMFMediaBuffer> buffer;
    TRY(mf.buffer(size, buffer.out()));
    BYTE *data = nullptr;
    TRY(buffer->Lock(&data, nullptr, nullptr));
    fill(data);
    TRY(buffer->Unlock());
    TRY(buffer->SetCurrentLength(size));
    Com<IMFSample> sample;
    TRY(mf.sample(sample.out()));
    TRY(sample->AddBuffer(buffer.p));
    TRY(sample->SetSampleTime(time));
    TRY(sample->SetSampleDuration(duration));
    return to.sink->WriteSample(stream, sample.p);
}

// Lets the encoder catch up, so pictures wait in our own bounded queue and not in Windows.
void keep_pace(Writer &to) {
    for (int k = 0; k < 500; k++) {
        MF_SINK_WRITER_STATISTICS counts{};
        counts.cb = sizeof(counts);
        if (FAILED(to.sink->GetStatistics(to.video, &counts))) return;
        if (counts.qwNumSamplesReceived < counts.qwNumSamplesEncoded + 30) return;
        std::this_thread::sleep_for(std::chrono::milliseconds(2));
    }
}

// Sound arrives as pairs of floats at the game's rate; AAC takes 44100 or 48000.
HRESULT write_sound(Writer &to, const Bytes &data) {
    const auto *in = reinterpret_cast<const float *>(data.data());
    const int count = int(data.size() / 8);
    if (!count) return S_OK;
    std::vector<int16_t> out;
    auto put = [&](float value) { out.push_back(int16_t(std::clamp(value, -1.0f, 1.0f) * 32767.0f)); };
    if (rec.rate_in == rec.rate_out) {
        out.reserve(count * 2);
        for (int i = 0; i < count * 2; i++) put(in[i]);
    } else {
        // cursor counts from the last pair of the block before this one.
        const double step = double(rec.rate_in) / rec.rate_out;
        for (; rec.cursor < count; rec.cursor += step) {
            const int i = int(rec.cursor);
            const float share = float(rec.cursor - i);
            for (int side = 0; side < 2; side++) {
                const float a = i ? in[(i - 1) * 2 + side] : rec.previous[side];
                put(a + (in[i * 2 + side] - a) * share);
            }
        }
        rec.cursor -= count;
        rec.previous[0] = in[count * 2 - 2];
        rec.previous[1] = in[count * 2 - 1];
    }
    const int64_t pairs = int64_t(out.size() / 2);
    if (!pairs) return S_OK;
    const int64_t time = rec.sound_written * SECOND / rec.rate_out;
    rec.sound_written += pairs;
    return write(to, to.sound, DWORD(out.size() * 2), time, pairs * SECOND / rec.rate_out,
                 [&](BYTE *to_bytes) { std::memcpy(to_bytes, out.data(), out.size() * 2); });
}

HRESULT encode() {
    Writer to;
    const bool hardware = !avoid_hardware;
    HRESULT opened = open_writer(to, hardware);
    if (FAILED(opened) && hardware) {
        to.sink.clear();
        opened = open_writer(to, false);
    }
    TRY(opened);
    int expected = OPENING;
    rec.state.compare_exchange_strong(expected, RUNNING);
    while (true) {
        Item item;
        {
            std::unique_lock<std::mutex> hold(rec.lock);
            rec.wake.wait(hold, [] { return !rec.queue.empty() || rec.ending; });
            if (rec.queue.empty()) break;
            item = std::move(rec.queue.front());
            rec.queue.pop_front();
        }
        if (!item.picture) {
            TRY(write_sound(to, item.data));
            continue;
        }
        keep_pace(to);
        HRESULT written = write(to, to.video, DWORD(rec.width * rec.height * 3 / 2), item.time, SECOND / rec.fps,
                                [&](BYTE *out) { to_nv12(item.data.data(), out, rec.width, rec.height); });
        std::lock_guard<std::mutex> hold(rec.lock);
        rec.pictures_waiting--;
        rec.spare.push_back(std::move(item.data));
        TRY(written);
        rec.pictures++;
    }
    if (!rec.pictures) return E_ABORT;
    return to.sink->Finalize();
}

void work() {
    HRESULT result = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    if (SUCCEEDED(result)) {
        result = mf.load() ? mf.startup(MF_VERSION, MFSTARTUP_LITE) : HRESULT_FROM_WIN32(ERROR_MOD_NOT_FOUND);
        if (SUCCEEDED(result)) {
            result = encode();
            mf.shutdown();
        }
        CoUninitialize();
    }
    if (FAILED(result)) {
        if (rec.hardware) avoid_hardware = true;
        DeleteFileW(rec.path.c_str());
    }
    std::lock_guard<std::mutex> hold(rec.lock);
    rec.queue.clear();
    rec.spare.clear();
    rec.result = result;
    rec.state = FAILED(result) ? FAILED : DONE;
}

// ---- Pictures from OpenGL, on the game thread only

#define GL_CALLS(X) \
    X(PFNGLGENFRAMEBUFFERSPROC, glGenFramebuffers) X(PFNGLDELETEFRAMEBUFFERSPROC, glDeleteFramebuffers) \
    X(PFNGLBINDFRAMEBUFFERPROC, glBindFramebuffer) X(PFNGLFRAMEBUFFERTEXTURE2DPROC, glFramebufferTexture2D) \
    X(PFNGLCHECKFRAMEBUFFERSTATUSPROC, glCheckFramebufferStatus) X(PFNGLBLITFRAMEBUFFERPROC, glBlitFramebuffer) \
    X(PFNGLGENRENDERBUFFERSPROC, glGenRenderbuffers) X(PFNGLDELETERENDERBUFFERSPROC, glDeleteRenderbuffers) \
    X(PFNGLBINDRENDERBUFFERPROC, glBindRenderbuffer) X(PFNGLRENDERBUFFERSTORAGEPROC, glRenderbufferStorage) \
    X(PFNGLFRAMEBUFFERRENDERBUFFERPROC, glFramebufferRenderbuffer) \
    X(PFNGLGENBUFFERSPROC, glGenBuffers) X(PFNGLDELETEBUFFERSPROC, glDeleteBuffers) \
    X(PFNGLBINDBUFFERPROC, glBindBuffer) X(PFNGLBUFFERDATAPROC, glBufferData) \
    X(PFNGLMAPBUFFERRANGEPROC, glMapBufferRange) X(PFNGLUNMAPBUFFERPROC, glUnmapBuffer) \
    X(PFNGLFENCESYNCPROC, glFenceSync) X(PFNGLCLIENTWAITSYNCPROC, glClientWaitSync) X(PFNGLDELETESYNCPROC, glDeleteSync)
#define GL_DECLARE(type, name) type name;

struct Readback {
    GL_CALLS(GL_DECLARE)
    struct Slot {
        GLuint buffer;
        GLsync fence;
        int64_t time;
    } slots[4] = {};
    GLuint source = 0, target = 0, storage = 0;
    int first = 0, busy = 0;
    bool ready = false;
} gl;

bool find_gl() {
    if (!wglGetCurrentContext()) return false;  // Godot draws through ANGLE, or not at all.
    bool all = true;
#define GL_FIND(type, name) \
    gl.name = reinterpret_cast<type>(reinterpret_cast<void *>(wglGetProcAddress(#name))); \
    all = all && gl.name;
    GL_CALLS(GL_FIND)
    return all;
}

// Godot remembers what it has bound, so everything touched here is put back.
struct KeepBindings {
    GLint read, draw, storage, pack, alignment, texture;
    GLboolean scissor;
    KeepBindings() {
        glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &read);
        glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, &draw);
        glGetIntegerv(GL_RENDERBUFFER_BINDING, &storage);
        glGetIntegerv(GL_PIXEL_PACK_BUFFER_BINDING, &pack);
        glGetIntegerv(GL_PACK_ALIGNMENT, &alignment);
        glGetIntegerv(GL_TEXTURE_BINDING_2D, &texture);
        scissor = glIsEnabled(GL_SCISSOR_TEST);
        glDisable(GL_SCISSOR_TEST);
        glPixelStorei(GL_PACK_ALIGNMENT, 4);
    }
    ~KeepBindings() {
        gl.glBindFramebuffer(GL_READ_FRAMEBUFFER, read);
        gl.glBindFramebuffer(GL_DRAW_FRAMEBUFFER, draw);
        gl.glBindRenderbuffer(GL_RENDERBUFFER, storage);
        gl.glBindBuffer(GL_PIXEL_PACK_BUFFER, pack);
        glPixelStorei(GL_PACK_ALIGNMENT, alignment);
        glBindTexture(GL_TEXTURE_2D, texture);
        if (scissor) glEnable(GL_SCISSOR_TEST);
    }
};

// Hands a picture to the worker, or returns false when the encoder is too far behind.
bool queue_picture(const void *pixels, int64_t time) {
    const size_t size = size_t(rec.width) * rec.height * 4;
    Bytes data;
    {
        std::lock_guard<std::mutex> hold(rec.lock);
        if (rec.pictures_waiting >= MOST_WAITING) {
            rec.left_out++;
            return false;
        }
        if (!rec.spare.empty()) {
            data = std::move(rec.spare.back());
            rec.spare.pop_back();
        }
    }
    data.resize(size);
    std::memcpy(data.data(), pixels, size);
    std::lock_guard<std::mutex> hold(rec.lock);
    rec.pictures_waiting++;
    rec.queue.push_back({true, time, std::move(data)});
    rec.wake.notify_one();
    return true;
}

// Takes the pictures the graphics card has finished copying, oldest first, waiting for the first
// must of them.
void collect(int must) {
    while (gl.busy) {
        auto &slot = gl.slots[gl.first];
        const GLenum status = gl.glClientWaitSync(slot.fence, GL_SYNC_FLUSH_COMMANDS_BIT, must > 0 ? 1000000000ull : 0);
        if (status == GL_TIMEOUT_EXPIRED && must <= 0) return;
        gl.glDeleteSync(slot.fence);
        gl.glBindBuffer(GL_PIXEL_PACK_BUFFER, slot.buffer);
        const size_t size = size_t(rec.width) * rec.height * 4;
        if (const void *pixels = gl.glMapBufferRange(GL_PIXEL_PACK_BUFFER, 0, size, GL_MAP_READ_BIT)) {
            queue_picture(pixels, slot.time);
            gl.glUnmapBuffer(GL_PIXEL_PACK_BUFFER);
        }
        gl.first = (gl.first + 1) % 4;
        gl.busy--;
        must--;
    }
}

void prepare_gl() {
    gl.glGenFramebuffers(1, &gl.source);
    gl.glGenFramebuffers(1, &gl.target);
    gl.glGenRenderbuffers(1, &gl.storage);
    gl.glBindRenderbuffer(GL_RENDERBUFFER, gl.storage);
    gl.glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, rec.width, rec.height);
    gl.glBindFramebuffer(GL_DRAW_FRAMEBUFFER, gl.target);
    gl.glFramebufferRenderbuffer(GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, gl.storage);
    for (auto &slot : gl.slots) {
        gl.glGenBuffers(1, &slot.buffer);
        gl.glBindBuffer(GL_PIXEL_PACK_BUFFER, slot.buffer);
        gl.glBufferData(GL_PIXEL_PACK_BUFFER, GLsizeiptr(rec.width) * rec.height * 4, nullptr, GL_STREAM_READ);
    }
    gl.first = gl.busy = 0;
    gl.ready = true;
}

void release_gl() {
    if (!gl.ready || !wglGetCurrentContext()) return;
    KeepBindings keep;
    collect(gl.busy);
    for (auto &slot : gl.slots) gl.glDeleteBuffers(1, &slot.buffer);
    gl.glDeleteRenderbuffers(1, &gl.storage);
    gl.glDeleteFramebuffers(1, &gl.source);
    gl.glDeleteFramebuffers(1, &gl.target);
    gl.ready = false;
}

void time_copy(int64_t started) {
    const int64_t took = microseconds() - started;
    rec.copy_worst = std::max(rec.copy_worst, took);
    rec.copy_total += took;
}

// ---- What the game calls. Every method takes and returns whole numbers unless noted.

GDExtensionInterfaceGetProcAddress resolve;
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceVariantGetType type_of;
GDExtensionInterfaceVariantGetIndexed read_index;
GDExtensionInterfaceVariantDestroy destroy;
GDExtensionVariantGetInternalPtrFunc int_ptr, string_ptr, bytes_ptr, pairs_ptr;
GDExtensionVariantFromTypeConstructorFunc from_int;
GDExtensionInterfaceStringToUtf16Chars to_utf16;
GDExtensionInterfacePackedByteArrayOperatorIndexConst byte_at;
GDExtensionInterfacePackedVector2ArrayOperatorIndexConst pair_at;
GDExtensionInterfaceStringNameNewWithLatin1Chars name_init;
GDExtensionPtrDestructor name_destroy;
using Args = const GDExtensionConstVariantPtr *;

int64_t number(Args args, int k) {
    return *static_cast<int64_t *>(int_ptr(const_cast<GDExtensionVariantPtr>(args[k])));
}

// Whether a packed array argument holds at least count items.
bool holds(GDExtensionConstVariantPtr array, int64_t count) {
    GDExtensionBool valid = false, outside = true;
    alignas(8) unsigned char last[40];
    if (count < 1) return false;
    read_index(array, count - 1, last, &valid, &outside);
    destroy(last);
    return valid && !outside;
}

bool taking() { return rec.state == RUNNING; }

// start(path, width, height, frames a second, bits a second, sound rate): 1 when under way.
int64_t start(Args args) {
    if (rec.state != IDLE && rec.state != DONE && rec.state != FAILED) return 0;
    if (worker.joinable()) worker.join();
    release_gl();
    const auto text = string_ptr(const_cast<GDExtensionVariantPtr>(args[0]));
    const int64_t length = to_utf16(text, nullptr, 0);
    std::u16string path(length, u'\0');
    to_utf16(text, path.data(), length);
    rec.path.assign(path.begin(), path.end());
    std::replace(rec.path.begin(), rec.path.end(), L'/', L'\\');
    rec.width = int(number(args, 1));
    rec.height = int(number(args, 2));
    rec.fps = int(number(args, 3));
    rec.bitrate = int(number(args, 4));
    rec.rate_in = int(number(args, 5));
    if (length < 1 || rec.width < 64 || rec.height < 64 || rec.width > 4096 || rec.height > 4096
        || rec.width % 2 || rec.height % 2 || rec.fps < 1 || rec.bitrate < 1 || rec.rate_in < 1) return 0;
    rec.rate_out = rec.rate_in == 44100 ? 44100 : 48000;
    rec.queue.clear();
    rec.pictures_waiting = 0;
    rec.ending = false;
    rec.result = rec.pictures = rec.left_out = rec.hardware = 0;
    rec.copy_worst = rec.copy_total = rec.sound_written = 0;
    rec.cursor = 0.0;
    rec.previous[0] = rec.previous[1] = 0.0f;
    rec.state = OPENING;
    worker = std::thread(work);
    return 1;
}

// grab(OpenGL texture, time in microseconds): 0 when it cannot be read this way, and the game then sends the picture through image().
int64_t grab(Args args) {
    if (!taking()) return 1;
    const int64_t started = microseconds();
    if (!gl.ready && !find_gl()) return 0;
    KeepBindings keep;
    if (!gl.ready) prepare_gl();
    collect(gl.busy == 4 ? 1 : 0);
    const auto texture = GLuint(number(args, 0));
    GLint width = 0, height = 0;
    glBindTexture(GL_TEXTURE_2D, texture);
    glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_WIDTH, &width);
    glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_HEIGHT, &height);
    if (width < 1 || height < 1) return 0;
    gl.glBindFramebuffer(GL_READ_FRAMEBUFFER, gl.source);
    gl.glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture, 0);
    gl.glBindFramebuffer(GL_DRAW_FRAMEBUFFER, gl.target);
    if (gl.glCheckFramebufferStatus(GL_READ_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE
        || gl.glCheckFramebufferStatus(GL_DRAW_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) return 0;
    // Godot keeps this texture top row first, as the video wants it.
    gl.glBlitFramebuffer(0, 0, width, height, 0, 0, rec.width, rec.height, GL_COLOR_BUFFER_BIT, GL_LINEAR);
    // Let go of the game's texture, which it may replace at any time.
    gl.glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, 0, 0);
    gl.glBindFramebuffer(GL_READ_FRAMEBUFFER, gl.target);
    auto &slot = gl.slots[(gl.first + gl.busy) % 4];
    gl.glBindBuffer(GL_PIXEL_PACK_BUFFER, slot.buffer);
    glReadPixels(0, 0, rec.width, rec.height, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    slot.fence = gl.glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    slot.time = number(args, 1) * 10;
    gl.busy++;
    time_copy(started);
    return 1;
}

// image(RGBA bytes at the video's size, time in microseconds)
int64_t image(Args args) {
    const int64_t size = int64_t(rec.width) * rec.height * 4;
    if (!taking() || !holds(args[0], size)) return 0;
    const int64_t started = microseconds();
    const bool sent = queue_picture(byte_at(bytes_ptr(const_cast<GDExtensionVariantPtr>(args[0])), 0), number(args, 1) * 10);
    time_copy(started);
    return sent;
}

// sound(PackedVector2Array, how many of its items to use)
int64_t sound(Args args) {
    const int64_t count = number(args, 1);
    if (!taking() || !holds(args[0], count)) return 0;
    const auto *from = static_cast<const uint8_t *>(pair_at(pairs_ptr(const_cast<GDExtensionVariantPtr>(args[0])), 0));
    std::lock_guard<std::mutex> hold(rec.lock);
    rec.queue.push_back({false, 0, Bytes(from, from + count * 8)});
    rec.wake.notify_one();
    return 1;
}

// finish(1 to wait until the file is closed)
int64_t finish(Args args) {
    release_gl();
    {
        std::lock_guard<std::mutex> hold(rec.lock);
        rec.ending = true;
        if (rec.state == OPENING || rec.state == RUNNING) rec.state = FINISHING;
        rec.wake.notify_one();
    }
    if (number(args, 0) && worker.joinable()) worker.join();
    return rec.state;
}

int64_t info(Args args) {
    switch (number(args, 0)) {
        case STATE: return rec.state;
        case RESULT: return rec.result;
        case PICTURES: return rec.pictures;
        case LEFT_OUT: return rec.left_out;
        case HARDWARE: return rec.hardware;
        case COPY_WORST_US: return rec.copy_worst;
        case COPY_TOTAL_US: return rec.copy_total;
    }
    return 0;
}

constexpr auto WHOLE = GDEXTENSION_VARIANT_TYPE_INT;
constexpr auto STRING = GDEXTENSION_VARIANT_TYPE_STRING;
constexpr auto BYTES = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
constexpr auto PAIRS = GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR2_ARRAY;
struct Method {
    const char *name;
    std::vector<GDExtensionVariantType> takes;
    int64_t (*run)(Args);
};
Method methods[] = {{"start", {STRING, WHOLE, WHOLE, WHOLE, WHOLE, WHOLE}, start}, {"grab", {WHOLE, WHOLE}, grab},
                    {"image", {BYTES, WHOLE}, image}, {"sound", {PAIRS, WHOLE}, sound},
                    {"finish", {WHOLE}, finish}, {"info", {WHOLE}, info}};

void call(void *data, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    const auto &method = *static_cast<Method *>(data);
    const auto wanted = GDExtensionInt(method.takes.size());
    if (count != wanted) {
        error->error = count > wanted ? GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
        error->expected = int32_t(wanted);
        return;
    }
    for (int k = 0; k < count; k++) {
        if (type_of(args[k]) == method.takes[k]) continue;
        error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument = k;
        error->expected = method.takes[k];
        return;
    }
    int64_t answer = method.run(args);
    from_int(result, &answer);
    error->error = GDEXTENSION_CALL_OK;
}

template<class T> T api(const char *name) { return reinterpret_cast<T>(resolve(name)); }

struct Name {
    void *value;
    explicit Name(const char *text) { name_init(&value, text, false); }
    ~Name() { name_destroy(&value); }
};
constexpr auto scene = GDEXTENSION_INITIALIZATION_SCENE;

void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != scene) return;
    Name cls("FormulaVideo"), parent("Object"), empty("");
    GDExtensionClassCreationInfo6 about{};
    about.is_abstract = true;
    about.is_exposed = true;
    about.free_instance_func = [](void *, void *) {};
    api<GDExtensionInterfaceClassdbRegisterExtensionClass6>("classdb_register_extension_class6")(
        library, &cls, &parent, &about);
    void *hint = nullptr;
    api<GDExtensionInterfaceStringNewWithLatin1Chars>("string_new_with_latin1_chars")(&hint, "");
    GDExtensionPropertyInfo output{WHOLE, &empty, &empty, 0, &hint, 6};
    for (auto &method : methods) {
        Name name(method.name);
        GDExtensionClassMethodInfo binding{};
        binding.name = &name;
        binding.method_userdata = &method;
        binding.call_func = call;
        binding.method_flags = GDEXTENSION_METHOD_FLAG_STATIC | GDEXTENSION_METHOD_FLAG_VARARG;
        binding.has_return_value = true;
        binding.return_value_info = &output;
        api<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>("classdb_register_extension_class_method")(
            library, &cls, &binding);
    }
    api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(STRING)(&hint);
}

void deinitialize(void *, GDExtensionInitializationLevel level) {
    if (level != scene) return;
    {
        std::lock_guard<std::mutex> hold(rec.lock);
        rec.ending = true;
        rec.wake.notify_one();
    }
    if (worker.joinable()) worker.join();
    Name cls("FormulaVideo");
    api<GDExtensionInterfaceClassdbUnregisterExtensionClass>("classdb_unregister_extension_class")(library, &cls);
}
}

extern "C" __declspec(dllexport) GDExtensionBool formula_video_init(
    GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    resolve = get;
    library = lib;
    if (!get("classdb_register_extension_class6")) return false;
    type_of = api<decltype(type_of)>("variant_get_type");
    read_index = api<decltype(read_index)>("variant_get_indexed");
    destroy = api<decltype(destroy)>("variant_destroy");
    const auto inside = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter");
    int_ptr = inside(WHOLE);
    string_ptr = inside(STRING);
    bytes_ptr = inside(BYTES);
    pairs_ptr = inside(PAIRS);
    from_int = api<GDExtensionInterfaceGetVariantFromTypeConstructor>("get_variant_from_type_constructor")(WHOLE);
    to_utf16 = api<decltype(to_utf16)>("string_to_utf16_chars");
    byte_at = api<decltype(byte_at)>("packed_byte_array_operator_index_const");
    pair_at = api<decltype(pair_at)>("packed_vector2_array_operator_index_const");
    name_init = api<decltype(name_init)>("string_name_new_with_latin1_chars");
    name_destroy = api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    *init = {scene, nullptr, initialize, deinitialize};
    return true;
}
