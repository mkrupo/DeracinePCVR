// SPDX-License-Identifier: GPL-2.0-or-later
// Run without arguments for the build check, or supply a local staff roll.
// Decode to memory only. Never write media or start the game.
#include <array>
#include <cstdio>
#include <cstdlib>
#include <cstring>

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libswresample/swresample.h>
#include <libswscale/swscale.h>
}
#include "core/libraries/avplayer/stereo_pcm.h"

static void Check(bool ok, int line) {
    if (!ok) {
        std::fprintf(stderr, "Movie check failed at line %d\n", line);
        std::exit(1);
    }
}
#define REQUIRE(expr) Check((expr), __LINE__)

int main(int argc, char** argv) {
    REQUIRE(avutil_version() == LIBAVUTIL_VERSION_INT);
    REQUIRE(avcodec_version() == LIBAVCODEC_VERSION_INT);
    REQUIRE(avformat_version() == LIBAVFORMAT_VERSION_INT);
    REQUIRE(swresample_version() == LIBSWRESAMPLE_VERSION_INT);
    REQUIRE(swscale_version() == LIBSWSCALE_VERSION_INT);
    std::printf("FFmpeg header/library match %s, AVFrame %zu bytes\n", av_version_info(),
                sizeof(AVFrame));
    if (argc == 1) {
        return 0;
    }
    AVFormatContext* movie = nullptr;
    REQUIRE(avformat_open_input(&movie, argv[1], nullptr, nullptr) == 0);
    REQUIRE(avformat_find_stream_info(movie, nullptr) >= 0);
    for (auto type : {AVMEDIA_TYPE_AUDIO, AVMEDIA_TYPE_VIDEO}) {
        const AVCodec* decoder = nullptr;
        int index = av_find_best_stream(movie, type, -1, -1, &decoder, 0);
        REQUIRE(index >= 0 && decoder);
        auto stream = movie->streams[index];
        auto codec = avcodec_alloc_context3(decoder);
        REQUIRE(codec && avcodec_parameters_to_context(codec, stream->codecpar) >= 0);
        REQUIRE(avcodec_open2(codec, decoder, nullptr) >= 0);
        auto packet = av_packet_alloc();
        auto frame = av_frame_alloc();
        auto output = av_frame_alloc();
        REQUIRE(packet && frame && output);
        SwrContext* audio = nullptr;
        SwsContext* video = nullptr;
        int count = 0;
        auto consume = [&](AVPacket* input) {
            REQUIRE(avcodec_send_packet(codec, input) >= 0);
            int status;
            while ((status = avcodec_receive_frame(codec, frame)) >= 0) {
                ++count;
                av_frame_unref(output);
                if (type == AVMEDIA_TYPE_AUDIO) {
                    REQUIRE(frame->ch_layout.nb_channels == 2 && frame->sample_rate == 48000);
                    REQUIRE(frame->format == AV_SAMPLE_FMT_FLTP && frame->nb_samples > 0 &&
                            frame->nb_samples <= 1024);
                    output->sample_rate = frame->sample_rate;
                    output->format = AV_SAMPLE_FMT_S16;
                    REQUIRE(av_channel_layout_copy(&output->ch_layout, &frame->ch_layout) == 0);
                    if (!audio) {
                        REQUIRE(swr_alloc_set_opts2(&audio, &output->ch_layout, AV_SAMPLE_FMT_S16,
                                                    48000, &frame->ch_layout, AV_SAMPLE_FMT_FLTP,
                                                    48000, 0, nullptr) == 0);
                        REQUIRE(swr_init(audio) == 0);
                    }
                    REQUIRE(swr_convert_frame(audio, output, frame) == 0);
                    REQUIRE(output->nb_samples == frame->nb_samples);
                    std::array<std::int16_t, 2048> packed;
                    Libraries::AvPlayer::PackStereoPcm(
                        reinterpret_cast<float*>(frame->data[0]),
                        reinterpret_cast<float*>(frame->data[1]), packed.data(), frame->nb_samples);
                    REQUIRE(std::memcmp(packed.data(), output->data[0], frame->nb_samples * 4) == 0);
                } else {
                    REQUIRE(frame->width == 1920 && frame->height == 1080);
                    output->format = AV_PIX_FMT_NV12;
                    output->width = frame->width;
                    output->height = frame->height;
                    REQUIRE(av_frame_get_buffer(output, 0) == 0);
                    if (!video) {
                        video = sws_getContext(frame->width, frame->height, AVPixelFormat(frame->format),
                                               frame->width, frame->height, AV_PIX_FMT_NV12,
                                               SWS_FAST_BILINEAR, nullptr, nullptr, nullptr);
                    }
                    REQUIRE(video && sws_scale(video, frame->data, frame->linesize, 0, frame->height,
                                               output->data, output->linesize) == frame->height);
                }
            }
            REQUIRE(status == (input ? AVERROR(EAGAIN) : AVERROR_EOF));
        };
        int result;
        while ((result = av_read_frame(movie, packet)) >= 0) {
            if (packet->stream_index == index) {
                consume(packet);
            }
            av_packet_unref(packet);
        }
        REQUIRE(result == AVERROR_EOF);
        consume(nullptr);
        std::printf("%s decoded %d frames, declared %lld\n", decoder->name, count,
                    static_cast<long long>(stream->nb_frames));
        REQUIRE(count > 0 && std::abs(count - stream->nb_frames) <= 1);
        swr_free(&audio);
        sws_freeContext(video);
        av_frame_free(&output);
        av_frame_free(&frame);
        av_packet_free(&packet);
        avcodec_free_context(&codec);
        if (type == AVMEDIA_TYPE_AUDIO) {
            REQUIRE(av_seek_frame(movie, -1, 0, AVSEEK_FLAG_BACKWARD) >= 0);
        }
    }
    avformat_close_input(&movie);
}
