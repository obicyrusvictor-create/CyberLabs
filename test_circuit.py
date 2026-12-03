from modules.circuit_manager import request_new_circuit

print("=" * 45)
print("       TORSHIFT CIRCUIT MANAGER")
print("=" * 45)

result = request_new_circuit()

if result["success"]:
    print("[+] " + result["message"])
else:
    print("[-] " + result["message"])

print("=" * 45)

