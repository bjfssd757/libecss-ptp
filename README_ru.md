# libecss-ptp

**libecss-ptp** — это библиотека-кодек Packet Transfer Protocol (PTP) на языке Zig, реализованная по стандарту **ECSS-E-ST-50-53C** (от 5 февраля 2010 года).

Библиотека обеспечивает zero-copy десериализацию и сериализацию пакетов.

## Структура пакета

Кодек работает со следующим форматом кадра PTP:

| Поле | Размер | Описание |
| :--- | :--- | :--- |
| **Target SpaceWire Addresses** | `0..N` байт | Физические адреса маршрутизации (`< 32`). |
| **Target Logical Address** | `1` байт | Логический адрес получателя (`>= 32`). |
| **Protocol ID** | `1` байт | Идентификатор протокола. |
| **Reserved** | `1` байт | Зарезервированное поле (по стандарту 0x00, кодек позволяет задать произвольное значение). |
| **Application** | `1` байт | Идентификатор приложения. |
| **Payload** | `0..M` байт | Полезная нагрузка. |
| **EOP** | `4` бита | Маркер конца пакета. |

## Использование

### Чтение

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

### Запись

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

## Тестирование

Для запуска юнит-тестов выполните:

```
zig build test --summary all
```
