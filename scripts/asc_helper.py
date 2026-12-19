#!/usr/bin/env python3
"""
Zero-dependency App Store Connect API helper (Python 3 stdlib + openssl).
Works identically on Linux and macOS GitHub Actions runners.

Environment variables required:
  ASC_ISSUER_ID   - App Store Connect API Issuer ID (UUID)
  ASC_KEY_ID      - App Store Connect API Key ID (10 chars)
  ASC_KEY_PATH    - Path to AuthKey_<KEY_ID>.p8 file

Commands:
  ensure-bundle-id <bundle_id> <name>
  check-app <bundle_id>
  next-build-number <bundle_id>
  ensure-internal-group <bundle_id> [group_name]
  list-apps
"""
import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

BASE_URL = "https://api.appstoreconnect.apple.com"


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_raw_es256(der: bytes) -> bytes:
    if len(der) < 8 or der[0] != 0x30:
        raise ValueError("Invalid DER ECDSA signature")
    idx = 2
    if der[1] & 0x80:
        idx += der[1] & 0x7F
    if der[idx] != 0x02:
        raise ValueError("Expected ASN.1 INTEGER for r")
    r_len = der[idx + 1]
    r_bytes = der[idx + 2 : idx + 2 + r_len]
    idx = idx + 2 + r_len
    if der[idx] != 0x02:
        raise ValueError("Expected ASN.1 INTEGER for s")
    s_len = der[idx + 1]
    s_bytes = der[idx + 2 : idx + 2 + s_len]
    r_int = int.from_bytes(r_bytes, "big")
    s_int = int.from_bytes(s_bytes, "big")
    return r_int.to_bytes(32, "big") + s_int.to_bytes(32, "big")


def make_jwt() -> str:
    issuer_id = os.environ["ASC_ISSUER_ID"].strip()
    key_id = os.environ["ASC_KEY_ID"].strip()
    key_path = os.environ["ASC_KEY_PATH"].strip()

    now = int(time.time())
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    payload = {
        "iss": issuer_id,
        "iat": now - 30,
        "exp": now + 1140,
        "aud": "appstoreconnect-v1",
    }
    signing_input = (
        b64url(json.dumps(header, separators=(",", ":")).encode("utf-8"))
        + "."
        + b64url(json.dumps(payload, separators=(",", ":")).encode("utf-8"))
    ).encode("ascii")

    proc = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing_input,
        capture_output=True,
        check=True,
    )
    raw_sig = der_to_raw_es256(proc.stdout)
    return signing_input.decode("ascii") + "." + b64url(raw_sig)


def api_request(method: str, path: str, body: dict | None = None) -> dict:
    token = make_jwt()
    url = BASE_URL + path
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", f"Bearer {token}")
    req.add_header("Accept", "application/json")
    if data is not None:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"ASC API {method} {path} failed ({exc.code}): {err_body}")


def ensure_bundle_id(bundle_id: str, name: str) -> str:
    q = urllib.parse.urlencode({"filter[identifier]": bundle_id})
    res = api_request("GET", f"/v1/bundleIds?{q}")
    for item in res.get("data", []):
        if item.get("attributes", {}).get("identifier") == bundle_id:
            print(f"Bundle ID already registered: {bundle_id} (id={item['id']})")
            return item["id"]

    safe_name = re.sub(r"[^A-Za-z0-9 ]+", " ", name).strip() or "LeanQuest"
    created = api_request(
        "POST",
        "/v1/bundleIds",
        {
            "data": {
                "type": "bundleIds",
                "attributes": {
                    "identifier": bundle_id,
                    "name": safe_name,
                    "platform": "IOS",
                },
            }
        },
    )
    bid = created["data"]["id"]
    print(f"Registered new Bundle ID: {bundle_id} (id={bid})")
    return bid


def find_app(bundle_id: str):
    q = urllib.parse.urlencode({"filter[bundleId]": bundle_id})
    res = api_request("GET", f"/v1/apps?{q}")
    for item in res.get("data", []):
        if item.get("attributes", {}).get("bundleId") == bundle_id:
            return item
    return None


def next_build_number(bundle_id: str) -> int:
    app = find_app(bundle_id)
    if not app:
        return 1
    app_id = app["id"]
    q = urllib.parse.urlencode({"filter[app]": app_id, "sort": "-uploadedDate", "limit": "20"})
    res = api_request("GET", f"/v1/builds?{q}")
    max_num = 0
    for b in res.get("data", []):
        ver = str(b.get("attributes", {}).get("version", "0"))
        if ver.isdigit():
            max_num = max(max_num, int(ver))
    return max_num + 1


def ensure_internal_group(bundle_id: str, group_name: str = "Internal Testers"):
    app = find_app(bundle_id)
    if not app:
        print(f"App not found in App Store Connect for {bundle_id}")
        return
    app_id = app["id"]
    res = api_request("GET", f"/v1/apps/{app_id}/betaGroups")
    group_id = None
    for g in res.get("data", []):
        attrs = g.get("attributes", {})
        if attrs.get("isInternalGroup"):
            group_id = g["id"]
            print(f"Internal beta group already exists: {attrs.get('name')} (id={group_id})")
            break

    if not group_id:
        created = api_request(
            "POST",
            "/v1/betaGroups",
            {
                "data": {
                    "type": "betaGroups",
                    "attributes": {
                        "name": group_name,
                        "isInternalGroup": True,
                        "hasAccessToAllBuilds": True,
                    },
                    "relationships": {
                        "app": {"data": {"type": "apps", "id": app_id}}
                    },
                }
            },
        )
        group_id = created["data"]["id"]
        print(f"Created internal beta group with automatic build access: {group_id}")

    existing = api_request("GET", f"/v1/betaGroups/{group_id}/betaTesters").get("data", [])
    existing_emails = {
        (t.get("attributes", {}).get("email") or "").lower()
        for t in existing
    }
    users = api_request("GET", "/v1/users").get("data", [])
    for u in users:
        attrs = u.get("attributes", {})
        email = (attrs.get("username") or "").strip()
        if not email or email.lower() in existing_emails:
            continue
        first = attrs.get("firstName") or "Team"
        last = attrs.get("lastName") or "Tester"
        try:
            invited = api_request(
                "POST",
                "/v1/betaTesters",
                {
                    "data": {
                        "type": "betaTesters",
                        "attributes": {
                            "email": email,
                            "firstName": first,
                            "lastName": last,
                        },
                        "relationships": {
                            "betaGroups": {
                                "data": [{"type": "betaGroups", "id": group_id}]
                            }
                        },
                    }
                },
            )
            print(f"Invited internal tester {email} (id={invited['data']['id']})")
        except Exception as exc:
            print(f"Skipping tester {email}: {exc}")


def main():
    if len(sys.argv) < 2:
        print("Usage: asc_helper.py <ensure-bundle-id|check-app|next-build-number|ensure-internal-group|list-apps> ...")
        sys.exit(2)
    cmd = sys.argv[1]
    if cmd == "ensure-bundle-id":
        ensure_bundle_id(sys.argv[2], sys.argv[3])
    elif cmd == "check-app":
        app = find_app(sys.argv[2])
        if app:
            attrs = app.get("attributes", {})
            print(f"FOUND app_id={app['id']} name={attrs.get('name')} bundleId={attrs.get('bundleId')}")
            sys.exit(0)
        else:
            print(f"NOT_FOUND bundleId={sys.argv[2]}")
            sys.exit(3)
    elif cmd == "next-build-number":
        print(next_build_number(sys.argv[2]))
    elif cmd == "ensure-internal-group":
        gname = sys.argv[3] if len(sys.argv) > 3 else "Internal Testers"
        ensure_internal_group(sys.argv[2], gname)
    elif cmd == "list-apps":
        res = api_request("GET", "/v1/apps?limit=50")
        for item in res.get("data", []):
            a = item.get("attributes", {})
            print(f"  - {a.get('name')} | {a.get('bundleId')} | id={item['id']}")
    else:
        print(f"Unknown command: {cmd}")
        sys.exit(2)


if __name__ == "__main__":
    main()
