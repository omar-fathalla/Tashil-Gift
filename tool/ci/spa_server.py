#!/usr/bin/env python3
"""Static server for the e2e web build (TAG-90).

Serves DIR on 127.0.0.1:PORT and answers index.html for any path that is not
a file, like Firebase Hosting's rewrite, so a Maestro flow can open a deep
link such as /promoter/<slug> or /company/<slug> directly.

    python3 tool/ci/spa_server.py 7360 build/gate/maestro/web
"""
import functools
import http.server
import os
import sys


class SpaHandler(http.server.SimpleHTTPRequestHandler):
    def send_head(self):
        path = self.translate_path(self.path)
        if not os.path.exists(path):
            self.path = '/index.html'
        return super().send_head()

    def log_message(self, *args):
        pass


def main():
    if len(sys.argv) != 3:
        sys.exit('usage: spa_server.py PORT DIR')
    port, root = int(sys.argv[1]), sys.argv[2]
    handler = functools.partial(SpaHandler, directory=root)
    http.server.ThreadingHTTPServer(('127.0.0.1', port), handler).serve_forever()


if __name__ == '__main__':
    main()
