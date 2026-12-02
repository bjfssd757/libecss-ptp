#include <assert.h>
#include <string.h>
#include "../include/ecss_ptp.h"

int main(void) {
    const uint8_t addrs[] = {0x01, 0x05, 0x06};
    const uint8_t payload[] = {'h', 'e', 'l', 'l', 'o'};

    ECSS_PTP_Packet pkt = {
        .target_addresses = addrs,
        .target_addresses_len = sizeof(addrs),
        .target_logical_addr = 0x20,
        .id = 0x01,
        ._reserved = 0x00,
        .application = 0x02,
        .payload = payload,
        .payload_len = sizeof(payload),
        .eop = 0x0B,
    };

    uint8_t buf[64];
    size_t written = 0;

    int res = ecss_ptp_packet_write(&pkt, buf, sizeof(buf), &written);
    assert(res == ECSS_PTP_OK);
    assert(written == ecss_ptp_packet_len(&pkt));
    assert(written == 13);

    ECSS_PTP_Packet parsed = {0};
    res = ecss_ptp_packet_read(buf, written, &parsed);
    assert(res == ECSS_PTP_OK);
    assert(parsed.target_logical_addr == 0x20);
    assert(parsed.payload_len == 5);
    assert(memcmp(parsed.payload, "hello", 5) == 0);

    res = ecss_ptp_packet_read(buf, written - 1, &parsed);
    assert(res == ECSS_PTP_ERR_EOP_NOT_FOUND);
}