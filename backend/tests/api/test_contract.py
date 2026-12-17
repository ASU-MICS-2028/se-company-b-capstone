"""Contract v1 smoke tests: every stub route answers with its documented status and shape.

When a route gets real logic, replace its row here with proper API tests.
"""

import re

import pytest

V = "/api/v1"
# Routes with real logic and their own API tests (test_auth.py, ...).
REAL = {
    ("post", "/auth/register"),
    ("post", "/auth/login"),
    ("get", "/auth/me"),
    ("delete", "/auth/me"),
    ("post", "/auth/refresh"),  # test_refresh.py
    ("post", "/auth/logout"),
    ("post", "/auth/verify/send"),  # test_verification.py
    ("post", "/auth/verify"),
    ("post", "/auth/password/forgot"),
    ("post", "/auth/password/reset"),
    ("get", "/vehicle-models"),
    ("get", "/vehicles"),
    ("post", "/vehicles"),
    ("get", "/vehicles/1"),
    ("patch", "/vehicles/1"),
    ("delete", "/vehicles/1"),
    ("get", "/vehicles/1/service-logs"),
    ("post", "/vehicles/1/service-logs"),
    ("get", "/vehicles/1/odometer-readings"),
    ("post", "/vehicles/1/odometer-readings"),
    ("get", "/service-categories"),  # test_mechanics.py (#107)
    ("get", "/neighbourhoods"),
    ("get", "/mechanics/search"),
    ("get", "/mechanics/M01"),
    ("put", "/mechanics/M01/availability"),
    ("get", "/admin/mechanics"),  # test_admin_mechanics.py (#108)
    ("get", "/admin/mechanics/M01"),
    ("put", "/admin/mechanics/M01/assessment"),
    ("get", "/vehicles/1/reminders"),  # reminders API (#106, #134)
    ("post", "/vehicles/1/reminders/R01/snooze"),
    ("post", "/vehicles/1/reminders/R01/complete"),
    ("get", "/vehicles/1/minder-prompts"),
    ("post", "/vehicles/1/minder-prompts"),
    ("post", "/vehicles/1/minder-prompts/1/clear"),
    ("post", "/ussd"),  # test_ussd.py (US-22, shared USSD gateway)
    ("get", "/mechanic/requests"),  # test_job_requests.py (#194)
    ("get", "/mechanic/listing"),  # test_my_listing.py (#194)
    ("post", "/mechanic/requests/1/accept"),
    ("post", "/mechanic/requests/1/decline"),
    ("post", "/assistant/messages"),  # test_assistant.py
    ("post", "/mechanics/M01/requests"),  # test_driver_requests.py (#216)
    ("get", "/me/requests"),
    ("post", "/me/requests/1/cancel"),
    ("get", "/admin/assistant/usage"),  # test_assistant_usage.py
    ("post", "/admin/mechanics"),  # test_invites.py (#162)
    ("post", "/admin/mechanics/M01/invite"),
    ("post", "/auth/invites/check"),
    ("post", "/auth/invites/accept"),
    ("put", "/vehicles/1/photo"),  # test_vehicle_photos.py (#204)
    ("get", "/vehicles/1/photo"),
    ("delete", "/vehicles/1/photo"),
    ("get", "/admin/staff"),  # test_staff.py (#226)
    ("post", "/admin/staff"),
    ("patch", "/admin/staff/1"),
    ("delete", "/admin/staff/1"),
    ("post", "/admin/staff/1/invite"),
    ("post", "/auth/staff-invites/check"),
    ("post", "/auth/staff-invites/accept"),
    ("get", "/admin/users"),  # test_insights.py (#226)
    ("get", "/admin/usage"),
    ("post", "/me/devices"),  # test_devices.py (push notifications)
    ("delete", "/me/devices/t1"),
}

ROUTES = [
    # Complaint stubs (#126) are admin-only since #108: no token -> 401, never public.
    ("get", "/admin/mechanics/M08/complaints", None, 401),
    ("post", "/admin/mechanics/M08/complaints", {"description": "No-show"}, 401),
    ("patch", "/admin/complaints/1", {"status": "upheld"}, 401),
]


@pytest.mark.parametrize(("method", "path", "body", "status"), ROUTES, ids=[r[1] for r in ROUTES])
def test_stub_route(client, method, path, body, status):
    res = client.request(method, V + path, json=body)
    assert res.status_code == status, res.text


def test_every_documented_route_is_covered(client):
    """Fails when a route is added to the API without a row in ROUTES."""
    tested = {(m, p.split("?")[0]) for m, p, _, _ in ROUTES} | REAL
    for path, ops in client.get("/openapi.json").json()["paths"].items():
        if not path.startswith(V):
            continue
        pattern = re.compile(re.sub(r"\{[^}]+\}", "[^/]+", path.removeprefix(V)) + "$")
        for method in ops:
            assert any(m == method and pattern.match(t) for m, t in tested), (method, path)


@pytest.mark.parametrize(
    ("path", "status", "code"),
    [
        (
            "/mechanics/search?service=brake_service&neighbourhood=Osu&radius_km=15",
            422,
            "invalid_radius",
        ),
        ("/does-not-exist", 404, "not_found"),
    ],
)
def test_error_shape(client, path, status, code):
    res = client.get(V + path)
    assert res.status_code == status
    assert res.json()["error"]["code"] == code
    assert set(res.json()["error"]) == {"code", "message", "details"}
