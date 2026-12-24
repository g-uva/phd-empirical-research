#include <curl/curl.h>

#include <algorithm>
#include <chrono>
#include <iostream>
#include <string>
#include <thread>
#include <vector>

using Clock = std::chrono::steady_clock;

struct ReqStats {
    double ttft_ms;
    double tpot_ms;
};

struct StreamState {
    bool got_first = false;
    int chunks = 0;
    Clock::time_point t_first;
};

static size_t on_sse_chunk(char* ptr, size_t size, size_t nmemb, void* userdata) {
    size_t total = size * nmemb;
    auto* st = static_cast<StreamState*>(userdata);
    std::string chunk(ptr, total);

    /* Count SSE data lines; skip [DONE] marker */
    size_t pos = 0;
    while ((pos = chunk.find("data: ", pos)) != std::string::npos) {
        if (chunk.compare(pos, 12, "data: [DONE]") != 0) {
            if (!st->got_first) {
                st->t_first = Clock::now();
                st->got_first = true;
            }
            st->chunks++;
        }
        pos += 6;
    }
    return total; /* must return total bytes consumed or libcurl aborts */
}

static double percentile(std::vector<double> v, double p) {
    if (v.empty()) return 0.0;
    std::sort(v.begin(), v.end());
    size_t idx = static_cast<size_t>(p * (v.size() - 1));
    return v[idx];
}

static void worker(int warmup_s, int measure_s, const std::string& model,
                   std::vector<ReqStats>& out) {
    CURL* curl = curl_easy_init();
    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: application/json");

    std::string body =
        "{\"model\":\"" + model + "\","
        "\"messages\":[{\"role\":\"user\",\"content\":\"Explain how CUDA graphs reduce launch overhead in 3 sentences.\"}],"
        "\"max_tokens\":128,\"stream\":true}";

    auto t_begin = Clock::now();
    auto t_measure_start = t_begin + std::chrono::seconds(warmup_s);
    auto t_end_all = t_measure_start + std::chrono::seconds(measure_s);

    while (Clock::now() < t_end_all) {
        StreamState st;
        curl_easy_reset(curl);
        curl_easy_setopt(curl, CURLOPT_URL, "http://127.0.0.1:8000/v1/chat/completions");
        curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, body.c_str());
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, on_sse_chunk);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &st);

        auto t_start = Clock::now();
        CURLcode res = curl_easy_perform(curl);
        auto t_end = Clock::now();

        if (res == CURLE_OK && st.got_first && t_start >= t_measure_start) {
            double ttft = std::chrono::duration<double, std::milli>(st.t_first - t_start).count();
            int decode_steps = std::max(1, st.chunks - 1);
            double tpot = std::chrono::duration<double, std::milli>(t_end - st.t_first).count() / decode_steps;
            out.push_back({ttft, tpot});
        }
    }

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
}

int main(int argc, char** argv) {
    int concurrency = (argc > 1) ? std::stoi(argv[1]) : 4;
    int warmup_s    = (argc > 2) ? std::stoi(argv[2]) : 10;
    int measure_s   = (argc > 3) ? std::stoi(argv[3]) : 30;
    std::string model = (argc > 4) ? argv[4] : "Qwen/Qwen2.5-7B-Instruct";

    curl_global_init(CURL_GLOBAL_DEFAULT);

    std::vector<std::thread> threads;
    std::vector<std::vector<ReqStats>> per_thread(concurrency);

    std::cout << "Running load_gen: concurrency=" << concurrency
              << " warmup=" << warmup_s << "s measure=" << measure_s << "s\n";

    for (int i = 0; i < concurrency; ++i) {
        threads.emplace_back(worker, warmup_s, measure_s, std::cref(model),
                             std::ref(per_thread[i]));
    }
    for (auto& t : threads) t.join();

    std::vector<double> ttfts, tpots;
    for (const auto& vec : per_thread) {
        for (const auto& r : vec) {
            ttfts.push_back(r.ttft_ms);
            tpots.push_back(r.tpot_ms);
        }
    }

    std::cout << "Completed requests (measured): " << ttfts.size() << "\n"
              << "TTFT (ms) -> p50: " << percentile(ttfts, 0.50)
              << " | p95: " << percentile(ttfts, 0.95)
              << " | p99: " << percentile(ttfts, 0.99) << "\n"
              << "TPOT (ms) -> p50: " << percentile(tpots, 0.50)
              << " | p95: " << percentile(tpots, 0.95)
              << " | p99: " << percentile(tpots, 0.99) << "\n";

    curl_global_cleanup();
    return 0;
}
