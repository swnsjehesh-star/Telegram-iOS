import datetime, os, plistlib, shutil, subprocess, uuid

cs_dir = os.path.abspath("build-input/rincoe-codesigning")
for sub in ("certs", "profiles", "tmp"):
    os.makedirs(os.path.join(cs_dir, sub), exist_ok=True)

cnf_path = os.path.join(cs_dir, "tmp/openssl.cnf")
with open(cnf_path, "w") as f:
    f.write("[req]\ndistinguished_name=dn\nx509_extensions=ext\nprompt=no\n[dn]\nCN=Apple Development: Rincoe Builder (C67CF9S4VU)\nOU=C67CF9S4VU\nO=Rincoe\nC=US\n[ext]\nbasicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning\n")

key_pem = os.path.join(cs_dir, "tmp/key.pem")
cert_pem = os.path.join(cs_dir, "tmp/cert.pem")
cert_der = os.path.join(cs_dir, "tmp/cert.der")
p12_path = os.path.join(cs_dir, "certs/rincoe.p12")
cer_path = os.path.join(cs_dir, "certs/rincoe.cer")

subprocess.check_call(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", key_pem, "-out", cert_pem, "-days", "3650", "-config", cnf_path])
subprocess.check_call(["openssl", "x509", "-in", cert_pem, "-outform", "der", "-out", cert_der])
shutil.copyfile(cert_der, cer_path)
subprocess.check_call(["openssl", "pkcs12", "-export", "-out", p12_path, "-inkey", key_pem, "-in", cert_pem, "-passout", "pass:rincoe"])

kc = os.path.expanduser("~/Library/Keychains/rincoe.keychain-db")
login_kc = os.path.expanduser("~/Library/Keychains/login.keychain-db")
if os.path.exists(kc):
    os.remove(kc)
subprocess.run(["security", "create-keychain", "-p", "rincoe", kc], check=True, timeout=15)
subprocess.run(["security", "set-keychain-settings", "-lut", "21600", kc], check=True, timeout=15)
subprocess.run(["security", "unlock-keychain", "-p", "rincoe", kc], check=True, timeout=15)
subprocess.run(["security", "import", p12_path, "-k", kc, "-P", "rincoe", "-T", "/usr/bin/codesign", "-T", "/usr/bin/security"], check=True, timeout=15)
subprocess.run(["security", "set-key-partition-list", "-S", "apple-tool:,apple:,codesign:", "-s", "-k", "rincoe", kc], check=True, timeout=15)
subprocess.run(["security", "list-keychains", "-d", "user", "-s", kc, login_kc], check=True, timeout=15)
subprocess.run(["security", "default-keychain", "-d", "user", "-s", kc], check=True, timeout=15)
subprocess.run(["security", "find-identity", "-v", "-p", "codesigning", kc], check=False, timeout=15)

cert_bytes = open(cert_der, "rb").read()
team_id = "C67CF9S4VU"
bundle_id = "com.rincoe.telegram"
profiles = {"": "Telegram", ".SiriIntents": "Intents", ".NotificationContent": "NotificationContent", ".NotificationService": "NotificationService", ".Share": "Share", ".Widget": "Widget", ".BroadcastUpload": "BroadcastUpload", ".WidgetRuntime": "WidgetRuntime", ".watchkitapp": "WatchApp", ".watchkitapp.watchkitextension": "WatchExtension"}

for suffix, name in profiles.items():
    full_id = f"{team_id}.{bundle_id}{suffix}"
    obj = {"AppIDName": f"Rincoe {name}", "ApplicationIdentifierPrefix": [team_id], "CreationDate": datetime.datetime(2026, 1, 1), "Platform": ["iOS"], "IsXcodeManaged": False, "DeveloperCertificates": [cert_bytes], "Entitlements": {"application-identifier": full_id, "com.apple.developer.team-identifier": team_id, "get-task-allow": True, "aps-environment": "development", "keychain-access-groups": [f"{team_id}.*"], "com.apple.security.application-groups": [f"group.{bundle_id}", f"group.{bundle_id}.shared", f"group.{bundle_id}.notifications"], "com.apple.developer.associated-domains": "*", "com.apple.developer.icloud-container-identifiers": [f"iCloud.{bundle_id}"], "com.apple.developer.icloud-container-environment": ["Development", "Production"], "com.apple.developer.icloud-services": ["CloudKit", "CloudDocuments"], "com.apple.developer.ubiquity-kvstore-identifier": f"{team_id}.{bundle_id}", "com.apple.developer.siri": True, "com.apple.developer.applesignin": ["Default"], "com.apple.developer.carplay-messaging": True, "com.apple.developer.pushkit.unrestricted-voip": True, "com.apple.developer.background-tasks.continued-processing.gpu": True, "com.apple.developer.usernotifications.filtering": True, "com.apple.developer.usernotifications.communication": True, "com.apple.developer.PushToTalk": True, "com.apple.developer.in-app-payments": [f"merchant.{bundle_id}"], "com.apple.developer.networking.wifi-info": True}, "ExpirationDate": datetime.datetime(2035, 1, 1), "Name": f"Rincoe {name}", "ProvisionsAllDevices": True, "TeamIdentifier": [team_id], "TeamName": "Rincoe", "TimeToLive": 3650, "UUID": str(uuid.uuid4()), "Version": 1}
    raw_p = os.path.join(cs_dir, f"tmp/{name}.plist")
    out_p = os.path.join(cs_dir, f"profiles/{name}.mobileprovision")
    with open(raw_p, "wb") as f:
        plistlib.dump(obj, f)
    subprocess.check_call(["openssl", "smime", "-sign", "-nodetach", "-in", raw_p, "-signer", cert_pem, "-inkey", key_pem, "-outform", "der", "-out", out_p])
    subprocess.check_call(["openssl", "smime", "-inform", "der", "-verify", "-noverify", "-in", out_p], stdout=subprocess.DEVNULL)
    print("Generated:", out_p)
