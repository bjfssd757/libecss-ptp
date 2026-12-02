#ifndef LIBECSS_PTP_H
#define LIBECSS_PTP_H

#include <stddef.h>
#include <stdint.h>

typedef struct {
    const uint8_t* target_addresses;
    size_t target_addresses_len;

    uint8_t target_logical_addr;
    uint8_t id;
    uint8_t _reserved;
    uint8_t application;

    const uint8_t* payload;
    size_t payload_len;

    uint8_t eop;
} ECSS_PTP_Packet;

enum {
    ECSS_PTP_OK = 0,
    ECSS_PTP_ERR_EOP_NOT_FOUND = -1,
    ECSS_PTP_ERR_BUFFER_TOO_SMALL = -2,
    ECSS_PTP_ERR_INVALID_DATA = -3
};

size_t ecss_ptp_packet_len(const ECSS_PTP_Packet* pkt);
int ecss_ptp_packet_write(const ECSS_PTP_Packet* pkt, uint8_t* out_buf, size_t out_cap, size_t* out_written);
int ecss_ptp_packet_read(const uint8_t* in_buf, size_t in_len, ECSS_PTP_Packet* out_pkt);


#endif // LIBECSS_PTP_H