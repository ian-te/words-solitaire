#!/usr/bin/env python3
"""Open a TestFlight build to anyone with a link, through the App Store Connect API:

  1. finds the app by its bundle id;
  2. finds the external tester group GROUP (default "Public testers") or creates it,
     with its public link switched on;
  3. fills in the test information Apple asks for, when it is given (see below);
  4. waits until Apple has processed the build, adds it to the group and sends it to
     Beta App Review (Apple reviews the first build of a version; usually within a day);
  5. prints the public link.

Environment: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 as for the upload. Optional: BUILD
(the build number; default the newest build), GROUP, BUNDLE_ID, WAIT_MINUTES (45),
and the test information: BETA_FEEDBACK_EMAIL, BETA_DESCRIPTION, BETA_CONTACT_FIRST_NAME,
BETA_CONTACT_LAST_NAME, BETA_CONTACT_EMAIL, BETA_CONTACT_PHONE. Without them, fill in
TestFlight > Test Information on the website once: Apple refuses the review otherwise.
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc_version import ApiError, call  # noqa: E402


def main() -> None:
    bundle = os.environ.get("BUNDLE_ID", "xyz.iante.solitaire")
    group_name = os.environ.get("GROUP") or "Public testers"
    build_no = os.environ.get("BUILD", "")
    wait = float(os.environ.get("WAIT_MINUTES", "45"))

    apps = call("GET", "/apps", query={"filter[bundleId]": bundle})["data"]
    if not apps:
        sys.exit(f"no app with bundle id {bundle} in App Store Connect: create it there first (My Apps > +)")
    app = apps[0]["id"]
    print(f"app {apps[0]['attributes'].get('name')} ({app})")

    # the group and its public link
    groups = call("GET", f"/apps/{app}/betaGroups", query={"limit": "200"})["data"]
    group = next((g for g in groups if g["attributes"].get("name") == group_name), None)
    if group and group["attributes"].get("isInternalGroup"):
        sys.exit(f"group '{group_name}' is an internal group: a public link needs an external one, pick another GROUP")
    if not group:
        group = call("POST", "/betaGroups", {"data": {
            "type": "betaGroups",
            "attributes": {"name": group_name, "publicLinkEnabled": True, "publicLinkLimitEnabled": False},
            "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})["data"]
        print(f"group '{group_name}' created")
    elif not group["attributes"].get("publicLinkEnabled"):
        group = call("PATCH", f"/betaGroups/{group['id']}", {"data": {
            "type": "betaGroups", "id": group["id"], "attributes": {"publicLinkEnabled": True}}})["data"]
        print(f"public link switched on for '{group_name}'")
    gid = group["id"]

    # test information (only what was given)
    email = os.environ.get("BETA_FEEDBACK_EMAIL", "")
    desc = os.environ.get("BETA_DESCRIPTION", "")
    if email or desc:
        attrs = {k: v for k, v in (("feedbackEmail", email), ("description", desc)) if v}
        locs = call("GET", f"/apps/{app}/betaAppLocalizations")["data"]
        if locs:
            call("PATCH", f"/betaAppLocalizations/{locs[0]['id']}", {"data": {
                "type": "betaAppLocalizations", "id": locs[0]["id"], "attributes": attrs}})
        else:
            call("POST", "/betaAppLocalizations", {"data": {
                "type": "betaAppLocalizations", "attributes": dict(attrs, locale="en-US"),
                "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
        print("test information set")
    contact = {a: os.environ.get(e, "") for a, e in (
        ("contactFirstName", "BETA_CONTACT_FIRST_NAME"), ("contactLastName", "BETA_CONTACT_LAST_NAME"),
        ("contactEmail", "BETA_CONTACT_EMAIL"), ("contactPhone", "BETA_CONTACT_PHONE"))}
    contact = {k: v for k, v in contact.items() if v}
    # what the secrets do not give is taken from another app of the same account (stays inside App Store Connect)
    src = os.environ.get("COPY_CONTACT_FROM", "xyz.iante.squeeze")
    other = call("GET", "/apps", query={"filter[bundleId]": src})["data"] if src else []
    if other and len(contact) < 4:
        at = call("GET", f"/betaAppReviewDetails/{other[0]['id']}")["data"]["attributes"]
        for k in ("contactFirstName", "contactLastName", "contactEmail", "contactPhone"):
            if not contact.get(k) and at.get(k):
                contact[k] = at[k]
        print(f"review contact: {len(contact)} of 4 fields, missing ones copied from {src}")
    if other and not email:
        for loc in call("GET", f"/apps/{other[0]['id']}/betaAppLocalizations")["data"]:
            fb = loc["attributes"].get("feedbackEmail")
            if fb:
                mine = call("GET", f"/apps/{app}/betaAppLocalizations")["data"]
                for m in mine:
                    call("PATCH", f"/betaAppLocalizations/{m['id']}", {"data": {
                        "type": "betaAppLocalizations", "id": m["id"], "attributes": {"feedbackEmail": fb}}})
                print(f"feedback email copied from {src}")
                break
    if contact:
        call("PATCH", f"/betaAppReviewDetails/{app}", {"data": {
            "type": "betaAppReviewDetails", "id": app, "attributes": dict(contact, demoAccountRequired=False)}})
        print("review contact set")

    # the build, once Apple has processed it
    deadline = time.time() + wait * 60
    while True:
        query = {"filter[app]": app, "sort": "-uploadedDate", "limit": "1"}
        if build_no:
            query["filter[version]"] = build_no
        builds = call("GET", "/builds", query=query)["data"]
        state = builds[0]["attributes"].get("processingState") if builds else "not uploaded yet"
        if state == "VALID":
            break
        if state in ("FAILED", "INVALID"):
            sys.exit(f"build {build_no or '(newest)'} is {state} in App Store Connect")
        if time.time() > deadline:
            sys.exit(f"build {build_no or '(newest)'} still {state} after {wait:.0f} minutes; run this again later")
        print(f"build {build_no or '(newest)'}: {state}, waiting")
        time.sleep(60)
    bid = builds[0]["id"]
    print(f"build {builds[0]['attributes'].get('version')} is processed")

    call("POST", f"/betaGroups/{gid}/relationships/builds", {"data": [{"type": "builds", "id": bid}]})
    print(f"build added to '{group_name}'")
    try:
        call("POST", "/betaAppReviewSubmissions", {"data": {
            "type": "betaAppReviewSubmissions",
            "relationships": {"build": {"data": {"type": "builds", "id": bid}}}}})
        print("sent to Beta App Review")
    except ApiError as e:
        # already sent or already approved for this version: the link works as it is
        if " 409 " in str(e) or " 422 " in str(e):
            print(f"not sent to review again: {str(e)[:900]}")
        else:
            raise

    link = call("GET", f"/betaGroups/{gid}")["data"]["attributes"].get("publicLink")
    print(f"public link: {link or '(appears once Apple approves the first build)'}")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary and link:
        with open(summary, "a") as f:
            f.write(f"TestFlight public link: {link}\n")


if __name__ == "__main__":
    try:
        main()
    except ApiError as e:
        sys.exit(str(e))
