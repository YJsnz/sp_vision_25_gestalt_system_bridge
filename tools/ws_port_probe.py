import sys

from websockets.sync.client import connect


def main() -> int:
    try:
        ws = connect(f"ws://127.0.0.1:{int(sys.argv[1])}/", open_timeout=2)
        ws.close()
        return 0
    except Exception:
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
