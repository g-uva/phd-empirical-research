#include <nvml.h>
#include <curl/curl.h>

#include <atomic>
#include <chrono>
#include <csignal>
#include <fstream>
#include <iostream>
#include <string>
#include <thread>
#include <vector>

struct Sample {
    int64_t ts_ns;
    unsigned int power_mw;
    unsigned int gpu_util;
    unsigned int mem_util;
    unsigned int sm_clock_mhz;
    double req_running;
    double req_waiting;
    double kv_cache_perc;
};

static std::atomic<bool> g_stop{false};

static void on_sigint(int) {
    g_stop.store(true);
}

static size_t write_to_string(char* ptr, size_t size, size_t nmemb, void* userdata) {
    auto* out = static_cast<std::string*>(userdata);
    out->append(ptr, size * nmemb);
    return size * nmemb;
}

/* Extracts the numeric value of the first line containing `metric_name` */
static double parse_prom_metric(const std::string& body, const std::string& metric_name) {
    size_t pos = body.find(metric_name);
    while (pos != std::string::npos) {
        size_t line_start = body.rfind('\n', pos);
        line_start = (line_start == std::string::npos) ? 0 : line_start + 1;
        if (body[line_start] != '#') { /* skip Prometheus # HELP / # TYPE lines */
            size_t line_end = body.find('\n', pos);
            std::string line = body.substr(line_start, line_end - line_start);
            size_t sp = line.rfind(' ');
            if (sp != std::string::npos) {
                try { return std::stod(line.substr(sp + 1)); }
                catch (...) { return -1.0; }
            }
        }
        pos = body.find(metric_name, pos + metric_name.size());
    }
    return -1.0;
}

int main(int argc, char** argv) {
    const std::string out_csv = (argc > 1) ? argv[1] : "telemetry.csv";
    std::signal(SIGINT, on_sigint);

    nvmlReturn_t res = nvmlInit();
    if (res != NVML_SUCCESS) {
        std::cerr << "nvmlInit failed: " << nvmlErrorString(res) << "\n";
        return 1;
    }

    nvmlDevice_t gpu;
    res = nvmlDeviceGetHandleByIndex(0, &gpu);
    if (res != NVML_SUCCESS) {
        std::cerr << "nvmlDeviceGetHandleByIndex failed: " << nvmlErrorString(res) << "\n";
        nvmlShutdown();
        return 1;
    }

    curl_global_init(CURL_GLOBAL_DEFAULT);
    CURL* curl = curl_easy_init();
    std::string metrics_body;
    curl_easy_setopt(curl, CURLOPT_URL, "http://127.0.0.1:8000/metrics");
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_to_string);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &metrics_body);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT_MS, 500L);

    std::vector<Sample> samples;
    samples.reserve(6000); /* ~120s at 50 Hz, prevents realloc jitter */

    double last_running = -1, last_waiting = -1, last_kv = -1;
    int tick = 0;

    auto next_tick = std::chrono::steady_clock::now();
    std::cout << "Polling NVML (20 ms) + /metrics (1 s)... Ctrl+C to save " << out_csv << "\n";

    while (!g_stop.load()) {
        auto now = std::chrono::steady_clock::now();
        int64_t ts_ns = std::chrono::duration_cast<std::chrono::nanoseconds>(
                            now.time_since_epoch()).count();

        unsigned int power_mw = 0, sm_mhz = 0;
        nvmlUtilization_t util{0, 0};

        nvmlDeviceGetPowerUsage(gpu, &power_mw);
        nvmlDeviceGetUtilizationRates(gpu, &util);
        nvmlDeviceGetClockInfo(gpu, NVML_CLOCK_SM, &sm_mhz);

        /* Every 50 ticks (50 * 20 ms = 1 s), scrape vLLM /metrics */
        if (tick % 50 == 0 && curl) {
            metrics_body.clear();
            if (curl_easy_perform(curl) == CURLE_OK) {
                last_running = parse_prom_metric(metrics_body, "vllm:num_requests_running");
                last_waiting = parse_prom_metric(metrics_body, "vllm:num_requests_waiting");
                last_kv      = parse_prom_metric(metrics_body, "vllm:kv_cache_usage_perc");
            }
        }

        samples.push_back({ts_ns, power_mw, util.gpu, util.memory, sm_mhz,
                           last_running, last_waiting, last_kv});
        ++tick;

        next_tick += std::chrono::milliseconds(20);
        std::this_thread::sleep_until(next_tick);
    }

    std::ofstream ofs(out_csv);
    ofs << "ts_ns,power_mw,gpu_util,mem_util,sm_clock_mhz,req_running,req_waiting,kv_cache_perc\n";
    for (const auto& s : samples) {
        ofs << s.ts_ns << "," << s.power_mw << "," << s.gpu_util << ","
            << s.mem_util << "," << s.sm_clock_mhz << "," << s.req_running << ","
            << s.req_waiting << "," << s.kv_cache_perc << "\n";
    }
    std::cout << "Saved " << samples.size() << " samples to " << out_csv << "\n";

    if (curl) curl_easy_cleanup(curl);
    curl_global_cleanup();
    nvmlShutdown();
    return 0;
}
