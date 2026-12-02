const std = @import("std");
const testing = std.testing;

pub const Error = error{EOPNotFound};

pub const Packet = struct {
    pub const Header = packed struct {
        target_logical_addr: u8,
        id: u8,
        _reserved: u8 = 0x00,
        application: u8,
    };
    pub const Character = packed struct {
        parity: u1,
        data_ctrl: u1,
        cmd_num: u2,

        pub fn EOP(parity: u1) Character {
            return .{
                .parity = parity,
                .data_ctrl = 1,
                .cmd_num = 0b10, // bits rep = 10
            };
        }

        pub fn isEOP(c: Character) bool {
            return c.data_ctrl == 1 and c.cmd_num == 0b10; // bits rep = 10
        }
    };

    target_addresses: []const u8,
    header: Header,
    payload: []const u8,
    eop: Character,

    pub fn len(packet: Packet) usize {
        return packet.target_addresses.len + 4 + packet.payload.len + 1;
    }

    pub fn write(packet: Packet, writer: *std.Io.Writer) !void {
        try writer.writeAll(packet.target_addresses);
        try writer.writeStruct(packet.header, .little);
        try writer.writeAll(packet.payload);
        const eop_byte: u8 = @as(u4, @bitCast(packet.eop));
        try writer.writeByte(eop_byte);
    }

    pub fn read(reader: *std.Io.Reader) !Packet {
        const buf = reader.buffered();
        const last_byte = buf[buf.len - 1];
        const character: Character = @bitCast(@as(u4, @truncate(last_byte)));
        if (!character.isEOP()) return error.EOPNotFound;

        const start_buf = reader.buffered();
        var addresses_count: usize = 0;

        while (true) {
            const b = try reader.peekByte();
            if (b >= 32) break;
            _ = try reader.takeByte();
            addresses_count += 1;
        }

        const target_addresses = start_buf[0..addresses_count];
        const header = try reader.takeStruct(Header, .little);

        const remaining_len = reader.buffered().len;
        if (remaining_len < 1) return error.EOPNotFound;

        const payload = try reader.take(remaining_len - 1);

        const eop_byte = try reader.takeByte();
        const eop: Character = @bitCast(@as(u4, @truncate(eop_byte)));

        return .{
            .target_addresses = target_addresses,
            .header = header,
            .payload = payload,
            .eop = eop,
        };
    }
};

test "Read test" {
    const raw = [_]u8{
        0x01, 0x05, 0x06,
        0x20, 0x01, 0x00,
        0x02, 'h',  'e',
        'l',  'l',  'o',
        0b1011, // bits rep = 1101
    };

    var reader = std.Io.Reader.fixed(&raw);
    const packet = try Packet.read(&reader);

    try testing.expectEqualSlices(u8, &.{ 0x01, 0x05, 0x06 }, packet.target_addresses);

    try testing.expectEqual(@as(u8, 0x20), packet.header.target_logical_addr);
    try testing.expectEqual(@as(u8, 0x01), packet.header.id);
    try testing.expectEqual(@as(u8, 0x00), packet.header._reserved);
    try testing.expectEqual(@as(u8, 0x02), packet.header.application);

    try testing.expectEqualStrings("hello", packet.payload);
    try testing.expectEqual(Packet.Character.EOP(1), packet.eop);
}

test "Read without EOP test" {
    const raw = [_]u8{ 0x01, 0x05, 0x06, 0x20, 0x01, 0x00, 0x02, 'h', 'e', 'l', 'l', 'o' };

    var reader = std.Io.Reader.fixed(&raw);

    try testing.expectError(error.EOPNotFound, Packet.read(&reader));
}

test "Write test" {
    var buf: [64]u8 = undefined;
    var writter = std.Io.Writer.fixed(&buf);

    const packet = Packet{
        .target_addresses = &.{ 0x01, 0x05, 0x06 },
        .header = .{
            .target_logical_addr = 0x20,
            .id = 0x01,
            .application = 0x02,
        },
        .payload = "hello",
        .eop = Packet.Character.EOP(1),
    };

    try packet.write(&writter);
    const raw = writter.buffered();
    try testing.expectEqual(@as(u8, 0x01), raw[0]);
    try testing.expectEqual(@as(u8, 0x05), raw[1]);
    try testing.expectEqual(@as(u8, 0x06), raw[2]);

    try testing.expectEqual(@as(u8, 0x20), raw[3]);
    try testing.expectEqual(@as(u8, 0x01), raw[4]);
    try testing.expectEqual(@as(u8, 0x00), raw[5]);
    try testing.expectEqual(@as(u8, 0x02), raw[6]);

    try testing.expectEqual('h', raw[7]);
    try testing.expectEqual('e', raw[8]);
    try testing.expectEqual('l', raw[9]);
    try testing.expectEqual('l', raw[10]);
    try testing.expectEqual('o', raw[11]);

    try testing.expectEqual(0b1011, raw[12]);
}
