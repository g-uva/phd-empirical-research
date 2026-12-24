#include <linux/bpf.h>
#include <linux/ptrace.h>
#include <bpf/bpf_helpers.h>

#define KEY_CU_LAUNCH_KERNEL  0
#define KEY_CU_GRAPH_LAUNCH   0

/* In-map counters: avoids streaming every launch event to userspace */
struct {
     __uint(type, BPF_MAP_TYPE_HASH);
     __uint(max_entries, 4);
     __type(key, __u32);
     __type(value, __u64);
} launch_counts SEC(".maps");

static __always_inline void bump_counter(__u32 key) {
    __u64 *val = bpf_map_lookup_elem(&launch_counts, &key);
    if (val) {
        __sync_fetch_and_add(val, 1); /* atomic: safe across worker threads */
    } else {
        __u64 init = 1;
        bpf_map_update_elem(&launch_counts, &key, &init, BPF_ANY);
    }
}

/* Replace path with output of: ldconfig -p | grep libcuda.so.1 */
SEC("uprobe//usr/lib/x86_64-linux-gnu/libcuda.so.1:cuLaunchKernel")
int trace_cu_launch_kernel(struct pt_regs *ctx) {
    bump_counter(KEY_CU_LAUNCH_KERNEL);
    return 0;
}

SEC("uprobe//usr/lib/x86_64-linux-gnu/libcuda.so.1:cuGraphLaunch")
int trace_cu_graph_launch(struct pt_regs *ctx) {
    bump_counter(KEY_CU_GRAPH_LAUNCH);
    return 0;
}

char LICENSE[] SEC("license") = "GPL";