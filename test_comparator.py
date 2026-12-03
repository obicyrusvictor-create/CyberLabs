from modules.ip_comparator import compare_exit_ips

print("=" * 50)
print("          TORSHIFT IP COMPARATOR")
print("=" * 50)

result = compare_exit_ips()

if result["success"]:

    print("\n[+] COMPARISON COMPLETE")

    print(f"[*] Previous IP: {result['old_ip']}")
    print(f"[*] Current IP:  {result['new_ip']}")

    if result["changed"]:
        print("[+] Exit IP successfully changed!")
    else:
        print("[!] Exit IP remained the same.")
        print("[!] Tor may have selected the same exit node.")

else:
    print("\n[-] Comparison failed")
    print(f"[-] Reason: {result['error']}")

print("=" * 50)
