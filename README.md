# libecss-ptp

**libecss-ptp** is a Packet Transfer Protocol (PTP) codec library written in Zig, implemented according to the **ECSS-E-ST-50-53C** standard (dated February 5, 2010).

The library provides zero-copy packet deserialization and serialization.

## Packet Structure

The codec operates on the following PTP frame format:

| Field | Size | Description |
| :--- | :--- | :--- |
| **Target SpaceWire Addresses** | `0..N` bytes | Physical routing addresses (`< 32`). |
| **Target Logical Address** | `1` byte | Destination logical address (`>= 32`). |
| **Protocol ID** | `1` byte | Protocol identifier. |
| **Reserved** | `1` byte | Reserved field (0x00 per the standard; the codec allows setting an arbitrary value). |
| **Application** | `1` byte | Application identifier. |
| **Payload** | `0..M` bytes | Packet payload. |
| **EOP** | `4` bits | End of Packet marker. |

## Usage

### Reading

```zig
const std = @import("std");
const ptp = @import("libecss-ptp");

pub fn main() !void {
    const raw = [_]u8{
        0x01, 0x05, 0x06, // Target SpaceWire Addresses
        0x20, 0x01, 0x00, 0x02, // Header (Target Logical Address, Protocol ID, Reserved, Application)
        'h',  'e', 'l',  'l',  'o', // Payload
        0b1011, // EOP
    };

    var reader = std.Io.Reader.fixed(&raw);
    const packet = try ptp.Packet.read(&reader);

    std.debug.print("Payload: {s}\n", .{packet.payload});
}
```

### Writing

```zig
const std = @import("std");
const ptp = @import("libecss-ptp");

pub fn main() !void {
    var out_buf: [64]u8 = undefined;
    var writer = std.Io.Writer.fixed(&out_buf);

    const packet = ptp.Packet{
        .target_addresses = &.{ 0x01, 0x05, 0x06 },
        .header = .{
            .target_logical_addr = 0x20,
            .id = 0x01,
            .application = 0x02,
        },
        .payload = "hello",
        .eop = ptp.Packet.Character.EOP(1),
    };

    try packet.write(&writer);
    const serialized = writer.buffered();
    _ = serialized;
}
```

## Testing

To run the unit tests, execute:

```
zig build test --summary all
```
