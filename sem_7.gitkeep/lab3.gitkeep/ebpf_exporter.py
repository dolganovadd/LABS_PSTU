#!/usr/bin/env python3
import subprocess
import threading
from http.server import HTTPServer, BaseHTTPRequestHandler

fork_count = 0
lock = threading.Lock()

def run_bpftrace():
    global fork_count
    cmd = ["sudo", "bpftrace", "-e", 
           "tracepoint:sched:sched_process_fork { @count = count(); } interval:s:1 { print(@count); clear(@count); }"]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    for line in proc.stdout:
        line = line.strip()
        if line.startswith("@count:"):
            try:
                value = int(line.split(":")[1].strip())
                with lock:
                    fork_count = value
            except ValueError:
                pass

class MetricsHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/metrics":
            with lock:
                count = fork_count
            body = (f"# HELP ebpf_fork_count_total Total fork events from eBPF\n"
                    f"# TYPE ebpf_fork_count_total counter\n"
                    f"ebpf_fork_count_total {count}\n").encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; version=0.0.4")
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(404)
            self.end_headers()
    def log_message(self, format, *args):
        pass

if __name__ == "__main__":
    t = threading.Thread(target=run_bpftrace, daemon=True)
    t.start()
    print("eBPF exporter started on port 9100")
    server = HTTPServer(("0.0.0.0", 9100), MetricsHandler)
    server.serve_forever()
