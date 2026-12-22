//! # lightmix - Audio Synthesis and Manipulation Library
//!
//! lightmix is a Zig library for audio waveform generation and manipulation.
//! It provides type-safe, generic interfaces for working with audio data.
//!
//! ## Core Types
//!
//! ### Wave
//! The `Wave` type function creates audio waveform types for the sample types `f32`, `f64`,
//! `f80` and `f128`. A `Wave(T)` supports:
//!
//! - Mixing (`mix`), splitting (`separate`), padding and truncating (`fill_zero_to_end`) and
//!   copying (`clone`).
//! - Channel conversion (`to_mono`, `to_stereo` and `to_channels`, which also takes a gain matrix).
//! - Reading and writing WAV files (`read`, `write` and `size`).
//! - Playback for previewing (`play` and `playWithOptions`), a developer helper that adapts
//!   channels to the output device by default.
//!
//! ## Playback Helpers
//!
//! `ChannelRange` and `outputChannels` describe the channel counts that the output device
//! used by `Wave(T).play` accepts. Playback goes through the pbi package
//! (https://github.com/haruki7049/pbi.zig).
//!
//! ## Build System
//!
//! `build.zig` of this package provides `addWave` and `installWave` to generate and install
//! WAV files while building, `addPlay` and `installPlay` to play them, and `currentTimestamp`
//! for the `PEAK` chunk. See the README for their usage.
//!
//! ## Example Usage
//!
//! ```zig
//! const std = @import("std");
//! const lightmix = @import("lightmix");
//! const Wave = lightmix.Wave;
//!
//! pub fn main() !void {
//!     const allocator = std.heap.page_allocator;
//!
//!     // Create a simple sine wave
//!     var samples: [44100]f64 = undefined;
//!     for (0..samples.len) |i| {
//!         const t = @as(f64, @floatFromInt(i)) / 44100.0;
//!         samples[i] = @sin(t * 440.0 * 2.0 * std.math.pi);
//!     }
//!
//!     // Wave(T).init() creates a deep copy of samples
//!     const wave: Wave(f64) = try Wave(f64).init(&samples, allocator, .{
//!         .sample_rate = 44100,
//!         .channels = 1,
//!     });
//!     defer wave.deinit();
//! }
//! ```

const std = @import("std");

pub const Wave = @import("./wave.zig").inner;

const pbi = @import("pbi");

/// The inclusive range of channel counts an output device accepts. A re-export of
/// `pbi.ChannelRange`.
pub const ChannelRange = pbi.ChannelRange;

/// Returns the channel counts accepted by the output device that `Wave(T).play()` would use for
/// a wave of `sample_rate`, or null when the playback backend converts channels itself and does
/// not restrict them: a PulseAudio or PipeWire server, CoreAudio and WinMM.
///
/// Use it to choose a channel layout yourself, e.g. `wave.to_channels(range.clamp(wave.channels), .{})`,
/// before `playWithOptions(.{ .channels = .strict })`.
///
/// ## Errors
/// Returns the errors of the playback backend, e.g. when no output device is found or every
/// device is held by a sound server.
pub fn outputChannels(sample_rate: u32) anyerror!?ChannelRange {
    var threaded = std.Io.Threaded.init(std.heap.smp_allocator, .{});
    defer threaded.deinit();
    return try pbi.outputChannels(threaded.io(), sample_rate, @import("./wave.zig").PBI_OPTIONS);
}

test "Import tests" {
    _ = @import("./wave.zig");
}
