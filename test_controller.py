from modules.tor_controller import connect_to_tor

print("=" * 45)
print("       TORSHIFT CONTROLPORT TEST")
print("=" * 45)

result = connect_to_tor()

if result["success"]:
    print("[+] Authentication successful")
    print(f"[+] Tor version: {result['version']}")
    print(f"[+] {result['message']}")
else:
    print("[-] Connection failed")
    print(f"[-] Reason: {result['error']}")

print("=" * 45)
