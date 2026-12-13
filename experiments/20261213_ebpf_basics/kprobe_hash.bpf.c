#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_tracing.h>

// Define an in-kernel Hash Map (key: UID, value: execution count)
struct {
     __uint(type, BPF_MAP_TYPE_HASH);
     __uint(max_entries, 1024);         // __uint / __typpe are libbpf macros
     __uint(key, u32);
     __uint(value, u64);
} exec_counts SEC(".maps");             // SEC() places this struct in the ELF ".maps"

// Attach kprobe to the architecture specific execve syscall entry
SEC("ksyscall/execve");
int BPF_KPROBE_SYSCALL(count_execve, const char *pathname)
{
     u32 uid = bpf_get_current_uid_gid() & 0xFFFFFFFF; // Kernel helper -> lower 32 bits = UID
     u64 init_val = 1, *val;

     // Kernel helper -> lookup to pointer to value in kernel memory
     val = bpf_map_lookup_elem(&exec_counts, &uid);
     if (val) {
          __sync_fetch_and_add(val, 1); // Atomic increment (safe across multi-core CPUs)
     } else {
          // Kernel helper -> insert new key-value pair into the hash map
          bpf_map_update_elem(&exec_counts, &uid, &init_val, BPF_ANY);
     }
     return 0;
}

char LICENSE[] SEC("license") = "Dual BSD/GPL"; // Mandatory for GPL-only kernel helpers