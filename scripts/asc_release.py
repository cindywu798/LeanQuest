#!/usr/bin/env python3
"""
Reusable App Store Connect Release Automator (pure Python stdlib + openssl).
Automates App Store metadata, categories, 2026 age ratings, pricing,
territory availability, build binding, review details, screenshot uploads,
readiness inspection, and final review submission for any iOS app.

Env vars required:
  ASC_ISSUER_ID   App Store Connect Issuer UUID
  ASC_KEY_ID      App Store Connect API Key ID (10 chars)
  ASC_KEY_PATH    Path to AuthKey_<KEY_ID>.p8
"""
import argparse
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

# Reuse JWT & API helpers from sibling asc_helper.py
sys.path.insert(0, str(Path(__file__).resolve().parent))
import asc_helper


def get_app_by_bundle_id(bundle_id: str) -> dict:
    q = urllib.parse.quote(bundle_id, safe="")
    res = asc_helper.api_request("GET", f"/v1/apps?filter[bundleId]={q}")
    data = res.get("data", [])
    if not data:
        raise RuntimeError(f"No App Store Connect app found for bundleId={bundle_id}")
    return data[0]


def get_or_create_editable_version(app_id: str, version_string: str, platform: str = "IOS") -> dict:
    res = asc_helper.api_request(
        "GET",
        f"/v1/apps/{app_id}/appStoreVersions?filter[platform]={platform}&limit=10",
    )
    editable_states = {
        "PREPARE_FOR_SUBMISSION",
        "DEVELOPER_REJECTED",
        "REJECTED",
        "METADATA_REJECTED",
        "WAITING_FOR_REVIEW",
    }
    for v in res.get("data", []):
        if v["attributes"].get("versionString") == version_string:
            return v
    for v in res.get("data", []):
        if v["attributes"].get("appStoreState") in editable_states:
            return v
    created = asc_helper.api_request(
        "POST",
        "/v1/appStoreVersions",
        {
            "data": {
                "type": "appStoreVersions",
                "attributes": {
                    "platform": platform,
                    "versionString": version_string,
                },
                "relationships": {
                    "app": {"data": {"type": "apps", "id": app_id}},
                },
            }
        },
    )
    return created["data"]


def get_editable_app_info(app_id: str) -> dict:
    res = asc_helper.api_request("GET", f"/v1/apps/{app_id}/appInfos?limit=10")
    data = res.get("data", [])
    if not data:
        raise RuntimeError(f"No appInfos found for app {app_id}")
    for info in data:
        if info["attributes"].get("appStoreState") in ("PREPARE_FOR_SUBMISSION", "WAITING_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED"):
            return info
    return data[0]


def apply_metadata(cfg: dict):
    bundle_id = cfg["bundle_id"]
    app = get_app_by_bundle_id(bundle_id)
    app_id = app["id"]
    print(f"=== App: {app['attributes'].get('name')} (id={app_id}, bundleId={bundle_id}) ===")

    # 1. Content Rights Declaration on App
    if cfg.get("content_rights_declaration"):
        asc_helper.api_request(
            "PATCH",
            f"/v1/apps/{app_id}",
            {
                "data": {
                    "type": "apps",
                    "id": app_id,
                    "attributes": {
                        "contentRightsDeclaration": cfg["content_rights_declaration"],
                    },
                }
            },
        )
        print(f"  [OK] contentRightsDeclaration = {cfg['content_rights_declaration']}")

    # 2. AppInfo categories & AppInfo localizations (Name, Subtitle, Privacy Policy URL)
    app_info = get_editable_app_info(app_id)
    app_info_id = app_info["id"]

    cat_rels = {}
    if cfg.get("primary_category"):
        cat_rels["primaryCategory"] = {"data": {"type": "appCategories", "id": cfg["primary_category"]}}
    if cfg.get("secondary_category"):
        cat_rels["secondaryCategory"] = {"data": {"type": "appCategories", "id": cfg["secondary_category"]}}
    if cat_rels:
        asc_helper.api_request(
            "PATCH",
            f"/v1/appInfos/{app_info_id}",
            {
                "data": {
                    "type": "appInfos",
                    "id": app_info_id,
                    "relationships": cat_rels,
                }
            },
        )
        print(f"  [OK] Categories updated: primary={cfg.get('primary_category')}, secondary={cfg.get('secondary_category')}")

    existing_info_locs = {
        loc["attributes"]["locale"]: loc
        for loc in asc_helper.api_request("GET", f"/v1/appInfos/{app_info_id}/appInfoLocalizations").get("data", [])
    }
    for locale, lcfg in cfg.get("app_info_localizations", {}).items():
        attrs = {k: v for k, v in lcfg.items() if v is not None}
        if locale in existing_info_locs:
            loc_id = existing_info_locs[locale]["id"]
            asc_helper.api_request(
                "PATCH",
                f"/v1/appInfoLocalizations/{loc_id}",
                {"data": {"type": "appInfoLocalizations", "id": loc_id, "attributes": attrs}},
            )
        else:
            asc_helper.api_request(
                "POST",
                "/v1/appInfoLocalizations",
                {
                    "data": {
                        "type": "appInfoLocalizations",
                        "attributes": {"locale": locale, **attrs},
                        "relationships": {
                            "appInfo": {"data": {"type": "appInfos", "id": app_info_id}},
                        },
                    }
                },
            )
        print(f"  [OK] appInfoLocalization[{locale}] updated (subtitle + privacyPolicyUrl)")

    # 3. Age Rating Declaration (2026 full schema -> 4+)
    if cfg.get("age_rating"):
        ar_resp = asc_helper.api_request("GET", f"/v1/appInfos/{app_info_id}/ageRatingDeclaration")
        ar_id = ar_resp["data"]["id"]
        asc_helper.api_request(
            "PATCH",
            f"/v1/ageRatingDeclarations/{ar_id}",
            {
                "data": {
                    "type": "ageRatingDeclarations",
                    "id": ar_id,
                    "attributes": cfg["age_rating"],
                }
            },
        )
        print(f"  [OK] ageRatingDeclaration ({ar_id}) updated")

    # 4. Pricing (Free $0.0 or specified USD price)
    if cfg.get("price_usd") is not None:
        target_price = str(cfg["price_usd"])
        pts = asc_helper.api_request(
            "GET", f"/v1/apps/{app_id}/appPricePoints?filter[territory]=USA&limit=50"
        ).get("data", [])
        match = next(
            (p for p in pts if float(p["attributes"]["customerPrice"]) == float(target_price)),
            None,
        )
        if not match:
            raise RuntimeError(f"Could not find USA price point for ${target_price}")
        price_point_id = match["id"]
        asc_helper.api_request(
            "POST",
            "/v1/appPriceSchedules",
            {
                "data": {
                    "type": "appPriceSchedules",
                    "relationships": {
                        "app": {"data": {"type": "apps", "id": app_id}},
                        "baseTerritory": {"data": {"type": "territories", "id": "USA"}},
                        "manualPrices": {
                            "data": [{"type": "appPrices", "id": "${price1}"}],
                        },
                    },
                },
                "included": [
                    {
                        "type": "appPrices",
                        "id": "${price1}",
                        "attributes": {"startDate": None},
                        "relationships": {
                            "appPricePoint": {
                                "data": {"type": "appPricePoints", "id": price_point_id},
                            }
                        },
                    }
                ],
            },
        )
        print(f"  [OK] appPriceSchedule set to USA ${target_price} (point={price_point_id})")

    # 5. Territory Availability (v2) — copy non-EU / all sellable territories cleanly
    if cfg.get("configure_availability", True):
        configure_availability(app_id, exclude_eu_if_no_trader=cfg.get("exclude_eu_if_no_trader", True))

    # 6. App Store Version (copyright, releaseType) + Version Localizations
    version_str = cfg.get("version_string", "1.0")
    ver = get_or_create_editable_version(app_id, version_str)
    ver_id = ver["id"]
    ver_attrs = {}
    if cfg.get("copyright"):
        ver_attrs["copyright"] = cfg["copyright"]
    if cfg.get("release_type"):
        ver_attrs["releaseType"] = cfg["release_type"]
    if ver_attrs:
        asc_helper.api_request(
            "PATCH",
            f"/v1/appStoreVersions/{ver_id}",
            {"data": {"type": "appStoreVersions", "id": ver_id, "attributes": ver_attrs}},
        )
        print(f"  [OK] appStoreVersion {version_str} ({ver_id}) updated: {ver_attrs}")

    existing_vlocs = {
        loc["attributes"]["locale"]: loc
        for loc in asc_helper.api_request(
            "GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations"
        ).get("data", [])
    }
    for locale, lcfg in cfg.get("version_localizations", {}).items():
        attrs = {k: v for k, v in lcfg.items() if v is not None}
        # Note: Apple rejects whatsNew on initial 1.0 release
        if version_str == "1.0" and "whatsNew" in attrs:
            attrs.pop("whatsNew")
        if locale in existing_vlocs:
            loc_id = existing_vlocs[locale]["id"]
            asc_helper.api_request(
                "PATCH",
                f"/v1/appStoreVersionLocalizations/{loc_id}",
                {"data": {"type": "appStoreVersionLocalizations", "id": loc_id, "attributes": attrs}},
            )
        else:
            asc_helper.api_request(
                "POST",
                "/v1/appStoreVersionLocalizations",
                {
                    "data": {
                        "type": "appStoreVersionLocalizations",
                        "attributes": {"locale": locale, **attrs},
                        "relationships": {
                            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver_id}},
                        },
                    }
                },
            )
        print(f"  [OK] appStoreVersionLocalization[{locale}] updated (description/keywords/supportUrl)")

    # 7. Attach latest VALID build (or configured build number)
    if cfg.get("attach_build", True):
        blds = asc_helper.api_request(
            "GET", f"/v1/builds?filter[app]={app_id}&sort=-uploadedDate&limit=20"
        ).get("data", [])
        target_build_num = str(cfg["build_number"]) if cfg.get("build_number") else None
        chosen = None
        for b in blds:
            if b["attributes"].get("processingState") != "VALID":
                continue
            if target_build_num and str(b["attributes"].get("version")) != target_build_num:
                continue
            chosen = b
            break
        if not chosen:
            raise RuntimeError(f"No VALID build found for app {app_id} (requested={target_build_num})")
        asc_helper.api_request(
            "PATCH",
            f"/v1/appStoreVersions/{ver_id}/relationships/build",
            {"data": {"type": "builds", "id": chosen["id"]}},
        )
        print(f"  [OK] Attached Build {chosen['attributes']['version']} (id={chosen['id']})")

    # 8. App Store Review Detail (contact info copied from sibling app or env vars + review notes)
    if cfg.get("review_detail"):
        rd_attrs = dict(cfg["review_detail"])
        src_bundle = cfg.get("copy_contact_from_bundle_id")
        if src_bundle and not all(rd_attrs.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")):
            try:
                src_app = get_app_by_bundle_id(src_bundle)
                src_vers = asc_helper.api_request(
                    "GET", f"/v1/apps/{src_app['id']}/appStoreVersions?filter[platform]=IOS&limit=5"
                ).get("data", [])
                for sv in src_vers:
                    try:
                        srd = asc_helper.api_request(
                            "GET", f"/v1/appStoreVersions/{sv['id']}/appStoreReviewDetail"
                        ).get("data")
                        if srd:
                            sa = srd.get("attributes", {})
                            for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail"):
                                if sa.get(k) and not rd_attrs.get(k):
                                    rd_attrs[k] = sa[k]
                            if all(rd_attrs.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")):
                                print(f"  [OK] Copied review contact info securely from {src_bundle} (redacted)")
                                break
                    except Exception:
                        continue
            except Exception as exc:
                print(f"  [WARN] Could not copy contact info from {src_bundle}: {exc}")
        env_map = {
            "ASC_CONTACT_FIRST": "contactFirstName",
            "ASC_CONTACT_LAST": "contactLastName",
            "ASC_CONTACT_PHONE": "contactPhone",
            "ASC_CONTACT_EMAIL": "contactEmail",
        }
        for env_key, attr_key in env_map.items():
            val = os.environ.get(env_key, "").strip()
            if val:
                rd_attrs[attr_key] = val
        existing_rd = None
        try:
            existing_rd = asc_helper.api_request(
                "GET", f"/v1/appStoreVersions/{ver_id}/appStoreReviewDetail"
            ).get("data")
        except Exception:
            existing_rd = None

        if existing_rd:
            asc_helper.api_request(
                "PATCH",
                f"/v1/appStoreReviewDetails/{existing_rd['id']}",
                {"data": {"type": "appStoreReviewDetails", "id": existing_rd["id"], "attributes": rd_attrs}},
            )
            print(f"  [OK] Updated appStoreReviewDetail ({existing_rd['id']})")
        else:
            created_rd = asc_helper.api_request(
                "POST",
                "/v1/appStoreReviewDetails",
                {
                    "data": {
                        "type": "appStoreReviewDetails",
                        "attributes": rd_attrs,
                        "relationships": {
                            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver_id}},
                        },
                    }
                },
            )
            print(f"  [OK] Created appStoreReviewDetail ({created_rd['data']['id']})")


def configure_availability(app_id: str, exclude_eu_if_no_trader: bool = True):
    # Fetch existing availability (if set) or list all territories
    try:
        av = asc_helper.api_request(
            "GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities?limit=200&include=territory"
        )
        existing = av.get("data", [])
    except Exception:
        existing = []

    if existing:
        # Check if already available in >= 100 territories
        avail_cnt = sum(1 for t in existing if t["attributes"].get("available"))
        if avail_cnt >= 100:
            print(f"  [OK] appAvailabilityV2 already configured ({avail_cnt}/{len(existing)} territories available)")
            return

    # Fetch all Apple territories
    terrs = asc_helper.api_request("GET", "/v1/territories?limit=200").get("data", [])
    # EU 27 member states require EU DSA Trader status declaration in ASC
    eu_codes = {
        "AUT", "BEL", "BGR", "HRV", "CYP", "CZE", "DNK", "EST", "FIN",
        "FRA", "DEU", "GRC", "HUN", "IRL", "ITA", "LVA", "LTU", "LUX",
        "MLT", "NLD", "POL", "PRT", "ROU", "SVK", "SVN", "ESP", "SWE",
    }
    included = []
    rel_data = []
    enabled = 0
    for idx, t in enumerate(terrs):
        tid = t["id"]
        is_avail = not (exclude_eu_if_no_trader and tid in eu_codes)
        if is_avail:
            enabled += 1
        ref_id = f"${{ta{idx}}}"
        rel_data.append({"type": "territoryAvailabilities", "id": ref_id})
        included.append(
            {
                "type": "territoryAvailabilities",
                "id": ref_id,
                "attributes": {
                    "available": is_avail,
                    "releaseDate": None,
                    "preOrderEnabled": False,
                },
                "relationships": {
                    "territory": {"data": {"type": "territories", "id": tid}},
                },
            }
        )

    asc_helper.api_request(
        "POST",
        "/v2/appAvailabilities",
        {
            "data": {
                "type": "appAvailabilities",
                "attributes": {"availableInNewTerritories": True},
                "relationships": {
                    "app": {"data": {"type": "apps", "id": app_id}},
                    "territoryAvailabilities": {"data": rel_data},
                },
            },
            "included": included,
        },
    )
    print(f"  [OK] appAvailabilityV2 set ({enabled}/{len(terrs)} territories available; EU DSA skipped={exclude_eu_if_no_trader})")


def upload_screenshots(bundle_id: str, version_string: str, locale: str, display_type: str, folder: str):
    app = get_app_by_bundle_id(bundle_id)
    app_id = app["id"]
    ver = get_or_create_editable_version(app_id, version_string)
    ver_id = ver["id"]

    vlocs = asc_helper.api_request(
        "GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations"
    ).get("data", [])
    vloc = next((x for x in vlocs if x["attributes"]["locale"] == locale), None)
    if not vloc:
        raise RuntimeError(f"Version localization {locale} not found on version {version_string}")
    vloc_id = vloc["id"]

    # Find or create screenshot set
    sets = asc_helper.api_request(
        "GET", f"/v1/appStoreVersionLocalizations/{vloc_id}/appScreenshotSets"
    ).get("data", [])
    sset = next((s for s in sets if s["attributes"]["screenshotDisplayType"] == display_type), None)
    if not sset:
        sset = asc_helper.api_request(
            "POST",
            "/v1/appScreenshotSets",
            {
                "data": {
                    "type": "appScreenshotSets",
                    "attributes": {"screenshotDisplayType": display_type},
                    "relationships": {
                        "appStoreVersionLocalization": {
                            "data": {"type": "appStoreVersionLocalizations", "id": vloc_id},
                        }
                    },
                }
            },
        )["data"]
        print(f"Created screenshot set {display_type} (id={sset['id']})")
    sset_id = sset["id"]

    # Clean existing screenshots in this set so uploads are idempotent & cleanly ordered
    old_shots = asc_helper.api_request("GET", f"/v1/appScreenshotSets/{sset_id}/appScreenshots").get("data", [])
    for old in old_shots:
        asc_helper.api_request("DELETE", f"/v1/appScreenshots/{old['id']}")
        print(f"  Removed previous screenshot {old['attributes'].get('fileName')} ({old['id']})")

    pngs = sorted(Path(folder).glob("*.png"))
    if not pngs:
        raise RuntimeError(f"No .png files found in {folder}")

    uploaded_ids = []
    for png in pngs:
        raw_bytes = png.read_bytes()
        file_size = len(raw_bytes)
        md5_hex = hashlib.md5(raw_bytes).hexdigest()

        # Step 1: Reserve asset
        reserved = asc_helper.api_request(
            "POST",
            "/v1/appScreenshots",
            {
                "data": {
                    "type": "appScreenshots",
                    "attributes": {
                        "fileSize": file_size,
                        "fileName": png.name,
                    },
                    "relationships": {
                        "appScreenshotSet": {
                            "data": {"type": "appScreenshotSets", "id": sset_id},
                        }
                    },
                }
            },
        )["data"]
        shot_id = reserved["id"]

        # Step 2: Upload binary chunks to Apple's presigned URLs
        for op in reserved["attributes"]["uploadOperations"]:
            offset = op["offset"]
            length = op["length"]
            chunk = raw_bytes[offset : offset + length]
            headers = {h["name"]: h["value"] for h in op.get("requestHeaders", [])}
            req = urllib.request.Request(op["url"], data=chunk, method=op["method"], headers=headers)
            with urllib.request.urlopen(req, timeout=60) as resp:
                if resp.status not in (200, 201, 204):
                    raise RuntimeError(f"Chunk upload failed for {png.name}: HTTP {resp.status}")

        # Step 3: Commit upload with MD5 checksum
        asc_helper.api_request(
            "PATCH",
            f"/v1/appScreenshots/{shot_id}",
            {
                "data": {
                    "type": "appScreenshots",
                    "id": shot_id,
                    "attributes": {
                        "sourceFileChecksum": md5_hex,
                        "uploaded": True,
                    },
                }
            },
        )
        uploaded_ids.append((shot_id, png.name))
        print(f"  [UPLOADED] {png.name} ({file_size} bytes, id={shot_id})")

    # Step 4: Verify Apple processed every screenshot to COMPLETE
    print("Waiting for Apple asset delivery verification...")
    for shot_id, fname in uploaded_ids:
        for _ in range(30):
            info = asc_helper.api_request("GET", f"/v1/appScreenshots/{shot_id}")["data"]
            state = info["attributes"].get("assetDeliveryState", {}).get("state")
            if state == "COMPLETE":
                print(f"  [COMPLETE] {fname}")
                break
            if state == "FAILED":
                errs = info["attributes"].get("assetDeliveryState", {}).get("errors", [])
                raise RuntimeError(f"Apple rejected screenshot {fname}: {errs}")
            time.sleep(2)
        else:
            print(f"  [PENDING] {fname} still processing (check again shortly)")


def show_status(bundle_id: str, version_string: str = "1.0"):
    app = get_app_by_bundle_id(bundle_id)
    app_id = app["id"]
    print(f"=== Readiness Report: {app['attributes'].get('name')} ({bundle_id}, app_id={app_id}) ===")
    print(f"  contentRightsDeclaration: {app['attributes'].get('contentRightsDeclaration')}")

    info = get_editable_app_info(app_id)
    info_id = info["id"]
    print(f"  appInfo state: {info['attributes'].get('appStoreState')}, ageRating: {info['attributes'].get('appStoreAgeRating')}")
    try:
        cat = asc_helper.api_request("GET", f"/v1/appInfos/{info_id}/primaryCategory").get("data")
        print(f"  primaryCategory: {cat['id'] if cat else None}")
    except Exception:
        print("  primaryCategory: None")

    for loc in asc_helper.api_request("GET", f"/v1/appInfos/{info_id}/appInfoLocalizations").get("data", []):
        a = loc["attributes"]
        print(f"  appInfoLoc[{a['locale']}]: name={a.get('name')!r}, subtitle={a.get('subtitle')!r}, privacy={a.get('privacyPolicyUrl')}")

    ver = get_or_create_editable_version(app_id, version_string)
    ver_id = ver["id"]
    print(f"  version {ver['attributes'].get('versionString')}: state={ver['attributes'].get('appStoreState')}, copyright={ver['attributes'].get('copyright')!r}, releaseType={ver['attributes'].get('releaseType')}")

    try:
        bld = asc_helper.api_request("GET", f"/v1/appStoreVersions/{ver_id}/build").get("data")
        print(f"  attachedBuild: {bld['attributes']['version'] if bld else None} ({bld['attributes']['processingState'] if bld else None})")
    except Exception:
        print("  attachedBuild: None")

    try:
        rd = asc_helper.api_request("GET", f"/v1/appStoreVersions/{ver_id}/appStoreReviewDetail").get("data")
        a = rd["attributes"]
        contact_ok = all(bool((a.get(k) or "").strip()) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail"))
        print(f"  reviewDetail: contactComplete={contact_ok}, demoAccountRequired={a.get('demoAccountRequired')}, notes_len={len(a.get('notes') or '')}")
    except Exception:
        print("  reviewDetail: None")

    for loc in asc_helper.api_request("GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations").get("data", []):
        a = loc["attributes"]
        print(f"  versionLoc[{a['locale']}]: support={a.get('supportUrl')}, kw_len={len(a.get('keywords') or '')}, desc_len={len(a.get('description') or '')}")
        sets = asc_helper.api_request("GET", f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets").get("data", [])
        for s in sets:
            shots = asc_helper.api_request("GET", f"/v1/appScreenshotSets/{s['id']}/appScreenshots").get("data", [])
            states = [x["attributes"].get("assetDeliveryState", {}).get("state") for x in shots]
            print(f"    screenshots[{s['attributes']['screenshotDisplayType']}]: {len(shots)} files -> {states}")

    try:
        ps = asc_helper.api_request("GET", f"/v1/apps/{app_id}/appPriceSchedule?include=baseTerritory")
        print(f"  priceSchedule: SET (id={ps['data']['id']})")
    except Exception:
        print("  priceSchedule: NOT SET")

    try:
        av = asc_helper.api_request("GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities?limit=200").get("data", [])
        ok = sum(1 for x in av if x["attributes"].get("available"))
        print(f"  availability: {ok}/{len(av)} territories enabled")
    except Exception:
        print("  availability: NOT SET")


def submit_for_review(bundle_id: str, version_string: str = "1.0"):
    app = get_app_by_bundle_id(bundle_id)
    app_id = app["id"]
    ver = get_or_create_editable_version(app_id, version_string)
    ver_id = ver["id"]

    # Check if an open UNRESOLVED/READY_FOR_REVIEW reviewSubmission already exists
    existing = asc_helper.api_request(
        "GET", f"/v1/apps/{app_id}/reviewSubmissions?filter[platform]=IOS&limit=5"
    ).get("data", [])
    sub = next((x for x in existing if x["attributes"].get("state") in ("READY_FOR_REVIEW", "UNRESOLVED_ISSUES")), None)
    if not sub:
        sub = asc_helper.api_request(
            "POST",
            "/v1/reviewSubmissions",
            {
                "data": {
                    "type": "reviewSubmissions",
                    "attributes": {"platform": "IOS"},
                    "relationships": {
                        "app": {"data": {"type": "apps", "id": app_id}},
                    },
                }
            },
        )["data"]
    sub_id = sub["id"]

    # Attach appStoreVersion if not already attached
    items = asc_helper.api_request("GET", f"/v1/reviewSubmissions/{sub_id}/items").get("data", [])
    already = any(
        (it.get("relationships", {}).get("appStoreVersion", {}).get("data") or {}).get("id") == ver_id
        for it in items
    )
    if not already:
        asc_helper.api_request(
            "POST",
            "/v1/reviewSubmissionItems",
            {
                "data": {
                    "type": "reviewSubmissionItems",
                    "relationships": {
                        "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
                        "appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver_id}},
                    },
                }
            },
        )

    res = asc_helper.api_request(
        "PATCH",
        f"/v1/reviewSubmissions/{sub_id}",
        {
            "data": {
                "type": "reviewSubmissions",
                "id": sub_id,
                "attributes": {"submitted": True},
            }
        },
    )
    print(f"SUBMITTED FOR REVIEW! submission_id={sub_id}, state={res['data']['attributes'].get('state')}")


def main():
    ap = argparse.ArgumentParser(description="App Store Connect Release Automator")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_meta = sub.add_parser("apply-metadata")
    p_meta.add_argument("--config", required=True)

    p_shots = sub.add_parser("upload-screenshots")
    p_shots.add_argument("--bundle-id", required=True)
    p_shots.add_argument("--version", default="1.0")
    p_shots.add_argument("--locale", default="en-US")
    p_shots.add_argument("--display-type", required=True)
    p_shots.add_argument("--folder", required=True)

    p_stat = sub.add_parser("status")
    p_stat.add_argument("--bundle-id", required=True)
    p_stat.add_argument("--version", default="1.0")

    p_sub = sub.add_parser("submit")
    p_sub.add_argument("--bundle-id", required=True)
    p_sub.add_argument("--version", default="1.0")

    args = ap.parse_args()
    if args.cmd == "apply-metadata":
        cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))
        apply_metadata(cfg)
    elif args.cmd == "upload-screenshots":
        upload_screenshots(args.bundle_id, args.version, args.locale, args.display_type, args.folder)
    elif args.cmd == "status":
        show_status(args.bundle_id, args.version)
    elif args.cmd == "submit":
        submit_for_review(args.bundle_id, args.version)


if __name__ == "__main__":
    main()
