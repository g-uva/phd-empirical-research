NVML_INC := -I/usr/local/cuda/include
NVML_LIB := -L/usr/local/cuda/lib64/stubs -lnvidia-ml

.PHONY: all clean

all: cuda_launch nvml_metrics_poller load_gen

cuda_launch.bpf.o: cuda_launch.bpf.c
# 	clang -O2 -g -target bpf -c $< -o $@
	clang -O2 -g -target bpf -I/usr/include/$(shell uname -m)-linux-gnu -c $< -o $@

cuda_launch.skel.h: cuda_launch.bpf.o
	bpftool gen skeleton $< > $@

cuda_launch: cuda_launch.c cuda_launch.skel.h
	gcc -O2 $< -o $@ -lbpf -lelf -lz

nvml_metrics_poller: nvml_metrics_poller.cpp
	g++ -O2 -std=c++17 $< -o $@ $(NVML_INC) $(NVML_LIB) -lcurl -lpthread

load_gen: load_gen.cpp
	g++ -O2 -std=c++17 $< -o $@ -lcurl -lpthread

clean:
	rm -f cuda_launch.bpf.o cuda_launch.skel.h cuda_launch nvml_metrics_poller load_gen
