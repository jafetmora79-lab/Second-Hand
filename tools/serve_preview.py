"""Serve an exported Web folder with gzip and revalidation, using Python 3."""
import argparse
import functools
import gzip
import http.server
from pathlib import Path


class Preview(http.server.SimpleHTTPRequestHandler):
    def send_head(self):
        path = Path(self.translate_path(self.path))
        if path.is_dir():
            path /= "index.html"
        options = self.headers.get("Accept-Encoding", "").lower().split(",")
        compressed = path in self.server.gzip_files and any(x.strip() == "gzip" for x in options)
        if not path.is_file() or not path.resolve().is_relative_to(self.server.folder):
            self.send_error(404)
            return None
        encoded = self.server.gzip_files[path] if compressed else path
        meta = encoded.stat()
        etag = f'"{meta.st_size:x}-{meta.st_mtime_ns:x}-{int(compressed)}"'
        cached = self.headers.get("If-None-Match") == etag
        self.send_response(304 if cached else 200)
        self.send_header("ETag", etag)
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Vary", "Accept-Encoding")
        if not cached:
            self.send_header("Content-Type", self.guess_type(str(path)))
            self.send_header("Content-Length", str(meta.st_size))
            if compressed:
                self.send_header("Content-Encoding", "gzip")
        self.end_headers()
        return None if cached else encoded.open("rb")


if __name__ == "__main__":
    import tempfile
    import shutil
    cli = argparse.ArgumentParser()
    cli.add_argument("folder", type=Path)
    cli.add_argument("--port", type=int, default=3000)
    cli.add_argument("--bind", default="127.0.0.1")
    args = cli.parse_args()
    folder = args.folder.resolve(strict=True)
    handler = functools.partial(Preview, directory=str(folder))
    with tempfile.TemporaryDirectory() as tmp, http.server.ThreadingHTTPServer((args.bind, args.port), handler) as server:
        server.folder = folder
        server.gzip_files = {}
        # Use a fresh export folder and restart this server after rebuilding.
        for path in folder.iterdir():
            if path.suffix not in {".html", ".js", ".wasm", ".pck"} or path.is_symlink():
                continue
            dest = Path(tmp) / (path.name + ".gz")
            with path.open("rb") as src, gzip.open(dest, "wb", compresslevel=5) as dst:
                shutil.copyfileobj(src, dst)
            server.gzip_files[path] = dest
        server.serve_forever()
