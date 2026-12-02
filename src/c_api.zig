const std = @import("std");
const root = @import("root.zig");

pub const ECSS_PTP_Packet = extern struct {
    target_addresses: [*]const u8,
    target_addresses_len: usize,

    target_logical_addr: u8,
    id: u8,
    _reserved: u8,
    application: u8,

    payload: [*]const u8,
    payload_len: usize,

    eop: u8,
};

pub const ERR_OK: c_int = 0;
pub const ERR_EOP_NOT_FOUND: c_int = -1;
pub const ERR_BUFFER_TOO_SMALL: c_int = -2;
pub const ERR_INVALID_DATA: c_int = -3;

export fn ecss_ptp_packet_len(c_pkt: *const ECSS_PTP_Packet) usize {
    return c_pkt.target_addresses_len + 4 + c_pkt.payload_len + 1;
}

export fn ecss_ptp_packet_write(c_pkt: *const ECSS_PTP_Packet, out_buf: [*]u8, out_cap: usize, out_written: *usize) c_int {
    const pkt = root.Packet{
        .target_addresses = c_pkt.target_addresses[0..c_pkt.target_addresses_len],
        .header = .{
            .target_logical_addr = c_pkt.target_logical_addr,
            .id = c_pkt.id,
            ._reserved = c_pkt._reserved,
            .application = c_pkt.application,
        },
        .payload = c_pkt.payload[0..c_pkt.payload_len],
        .eop = @bitCast(@as(u4, @truncate(c_pkt.eop))),
    };

    var writer = std.Io.Writer.fixed(out_buf[0..out_cap]);
    pkt.write(&writer) catch return ERR_BUFFER_TOO_SMALL;

    out_written.* = writer.buffered().len;
    return ERR_OK;
}

export fn ecss_ptp_packet_read(in_buf: [*]const u8, in_len: usize, out_pkt: *ECSS_PTP_Packet) c_int {
    var reader = std.Io.Reader.fixed(in_buf[0..in_len]);
    const pkt = root.Packet.read(&reader) catch |err| switch (err) {
        error.EOPNotFound => return ERR_EOP_NOT_FOUND,
        else => return ERR_INVALID_DATA,
    };

    out_pkt.* = .{
        .target_addresses = pkt.target_addresses.ptr,
        .target_addresses_len = pkt.target_addresses.len,
        .target_logical_addr = pkt.header.target_logical_addr,
        .id = pkt.header.id,
        ._reserved = pkt.header._reserved,
        .application = pkt.header.application,
        .payload = pkt.payload.ptr,
        .payload_len = pkt.payload.len,
        .eop = @as(u4, @bitCast(pkt.eop)),
    };

    return ERR_OK;
}