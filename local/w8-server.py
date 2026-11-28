"""check-w8.ps1's page server: python's http.server, except every answer says Cache-Control: no-store.

A restored tab may load from the disk cache without asking the server (the first red run, 11-27: w8-c was shown
after a restart and the server saw no request), so a page kept out of the cache is the only way the request log --
one line per request on stderr -- sees every load.

    python -u w8-server.py <port> <directory>
"""
import functools
import http.server
import sys


class NoStore(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def main():
    port, directory = int(sys.argv[1]), sys.argv[2]
    handler = functools.partial(NoStore, directory=directory)
    http.server.ThreadingHTTPServer(("127.0.0.1", port), handler).serve_forever()


if __name__ == "__main__":
    main()
