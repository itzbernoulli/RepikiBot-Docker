#!/usr/bin/env python3
"""
Episode 2.10: Dockerfile Patterns - Sample Application
Demonstrates proper signal handling and health checks
"""

import signal
import sys
import time
from http.server import HTTPServer, BaseHTTPRequestHandler
from datetime import datetime


class HealthHandler(BaseHTTPRequestHandler):
    """Simple HTTP handler for health checks"""

    def do_GET(self):
        if self.path == '/health':
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            response = '{"status": "healthy", "timestamp": "%s"}\n' % datetime.now().isoformat()
            self.wfile.write(response.encode())
        elif self.path == '/':
            self.send_response(200)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(b'Episode 2.10: Dockerfile Patterns Demo\n')
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        """Override to customize logging"""
        print(f"[{datetime.now().isoformat()}] {format % args}")


class GracefulHTTPServer:
    """HTTP Server with graceful shutdown support"""

    def __init__(self, host='0.0.0.0', port=8080):
        self.host = host
        self.port = port
        self.server = None
        self.running = False

    def start(self):
        """Start the HTTP server"""
        self.server = HTTPServer((self.host, self.port), HealthHandler)
        self.running = True
        print(f"[{datetime.now().isoformat()}] ✅ Server starting on {self.host}:{self.port}")
        print(f"[{datetime.now().isoformat()}] 📊 Health endpoint: http://localhost:{self.port}/health")
        print(f"[{datetime.now().isoformat()}] 🚀 Main endpoint: http://localhost:{self.port}/")

        # Non-blocking serve with timeout to allow signal checking
        self.server.timeout = 1.0
        while self.running:
            self.server.handle_request()

    def shutdown(self):
        """Gracefully shutdown the server"""
        print(f"\n[{datetime.now().isoformat()}] 🛑 Shutting down gracefully...")
        self.running = False
        if self.server:
            self.server.server_close()
        print(f"[{datetime.now().isoformat()}] ✅ Server stopped cleanly")


# Global server instance
server = None


def signal_handler(signum, frame):
    """
    PATTERN: Proper signal handling for graceful shutdown

    This handler responds to SIGTERM (sent by 'docker stop')
    and SIGINT (Ctrl+C), allowing the app to clean up resources
    before exiting.

    Without this:
    - Database connections remain open
    - In-flight requests are dropped
    - Temporary files aren't cleaned up
    - docker stop waits 10s then sends SIGKILL (violent)

    With this:
    - Clean shutdown in <1s
    - All resources properly released
    """
    signal_name = 'SIGTERM' if signum == signal.SIGTERM else 'SIGINT'
    print(f"\n[{datetime.now().isoformat()}] 📡 Received {signal_name}")

    if server:
        server.shutdown()

    sys.exit(0)


def main():
    """Main application entry point"""
    global server

    # PATTERN: Register signal handlers
    # This is CRITICAL for proper container behavior
    signal.signal(signal.SIGTERM, signal_handler)  # docker stop
    signal.signal(signal.SIGINT, signal_handler)   # Ctrl+C

    print("=" * 60)
    print("Episode 2.10: Dockerfile Patterns and Anti-Patterns")
    print("=" * 60)
    print(f"Process ID: {os.getpid()}")
    print(f"User ID: {os.getuid()}")
    print(f"Python Version: {sys.version}")
    print("=" * 60)

    # Start server
    server = GracefulHTTPServer()

    try:
        server.start()
    except KeyboardInterrupt:
        # Fallback for environments without proper signal support
        signal_handler(signal.SIGINT, None)


if __name__ == '__main__':
    import os
    main()
# Test change
