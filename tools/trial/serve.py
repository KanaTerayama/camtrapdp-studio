"""CamtrapDP Studio: a small local web server for the trial package (macOS).

Serves the "app" folder at http://localhost:<port>/ and opens the browser.
"""
import http.server
import os
import socketserver
import sys
import webbrowser

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "app")
TYPES = {
    ".js": "text/javascript", ".mjs": "text/javascript", ".cjs": "text/javascript",
    ".wasm": "application/wasm", ".json": "application/json", ".map": "application/json",
    ".webm": "video/webm", ".vtt": "text/vtt", ".woff2": "font/woff2", ".ttf": "font/ttf",
}


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, **TYPES}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, *args):
        pass


class Server(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True


def main():
    for port in range(7447, 7468):
        try:
            httpd = Server(("127.0.0.1", port), Handler)
            break
        except OSError:
            continue
    else:
        print("エラー：使えるポートが見つかりませんでした。")
        sys.exit(1)
    url = f"http://localhost:{port}/"
    print("=" * 56)
    print("  CamtrapDP Studio（試運転版）を起動しました")
    print(f"  アドレス：{url}")
    print("  ・使っている間は、このターミナルを閉じないでください。")
    print("  ・終わったら、このターミナルを閉じてください。")
    print("=" * 56)
    webbrowser.open(url)
    httpd.serve_forever()


if __name__ == "__main__":
    main()
