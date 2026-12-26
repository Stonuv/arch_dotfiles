"""Check the local SOCKS5 handshake without sending any traffic to the VPS."""
import json
import socket
import sys


def ready(port):
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=1) as sock:
            sock.sendall(b"\x05\x01\x00")
            with sock.makefile("rb") as stream:
                return stream.read(2) == b"\x05\x00"
    except OSError:
        return False


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 10808
    ok = ready(port)
    message = "отвечает" if ok else "недоступен"
    print(json.dumps({
        "text": "SOCKS ✓" if ok else "SOCKS –",
        "class": "ready" if ok else "offline",
        "tooltip": f"SOCKS5 на 127.0.0.1:{port} {message}\nОткрыть v2rayN · Super+Shift+V",
    }, ensure_ascii=False))
