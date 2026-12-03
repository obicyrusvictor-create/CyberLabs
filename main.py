import requests
from stem import Signal
from stem.control import Controller

# Tor configuration
PROXY = "socks5h://127.0.0.1:9050"
CONTROL_PORT = 9051

# Configure HTTP session
session = requests.Session()
session.proxies = {
    "http": PROXY,
    "https": PROXY
}


def check_tor_connection():
    """Check whether requests are passing through Tor."""

    try:
        response = session.get(
            "https://check.torproject.org/api/ip",
            timeout=30
        )

        response.raise_for_status()
        data = response.json()

        print("\n[+] Tor connection established")
        print(f"[+] Tor enabled: {data['IsTor']}")
        print(f"[+] Exit IP: {data['IP']}")

    except requests.RequestException as error:
        print(f"[-] Connection error: {error}")


def main():
    print("=" * 40)
    print("          TORSHIFT")
    print("      IP ROTATION LAB")
    print("=" * 40)

    check_tor_connection()


if __name__ == "__main__":
    main()
