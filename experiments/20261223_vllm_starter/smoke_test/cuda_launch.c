#include <stdio.h>
#include <stdint.h>
#include <signal.h>
#include <unistd.h>
#include <bpf/bpf.h>
#include <bpf/libbpf.h>
#include "cuda_launch.skel.h"

#define KEY_CU_LAUNCH_KERNEL 0
#define KEY_CU_GRAPH_LAUNCH  1

static volatile sig_atomic_t stop = 0;

static void handle_sigint(int sig) {
    (void)sig;
    stop = 1;
}

static uint64_t read_key(int map_fd, uint32_t key) {
    uint64_t val = 0;
    if (bpf_map_lookup_elem(map_fd, &key, &val) != 0) {
        return 0; /* key not inserted yet */
    }
    return val;
}

int main(void) {
    signal(SIGINT, handle_sigint);

    struct cuda_launch_bpf *skel = cuda_launch_bpf__open_and_load();
    if (!skel) {
        fprintf(stderr, "Failed to open/load BPF skeleton\n");
        return 1;
    }

    if (cuda_launch_bpf__attach(skel) != 0) {
        fprintf(stderr, "Failed to attach BPF programs\n");
        cuda_launch_bpf__destroy(skel);
        return 1;
    }

    int map_fd = bpf_map__fd(skel->maps.launch_counts);
    uint64_t prev_k = 0, prev_g = 0;

    printf("Attached. Printing launch rates every 1s (Ctrl+C to stop)...\n");
    while (!stop) {
        sleep(1);
        uint64_t cur_k = read_key(map_fd, KEY_CU_LAUNCH_KERNEL);
        uint64_t cur_g = read_key(map_fd, KEY_CU_GRAPH_LAUNCH);

        printf("cuLaunchKernel/s: %llu | cuGraphLaunch/s: %llu\n",
               (unsigned long long)(cur_k - prev_k),
               (unsigned long long)(cur_g - prev_g));

        prev_k = cur_k;
        prev_g = cur_g;
    }

    cuda_launch_bpf__destroy(skel);
    return 0;
}
