import requests
import ipaddress

TOR_PROXY = "socks5h://127.0.0.1:9050"

CHECK_URL = "https://check.torproject.org/api/ip"


def get_tor_ip():

    session = requests.Session()

    session.proxies = {
        "http": TOR_PROXY,
        "https": TOR_PROXY
    }

    try:

        response = session.get(
            CHECK_URL,
            timeout=30
        )

        response.raise_for_status()

        data = response.json()

        ip = data.get("IP")
        is_tor = data.get("IsTor")

        if not ip:
            raise ValueError("No IP address received")

        ipaddress.ip_address(ip)

        return {
            "success": True,
            "ip": ip,
            "is_tor": is_tor
        }

    except requests.RequestException as error:

        return {
            "success": False,
            "error": str(error)
        }

    except ValueError as error:

        return {
            "success": False,
            "error": str(error)
        }

    finally:
        session.close()
