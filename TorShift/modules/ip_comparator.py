import time

from modules.ip_checker import get_tor_ip
from modules.circuit_manager import request_new_circuit


def compare_exit_ips():

    print("[*] Detecting current exit IP...")

    old_result = get_tor_ip()

    if not old_result["success"]:
        return {
            "success": False,
            "error": old_result["error"]
        }

    old_ip = old_result["ip"]

    print(f"[+] Current exit IP: {old_ip}")

    if not old_result["is_tor"]:
        return {
            "success": False,
            "error": "Connection is not verified as Tor."
        }

    print("[*] Requesting a new Tor circuit...")

    circuit_result = request_new_circuit()

    if not circuit_result["success"]:
        return {
            "success": False,
            "error": circuit_result["message"]
        }

    print("[+] NEWNYM signal accepted.")
    print("[*] Waiting for a new connection...")

    time.sleep(10)

    new_result = get_tor_ip()

    if not new_result["success"]:
        return {
            "success": False,
            "error": new_result["error"]
        }

    new_ip = new_result["ip"]

    if not new_result["is_tor"]:
        return {
            "success": False,
            "error": "New connection is not verified as Tor."
        }

    changed = old_ip != new_ip

    return {
        "success": True,
        "old_ip": old_ip,
        "new_ip": new_ip,
        "changed": changed
    }

